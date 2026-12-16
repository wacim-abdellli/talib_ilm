import 'dart:async';
import 'dart:math' as math;

import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/compass_service.dart';
import 'package:talib_ilm/core/services/location_service.dart';
import 'package:talib_ilm/core/utils/magnetic_declination.dart';
import 'package:talib_ilm/features/prayer/presentation/qibla_page.dart';
import 'package:talib_ilm/features/prayer/presentation/widgets/astrolabe_compass.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('R135 Geomagnetic Declination & 3D Compass Math', () {
    test('WMM-2025 degree-6 model produces accurate sign and magnitude worldwide', () {
      final makkah = MagneticDeclination.estimate(21.4225, 39.8262);
      expect(makkah.declinationDeg, inInclusiveRange(2.0, 5.5));
      expect(makkah.expectedFieldStrengthUt, inInclusiveRange(35.0, 48.0));

      final sfax = MagneticDeclination.estimate(34.74, 10.76);
      expect(sfax.declinationDeg, inInclusiveRange(2.0, 4.8));

      final nyc = MagneticDeclination.estimate(40.7128, -74.0060);
      expect(nyc.declinationDeg, lessThan(-10.0));

      final seattle = MagneticDeclination.estimate(47.6062, -122.3321);
      expect(seattle.declinationDeg, greaterThan(12.0));

      final tokyo = MagneticDeclination.estimate(35.6762, 139.6503);
      expect(tokyo.declinationDeg, lessThan(-6.0));

      final johannesburg = MagneticDeclination.estimate(-26.2041, 28.0473);
      expect(johannesburg.declinationDeg, lessThan(-15.0));

      // Extreme pole & NaN safety
      expect(MagneticDeclination.estimate(90.0, 0.0).declinationDeg.isFinite, isTrue);
      expect(MagneticDeclination.estimate(-90.0, 0.0).declinationDeg.isFinite, isTrue);
      expect(
        MagneticDeclination.estimate(double.nan, double.infinity).declinationDeg,
        equals(0.0),
      );
    });

    test('Circular angle deltas and 0/360 smoothing never flip backwards', () {
      expect(normalizeDegrees(-15.0), equals(345.0));
      expect(normalizeDegrees(375.0), equals(15.0));
      expect(normalizeDegrees(double.nan), equals(0.0));

      expect(signedAngularDelta(350.0, 10.0), equals(20.0));
      expect(signedAngularDelta(10.0, 350.0), equals(-20.0));

      final smoothed = shortestStepSmooth(358.0, 4.0);
      expect(smoothed > 358.0 || smoothed < 4.0, isTrue);
    });

    test('3D tilt-compensated azimuth resolves N/E/S/W flat and upright without gimbal flip', () {
      final flatNorth = compute3dTiltCompensatedHeading(
        ax: 0,
        ay: 0,
        az: 9.81,
        mx: 0,
        my: 30,
        mz: -35,
      )!;
      expect(flatNorth.magneticHeadingDeg, closeTo(0.0, 0.5));
      expect(flatNorth.tiltDeg, closeTo(0.0, 0.5));

      final flatEast = compute3dTiltCompensatedHeading(
        ax: 0,
        ay: 0,
        az: 9.81,
        mx: -30,
        my: 0,
        mz: -35,
      )!;
      expect(flatEast.magneticHeadingDeg, closeTo(90.0, 0.5));

      final flatSouth = compute3dTiltCompensatedHeading(
        ax: 0,
        ay: 0,
        az: 9.81,
        mx: 0,
        my: -30,
        mz: -35,
      )!;
      expect(flatSouth.magneticHeadingDeg, closeTo(180.0, 0.5));

      final flatWest = compute3dTiltCompensatedHeading(
        ax: 0,
        ay: 0,
        az: 9.81,
        mx: 30,
        my: 0,
        mz: -35,
      )!;
      expect(flatWest.magneticHeadingDeg, closeTo(270.0, 0.5));

      // Upright 80 deg facing East
      final s80 = math.sin(80 * math.pi / 180);
      final c80 = math.cos(80 * math.pi / 180);
      final uprightEast = compute3dTiltCompensatedHeading(
        ax: 0,
        ay: 9.81 * s80,
        az: 9.81 * c80,
        mx: -30,
        my: -35 * s80,
        mz: -35 * c80,
      )!;
      expect(uprightEast.magneticHeadingDeg, closeTo(90.0, 0.5));
      expect(uprightEast.tiltDeg, closeTo(80.0, 0.5));

      // Zero or NaN inputs never crash
      expect(
        compute3dTiltCompensatedHeading(
          ax: 0,
          ay: 0,
          az: 0,
          mx: 30,
          my: 0,
          mz: -35,
        ),
        isNull,
      );
      expect(
        compute3dTiltCompensatedHeading(
          ax: double.nan,
          ay: 0,
          az: 9.81,
          mx: 0,
          my: 30,
          mz: -35,
        ),
        isNull,
      );
    });

    test('Magnetic interference detector catches metal and weak fields', () {
      expect(hasMagneticInterference(44.0, expectedFieldStrengthUt: 44.6), isFalse);
      expect(hasMagneticInterference(115.0, expectedFieldStrengthUt: 44.6), isTrue);
      expect(hasMagneticInterference(12.0, expectedFieldStrengthUt: 44.6), isTrue);
    });
  });

  group('R135 CompassService Safety & True-North Calibration', () {
    tearDown(() {
      CompassService().resetForTesting();
    });

    test('Unreliable/null accuracy is classified uncalibrated (never false high)', () {
      expect(
        CompassService.classifyCalibration(null, isSensorAvailable: true),
        equals(CompassCalibrationLevel.uncalibrated),
      );
      expect(
        CompassService.classifyCalibration(-1.0, isSensorAvailable: true),
        equals(CompassCalibrationLevel.uncalibrated),
      );
      expect(
        CompassService.classifyCalibration(15.0, isSensorAvailable: true),
        equals(CompassCalibrationLevel.high),
      );
      expect(
        CompassService.classifyCalibration(
          15.0,
          isSensorAvailable: true,
          magneticInterference: true,
        ),
        equals(CompassCalibrationLevel.uncalibrated),
      );
      expect(
        CompassService.classifyCalibration(15.0, isSensorAvailable: false),
        equals(CompassCalibrationLevel.unavailable),
      );
    });

    test('updateLocation converts Android magnetic heading to True North and skips double offset on iOS TrueHeading', () async {
      final service = CompassService();
      service.resetForTesting();
      await service.updateLocation(40.7128, -74.0060); // NYC ~ -12.4 deg

      final androidReading = service.buildSmoothedReading(
        rawHeading: 100.0,
        accuracyDeg: 15.0,
        headingIncludesTrueNorth: false,
        fieldStrengthUt: 51.0,
        engineName: 'native_android',
      );
      expect(androidReading.declinationDeg, lessThan(-10.0));
      expect(androidReading.heading, lessThan(90.0));
      expect(androidReading.isHeadingTrueNorth, isTrue);

      service.resetForTesting();
      await service.updateLocation(40.7128, -74.0060);
      final iosReading = service.buildSmoothedReading(
        rawHeading: 100.0,
        accuracyDeg: 12.0,
        headingIncludesTrueNorth: true,
        engineName: 'flutter_compass',
      );
      expect(iosReading.heading, closeTo(100.0, 0.01));
    });

    test(
      'CompassService parses native Android events end-to-end and tolerates repeated listen/cancel without closing errors',
      timeout: const Timeout(Duration(seconds: 5)),
      () async {
        const eventChannel = EventChannel('com.talibilm.app/qibla_compass');
        const infoChannel = MethodChannel('com.talibilm.app/qibla_compass_info');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

        messenger.setMockMethodCallHandler(infoChannel, (call) async {
          if (call.method == 'getGeomagneticInfo') {
            return <String, dynamic>{
              'declinationDeg': 4.0,
              'fieldStrengthUt': 44.6,
            };
          }
          return null;
        });

        MockStreamHandlerEventSink? activeSink;
        messenger.setMockStreamHandler(
          eventChannel,
          MockStreamHandler.inline(
            onListen: (args, events) {
              activeSink = events;
              events.success(<String, dynamic>{
                'available': true,
                'magneticHeading': 100.0,
                'accuracyDeg': 15.0,
                'fieldStrengthUt': 44.0,
                'pitchDeg': 2.0,
                'rollDeg': -1.0,
                'tiltDeg': 2.2,
                'source': 'rotation_vector',
              });
            },
            onCancel: (args) {
              activeSink = null;
            },
          ),
        );
        addTearDown(() {
          messenger.setMockStreamHandler(eventChannel, null);
          messenger.setMockMethodCallHandler(infoChannel, null);
        });

        final service = CompassService();
        service.resetForTesting();
        await service.updateLocation(34.74, 10.76);

        final firstReadings = <CompassReading>[];
        final sub1 = service.stream.listen(firstReadings.add);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(firstReadings, isNotEmpty);
        expect(firstReadings.first.heading, closeTo(104.0, 0.2));
        expect(firstReadings.first.calibration, equals(CompassCalibrationLevel.high));
        await sub1.cancel();
        expect(activeSink, isNull);

        // Re-listen and inject unreliable (-1) & magnetic interference event
        final secondReadings = <CompassReading>[];
        final sub2 = service.stream.listen(secondReadings.add);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        activeSink?.success(<String, dynamic>{
          'available': true,
          'magneticHeading': 100.0,
          'accuracyDeg': -1.0,
          'fieldStrengthUt': 125.0,
          'pitchDeg': 4.0,
          'rollDeg': 3.0,
          'tiltDeg': 5.0,
          'source': 'geomagnetic_accel_mag',
        });
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(secondReadings.length, greaterThanOrEqualTo(2));
        expect(secondReadings.last.magneticInterference, isTrue);
        expect(
          secondReadings.last.calibration,
          equals(CompassCalibrationLevel.uncalibrated),
        );

        await sub2.cancel();
        service.resetForTesting();
      },
    );

    test(
      'CompassService routes TargetPlatform.iOS to native channel and handles isTrueNorth true/false and negative accuracy',
      timeout: const Timeout(Duration(seconds: 5)),
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        const eventChannel = EventChannel('com.talibilm.app/qibla_compass');
        const infoChannel = MethodChannel('com.talibilm.app/qibla_compass_info');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

        messenger.setMockMethodCallHandler(infoChannel, (_) async => null);

        MockStreamHandlerEventSink? activeSink;
        messenger.setMockStreamHandler(
          eventChannel,
          MockStreamHandler.inline(
            onListen: (args, events) {
              activeSink = events;
              // 1) Location granted -> iOS trueHeading (declination already applied)
              events.success(<String, dynamic>{
                'available': true,
                'magneticHeading': 100.0,
                'isTrueNorth': true,
                'accuracyDeg': 10.0,
                'fieldStrengthUt': 44.0,
                'pitchDeg': 1.0,
                'rollDeg': 0.5,
                'tiltDeg': 1.1,
                'source': 'ios_corelocation_true',
              });
            },
            onCancel: (args) {
              activeSink = null;
            },
          ),
        );
        addTearDown(() {
          messenger.setMockStreamHandler(eventChannel, null);
          messenger.setMockMethodCallHandler(infoChannel, null);
          debugDefaultTargetPlatformOverride = null;
        });

        final service = CompassService();
        service.resetForTesting();
        await service.updateLocation(34.74, 10.76);

        final readings = <CompassReading>[];
        final sub = service.stream.listen(readings.add);
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(readings, isNotEmpty);
        expect(readings.first.heading, closeTo(100.0, 0.2));
        expect(readings.first.calibration, equals(CompassCalibrationLevel.high));

        // 2) Location denied fallback -> iOS magneticHeading (isTrueNorth: false)
        // Reset smoother via fresh listen so angle converges immediately without lag.
        await sub.cancel();
        service.resetForTesting();
        await service.updateLocation(34.74, 10.76);

        messenger.setMockStreamHandler(
          eventChannel,
          MockStreamHandler.inline(
            onListen: (args, events) {
              activeSink = events;
              events.success(<String, dynamic>{
                'available': true,
                'magneticHeading': 100.0,
                'isTrueNorth': false,
                'accuracyDeg': 12.0,
                'fieldStrengthUt': 44.0,
                'pitchDeg': 0.0,
                'rollDeg': 0.0,
                'tiltDeg': 0.0,
                'source': 'ios_corelocation_magnetic',
              });
            },
            onCancel: (args) {
              activeSink = null;
            },
          ),
        );

        final magReadings = <CompassReading>[];
        final sub2 = service.stream.listen(magReadings.add);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(magReadings, isNotEmpty);
        expect(magReadings.first.heading, inInclusiveRange(102.0, 105.0));
        expect(magReadings.first.calibration, equals(CompassCalibrationLevel.high));

        // 3) Uncalibrated iOS heading (headingAccuracy < 0 -> -1.0)
        activeSink?.success(<String, dynamic>{
          'available': true,
          'magneticHeading': 100.0,
          'isTrueNorth': false,
          'accuracyDeg': -1.0,
          'fieldStrengthUt': 44.0,
          'pitchDeg': 0.0,
          'rollDeg': 0.0,
          'tiltDeg': 0.0,
          'source': 'ios_corelocation_magnetic',
        });
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          magReadings.last.calibration,
          equals(CompassCalibrationLevel.uncalibrated),
        );

        await sub2.cancel();
        service.resetForTesting();
        debugDefaultTargetPlatformOverride = null;
      },
    );
  });

  group('R135 QiblaPage Guidance, Interference, and Calibration UI', () {
    const sfaxLocation = LocationResult(
      latitude: 34.7406,
      longitude: 10.7603,
      city: 'صفاقس',
      country: 'تونس',
      source: LocationSource.gps,
    );

    final sfaxQibla = normalizeDegrees(
      adhan.Qibla(adhan.Coordinates(sfaxLocation.latitude, sfaxLocation.longitude))
          .direction,
    );

    Widget buildHarness({
      required Stream<CompassReading> stream,
      required Future<LocationResult> Function() locationLoader,
      required ThemeData theme,
      double textScale = 1.0,
    }) {
      return MaterialApp(
        theme: theme,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: QiblaPage(
              compassStream: stream,
              locationLoader: locationLoader,
            ),
          ),
        ),
      );
    }

    testWidgets(
      'Displays directional turn right/left/aligned guidance across Light 1.0x and compact Dark 2.0x with zero overflow',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final controller = StreamController<CompassReading>.broadcast();
        addTearDown(controller.close);

        for (final variant in [
          (
            size: const Size(390, 844),
            theme: AppTheme.lightTheme,
            scale: 1.0,
          ),
          (
            size: const Size(360, 640),
            theme: AppTheme.darkTheme,
            scale: 2.0,
          ),
        ]) {
          await tester.binding.setSurfaceSize(variant.size);
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            buildHarness(
              stream: controller.stream,
              locationLoader: () async => sfaxLocation,
              theme: variant.theme,
              textScale: variant.scale,
            ),
          );
          await tester.pump();

          // Turn right by ~30 degrees
          controller.add(
            CompassReading(
              heading: normalizeDegrees(sfaxQibla - 30.0),
              declinationDeg: 3.2,
              accuracy: 15.0,
              calibration: CompassCalibrationLevel.high,
              fieldStrengthMicroTesla: 44.5,
              isSensorAvailable: true,
            ),
          );
          await tester.pump();
          expect(find.textContaining('أدر الهاتف لليمين'), findsOneWidget);
          expect(find.textContaining('دقة عالية'), findsOneWidget);
          expect(find.byType(AstrolabeCompass), findsOneWidget);

          // Turn left by ~25 degrees
          controller.add(
            CompassReading(
              heading: normalizeDegrees(sfaxQibla + 25.0),
              declinationDeg: 3.2,
              accuracy: 15.0,
              calibration: CompassCalibrationLevel.high,
              fieldStrengthMicroTesla: 44.5,
              isSensorAvailable: true,
            ),
          );
          await tester.pump();
          expect(find.textContaining('أدر الهاتف لليسار'), findsOneWidget);

          // Directly aligned
          controller.add(
            CompassReading(
              heading: sfaxQibla,
              declinationDeg: 3.2,
              accuracy: 15.0,
              calibration: CompassCalibrationLevel.high,
              fieldStrengthMicroTesla: 44.5,
              isSensorAvailable: true,
            ),
          );
          await tester.pump();
          expect(find.text('أنت تواجه القبلة المشرفة مباشرة'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Shows honest warnings for uncalibrated sensor, magnetic interference, steep tilt, fallback city, and opens calibration sheet cleanly',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = StreamController<CompassReading>.broadcast();
        addTearDown(controller.close);

        await tester.pumpWidget(
          buildHarness(
            stream: controller.stream,
            locationLoader: () async => const LocationResult(
              latitude: 21.3891,
              longitude: 39.8579,
              city: 'مكة المكرمة',
              source: LocationSource.defaultCity,
            ),
            theme: AppTheme.lightTheme,
          ),
        );
        await tester.pump();

        // Fallback location warning
        expect(find.textContaining('الموقع افتراضي (مكة)'), findsOneWidget);

        // Uncalibrated sensor (accuracy == null) must NOT say 'دقة عالية'
        controller.add(
          const CompassReading(
            heading: 90.0,
            accuracy: null,
            calibration: CompassCalibrationLevel.uncalibrated,
            isSensorAvailable: true,
          ),
        );
        await tester.pump();
        expect(find.textContaining('دقة عالية'), findsNothing);
        expect(find.textContaining('دقة منخفضة'), findsOneWidget);

        // Magnetic interference warning
        controller.add(
          const CompassReading(
            heading: 90.0,
            accuracy: 15.0,
            calibration: CompassCalibrationLevel.uncalibrated,
            fieldStrengthMicroTesla: 120.0,
            magneticInterference: true,
            isSensorAvailable: true,
          ),
        );
        await tester.pump();
        expect(find.textContaining('تداخل مغناطيسي'), findsOneWidget);

        // Tap calibration sheet trigger & verify sheet opens with Figure-8 guidance
        final sheetBtn = find.text('دليل المعايرة وفحص الدقة');
        await tester.ensureVisible(sheetBtn);
        await tester.tap(sheetBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('معايرة البوصلة وفحص الدقة'), findsOneWidget);
        expect(find.textContaining('شكل رقم 8'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
