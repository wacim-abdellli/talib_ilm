import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../../app/constants/app_assets.dart';
import '../../app/theme/app_palette.dart';
import 'adhan_settings_service.dart';
import 'audio_coordinator.dart';
import 'local_diagnostics_service.dart';

export 'package:just_audio/just_audio.dart' show PlayerState;

class AdhanService {
  static final AdhanService _instance = AdhanService._internal();
  factory AdhanService({AudioPlayer? player}) {
    if (player != null) {
      return AdhanService._withPlayer(player);
    }
    return _instance;
  }
  AdhanService._internal() : _player = AudioPlayer() {
    AudioCoordinator.onPauseAdhan = stop;
    _watchForCompletion();
  }
  AdhanService._withPlayer(this._player) {
    AudioCoordinator.onPauseAdhan = stop;
    _watchForCompletion();
  }

  AudioPlayer _player;
  StreamSubscription<PlayerState>? _completionSubscription;
  Timer? _fadeTimer;

  void _cancelFadeTimer() {
    _fadeTimer?.cancel();
    _fadeTimer = null;
  }

  void _startSoftFadeIn(double targetNormalizedVolume) {
    _cancelFadeTimer();
    if (targetNormalizedVolume <= 0.05) return;
    const totalSteps = 10;
    var step = 1;
    unawaited(_player.setVolume((targetNormalizedVolume * 0.18).clamp(0.0, 1.0)));
    _fadeTimer = Timer.periodic(AppMotion.fromMilliseconds(200), (timer) {
      step++;
      if (step >= totalSteps) {
        timer.cancel();
        _fadeTimer = null;
        unawaited(_player.setVolume(targetNormalizedVolume));
        return;
      }
      final t = step / totalSteps;
      // Quadratic ease-in start keeps the opening second ultra gentle
      final eased = 0.18 + 0.82 * (t * t);
      unawaited(
        _player.setVolume((targetNormalizedVolume * eased).clamp(0.0, 1.0)),
      );
    });
  }

  void _watchForCompletion() {
    final previous = _completionSubscription;
    if (previous != null) unawaited(previous.cancel());
    _completionSubscription = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        // just_audio_background leaves its media session active at completed.
        // Stopping moves it to idle, which removes Android's media-player card.
        unawaited(stop());
      }
    });
  }

  void _ensurePlayerActive() {
    try {
      final _ = _player.processingState;
    } catch (_) {
      _player = AudioPlayer();
      _watchForCompletion();
    }
  }

  bool get isPlaying {
    _ensurePlayerActive();
    return _player.playing;
  }

  Stream<PlayerState> get playerStateStream {
    _ensurePlayerActive();
    return _player.playerStateStream;
  }

  Stream<bool> get isPlayingStream {
    _ensurePlayerActive();
    return _player.playingStream;
  }

  /// Play adhan, takbeer, or voice announcement with volume control.
  /// just_audio_background requires a MediaItem tag on every source. The
  /// completion watcher stops the session so its media card is dismissed.
  Future<void> play({
    AdhanSound sound = AdhanSound.qatami,
    PrayerNotificationMode mode = PrayerNotificationMode.adhan,
    double volume = 80.0,
    String? prayerName,
    bool softFadeIn = true,
  }) async {
    try {
      _ensurePlayerActive();
      _cancelFadeTimer();

      try {
        final session = await AudioSession.instance;
        await session.configure(const AudioSessionConfiguration.music());
      } catch (e) {
        debugPrint('AdhanService audio_session configure error: $e');
      }

      // Acquire supreme Adhan audio focus: automatically pauses Quran recitation, radio, and mutun
      await AudioCoordinator.acquireFocus(AudioStreamType.adhan);

      // Ensure Full Adhan mode strictly plays a full muezzin sound
      final effectiveSound = (mode == PrayerNotificationMode.maryamAyah)
          ? AdhanSound.maryamAyah
          : ((mode == PrayerNotificationMode.adhan && sound == AdhanSound.takbeer)
              ? AdhanSound.qatami
              : sound);

      final assetPath = _assetFor(
        sound: effectiveSound,
        mode: mode,
        prayerName: prayerName,
      );

      final isQuranAyah = effectiveSound == AdhanSound.maryamAyah ||
          mode == PrayerNotificationMode.maryamAyah;
      final isTone = mode == PrayerNotificationMode.tone;
      final tag = MediaItem(
        id: assetPath,
        album: isQuranAyah
            ? 'تنبيه قرآني للصلاة'
            : (isTone ? 'نغمة تنبيه هادئة' : 'أذان الصلاة'),
        title: isQuranAyah
            ? 'آية الصلاة (سورة مريم: 59)'
            : (isTone
                ? 'نغمة تنبيه هادئة'
                : (prayerName != null ? 'أذان صلاة $prayerName' : 'أذان الصلاة')),
        artist: isQuranAyah ? 'تنبيه قرآني' : 'طالب العلم',
        artUri: Uri.parse(
          'android.resource://com.talibilm.app/drawable/quran_artwork',
        ),
      );

      final normalizedVolume = (volume / 100).clamp(0.0, 1.0);
      final shouldRamp = softFadeIn && !isTone && normalizedVolume > 0.05;
      final initialVolume =
          shouldRamp ? (normalizedVolume * 0.18).clamp(0.0, 1.0) : normalizedVolume;

      try {
        await _player.stop();
      } catch (_) {}

      final isAndroid =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
      if (isAndroid) {
        final rawName = assetPath.split('/').last.replaceAll('.mp3', '');
        try {
          final rawSource = AudioSource.uri(
            Uri.parse('android.resource://com.talibilm.app/raw/$rawName'),
            tag: tag,
          );
          await _player.setAudioSource(rawSource);
          await _player.setVolume(initialVolume);
          if (shouldRamp) _startSoftFadeIn(normalizedVolume);
          await _player.play();
          return;
        } catch (rawErr) {
          debugPrint('AdhanService raw URI fallback ($rawName): $rawErr');
          LocalDiagnosticsService().record(
            category: 'audio',
            severity: 'warn',
            message: 'Adhan raw resource fallback ($rawName)',
            error: rawErr,
          );
        }
      }

      final source = AudioSource.asset(assetPath, tag: tag);
      await _player.setAudioSource(source);
      await _player.setVolume(initialVolume);
      if (shouldRamp) _startSoftFadeIn(normalizedVolume);
      await _player.play();
    } catch (e, stack) {
      debugPrint('AdhanService.play error: $e');
      LocalDiagnosticsService().record(
        category: 'audio',
        severity: 'error',
        message: 'AdhanService play failed',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Sets audio player volume dynamically in real time
  Future<void> setVolume(double volume) async {
    _ensurePlayerActive();
    _cancelFadeTimer();
    final normalized = (volume / 100).clamp(0.0, 1.0);
    try {
      await _player.setVolume(normalized);
    } catch (_) {}
  }

  Future<void> stop() async {
    _cancelFadeTimer();
    _ensurePlayerActive();
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('AdhanService.stop error: $e');
    } finally {
      AudioCoordinator.releaseFocus(AudioStreamType.adhan);
    }
  }

  /// Test play with volume and optional prayer name and mode
  Future<void> test({
    AdhanSound sound = AdhanSound.qatami,
    PrayerNotificationMode mode = PrayerNotificationMode.adhan,
    double volume = 80.0,
    String? prayerName,
    bool softFadeIn = true,
  }) async {
    await play(
      sound: sound,
      mode: mode,
      volume: volume,
      prayerName: prayerName,
      softFadeIn: softFadeIn,
    );
  }

  Future<void> preload() async {
    _ensurePlayerActive();
    // Media sources are prepared on demand with MediaItem tags
  }

  Future<void> dispose() async {
    _cancelFadeTimer();
    try {
      await _completionSubscription?.cancel();
      _completionSubscription = null;
      await _player.stop();
      await _player.dispose();
    } catch (_) {}
    // Re-initialize so singleton is never left in a broken disposed state
    _player = AudioPlayer();
    _watchForCompletion();
  }

  String _assetFor({
    required AdhanSound sound,
    required PrayerNotificationMode mode,
    String? prayerName,
  }) {
    if (mode == PrayerNotificationMode.announcement) {
      return AppAssets.adhanAnnouncementFor(prayerName);
    }
    if (mode == PrayerNotificationMode.takbeer) {
      return AppAssets.adhanTakbeer;
    }
    if (mode == PrayerNotificationMode.maryamAyah) {
      return AppAssets.adhanMaryamAyah;
    }
    if (mode == PrayerNotificationMode.tone) {
      return AppAssets.adhanSoftTone;
    }

    // For Full Adhan mode, strictly ensure a full muezzin asset is used
    final effectiveSound = (sound == AdhanSound.takbeer)
        ? AdhanSound.qatami
        : sound;

    switch (effectiveSound) {
      case AdhanSound.qatami:
        return AppAssets.adhanQatami;
      case AdhanSound.dosari:
        return AppAssets.adhanDosari;
      case AdhanSound.islamSobhi:
        return AppAssets.adhanIslamSobhi;
      case AdhanSound.maryamAyah:
        return AppAssets.adhanMaryamAyah;
      case AdhanSound.makkah:
        return AppAssets.adhanMakkah;
      case AdhanSound.madinah:
        return AppAssets.adhanMadinah;
      case AdhanSound.alafasy:
        return AppAssets.adhanAlafasy;
      case AdhanSound.zahrani:
        return AppAssets.adhanZahrani;
      case AdhanSound.abdulbasit:
        return AppAssets.adhanAbdulbasit;
      case AdhanSound.aqsa:
        return AppAssets.adhanAqsa;
      case AdhanSound.alafasyFajr:
        return AppAssets.adhanAlafasyFajr;
      case AdhanSound.nafees:
        return AppAssets.adhanNafees;
      case AdhanSound.surehi:
        return AppAssets.adhanSurehi;
      case AdhanSound.takbeer:
        return AppAssets.adhanQatami;
    }
  }
}
