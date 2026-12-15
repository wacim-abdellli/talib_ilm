import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/app/theme/app_ui.dart';
import 'package:talib_ilm/features/quran/data/services/hifdh_audio_range_helper.dart';
import 'package:talib_ilm/features/quran/data/services/quran_audio_service.dart';
import 'package:talib_ilm/features/quran/data/services/quran_ayah_timing_service.dart';
import 'package:talib_ilm/features/quran/data/services/quran_http_streamer.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/hifdh_repeat_options_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/mushaf_reader_bottom_bar.dart';

class _TimingCapturingPlayer implements AudioPlayer {
  final states = StreamController<PlayerState>.broadcast(sync: true);
  final positions = StreamController<Duration>.broadcast(sync: true);
  final durations = StreamController<Duration?>.broadcast(sync: true);
  final List<Duration?> initialPositions = [];
  final List<String> loadedUris = [];
  bool running = false;
  ProcessingState phase = ProcessingState.idle;
  Duration pos = Duration.zero;
  Duration? dur = const Duration(minutes: 90);

  @override
  Stream<PlayerState> get playerStateStream => states.stream;
  @override
  Stream<Duration> get positionStream => positions.stream;
  @override
  Stream<Duration?> get durationStream => durations.stream;
  @override
  Duration get position => pos;
  @override
  Duration? get duration => dur;
  @override
  ProcessingState get processingState => phase;
  @override
  bool get playing => running;

  @override
  Future<Duration?> setAudioSource(
    AudioSource audioSource, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
  }) async {
    initialPositions.add(initialPosition);
    if (audioSource is UriAudioSource) {
      loadedUris.add(audioSource.uri.toString());
    }
    phase = ProcessingState.ready;
    states.add(PlayerState(running, phase));
    durations.add(dur);
    return dur;
  }

  @override
  Future<void> play() async {
    running = true;
    states.add(PlayerState(true, ProcessingState.ready));
  }

  @override
  Future<void> pause() async {
    running = false;
    states.add(PlayerState(false, phase));
  }

  @override
  Future<void> stop() async {
    running = false;
    phase = ProcessingState.idle;
    states.add(PlayerState(false, ProcessingState.idle));
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    pos = position ?? Duration.zero;
  }

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> dispose() async {
    await states.close();
    await positions.close();
    await durations.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapApp(
  Widget child, {
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    QuranAyahTimingService.resetForTesting();
    QuranHttpStreamer.resetHttpClient();
  });

  tearDown(() {
    QuranAyahTimingService.resetForTesting();
    QuranHttpStreamer.resetHttpClient();
  });

  group('R119 — Exact Ayah Start & QuranAyahTimingService', () {
    test('fetches, parses, and caches millisecond timings into SharedPreferences', () async {
      QuranHttpStreamer.setHttpClient(
        MockClient((req) async {
          expect(req.url.toString(), contains('surah=2&read=20'));
          return http.Response(
            jsonEncode([
              {'ayah': 0, 'start_time': 0, 'end_time': 6920},
              {'ayah': 1, 'start_time': 6920, 'end_time': 12700},
              {'ayah': 2, 'start_time': 12700, 'end_time': 18760},
            ]),
            200,
          );
        }),
      );

      final timings = await QuranAyahTimingService.fetchSurahTimings(20, 2);
      expect(timings, isNotNull);
      expect(timings![1]?.startMs, equals(6920));
      expect(timings[1]?.endMs, equals(12700));
      expect(timings[2]?.startMs, equals(12700));
      expect(timings.containsKey(0), isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('ayat_timing_v1_20_2'), isNotNull);
    });

    test('surah-based and verse-based reciters start playback at the exact beginning of the chosen ayah', () async {
      final player = _TimingCapturingPlayer();
      final khalidJalil = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'khalid_jalil');
      final alafasy = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'alafasy');
      expect(khalidJalil.timingReadId, equals(20));

      QuranAyahTimingService.setTimingsForTesting(20, 2, const [
        AyahTimingSpan(ayah: 1, startMs: 6920, endMs: 12700),
        AyahTimingSpan(ayah: 2, startMs: 12700, endMs: 18760),
        AyahTimingSpan(ayah: 3, startMs: 18760, endMs: 28560),
      ]);

      final service = QuranAudioService.forTesting(
        player: player,
        sourceResolver: (surah, ayah, reciter) async => AudioSource.uri(
          Uri.parse('https://everyayah.com/data/${reciter.subfolder}/002003.mp3'),
        ),
        retryDelay: () async {},
      );

      // 1) Khalid Al-Jalil Ayah 1 (singleVerse -> skips opening Basmallah 0..6920ms)
      await service.playVerse(2, 1, reciter: khalidJalil, singleVerse: true);
      expect(player.initialPositions.last, equals(const Duration(milliseconds: 6920)));
      expect(
        player.loadedUris.last,
        equals('https://cdn.mp3quran.net/audio/khalid-jalil/r1/002.mp3'),
      );

      // 2) Khalid Al-Jalil Ayah 3 on already-loaded Surah 2 -> seeks straight to 18760ms
      await service.playVerse(2, 3, reciter: khalidJalil, singleVerse: true);
      expect(player.pos, equals(const Duration(milliseconds: 18760)));

      // 3) Khalid Al-Jalil Ayah 3 from fresh stop -> passes exact 18760ms directly into setAudioSource
      await service.stop();
      await service.playVerse(2, 3, reciter: khalidJalil, singleVerse: true);
      expect(player.initialPositions.last, equals(const Duration(milliseconds: 18760)));

      // 4) Verse-based Alafasy Ayah 3 -> passes Duration.zero directly into setAudioSource
      await service.playVerse(2, 3, reciter: alafasy, singleVerse: true);
      expect(player.initialPositions.last, equals(Duration.zero));

      // Verify HifdhAudioRangeHelper lookup matches exact timestamps
      expect(
        HifdhAudioRangeHelper.ayahAtPosition(2, 19500, 90 * 60000, reciter: khalidJalil),
        equals(3),
      );

      service.dispose();
    });
  });

  group('R119 — Hifdh Overhaul & Single-Ayah Player UI', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('HifdhRepeatOptionsSheet & MushafReaderBottomBar render cleanly without overflow at ${scale}x', (tester) async {
        final player = _TimingCapturingPlayer();
        final audioService = QuranAudioService.forTesting(
          player: player,
          sourceResolver: (surah, ayah, reciter) async => AudioSource.uri(
            Uri.parse('https://everyayah.com/data/${reciter.subfolder}/001001.mp3'),
          ),
          retryDelay: () async {},
        );
        await audioService.playVerse(1, 2, singleVerse: true);

        await tester.pumpWidget(
          _wrapApp(
            MushafReaderBottomBar(
              currentPage: 1,
              themeMode: MushafThemeMode.sepia,
              onPageChanged: (_) {},
              audioService: audioService,
            ),
            textScale: scale,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrapApp(
            HifdhRepeatOptionsSheet(
              audioService: audioService,
              surahNumber: 2,
              currentAyah: 5,
            ),
            textScale: scale,
          ),
        );
        await tester.pump();

        expect(find.textContaining('هذه الصفحة'), findsOneWidget);
        expect(find.text('تشغيل الآية الحالية بالتكرار المختار'), findsOneWidget);
        expect(find.text('تكرار مقطع كامل للحفظ'), findsOneWidget);
        expect(tester.takeException(), isNull);

        audioService.dispose();
      });
    }

    testWidgets('HifdhAyahStepper accepts direct Arabic digit input via dialog without repetitive stepping', (tester) async {
      final player = _TimingCapturingPlayer();
      final audioService = QuranAudioService.forTesting(
        player: player,
        sourceResolver: (surah, ayah, reciter) async => AudioSource.uri(
          Uri.parse('https://everyayah.com/data/${reciter.subfolder}/002001.mp3'),
        ),
        retryDelay: () async {},
      );

      await tester.pumpWidget(
        _wrapApp(
          HifdhRepeatOptionsSheet(
            audioService: audioService,
            surahNumber: 2,
            currentAyah: 5,
          ),
        ),
      );
      await tester.pump();

      // Tap current "من الآية" value (5) to open quick number entry dialog
      await tester.ensureVisible(find.text('5'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '١٤٢');
      await tester.tap(find.text('تحديد'));
      await tester.pumpAndSettle();

      expect(find.text('142'), findsAtLeastNWidgets(1));
      audioService.dispose();
    });

    testWidgets('MushafMiniPlayer provides 1-tap easy repeat (once -> infinite -> off) and separates Hifdh sheet behind الحفظ', (tester) async {
      final player = _TimingCapturingPlayer();
      final audioService = QuranAudioService.forTesting(
        player: player,
        sourceResolver: (surah, ayah, reciter) async => AudioSource.uri(
          Uri.parse('https://everyayah.com/data/${reciter.subfolder}/001002.mp3'),
        ),
        retryDelay: () async {},
      );
      await audioService.playVerse(1, 2, singleVerse: true);

      await tester.pumpWidget(
        _wrapApp(
          MushafReaderBottomBar(
            currentPage: 1,
            themeMode: MushafThemeMode.white,
            onPageChanged: (_) {},
            audioService: audioService,
          ),
        ),
      );
      await tester.pump();

      // Default repeat is 1x (disabled) and Hifdh sheet is NOT opened
      expect(audioService.verseRepeatTarget, equals(1));
      expect(find.text('الحفظ'), findsOneWidget);
      expect(find.byType(HifdhRepeatOptionsSheet), findsNothing);

      // Tap 1: enables easy 1x extra repeat (plays twice total) without opening Hifdh
      await tester.tap(find.byIcon(Icons.repeat_rounded));
      await tester.pump();
      expect(audioService.verseRepeatTarget, equals(2));
      expect(find.text('تكرار مرة واحدة'), findsOneWidget);
      expect(find.byType(HifdhRepeatOptionsSheet), findsNothing);

      // Tap 2: cycles to infinite repeat (∞)
      await tester.tap(find.byIcon(Icons.repeat_one_rounded));
      await tester.pump();
      expect(audioService.verseRepeatTarget, equals(0));
      expect(find.text('تكرار ∞'), findsOneWidget);

      // Tap 3: turns repeat back off
      await tester.tap(find.byIcon(Icons.all_inclusive_rounded));
      await tester.pump();
      expect(audioService.verseRepeatTarget, equals(1));

      // Tapping الحفظ explicitly opens HifdhRepeatOptionsSheet
      await tester.tap(find.text('الحفظ'));
      await tester.pumpAndSettle();
      expect(find.byType(HifdhRepeatOptionsSheet), findsOneWidget);

      await audioService.stop();
      audioService.dispose();
    });
  });
}
