import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adhan_service.dart';
import 'foreground_prayer_service.dart';
import 'notification_service.dart';
import '../../features/quran/data/services/quran_audio_service.dart';
import '../../features/radio/data/services/quran_radio_service.dart';

/// Flip-to-Silence service using the device accelerometer.
///
/// Separates Adhan/prayer-alert silencing (ON by default) from Quran
/// recitation & radio playback (OFF by default), so placing the phone
/// face-down silences an active Adhan without interrupting Quran playback.
class FlipToStopService {
  static final FlipToStopService _instance = FlipToStopService._internal();
  factory FlipToStopService() => _instance;
  FlipToStopService._internal();

  static const String _adhanPrefKey = 'flip_to_stop_enabled';
  static const String _quranPrefKey = 'flip_to_stop_quran_enabled';

  StreamSubscription<AccelerometerEvent>? _sensorSub;
  bool _flipAdhanEnabled = true;
  bool _flipQuranEnabled = false;
  bool _wasFaceDown = false;
  DateTime _lastTriggerTime = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime Function() _now = DateTime.now;
  Stream<AccelerometerEvent> Function()? _streamFactory;
  bool Function()? _onSilenceAdhanOverride;
  bool Function()? _onPauseQuranOverride;
  bool Function()? _onPauseRadioOverride;

  /// Whether flipping the phone face-down silences active Adhan & prayer alerts.
  bool get flipAdhanEnabled => _flipAdhanEnabled;

  /// Whether flipping the phone face-down pauses Quran recitation & radio (OFF by default).
  bool get flipQuranEnabled => _flipQuranEnabled;

  /// Backward-compatible alias for [flipAdhanEnabled].
  bool get isEnabled => _flipAdhanEnabled;

  bool get _shouldListen => _flipAdhanEnabled || _flipQuranEnabled;

  @visibleForTesting
  bool get isListeningForTesting => _sensorSub != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _flipAdhanEnabled = prefs.getBool(_adhanPrefKey) ?? true;
    _flipQuranEnabled = prefs.getBool(_quranPrefKey) ?? false;
    _syncSensorListening();
  }

  Future<void> setAdhanEnabled(bool enabled) async {
    _flipAdhanEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adhanPrefKey, enabled);
    _syncSensorListening();
  }

  Future<void> setQuranEnabled(bool enabled) async {
    _flipQuranEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_quranPrefKey, enabled);
    _syncSensorListening();
  }

  Future<void> setEnabled(bool enabled) => setAdhanEnabled(enabled);

  void _syncSensorListening() {
    if (!_shouldListen) {
      _sensorSub?.cancel();
      _sensorSub = null;
      _wasFaceDown = false;
      return;
    }
    if (_sensorSub != null) return;

    try {
      final stream = _streamFactory != null
          ? _streamFactory!()
          : accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval);
      _sensorSub = stream.listen(_onAccelerometerEvent, onError: (_) {});
    } catch (_) {
      // Sensor not available on this platform (e.g. desktop/web/simulator)
    }
  }

  void _onAccelerometerEvent(AccelerometerEvent event) {
    if (!_shouldListen) return;

    // Face down: Z is strongly negative (gravity pointing away from screen, ~ -9.8 m/s²)
    // X and Y are relatively flat (phone placed face-down on surface or held face down)
    final isFaceDown =
        event.z < -7.0 && event.x.abs() < 5.0 && event.y.abs() < 5.0;

    if (isFaceDown && !_wasFaceDown) {
      final now = _now();
      // Debounce at least 1.5 seconds between trigger events
      if (now.difference(_lastTriggerTime).inMilliseconds > 1500) {
        _lastTriggerTime = now;
        _handleFlipToStop();
      }
    }

    _wasFaceDown = isFaceDown;
  }

  void _handleFlipToStop() {
    bool stoppedSomething = false;

    // 1. Silence Adhan & dismiss in-app / OS prayer alerts (only if Adhan flip is enabled)
    if (_flipAdhanEnabled) {
      if (_onSilenceAdhanOverride != null) {
        if (_onSilenceAdhanOverride!()) stoppedSomething = true;
      } else {
        try {
          final foregroundPrayer = ForegroundPrayerService();
          if (foregroundPrayer.activeAlert.value != null) {
            unawaited(foregroundPrayer.dismissAlert());
            stoppedSomething = true;
          }
          final adhanService = AdhanService();
          if (adhanService.isPlaying) {
            unawaited(adhanService.stop());
            stoppedSomething = true;
          }
          unawaited(NotificationService().cancelActivePrayerAlertsOnly());
        } catch (_) {}
      }
    }

    // 2. Pause Quran recitation & radio ONLY if user explicitly opted into flipQuranEnabled
    if (_flipQuranEnabled) {
      if (_onPauseQuranOverride != null) {
        if (_onPauseQuranOverride!()) stoppedSomething = true;
      } else {
        try {
          final quranAudio = QuranAudioService();
          if (quranAudio.isPlaying) {
            unawaited(quranAudio.pause());
            stoppedSomething = true;
          }
        } catch (_) {}
      }

      if (_onPauseRadioOverride != null) {
        if (_onPauseRadioOverride!()) stoppedSomething = true;
      } else {
        try {
          final radio = QuranRadioService();
          if (radio.isPlaying) {
            unawaited(radio.pause());
            stoppedSomething = true;
          }
        } catch (_) {}
      }
    }

    if (stoppedSomething) {
      HapticFeedback.mediumImpact();
    }
  }

  @visibleForTesting
  void configureForTesting({
    DateTime Function()? now,
    Stream<AccelerometerEvent> Function()? streamFactory,
    bool Function()? onSilenceAdhan,
    bool Function()? onPauseQuran,
    bool Function()? onPauseRadio,
  }) {
    if (now != null) _now = now;
    _streamFactory = streamFactory;
    _onSilenceAdhanOverride = onSilenceAdhan;
    _onPauseQuranOverride = onPauseQuran;
    _onPauseRadioOverride = onPauseRadio;
  }

  @visibleForTesting
  void handleAccelerometerEventForTesting(AccelerometerEvent event) =>
      _onAccelerometerEvent(event);

  @visibleForTesting
  void resetForTesting() {
    dispose();
    _flipAdhanEnabled = true;
    _flipQuranEnabled = false;
    _wasFaceDown = false;
    _lastTriggerTime = DateTime.fromMillisecondsSinceEpoch(0);
    _now = DateTime.now;
    _streamFactory = null;
    _onSilenceAdhanOverride = null;
    _onPauseQuranOverride = null;
    _onPauseRadioOverride = null;
  }

  void dispose() {
    _sensorSub?.cancel();
    _sensorSub = null;
  }
}
