import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../constants/app_policy.dart';
import '../utils/magnetic_declination.dart';

/// Sensor calibration confidence level for the active Qibla compass.
enum CompassCalibrationLevel {
  high,
  medium,
  low,
  uncalibrated,
  unavailable,
}

/// Validated, True-North-compensated compass sample for Qibla guidance.
class CompassReading {
  /// Device heading in degrees [0, 360), corrected to True North when possible.
  final double heading;

  /// Raw magnetic azimuth in degrees [0, 360) before declination offset.
  final double magneticHeading;

  /// Magnetic declination applied in degrees (+ East, - West).
  final double declinationDeg;

  /// Estimated directional accuracy in degrees (`null` when unknown/unreliable).
  final double? accuracy;

  /// Classified calibration state (never treats `null` accuracy as high).
  final CompassCalibrationLevel calibration;

  /// Measured total magnetic field intensity |B| in microteslas (µT).
  final double? fieldStrengthMicroTesla;

  /// Expected local Earth field intensity |B| in microteslas (µT).
  final double? expectedFieldStrengthMicroTesla;

  /// True if nearby metal/magnets distort the magnetometer reading.
  final bool magneticInterference;

  /// Tilt magnitude from horizontal in degrees (0 = flat, 90 = vertical).
  final double tiltDegrees;

  /// Signed pitch angle in degrees.
  final double pitchDegrees;

  /// Signed roll angle in degrees.
  final double rollDegrees;

  /// Whether [heading] reflects True Geographic North rather than unadjusted Magnetic North.
  final bool isHeadingTrueNorth;

  /// False when the device lacks a functioning compass/magnetometer sensor.
  final bool isSensorAvailable;

  /// Active telemetry engine (`native_android`, `flutter_compass`, `sensors_plus`, `none`).
  final String engineName;

  const CompassReading({
    required this.heading,
    double? magneticHeading,
    this.declinationDeg = 0.0,
    this.accuracy,
    this.calibration = CompassCalibrationLevel.high,
    this.fieldStrengthMicroTesla,
    this.expectedFieldStrengthMicroTesla,
    this.magneticInterference = false,
    this.tiltDegrees = 0.0,
    this.pitchDegrees = 0.0,
    this.rollDegrees = 0.0,
    this.isHeadingTrueNorth = true,
    this.isSensorAvailable = true,
    this.engineName = 'flutter_compass',
  }) : magneticHeading = magneticHeading ?? heading;

  bool get needsCalibration =>
      !isSensorAvailable ||
      magneticInterference ||
      calibration == CompassCalibrationLevel.low ||
      calibration == CompassCalibrationLevel.uncalibrated ||
      calibration == CompassCalibrationLevel.unavailable;
}

/// Multi-tier, crash-safe, True-North Qibla compass service.
///
/// Tier priority:
/// 1. **Android**: Native null-safe `NativeCompassHandler` EventChannel (tracks dedicated
///    magnetometer accuracy, computes `|B|` interference & tilt, guards against gyro drift).
/// 2. **iOS / Backup**: `FlutterCompass` stream (rejects negative `trueHeading` on iOS when
///    Location permission is denied so the compass never freezes at 359 deg).
/// 3. **Universal Fallback**: Filtered 3D `sensors_plus` accelerometer + magnetometer trigonometry.
///
/// Applies WMM-2025 (and Android `GeomagneticField` when available) magnetic declination
/// whenever coordinates are supplied via [updateLocation] so headings match True North.
class CompassService {
  static final CompassService _instance = CompassService._internal();
  factory CompassService() => _instance;
  CompassService._internal();

  static const EventChannel _nativeCompassChannel =
      EventChannel('com.talibilm.app/qibla_compass');
  static const MethodChannel _nativeCompassInfoChannel =
      MethodChannel('com.talibilm.app/qibla_compass_info');
  static Stream<dynamic>? _sharedNativeStream;

  StreamController<CompassReading>? _controller;
  StreamSubscription<dynamic>? _nativeSub;
  StreamSubscription<CompassEvent>? _compassSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<MagnetometerEvent>? _magSub;

  Timer? _fallbackTimer;
  Timer? _sensorCheckTimer;

  double _declinationDeg = 0.0;
  double? _expectedFieldStrengthUt;
  bool _hasLocationDeclination = false;

  double _filteredHeading = 0.0;
  bool _hasFilteredHeading = false;
  bool _hasEmitted = false;
  int _activeTier = 0; // 1 = nativeAndroid, 2 = flutterCompass, 3 = sensorsPlus

  double? _ax, _ay, _az;
  double? _mx, _my, _mz;
  double _smoothedFieldUt = 0.0;

  /// Updates the active user coordinates so magnetic headings convert accurately
  /// to True Geographic North and interference thresholds adapt locally.
  Future<void> updateLocation(double latitude, double longitude) async {
    if (!latitude.isFinite || !longitude.isFinite) return;

    final estimate = MagneticDeclination.estimate(latitude, longitude);
    _declinationDeg = estimate.declinationDeg;
    _expectedFieldStrengthUt = estimate.expectedFieldStrengthUt;
    _hasLocationDeclination = true;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final nativeInfo = await _nativeCompassInfoChannel
            .invokeMapMethod<String, dynamic>(
              'getGeomagneticInfo',
              {'lat': latitude, 'lon': longitude},
            );
        if (nativeInfo != null) {
          final decl = (nativeInfo['declinationDeg'] as num?)?.toDouble();
          final fieldUt = (nativeInfo['fieldStrengthUt'] as num?)?.toDouble();
          if (decl != null && decl.isFinite) {
            _declinationDeg = decl;
          }
          if (fieldUt != null && fieldUt.isFinite && fieldUt > 10.0) {
            _expectedFieldStrengthUt = fieldUt;
          }
        }
      } catch (_) {
        // Offline WMM-2025 degree-6 model already active.
      }
    }
  }

  /// Classifies raw accuracy degrees cleanly without treating `null` / `-1` as accurate.
  static CompassCalibrationLevel classifyCalibration(
    double? accuracyDeg, {
    required bool isSensorAvailable,
    bool magneticInterference = false,
  }) {
    if (!isSensorAvailable) return CompassCalibrationLevel.unavailable;
    if (magneticInterference) return CompassCalibrationLevel.uncalibrated;
    if (accuracyDeg == null || accuracyDeg < 0 || !accuracyDeg.isFinite) {
      return CompassCalibrationLevel.uncalibrated;
    }
    if (accuracyDeg <= 18.0) return CompassCalibrationLevel.high;
    if (accuracyDeg <= 32.0) return CompassCalibrationLevel.medium;
    return CompassCalibrationLevel.low;
  }

  Stream<CompassReading> get stream {
    if (_controller == null || _controller!.isClosed) {
      _controller = StreamController<CompassReading>.broadcast(
        onListen: _startListening,
        onCancel: _stopListening,
      );
    }
    return _controller!.stream;
  }

  @visibleForTesting
  void resetForTesting() {
    _cancelActiveStreams();
    _resetSessionBuffers();
    _declinationDeg = 0.0;
    _expectedFieldStrengthUt = null;
    _hasLocationDeclination = false;
    _sharedNativeStream = null;
    final ctrl = _controller;
    _controller = null;
    if (ctrl != null && !ctrl.isClosed) {
      unawaited(ctrl.close());
    }
  }

  void _resetSessionBuffers() {
    _filteredHeading = 0.0;
    _hasFilteredHeading = false;
    _hasEmitted = false;
    _activeTier = 0;
    _ax = null;
    _ay = null;
    _az = null;
    _mx = null;
    _my = null;
    _mz = null;
    _smoothedFieldUt = 0.0;
  }

  void _startListening() {
    _cancelActiveStreams();
    _resetSessionBuffers();

    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      _startNativeChannel();
    } else {
      _startFlutterCompass();
    }

    _sensorCheckTimer?.cancel();
    _sensorCheckTimer = Timer(AppPolicy.sensorCheck, () {
      if (!_hasEmitted) {
        _safeAdd(
          const CompassReading(
            heading: 0,
            isSensorAvailable: false,
            calibration: CompassCalibrationLevel.unavailable,
            engineName: 'none',
          ),
        );
      }
    });
  }

  void _startNativeChannel() {
    _activeTier = 1;
    try {
      _sharedNativeStream ??= _nativeCompassChannel.receiveBroadcastStream();
      _nativeSub = _sharedNativeStream!.listen(
        (dynamic payload) {
          _handleNativePayload(payload);
        },
        onError: (Object error) {
          debugPrint('CompassService: native compass stream error ($error)');
          _startFlutterCompass();
        },
        onDone: () {
          _sharedNativeStream = null;
          if (!_hasEmitted && _controller != null && !_controller!.isClosed) {
            _startFlutterCompass();
          }
        },
      );

      _fallbackTimer?.cancel();
      _fallbackTimer = Timer(AppPolicy.compassFallback, () {
        if (!_hasEmitted && _activeTier == 1) {
          _startFlutterCompass();
        }
      });
    } catch (e) {
      debugPrint('CompassService: native compass init failed ($e)');
      _startFlutterCompass();
    }
  }

  void _handleNativePayload(dynamic payload) {
    if (payload is! Map) return;
    final available = payload['available'] as bool? ?? true;
    if (!available) {
      _nativeSub?.cancel();
      _nativeSub = null;
      // Double-check via sensors_plus before reporting permanent unavailability.
      _startSensorsPlus();
      return;
    }

    final rawHeading =
        ((payload['magneticHeading'] ?? payload['heading']) as num?)?.toDouble();
    if (rawHeading == null || !rawHeading.isFinite) return;

    final isTrueNorth = payload['isTrueNorth'] as bool? ?? false;
    final rawAcc = (payload['accuracyDeg'] as num?)?.toDouble();
    final accuracyDeg =
        (rawAcc != null && rawAcc >= 0 && rawAcc.isFinite) ? rawAcc : null;
    final fieldUt = (payload['fieldStrengthUt'] as num?)?.toDouble();
    final pitchDeg = (payload['pitchDeg'] as num?)?.toDouble() ?? 0.0;
    final rollDeg = (payload['rollDeg'] as num?)?.toDouble() ?? 0.0;
    final tiltDeg = (payload['tiltDeg'] as num?)?.toDouble() ?? 0.0;
    final engine = payload['source'] as String? ??
        (defaultTargetPlatform == TargetPlatform.iOS
            ? 'native_ios'
            : 'native_android');

    final reading = buildSmoothedReading(
      rawHeading: rawHeading,
      accuracyDeg: accuracyDeg,
      headingIncludesTrueNorth: isTrueNorth,
      fieldStrengthUt: fieldUt,
      pitchDeg: pitchDeg,
      rollDeg: rollDeg,
      tiltDeg: tiltDeg,
      engineName: engine,
    );

    _hasEmitted = true;
    _fallbackTimer?.cancel();
    _sensorCheckTimer?.cancel();
    _safeAdd(reading);
  }

  void _startFlutterCompass() {
    if (_activeTier >= 2) return;
    _activeTier = 2;
    _nativeSub?.cancel();
    _nativeSub = null;

    try {
      final compassEvents = FlutterCompass.events;
      if (compassEvents == null) {
        _startSensorsPlus();
        return;
      }

      _compassSub = compassEvents.listen(
        (event) {
          final h = event.heading;
          if (h == null || !h.isFinite) return;

          // Critical iOS fix: CoreLocation emits `trueHeading == -1` when Location
          // permission is denied. Ignore it and switch to 3D magnetometer + WMM.
          final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
          if (isIos && h < 0) {
            debugPrint(
              'CompassService: negative iOS trueHeading ($h), switching to 3D magnetometer + WMM',
            );
            _startSensorsPlus();
            return;
          }

          final reading = buildSmoothedReading(
            rawHeading: h,
            accuracyDeg: event.accuracy,
            headingIncludesTrueNorth: isIos,
            engineName: 'flutter_compass',
          );

          _hasEmitted = true;
          _fallbackTimer?.cancel();
          _sensorCheckTimer?.cancel();
          _safeAdd(reading);
        },
        onError: (Object e) {
          debugPrint('CompassService: FlutterCompass error ($e)');
          _startSensorsPlus();
        },
      );

      _fallbackTimer?.cancel();
      _fallbackTimer = Timer(AppPolicy.compassFallback, () {
        if (!_hasEmitted && _activeTier == 2) {
          _startSensorsPlus();
        }
      });
    } catch (e) {
      debugPrint('CompassService: FlutterCompass init failed ($e)');
      _startSensorsPlus();
    }
  }

  void _startSensorsPlus() {
    if (_activeTier >= 3) return;
    _activeTier = 3;
    _nativeSub?.cancel();
    _nativeSub = null;
    _compassSub?.cancel();
    _compassSub = null;

    var accelFailed = false;
    var magFailed = false;

    try {
      _accelSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (event) {
          const alpha = 0.22;
          _ax = _ax == null ? event.x : _ax! + alpha * (event.x - _ax!);
          _ay = _ay == null ? event.y : _ay! + alpha * (event.y - _ay!);
          _az = _az == null ? event.z : _az! + alpha * (event.z - _az!);
          _computeFrom3dVectors();
        },
        onError: (Object e) {
          accelFailed = true;
          debugPrint('CompassService: Accelerometer error: $e');
          if (magFailed) {
            _emitUnavailable();
          }
        },
      );

      _magSub = magnetometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (event) {
          final rawField = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          if (rawField.isFinite) {
            _smoothedFieldUt = _smoothedFieldUt <= 0.0
                ? rawField
                : _smoothedFieldUt + 0.35 * (rawField - _smoothedFieldUt);
          }
          const alpha = 0.28;
          _mx = _mx == null ? event.x : _mx! + alpha * (event.x - _mx!);
          _my = _my == null ? event.y : _my! + alpha * (event.y - _my!);
          _mz = _mz == null ? event.z : _mz! + alpha * (event.z - _mz!);
          _computeFrom3dVectors();
        },
        onError: (Object e) {
          magFailed = true;
          debugPrint('CompassService: Magnetometer error: $e');
          if (accelFailed || !_hasEmitted) {
            _emitUnavailable();
          }
        },
      );
    } catch (e) {
      debugPrint('CompassService: SensorsPlus init error: $e');
      _emitUnavailable();
    }
  }

  void _computeFrom3dVectors() {
    final ax = _ax, ay = _ay, az = _az;
    final mx = _mx, my = _my, mz = _mz;
    if (ax == null || ay == null || az == null) return;
    if (mx == null || my == null || mz == null) return;

    final sample = compute3dTiltCompensatedHeading(
      ax: ax,
      ay: ay,
      az: az,
      mx: mx,
      my: my,
      mz: mz,
    );
    if (sample == null) return;

    final reading = buildSmoothedReading(
      rawHeading: sample.magneticHeadingDeg,
      accuracyDeg: 25.0,
      headingIncludesTrueNorth: false,
      fieldStrengthUt: _smoothedFieldUt > 0 ? _smoothedFieldUt : sample.fieldStrengthUt,
      pitchDeg: sample.pitchDeg,
      rollDeg: sample.rollDeg,
      tiltDeg: sample.tiltDeg,
      engineName: 'sensors_plus',
    );

    _hasEmitted = true;
    _sensorCheckTimer?.cancel();
    _safeAdd(reading);
  }

  /// Processes a raw compass heading with True-North declination compensation,
  /// interference checks, calibration classification, and circular EMA smoothing.
  @visibleForTesting
  CompassReading buildSmoothedReading({
    required double rawHeading,
    double? accuracyDeg,
    required bool headingIncludesTrueNorth,
    double? fieldStrengthUt,
    double pitchDeg = 0.0,
    double rollDeg = 0.0,
    double tiltDeg = 0.0,
    required String engineName,
  }) {
    final normalizedRaw = normalizeDegrees(rawHeading);
    final appliedDeclination =
        headingIncludesTrueNorth ? 0.0 : _declinationDeg;
    final targetTrueHeading = normalizeDegrees(
      normalizedRaw + appliedDeclination,
    );
    final magHeading = headingIncludesTrueNorth && _hasLocationDeclination
        ? normalizeDegrees(normalizedRaw - _declinationDeg)
        : normalizedRaw;

    if (!_hasFilteredHeading) {
      _filteredHeading = targetTrueHeading;
      _hasFilteredHeading = true;
    } else {
      _filteredHeading = shortestStepSmooth(_filteredHeading, targetTrueHeading);
    }

    final interference = fieldStrengthUt != null &&
        hasMagneticInterference(
          fieldStrengthUt,
          expectedFieldStrengthUt: _expectedFieldStrengthUt,
        );

    final calibration = classifyCalibration(
      accuracyDeg,
      isSensorAvailable: true,
      magneticInterference: interference,
    );

    return CompassReading(
      heading: _filteredHeading,
      magneticHeading: magHeading,
      declinationDeg: _hasLocationDeclination ? _declinationDeg : 0.0,
      accuracy: accuracyDeg,
      calibration: calibration,
      fieldStrengthMicroTesla: fieldStrengthUt,
      expectedFieldStrengthMicroTesla: _expectedFieldStrengthUt,
      magneticInterference: interference,
      tiltDegrees: tiltDeg.isFinite ? tiltDeg : 0.0,
      pitchDegrees: pitchDeg.isFinite ? pitchDeg : 0.0,
      rollDegrees: rollDeg.isFinite ? rollDeg : 0.0,
      isHeadingTrueNorth: headingIncludesTrueNorth || _hasLocationDeclination,
      isSensorAvailable: true,
      engineName: engineName,
    );
  }

  void _emitUnavailable() {
    _sensorCheckTimer?.cancel();
    _safeAdd(
      const CompassReading(
        heading: 0,
        isSensorAvailable: false,
        calibration: CompassCalibrationLevel.unavailable,
        engineName: 'none',
      ),
    );
  }

  void _safeAdd(CompassReading reading) {
    final ctrl = _controller;
    if (ctrl == null || ctrl.isClosed || !ctrl.hasListener) return;
    ctrl.add(reading);
  }

  void _cancelActiveStreams() {
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    _sensorCheckTimer?.cancel();
    _sensorCheckTimer = null;
    _nativeSub?.cancel();
    _nativeSub = null;
    _compassSub?.cancel();
    _compassSub = null;
    _accelSub?.cancel();
    _accelSub = null;
    _magSub?.cancel();
    _magSub = null;
  }

  void _stopListening() {
    _cancelActiveStreams();
    _resetSessionBuffers();
    // Do not call StreamController.close() inside onCancel: doing so creates a
    // circular Future deadlock with subscription.cancel(), and keeping the
    // broadcast controller open lets onListen restart cleanly on next open.
  }
}
