import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/theme_service.dart';
import 'package:talib_ilm/features/quran/data/services/khatmah_plan_service.dart';
import 'package:talib_ilm/features/quran/data/services/mushaf_session_tracker.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/quran_khatmah_entry.dart';
import 'package:talib_ilm/features/splash/presentation/splash_page.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';
import 'package:talib_ilm/shared/widgets/app_scroll_behavior.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget wrapRtl(
    Widget child, {
    ThemeData? theme,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }

  group('R126 Multi-Khatma Isolation & Entry Switcher', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'Targeted Khatma reading isolates both dwell tracking and session exit across overlapping plans',
      () async {
        final planA = await KhatmahPlanService.createPlan(
          title: 'ختمة التلاوة',
          startPage: 1,
          pagesPerDay: 5,
        );
        final planB = await KhatmahPlanService.createPlan(
          title: 'ختمة المراجعة',
          startPage: 1,
          pagesPerDay: 10,
        );
        final pausedPlan = await KhatmahPlanService.createPlan(
          title: 'ختمة متوقفة',
          startPage: 1,
          pagesPerDay: 4,
        );
        await KhatmahPlanService.setPaused(id: pausedPlan.id, paused: true);

        // User opens planB ("ختمة المراجعة") specifically on overlapping page 1.
        // Neither 15s dwell tracking nor session exit may spill over into planA
        // (even though planA also covers 1..604 and starts on page 1!).
        var now = DateTime(2026, 12, 16, 22, 0);
        final tracker = MushafSessionTracker(
          initialPage: 1,
          isAppResumed: true,
          khatmahPlanId: planB.id,
          clock: () => now,
        );
        now = now.add(const Duration(seconds: 20));
        tracker.onPageChanged(2);
        now = now.add(const Duration(seconds: 20));
        tracker.onPageChanged(3);
        now = now.add(const Duration(seconds: 4));
        await tracker.dispose(currentSurah: 2);

        final plans = await KhatmahPlanService.getPlans();
        final reloadedA = plans.firstWhere((p) => p.id == planA.id);
        final reloadedB = plans.firstWhere((p) => p.id == planB.id);
        final reloadedPaused = plans.firstWhere((p) => p.id == pausedPlan.id);

        expect(reloadedB.completedPageNumbers, containsAll([1, 2]));
        expect(reloadedB.currentPage, equals(3));
        expect(reloadedB.nextPage, equals(3));

        expect(reloadedA.completedPageNumbers, isEmpty);
        expect(reloadedA.currentPage, isNull);
        expect(reloadedA.nextPage, equals(1));

        expect(reloadedPaused.completedPageNumbers, isEmpty);
        expect(reloadedPaused.nextPage, equals(1));

        // Targeted direct recordPageRead must also isolate planB from planA.
        await KhatmahPlanService.recordPageRead(
          page: 10,
          khatmahPlanId: planB.id,
        );
        final afterTargeted = await KhatmahPlanService.getPlans();
        expect(
          afterTargeted.firstWhere((p) => p.id == planA.id).completedPageNumbers,
          isEmpty,
        );
        expect(
          afterTargeted.firstWhere((p) => p.id == planB.id).completedPageNumbers,
          contains(10),
        );

        // General free Mushaf reading (no khatmahPlanId) still credits active
        // overlapping plans while leaving paused plans untouched.
        await KhatmahPlanService.recordPageRead(page: 50);
        final afterGeneral = await KhatmahPlanService.getPlans();
        expect(
          afterGeneral.firstWhere((p) => p.id == planA.id).completedPageNumbers,
          contains(50),
        );
        expect(
          afterGeneral.firstWhere((p) => p.id == planB.id).completedPageNumbers,
          contains(50),
        );
        expect(
          afterGeneral.firstWhere((p) => p.id == pausedPlan.id).completedPageNumbers,
          isEmpty,
        );
      },
    );

    testWidgets(
      'QuranKhatmahEntry displays multi-plan switcher at 2.0x dark mode and opens selected plan ID',
      (tester) async {
        final plan1 = await KhatmahPlanService.createPlan(
          title: 'ختمة الفجر',
          startPage: 1,
          pagesPerDay: 5,
        );
        final plan2 = await KhatmahPlanService.createPlan(
          title: 'ختمة المراجعة',
          startPage: 201,
          pagesPerDay: 10,
        );
        expect(plan2.id, isNot(equals(plan1.id)));

        int? openedPage;
        String? openedPlanId;

        await tester.pumpWidget(
          wrapRtl(
            QuranKhatmahEntry(
              suggestedStartPage: 1,
              onOpenPage: (page) async => openedPage = page,
              onOpenKhatmahPage: (page, planId) async {
                openedPage = page;
                openedPlanId = planId;
              },
            ),
            theme: AppTheme.darkTheme,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('الخطط النشطة (2)'), findsOneWidget);
        expect(find.text('${plan1.title} • ص 1'), findsOneWidget);
        expect(find.text('${plan2.title} • ص 201'), findsOneWidget);

        // Switch to the second Khatma right from the Quran entry card.
        final secondChip = find.text('${plan2.title} • ص 201');
        await tester.ensureVisible(secondChip);
        await tester.tap(secondChip);
        await tester.pumpAndSettle();

        final startBtn = find.widgetWithText(AppButton, 'ابدأ الورد');
        await tester.ensureVisible(startBtn);
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        expect(openedPage, equals(201));
        expect(openedPlanId, equals(plan2.id));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('R126 Native Splash Theme Sync & Emblem Assets', () {
    test('ThemeService loads saved dark or light preference synchronously into startup', () async {
      SharedPreferences.setMockInitialValues({
        'theme_default_light_v1': true,
        'theme_mode': 'dark',
      });
      final service = ThemeService();
      await service.loadTheme();
      expect(service.themeMode, equals(ThemeMode.dark));
      expect(service.isDark, isTrue);

      SharedPreferences.setMockInitialValues({
        'theme_default_light_v1': true,
        'theme_mode': 'light',
      });
      await service.loadTheme();
      expect(service.themeMode, equals(ThemeMode.light));
      expect(service.isDark, isFalse);

      final mainSource = File('lib/main.dart').readAsStringSync();
      expect(mainSource, isNot(contains('FlutterNativeSplash.preserve')));
      expect(mainSource, isNot(contains('await themeService.loadTheme()')));
      expect(
        mainSource.indexOf('themeService.primeInitialThemeSync()'),
        allOf(isNonNegative, lessThan(mainSource.indexOf('runApp('))),
      );

      final splashSource = File(
        'lib/features/splash/presentation/splash_page.dart',
      ).readAsStringSync();
      expect(splashSource, contains('AppMotion.splashTimeline'));
      expect(splashSource, contains('FilterQuality.high'));
      expect(splashSource, isNot(contains('AppMotion.debounce')));
    });

    test('MainActivity syncs Android 12+ per-app night mode and removes native splash immediately without standalone badge image', () {
      final mainActivity = File(
        'android/app/src/main/kotlin/com/talibilm/app/MainActivity.kt',
      ).readAsStringSync();
      expect(mainActivity, contains('setApplicationNightMode'));
      expect(mainActivity, contains('setOnExitAnimationListener'));
      expect(mainActivity, contains('UiModeManager.MODE_NIGHT_YES'));
      expect(mainActivity, contains('UiModeManager.MODE_NIGHT_NO'));
      expect(mainActivity, contains('UiModeManager.MODE_NIGHT_AUTO'));
      expect(mainActivity, contains('widget_theme_user_selected'));

      expect(
        File('assets/branding/native_badge_light.png').existsSync(),
        isTrue,
      );
      expect(
        File('assets/branding/native_badge_dark.png').existsSync(),
        isTrue,
      );
      expect(
        File('android/app/src/main/res/drawable-xxxhdpi/android12branding.png')
            .existsSync(),
        isFalse,
      );
      final stylesV31 = File(
        'android/app/src/main/res/values-v31/styles.xml',
      ).readAsStringSync();
      final stylesNightV31 = File(
        'android/app/src/main/res/values-night-v31/styles.xml',
      ).readAsStringSync();
      expect(
        stylesV31,
        isNot(contains('android:windowSplashScreenBrandingImage')),
      );
      expect(
        stylesNightV31,
        isNot(contains('android:windowSplashScreenBrandingImage')),
      );
      expect(stylesNightV31, contains('#FFFFFF'));
      expect(stylesNightV31, isNot(contains('#000000')));
      expect(stylesNightV31, contains('Theme.Light.NoTitleBar'));
      expect(stylesNightV31, isNot(contains('Theme.Black.NoTitleBar')));

      final stylesNight = File(
        'android/app/src/main/res/values-night/styles.xml',
      ).readAsStringSync();
      expect(stylesNight, contains('Theme.Light.NoTitleBar'));
      expect(stylesNight, isNot(contains('Theme.Black.NoTitleBar')));
    });

    testWidgets(
      'SplashPage always renders crisp white Light mode (Basmala, emblem, progress bar) even when app theme is Dark',
      (tester) async {
        for (final variant in [
          (theme: AppTheme.lightTheme, scale: 1.0),
          (theme: AppTheme.darkTheme, scale: 2.0),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: variant.theme,
              home: MediaQuery(
                data: MediaQueryData(
                  textScaler: TextScaler.linear(variant.scale),
                ),
                child: const Directionality(
                  textDirection: TextDirection.rtl,
                  child: SplashPage(autoNavigate: false),
                ),
              ),
            ),
          );
          await tester.pump();

          final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
          expect(scaffold.backgroundColor, equals(const Color(0xFFFFFFFF)));

          final emblemImage = tester.widget<Image>(
            find.descendant(
              of: find.bySemanticsLabel('شعار تطبيق طالب العلم'),
              matching: find.byType(Image),
            ),
          );
          expect(
            emblemImage.image,
            isA<AssetImage>().having(
              (img) => img.assetName,
              'assetName',
              'assets/branding/symbol_on_light.png',
            ),
          );

          expect(
            find.bySemanticsLabel('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'),
            findsOneWidget,
          );
          expect(find.text('齃𧻓𥳐𥉉'), findsOneWidget);
          expect(find.text('طَالِبُ العِلْمِ'), findsOneWidget);
          expect(find.text('رَبِّ زِدْنِي عِلْمًا'), findsOneWidget);
          expect(find.byType(LinearProgressIndicator), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'SplashPage centers Mihrab emblem at exact screen center (206.0, 457.5) on 412x915 at t=0 for native handoff continuity',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(412, 915));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: SplashPage(autoNavigate: true),
            ),
          ),
        );

        final emblemFinder = find.descendant(
          of: find.bySemanticsLabel('شعار تطبيق طالب العلم'),
          matching: find.byType(Image),
        );
        expect(emblemFinder, findsOneWidget);
        final center = tester.getCenter(emblemFinder);
        expect(center.dx, closeTo(206.0, 0.5));
        expect(center.dy, closeTo(457.5, 0.5));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'SplashPage(autoNavigate: true) runs animated choreography smoothly across AppMotion.splashTimeline with zero exceptions',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: SplashPage(autoNavigate: true),
            ),
          ),
        );

        // First post-frame callback kicks off the splash timeline.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        final midIndicator = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(midIndicator.value, greaterThan(0.0));
        expect(midIndicator.value, lessThan(1.0));

        await tester.pump(const Duration(milliseconds: 500));
        final lateIndicator = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(lateIndicator.value, greaterThan(midIndicator.value!));
        expect(tester.takeException(), isNull);

        // Cleanly unmount so all timers/controllers cancel cleanly.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'AppScrollBehavior uses ClampingScrollPhysics with no stretch overscroll and never goes negative when pulling down at top',
      (tester) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        const behavior = AppScrollBehavior();

        await tester.pumpWidget(
          MaterialApp(
            scrollBehavior: behavior,
            home: Builder(
              builder: (context) {
                final physics = behavior.getScrollPhysics(context);
                expect(physics, isA<ClampingScrollPhysics>());
                expect(physics.parent, isA<AlwaysScrollableScrollPhysics>());
                expect(find.byType(StretchingOverscrollIndicator), findsNothing);

                return Scaffold(
                  body: ListView.builder(
                    controller: controller,
                    itemCount: 30,
                    itemBuilder: (_, i) => ListTile(title: Text('Row $i')),
                  ),
                );
              },
            ),
          ),
        );

        expect(controller.offset, equals(0.0));
        expect(find.byType(StretchingOverscrollIndicator), findsNothing);

        // Pulling down while already at offset 0.0 must clamp strictly at 0.0.
        await tester.drag(find.byType(ListView), const Offset(0, 300));
        await tester.pump();
        expect(controller.offset, equals(0.0));
      },
    );
  });
}

