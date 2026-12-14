import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/app.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';
import 'package:talib_ilm/features/quran/data/models/khatmah_plan.dart';
import 'package:talib_ilm/features/quran/data/services/khatmah_plan_service.dart';
import 'package:talib_ilm/features/quran/data/services/mushaf_session_tracker.dart';
import 'package:talib_ilm/features/quran/data/services/quran_audio_service.dart';
import 'package:talib_ilm/features/quran/data/services/reading_stats_service.dart';
import 'package:talib_ilm/features/quran/presentation/khatmah_page.dart';
import 'package:talib_ilm/features/quran/presentation/quran_page.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/ayah_action_menu_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_plan_editor_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/quran_khatmah_entry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ReadingStatsService.resetCacheForTesting();
  });

  Widget wrapApp(
    Widget child, {
    ThemeData? theme,
    double textScale = 1.0,
    Size size = const Size(390, 844),
  }) {
    return MaterialApp(
      theme: theme ?? AppTheme.light(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child,
        ),
      ),
    );
  }

  group('R107 Part 1 — Quran-only active reading timer', () {
    test('Adhkar, Books, and legacy non-Quran sessions never inflate daily Quran minutes', () async {
      final today = DateTime(2026, 12, 14, 14, 0);
      final service = ReadingStatsService(clock: () => today);

      // Legacy non-Quran session stored without category (surah: 0)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('quran_reading_sessions', [
        jsonEncode({
          'timestamp': today.millisecondsSinceEpoch,
          'duration': 600,
          'verses': 0,
          'surah': 0,
        }),
      ]);
      ReadingStatsService.resetCacheForTesting();

      // Current Adhkar and Books calls
      await service.recordSession(
        durationSeconds: 300,
        versesRead: 33,
        surahNumber: 0,
        category: ReadingStatsService.categoryAdhkar,
      );
      await service.recordSession(
        durationSeconds: 420,
        versesRead: 0,
        surahNumber: 0,
        category: ReadingStatsService.categoryBooks,
      );

      final allLearning = await service.getDailyStats();
      final quranOnly = await service.getDailyQuranStats();
      final generalStreak = await service.getStreak();
      final quranStreak = await service.getQuranStreak();

      expect(allLearning['minutes'], equals(22));
      expect(quranOnly['minutes'], equals(0));
      expect(generalStreak, equals(1));
      expect(quranStreak, equals(0));

      // Now record real Quran reading
      await service.recordSession(
        durationSeconds: 180,
        versesRead: 12,
        surahNumber: 2,
        category: ReadingStatsService.categoryQuran,
      );

      final updatedQuran = await service.getDailyQuranStats();
      expect(updatedQuran['minutes'], equals(3));
      expect(await service.getQuranStreak(), equals(1));
    });

    test('MushafSessionTracker excludes backgrounded wall-clock time completely', () async {
      var now = DateTime(2026, 12, 14, 18, 0, 0);
      final statsService = ReadingStatsService(clock: () => now);
      final tracker = MushafSessionTracker(
        initialPage: 2,
        isAppResumed: true,
        statsService: statsService,
        clock: () => now,
      );

      // Active reading for 40 seconds before backgrounding
      now = now.add(const Duration(seconds: 40));
      final pausedFlushed = await tracker.onLifecycleChanged(
        isResumed: false,
        currentSurah: 2,
      );
      expect(pausedFlushed, equals(40));

      // App sits in background for 20 minutes
      now = now.add(const Duration(minutes: 20));
      await tracker.onLifecycleChanged(isResumed: true, currentSurah: 2);

      // Read another 80 active seconds and close viewer
      now = now.add(const Duration(seconds: 80));
      final closedFlushed = await tracker.dispose(currentSurah: 2);
      expect(closedFlushed, equals(80));

      // Total Quran minutes = (40 + 80)s = 2 min, NOT 22 minutes!
      final daily = await statsService.getDailyQuranStats();
      expect(daily['minutes'], equals(2));
    });

    testWidgets('QuranPage shows 0 Quran min despite Adhkar/Book logs and always shows Khatmah entry', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      await prefs.setStringList('quran_reading_sessions', [
        jsonEncode({
          'timestamp': now.millisecondsSinceEpoch,
          'duration': 900, // 15m spent in Adhkar/Books
          'verses': 40,
          'surah': 0,
          'category': ReadingStatsService.categoryBooks,
        }),
      ]);

      await tester.pumpWidget(wrapApp(const QuranPage()));
      await tester.pumpAndSettle();

      // Must show 0 د for Quran today, NOT 15 د!
      expect(find.text('0 د'), findsOneWidget);
      expect(find.text('15 د'), findsNothing);
      // Khatmah entry must appear immediately even before any LastRead exists
      expect(find.byType(QuranKhatmahEntry), findsOneWidget);
    });
  });

  group('R107 Part 2 — Prioritized AyahActionMenuSheet scale & theme safety', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('AyahActionMenuSheet renders cleanly at ${scale}x without overflow', (tester) async {
        final audioService = QuranAudioService();
        await tester.pumpWidget(
          wrapApp(
            Scaffold(
              body: SingleChildScrollView(
                child: AyahActionMenuSheet(
                  surahNumber: 2,
                  ayahNumber: 255,
                  audioService: audioService,
                ),
              ),
            ),
            theme: scale == 1.5 ? AppTheme.dark() : AppTheme.light(),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();

          // Zero layout/overflow exceptions guaranteed automatically by testWidgets
        expect(find.text('تفسير الآية'), findsOneWidget);
        expect(find.text('تلاوة مستمرة'), findsOneWidget);
        expect(find.text('أدوات الدراسة والتدبر'), findsOneWidget);
      });
    }
  });

  group('R107 Part 3 — Khatma analytics, inputs, focus & UX overhaul', () {
    test('KhatmahPlan computes streak days, pace delta, and next milestone accurately', () {
      final today = DateTime(2026, 12, 14);
      final plan = KhatmahPlan(
        id: 'p1',
        title: 'ختمة التحدي',
        startPage: 1,
        pagesPerDay: 10,
        completedPageNumbers: {for (var i = 1; i <= 35; i++) i},
        createdAt: DateTime(2026, 12, 12), // 3 elapsed days * 10 = 30 expected
        dailyProgress: const {
          '2026-12-12': 10,
          '2026-12-13': 15,
          '2026-12-14': 10,
        },
      );

      expect(plan.currentStreakDays(today), equals(3));
      expect(plan.paceDeltaPages(today), equals(5)); // 35 - 30 = +5 ahead
      final milestone = plan.nextMilestone();
      expect(milestone, isNotNull);
      expect(milestone!.title, equals('ربع الختمة'));
      expect(milestone.pagesLeft, equals(116)); // 151 - 35
    });

    testWidgets('KhatmahPlanEditorSheet accepts Arabic digits and submits targetDate mode even if daily field was cleared', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      KhatmahPlanDraft? submitted;

      await tester.pumpWidget(
        wrapApp(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  submitted = await KhatmahPlanEditorSheet.show(
                    context: context,
                    suggestedStartPage: 5,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // Clear title using the suffix close icon and type a custom title
      await tester.tap(find.byTooltip('مسح النص'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).at(0), 'ختمة الفجر');

      // Enter Arabic-Indic numerals in start page and clear daily pages before switching mode
      await tester.enterText(find.byType(TextField).at(1), '١٥');
      await tester.enterText(find.byType(TextField).at(2), '');
      await tester.pump();

      // Switch to target date mode — submitting must succeed without false dailyPages error
      await tester.tap(find.text('موعد للختم'));
      await tester.pumpAndSettle();

      final createBtn = find.widgetWithText(AppButton, 'إنشاء الخطة');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.title, equals('ختمة الفجر'));
      expect(submitted!.startPage, equals(15));
      expect(submitted!.targetDate, isNotNull);
    });

    testWidgets('handleGlobalPointerDown keeps focus when tapping directly into another TextField', (tester) async {
      final c1 = TextEditingController();
      final c2 = TextEditingController();
      final f1 = FocusNode();
      final f2 = FocusNode();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: TalibIlmApp.handleGlobalPointerDown,
            child: Scaffold(
              body: Column(
                children: [
                  TextField(controller: c1, focusNode: f1),
                  TextField(controller: c2, focusNode: f2),
                  const SizedBox(height: 120),
                  const Text('Outside'),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextField).first);
      await tester.pump();
      expect(f1.hasFocus, isTrue);

      // Tapping second field must transfer focus directly without pointer-down unfocus bounce
      await tester.tap(find.byType(TextField).last);
      await tester.pump();
      expect(f2.hasFocus, isTrue);
      expect(f1.hasFocus, isFalse);

      // Tapping outside background still dismisses keyboard focus
      await tester.tap(find.text('Outside'));
      await tester.pump();
      expect(f2.hasFocus, isFalse);

      c1.dispose();
      c2.dispose();
      f1.dispose();
      f2.dispose();
    });

    testWidgets('QuranKhatmahEntry updates live via plansUpdateNotifier and quick-logging works smoothly in KhatmahPage', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await KhatmahPlanService.createPlan(
        title: 'ورد التسميع',
        startPage: 1,
        pagesPerDay: 5,
      );

      int? openedPage;
      await tester.pumpWidget(
        wrapApp(
          Scaffold(
            body: QuranKhatmahEntry(
              suggestedStartPage: 1,
              onOpenPage: (page) async => openedPage = page,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ورد التسميع'), findsOneWidget);
      expect(find.text('بقي اليوم 5 ص'), findsOneWidget);

      // Simulate reading page 1 in Mushaf; entry card must auto-refresh!
      await KhatmahPlanService.recordPageRead(page: 1);
      await tester.pumpAndSettle();
      expect(find.text('بقي اليوم 4 ص'), findsOneWidget);

      // Tapping inline start button opens page 2 directly
      await tester.tap(find.widgetWithText(AppButton, 'ابدأ الورد'));
      await tester.pumpAndSettle();
      expect(openedPage, equals(2));

      // Verify KhatmahPage & quick logging sheet at 1.5x dark mode
      await tester.pumpWidget(
        wrapApp(
          KhatmahPage(
            suggestedStartPage: 2,
            onOpenPage: (page) async => openedPage = page,
          ),
          theme: AppTheme.dark(),
          textScale: 1.5,
        ),
      );
      await tester.pumpAndSettle();

      final logBtn = find.widgetWithText(AppButton, 'سجّل قراءتك');
      await tester.scrollUntilVisible(
        logBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(logBtn, findsOneWidget);

      await tester.tap(logBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('أتممت ورد اليوم'), findsOneWidget);

      final submitLogBtn = find.widgetWithText(AppButton, 'تسجيل التقدم');
      await tester.ensureVisible(submitLogBtn);
      await tester.tap(submitLogBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('أتممت ورد اليوم'), findsOneWidget);
      expect(find.widgetWithText(AppButton, 'تابع القراءة'), findsOneWidget);

      // Also verify 2.0x text scale on KhatmahPage completes with zero overflow
      await tester.pumpWidget(
        wrapApp(
          KhatmahPage(
            suggestedStartPage: 2,
            onOpenPage: (page) async => openedPage = page,
          ),
          theme: AppTheme.light(),
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
    });

    test('Khatma syncs stopping page (5 -> 6 -> 7) and resumes from exact page user stopped on', () async {
      final created = await KhatmahPlanService.createPlan(
        title: 'ختمة المتابعة',
        startPage: 1,
        pagesPerDay: 5,
      );

      // Session 1: opened via Khatma at page 5 (after quick jump) and turned 5 -> 6 -> 7 quickly (< 15s)
      var now = DateTime(2026, 12, 15, 0, 10);
      final tracker1 = MushafSessionTracker(
        initialPage: 5,
        isAppResumed: true,
        khatmahPlanId: created.id,
        clock: () => now,
      );
      tracker1.onPageChanged(6);
      now = now.add(const Duration(seconds: 6));
      tracker1.onPageChanged(7);
      now = now.add(const Duration(seconds: 4));
      await tracker1.dispose(currentSurah: 2);

      var plans = await KhatmahPlanService.getPlans();
      expect(plans.single.currentPage, equals(7));
      expect(plans.single.nextPage, equals(7));
      expect(plans.single.completedPageNumbers, containsAll([5, 6]));

      // Unrelated lookup jump far away (Surah Al-Kahf p.293, NOT opened from Khatma)
      // must NOT overwrite Khatma's saved stop page 7!
      final unrelatedTracker = MushafSessionTracker(
        initialPage: 293,
        isAppResumed: true,
        clock: () => now,
      );
      await unrelatedTracker.dispose(currentSurah: 18);

      plans = await KhatmahPlanService.getPlans();
      expect(plans.single.nextPage, equals(7));

      // Session 2: user stays > 15s on page 7 then exits still on page 7;
      // Khatma must STILL resume at page 7 ("start from the last time I stopped in")!
      final tracker2 = MushafSessionTracker(
        initialPage: 7,
        isAppResumed: true,
        khatmahPlanId: created.id,
        clock: () => now,
      );
      now = now.add(const Duration(seconds: 20));
      await tracker2.dispose(currentSurah: 2);

      plans = await KhatmahPlanService.getPlans();
      expect(plans.single.nextPage, equals(7));

      // Session 3: general Mushaf session opening at page 7 (no khatmahPlanId) and advancing 7 -> 8 -> 9
      final tracker3 = MushafSessionTracker(
        initialPage: 7,
        isAppResumed: true,
        clock: () => now,
      );
      tracker3.onPageChanged(8);
      tracker3.onPageChanged(9);
      await tracker3.dispose(currentSurah: 2);

      plans = await KhatmahPlanService.getPlans();
      expect(plans.single.currentPage, equals(9));
      expect(plans.single.nextPage, equals(9));
      expect(plans.single.completedPageNumbers, containsAll([5, 6, 7, 8]));

      // Verify JSON serialization round-trip preserves currentPage & handles legacy JSON
      final jsonRoundTrip = KhatmahPlan.fromJson(plans.single.toJson());
      expect(jsonRoundTrip.currentPage, equals(9));
      expect(jsonRoundTrip.nextPage, equals(9));

      final legacyJson = Map<String, dynamic>.from(plans.single.toJson())
        ..remove('currentPage');
      final legacyPlan = KhatmahPlan.fromJson(legacyJson);
      expect(legacyPlan.currentPage, isNull);
    });
  });
}
