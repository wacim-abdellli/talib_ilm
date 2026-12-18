import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/app/theme/dhikr_overlay_palettes.dart';
import 'package:talib_ilm/core/services/dhikr_moment_service.dart';
import 'package:talib_ilm/core/services/notification_service.dart';
import 'package:talib_ilm/features/more/presentation/dhikr_moment_settings_sheet.dart';
import 'package:timezone/data/latest_all.dart' as tz;

double _relativeLuminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) +
      0.7152 * channel(c.g) +
      0.0722 * channel(c.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NotificationService.resetSharedStateForTesting();
    DhikrMomentService.supportsFloatingOverlayOverride = true;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async => true,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_timezone'),
          (call) async => 'Africa/Algiers',
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.talibilm.app/dhikr_overlay'),
          (call) async => true,
        );
  });

  tearDown(() {
    DhikrMomentService.supportsFloatingOverlayOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_timezone'),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.talibilm.app/dhikr_overlay'),
          null,
        );
  });

  group('R146 Part 1 — Scheduling Accuracy, Style Persistence & Content Audit', () {
    test('scheduledMinutes yields exact N distinct slots for 5, 10, 13, 14, 15, 20, 30, 50', () {
      for (final count in [5, 10, 13, 14, 15, 20, 30, 40, 50]) {
        final daytime = DhikrMomentSettings(
          enabled: true,
          timesPerDay: count,
          startMinutes: 8 * 60,
          endMinutes: 22 * 60,
        );
        final slots = DhikrMomentService.scheduledMinutes(daytime);
        expect(slots.length, equals(count), reason: 'daytime count=$count');
        expect(slots.toSet().length, equals(count));
        for (final m in slots) {
          expect(m, greaterThan(8 * 60));
          expect(m, lessThan(22 * 60));
        }

        final allDay = DhikrMomentSettings(
          enabled: true,
          timesPerDay: count,
          startMinutes: 0,
          endMinutes: 1440,
        );
        expect(DhikrMomentService.scheduledMinutes(allDay).length, equals(count));
      }

      // Exact interval checks matching Kotlin scheduler formula.
      expect(
        DhikrMomentService.computeIntervalMinutes(
          const DhikrMomentSettings(
            timesPerDay: 10,
            startMinutes: 8 * 60,
            endMinutes: 22 * 60,
          ),
        ),
        equals(76),
      );
      expect(
        DhikrMomentService.computeIntervalMinutes(
          const DhikrMomentSettings(
            timesPerDay: 13,
            startMinutes: 8 * 60,
            endMinutes: 22 * 60,
          ),
        ),
        equals(60),
      );
    });

    test('Overnight window and quiet hours enforced strictly', () {
      const overnight = DhikrMomentSettings(
        enabled: true,
        timesPerDay: 10,
        startMinutes: 22 * 60,
        endMinutes: 6 * 60,
      );
      expect(overnight.windowSpanMinutes, equals(8 * 60));
      expect(DhikrMomentService.scheduledMinutes(overnight).length, equals(10));
      expect(
        DhikrMomentService.isWithinWindow(
          overnight,
          now: DateTime(2026, 12, 18, 23, 30),
        ),
        isTrue,
      );
      expect(
        DhikrMomentService.isWithinWindow(
          overnight,
          now: DateTime(2026, 12, 18, 3, 0),
        ),
        isTrue,
      );
      expect(
        DhikrMomentService.isWithinWindow(
          overnight,
          now: DateTime(2026, 12, 18, 12, 0),
        ),
        isFalse,
      );

      const daytime = DhikrMomentSettings(
        enabled: true,
        timesPerDay: 10,
        startMinutes: 8 * 60,
        endMinutes: 22 * 60,
      );
      expect(
        DhikrMomentService.isWithinWindow(
          daytime,
          now: DateTime(2026, 12, 18, 2, 0),
        ),
        isFalse,
      );
    });

    test('getShownTodayCount resets cleanly on a new calendar day', () async {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime(2026, 12, 18);
      final todayKey = today.year * 10000 + today.month * 100 + today.day;
      await prefs.setInt('dhikr_moment_day_key', todayKey);
      await prefs.setInt('dhikr_moment_shown_today', 7);

      expect(await DhikrMomentService.getShownTodayCount(now: today), equals(7));
      expect(
        await DhikrMomentService.getShownTodayCount(
          now: today.add(const Duration(days: 1)),
        ),
        equals(0),
      );
    });

    test('DhikrMomentStyle persists and round-trips all customization options', () async {
      const customStyle = DhikrMomentStyle(
        colorThemeKey: 'emerald',
        fontSize: DhikrOverlayFontSize.xlarge,
        fontFamily: DhikrOverlayFontFamily.scheherazade,
        cardWidth: DhikrOverlayCardWidth.wide,
        opacity: 0.8,
        position: DhikrOverlayPosition.bottom,
        durationSeconds: 12,
        showCategory: false,
        showMeaning: false,
        centerText: true,
        showProgressBar: false,
      );
      final saved = const DhikrMomentSettings(
        enabled: true,
        timesPerDay: 13,
        startMinutes: 8 * 60,
        endMinutes: 22 * 60,
        content: DhikrMomentContent.duas,
        style: customStyle,
      );

      await DhikrMomentService.save(saved);
      final loaded = await DhikrMomentService.load();

      expect(loaded.timesPerDay, equals(13));
      expect(loaded.style.colorThemeKey, equals('emerald'));
      expect(loaded.style.fontSize, equals(DhikrOverlayFontSize.xlarge));
      expect(
        loaded.style.fontFamily,
        equals(DhikrOverlayFontFamily.scheherazade),
      );
      expect(loaded.style.cardWidth, equals(DhikrOverlayCardWidth.wide));
      expect(loaded.style.opacity, closeTo(0.8, 0.001));
      expect(loaded.style.position, equals(DhikrOverlayPosition.bottom));
      expect(loaded.style.durationSeconds, equals(12));
      expect(loaded.style.showCategory, isFalse);
      expect(loaded.style.showMeaning, isFalse);
      expect(loaded.style.centerText, isTrue);
      expect(loaded.style.showProgressBar, isFalse);
    });

    test('All 6 overlay palettes satisfy WCAG AA >= 4.5:1 for text & meaning', () {
      for (final p in DhikrOverlayPalette.all) {
        for (final bg in [p.bgStart, p.bgEnd]) {
          expect(
            _contrastRatio(p.text, bg),
            greaterThanOrEqualTo(4.5),
            reason: '${p.key} text contrast',
          );
          expect(
            _contrastRatio(p.meaning, bg),
            greaterThanOrEqualTo(4.5),
            reason: '${p.key} meaning contrast',
          );
        }
      }
    });

    test('Content bank has no repeated adjacent words and matches Kotlin 1:1', () {
      final dart = File(
        'lib/core/services/dhikr_moment_content_data.dart',
      ).readAsStringSync();
      final kt = File(
        'android/app/src/main/kotlin/com/talibilm/app/DhikrMomentContent.kt',
      ).readAsStringSync();

      final dartRe = RegExp(
        r"DhikrMomentItem\(text: '([^']*)', meaning: '([^']*)', categoryLabel: '([^']*)'\)",
      );
      final ktRe = RegExp(
        r'DhikrCardEntry\("([^"]*)", "([^"]*)", "([^"]*)"\)',
      );
      final dartItems = [
        for (final m in dartRe.allMatches(dart))
          (m.group(3)!, m.group(1)!, m.group(2)!),
      ];
      final ktItems = [
        for (final m in ktRe.allMatches(kt))
          (m.group(1)!, m.group(2)!, m.group(3)!),
      ];

      expect(dartItems.length, equals(210));
      expect(ktItems, equals(dartItems));
      expect(dart, isNot(contains('النافع النافع')));
      expect(kt, isNot(contains('النافع النافع')));
    });

    test('Android scheduler removes 3x cap and strictly respects quiet hours', () {
      final scheduler = File(
        'android/app/src/main/kotlin/com/talibilm/app/DhikrOverlayScheduler.kt',
      ).readAsStringSync();
      expect(scheduler, isNot(contains('maxPerDay * 3')));
      expect(scheduler, isNot(contains('if (isInteractiveActiveUse) return true')));
      expect(scheduler, contains('getShownTodayCount(prefs, now) < targetCount(prefs)'));
    });
  });

  group('R146 Part 2 — Live Preview, Appearance Customization & 2.0x Scale Safety', () {
    testWidgets('Draft customization passes live style args to showOverlayTest and stepper selects 14', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      await prefs.setInt(
        'dhikr_moment_day_key',
        now.year * 10000 + now.month * 100 + now.day,
      );
      await prefs.setInt('dhikr_moment_shown_today', 3);

      Map<dynamic, dynamic>? receivedPayload;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.talibilm.app/dhikr_overlay'),
            (call) async {
              if (call.method == 'showOverlayTest') {
                receivedPayload = call.arguments as Map<dynamic, dynamic>?;
              }
              return true;
            },
          );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => DhikrMomentSettingsSheet.show(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // Live daily counter is visible.
      expect(find.text('ظهر اليوم: 3 من 20'), findsOneWidget);

      // Select 13 preset then step +1 to 14.
      final chip13 = find.text('13');
      await tester.ensureVisible(chip13);
      await tester.tap(chip13);
      await tester.pump();
      await tester.tap(find.byTooltip('زيادة عدد المرات'));
      await tester.pump();
      expect(find.text('ظهر اليوم: 3 من 14'), findsOneWidget);

      // Customize color -> emerald, font -> cairo, size -> xlarge, toggle center.
      final emerald = find.text('زمردي');
      await tester.ensureVisible(emerald);
      await tester.tap(emerald);
      await tester.pump();

      final cairo = find.text('القاهرة');
      await tester.ensureVisible(cairo);
      await tester.tap(cairo);
      await tester.pump();

      final xlarge = find.text('كبير جداً');
      await tester.ensureVisible(xlarge);
      await tester.tap(xlarge);
      await tester.pump();

      final centerToggle = find.text('توسيط النص');
      await tester.ensureVisible(centerToggle);
      await tester.tap(centerToggle);
      await tester.pump();

      // Tap pinned test button and verify live draft style arrived over channel.
      await tester.tap(find.text('تجربة الظهور'));
      await tester.pumpAndSettle();

      expect(receivedPayload, isNotNull);
      expect(receivedPayload!['colorTheme'], equals('emerald'));
      expect(receivedPayload!['fontFamily'], equals('cairo'));
      expect(receivedPayload!['fontSize'], equals('xlarge'));
      expect(receivedPayload!['centerText'], isFalse);
    });

    testWidgets('Toggling header switch without overlay permission opens system settings directly', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var requestedOverlaySettings = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.talibilm.app/dhikr_overlay'),
            (call) async {
              if (call.method == 'hasOverlayPermission') return false;
              if (call.method == 'requestOverlayPermission') {
                requestedOverlaySettings = true;
                return true;
              }
              return true;
            },
          );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => DhikrMomentSettingsSheet.show(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(const DhikrMomentStyle().centerText, isTrue);
      expect(const DhikrMomentStyle().showCategory, isTrue);
      expect(const DhikrMomentStyle().showMeaning, isTrue);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(requestedOverlaySettings, isTrue);
    });

    testWidgets('DhikrMomentSettingsSheet survives 2.0x text scale in Dark mode cleanly', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => DhikrMomentSettingsSheet.show(context),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('لحظة ذكر'), findsOneWidget);
      expect(find.text('حفظ لحظة الذكر'), findsOneWidget);
    });
  });
}
