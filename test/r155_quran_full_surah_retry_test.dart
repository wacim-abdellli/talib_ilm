import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:talib_ilm/core/services/audio_coordinator.dart';
import 'package:talib_ilm/features/quran/data/services/quran_audio_service.dart';

class _FullSurahFakePlayer implements AudioPlayer {
  final states = StreamController<PlayerState>.broadcast(sync: true);
  final played = <String>[];
  String source = '';
  bool running = false;
  ProcessingState phase = ProcessingState.idle;
  Completer<void>? playback;

  int setAudioSourceCalls = 0;
  int setUrlCalls = 0;
  int stopCalls = 0;
  bool failSetAudioSource = false;
  bool failSetUrl = false;
  bool disposed = false;

  @override
  Stream<PlayerState> get playerStateStream => states.stream;
  @override
  Stream<Duration> get positionStream => const Stream<Duration>.empty();
  @override
  ProcessingState get processingState => phase;
  @override
  bool get playing => running;
  @override
  Duration? get duration => const Duration(minutes: 5);

  void emit(ProcessingState state) {
    phase = state;
    if (!states.isClosed) {
      states.add(PlayerState(running, state));
    }
  }

  @override
  Future<Duration?> setAudioSource(
    AudioSource audioSource, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
  }) async {
    setAudioSourceCalls++;
    if (failSetAudioSource) throw StateError('ExoPlayer source stuck');
    source = (audioSource as UriAudioSource).uri.toString();
    emit(ProcessingState.loading);
    emit(ProcessingState.ready);
    return duration;
  }

  @override
  Future<Duration?> setUrl(
    String url, {
    Map<String, String>? headers,
    Duration? initialPosition,
    bool preload = true,
    dynamic tag,
  }) async {
    setUrlCalls++;
    if (failSetUrl) throw StateError('Direct URL failed');
    source = url;
    emit(ProcessingState.loading);
    emit(ProcessingState.ready);
    return duration;
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {}

  @override
  Future<void> play() {
    running = true;
    played.add(source);
    emit(ProcessingState.ready);
    playback = Completer<void>();
    return playback!.future;
  }

  @override
  Future<void> pause() async {
    running = false;
    playback?.complete();
    playback = null;
    emit(phase);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    running = false;
    playback?.complete();
    playback = null;
    emit(ProcessingState.idle);
  }

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> dispose() async {
    disposed = true;
    await stop();
    await states.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _flush() async {
  for (var i = 0; i < 40; i++) {
    await Future<void>.value();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioCoordinator.reset();
  });

  test(
    'playFullSurah recreates stuck player and succeeds without app restart',
    () async {
      final stuckPlayer = _FullSurahFakePlayer()
        ..failSetAudioSource = true
        ..failSetUrl = true;
      final healthyPlayer = _FullSurahFakePlayer();

      final service = QuranAudioService.forTesting(
        player: stuckPlayer,
        sourceResolver: (s, a, r) async =>
            AudioSource.uri(Uri.parse('https://cdn.test/$s.mp3')),
        playerFactory: () => healthyPlayer,
        retryDelay: () async {},
      );
      addTearDown(() async {
        service.dispose();
        await _flush();
      });

      final surahOnlyReciter = QuranReciter.defaultReciters.firstWhere(
        (r) => r.isSurahBased && r.isCompleteMushaf,
      );

      await service.playFullSurah(surah: 18, reciter: surahOnlyReciter);
      await _flush();

      expect(stuckPlayer.disposed, isTrue);
      expect(stuckPlayer.setAudioSourceCalls, 1);
      expect(stuckPlayer.setUrlCalls, 1);
      expect(healthyPlayer.played.length, 1);
      expect(healthyPlayer.played.first, contains('018.mp3'));
      expect(service.errorNotifier.value, isNull);
      expect(service.isPlayingNotifier.value, isTrue);
    },
  );

  test(
    'playFullSurah falls back to direct setUrl when tagged setAudioSource fails',
    () async {
      final player = _FullSurahFakePlayer()..failSetAudioSource = true;

      final service = QuranAudioService.forTesting(
        player: player,
        sourceResolver: (s, a, r) async =>
            AudioSource.uri(Uri.parse('https://cdn.test/$s.mp3')),
        retryDelay: () async {},
      );
      addTearDown(() async {
        service.dispose();
        await _flush();
      });

      final surahOnlyReciter = QuranReciter.defaultReciters.firstWhere(
        (r) => r.isSurahBased && r.isCompleteMushaf,
      );

      await service.playFullSurah(surah: 1, reciter: surahOnlyReciter);
      await _flush();

      expect(player.setAudioSourceCalls, 1);
      expect(player.setUrlCalls, 1);
      expect(player.played.length, 1);
      expect(player.played.first, contains('001.mp3'));
      expect(service.errorNotifier.value, isNull);
    },
  );

  test(
    'playFullSurah releases audio focus and reports error when all retries fail',
    () async {
      final players = <_FullSurahFakePlayer>[];
      final initial = _FullSurahFakePlayer()
        ..failSetAudioSource = true
        ..failSetUrl = true;
      players.add(initial);

      final service = QuranAudioService.forTesting(
        player: initial,
        sourceResolver: (s, a, r) async =>
            AudioSource.uri(Uri.parse('https://cdn.test/$s.mp3')),
        playerFactory: () {
          final p = _FullSurahFakePlayer()
            ..failSetAudioSource = true
            ..failSetUrl = true;
          players.add(p);
          return p;
        },
        retryDelay: () async {},
      );
      addTearDown(() async {
        service.dispose();
        await _flush();
      });

      final surahOnlyReciter = QuranReciter.defaultReciters.firstWhere(
        (r) => r.isSurahBased && r.isCompleteMushaf,
      );

      await service.playFullSurah(surah: 2, reciter: surahOnlyReciter);
      await _flush();

      expect(players.length, 3);
      expect(service.errorNotifier.value, isNotNull);
      expect(service.isPlayingNotifier.value, isFalse);
      expect(service.isLoadingNotifier.value, isFalse);
      expect(AudioCoordinator.currentActiveStream, isNull);
    },
  );
}
