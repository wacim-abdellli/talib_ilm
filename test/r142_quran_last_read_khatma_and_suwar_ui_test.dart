import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart' show QcfFontLoader;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';
import 'package:talib_ilm/features/quran/data/services/bookmark_service.dart';
import 'package:talib_ilm/features/quran/data/services/khatmah_plan_service.dart';
import 'package:talib_ilm/features/quran/data/services/mushaf_session_tracker.dart';
import 'package:talib_ilm/features/quran/data/services/quran_reader_preferences.dart';
import 'package:talib_ilm/features/quran/data/services/reading_history_service.dart';
import 'package:talib_ilm/features/quran/data/services/reading_stats_service.dart';
import 'package:talib_ilm/features/quran/presentation/quran_page.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/mushaf_page_viewer.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/quran_khatmah_entry.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/quran_stats_banner.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/surah_card.dart';

import 'helpers/mushaf_assets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadMushafTestAssets();
    for (final page in [292, 293, 294, 295, 602, 603, 604]) {
      await QcfFontLoader.ensureFontLoaded(page);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    BookmarkService.resetCacheForTesting();
    QuranReaderPreferences.resetCacheForTesting();
    ReadingStatsService.resetCacheForTesting();
    await ReadingHistoryService.clearHistory();
  });

  Widget wrapRtlApp(
    Widget child, {
    ThemeData? theme,
    double textScale = 1.0,
    Size size = const Size(390, 844),
  }) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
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

  group('R142 Part 1 — 5s General Last-Read Rule & Khatma Separation', () {
    test(
      'Tracker commits only after >= 5s foreground dwell, preserves exact shared-page Surah, and skips Khatma sessions',
      () async {
        var now = DateTime(2026, 12, 18, 19, 0, 0);

        // 1. Read Surah Al-Baqarah (surah 2, page 2) for 6s -> must commit!
        final baqarahTracker = MushafSessionTracker(
          initialPage: 2,
          initialSurah: 2,
          initialAyah: 1,
          isAppResumed: true,
          clock: () => now,
        );
        now = now.add(const Duration(seconds: 6));
        await baqarahTracker.dispose(currentSurah: 2, currentAyah: 1);

        var saved = await QuranReaderPreferences.getLastReadPosition();
        expect(saved, isNotNull);
        expect(saved!.surah, equals(2));
        expect(saved.page, equals(2));

        // 2. Peek at Surah Al-Falaq (surah 113, shared page 604) for ONLY 2s -> stays on Al-Baqarah!
        final falaqPeekTracker = MushafSessionTracker(
          initialPage: 604,
          initialSurah: 113,
          initialAyah: 1,
          isAppResumed: true,
          clock: () => now,
        );
        now = now.add(const Duration(seconds: 2));
        await falaqPeekTracker.dispose(currentSurah: 113, currentAyah: 1);

        saved = await QuranReaderPreferences.getLastReadPosition();
        expect(saved!.surah, equals(2));
        expect(saved.page, equals(2));
        var history = await ReadingHistoryService.getHistory();
        expect(history.length, equals(1));
        expect(history.first.surah, equals(2));

        // 3. Open Khatma session on Surah Al-Kahf (page 293) for 20s -> NEVER overwrites Last Read!
        final plan = await KhatmahPlanService.createPlan(
          title: 'ختمة التلاوة',
          startPage: 293,
          pagesPerDay: 5,
          now: now,
        );
        final khatmaTracker = MushafSessionTracker(
          initialPage: 293,
          isAppResumed: true,
          khatmahPlanId: plan.id,
          clock: () => now,
        );
        now = now.add(const Duration(seconds: 18));
        khatmaTracker.onPageChanged(294);
        now = now.add(const Duration(seconds: 5));
        await khatmaTracker.dispose(currentSurah: 18);

        final updatedPlan = (await KhatmahPlanService.getPlans()).single;
        expect(updatedPlan.currentPage, equals(294));
        expect(updatedPlan.completedPageNumbers, contains(293));

        saved = await QuranReaderPreferences.getLastReadPosition();
        expect(saved!.surah, equals(2));
        expect(saved.page, equals(2));

        // 4. Pause/resume splits background time cleanly: 3s active + 10m background + 3s active = 6s -> commits Al-Falaq (113)!
        final falaqReadTracker = MushafSessionTracker(
          initialPage: 604,
          initialSurah: 113,
          initialAyah: 1,
          isAppResumed: true,
          clock: () => now,
        );
        now = now.add(const Duration(seconds: 3));
        await falaqReadTracker.onLifecycleChanged(
          isResumed: false,
          currentSurah: 113,
          currentAyah: 1,
        );
        // 3s < 5s so far -> still Al-Baqarah!
        expect(
          (await QuranReaderPreferences.getLastReadPosition())!.surah,
          equals(2),
        );

        now = now.add(const Duration(minutes: 10));
        await falaqReadTracker.onLifecycleChanged(
          isResumed: true,
          currentSurah: 113,
          currentAyah: 1,
        );
        now = now.add(const Duration(seconds: 3));
        await falaqReadTracker.dispose(currentSurah: 113, currentAyah: 1);

        saved = await QuranReaderPreferences.getLastReadPosition();
        expect(saved!.surah, equals(113));
        expect(saved.ayah, equals(1));
        expect(saved.page, equals(604));
        history = await ReadingHistoryService.getHistory();
        expect(history.first.surah, equals(113));
        expect(history.first.page, equals(604));
      },
    );
  });

  group('R142 Part 2 — End-to-End QuranPage Navigation & Fasila Isolation', () {
    testWidgets(
      'QuranPage keeps Al-Baqarah on 2s Al-Falaq peek, updates to Al-Falaq on 6s read even with older fasila, and separates Khatma UI',
      (tester) async {
        var now = DateTime(2026, 12, 18, 19, 10, 0);

        // Save older explicit fasila bookmark AND confirmed Al-Baqarah general read.
        await BookmarkService.saveLastRead(surah: 2, ayah: 10, page: 3);
        now = now.add(const Duration(seconds: 5));
        await QuranReaderPreferences.saveLastReadPosition(
          surah: 2,
          ayah: 6,
          page: 3,
          timestamp: now,
        );

        final plan = await KhatmahPlanService.createPlan(
          title: 'ورد الفجر',
          startPage: 293,
          pagesPerDay: 4,
          now: now,
        );

        await tester.pumpWidget(
          wrapRtlApp(QuranPage(sessionClock: () => now)),
        );
        await tester.pumpAndSettle();

        final bannerFinder = find.byType(QuranLastReadBanner);
        expect(bannerFinder, findsOneWidget);
        expect(
          find.descendant(
            of: bannerFinder,
            matching: find.text('سورة البقرة'),
          ),
          findsOneWidget,
        );
        // Khatmah card has dedicated badge pill and action distinct from Last Read.
        expect(find.byType(QuranKhatmahEntry), findsOneWidget);
        expect(find.text('خطة الختمة'), findsOneWidget);
        expect(find.text('ابدأ الورد'), findsOneWidget);

        // 1. Open Khatma (page 293, Al-Kahf) and read for 10s -> Last Read stays Al-Baqarah!
        await tester.tap(find.widgetWithText(AppButton, 'ابدأ الورد'));
        await tester.pumpAndSettle();
        expect(find.byType(MushafPageViewer), findsOneWidget);
        now = now.add(const Duration(seconds: 10));
        await tester.tap(find.byTooltip('رجوع'));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: bannerFinder,
            matching: find.text('سورة البقرة'),
          ),
          findsOneWidget,
        );
        expect(
          (await KhatmahPlanService.getPlans()).single.id,
          equals(plan.id),
        );

        // 2. Search Surah Al-Falaq (113), enter for 2s, exit -> Last Read stays Al-Baqarah!
        await tester.enterText(find.byType(TextField), 'الفلق');
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(SurahCard, 'سورة الفلق').first);
        await tester.pumpAndSettle();
        expect(find.text('سُورَةُ الفَلَقِ'), findsWidgets);
        now = now.add(const Duration(seconds: 2));
        await tester.tap(find.byTooltip('رجوع'));
        await tester.pumpAndSettle();

        // Still inside search results: Al-Falaq must NOT carry 'آخر قراءة' pill!
        expect(
          find.descendant(
            of: find.widgetWithText(SurahCard, 'سورة الفلق').first,
            matching: find.text('آخر قراءة'),
          ),
          findsNothing,
        );
        // Clear search so QuranLastReadBanner re-expands and confirm it stayed on Al-Baqarah.
        await tester.enterText(find.byType(TextField), '');
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: bannerFinder,
            matching: find.text('سورة البقرة'),
          ),
          findsOneWidget,
        );

        // 3. Re-enter Surah Al-Falaq (113, page 604) and stay 6s -> updates banner to سورة الفلق (NOT الإخلاص)!
        await tester.enterText(find.byType(TextField), 'الفلق');
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(SurahCard, 'سورة الفلق').first);
        await tester.pumpAndSettle();
        now = now.add(const Duration(seconds: 6));
        await tester.tap(find.byTooltip('رجوع'));
        await tester.pumpAndSettle();

        // In search results, SurahCard for Al-Falaq now carries 'آخر قراءة' badge!
        expect(
          find.descendant(
            of: find.widgetWithText(SurahCard, 'سورة الفلق').first,
            matching: find.text('آخر قراءة'),
          ),
          findsOneWidget,
        );

        // Clear search to verify top QuranLastReadBanner shows Surah Al-Falaq on page 604 ayah 1.
        await tester.enterText(find.byType(TextField), '');
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: bannerFinder,
            matching: find.text('سورة الفلق'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: bannerFinder,
            matching: find.text('صفحة 604 • آية 1'),
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('R142 Part 3 — Redesigned Suwar List & Medallion Scale/Theme Safety', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets(
        'SurahCard (Makki, Madani, active Last Read) renders at ${scale}x without overflow',
        (tester) async {
          await tester.pumpWidget(
            wrapRtlApp(
              Scaffold(
                body: ListView(
                  children: [
                    SurahCard(
                      surahNumber: 1,
                      isBookmarked: false,
                      isLastRead: true,
                      onTap: () {},
                      onBookmarkTap: () {},
                    ),
                    SurahCard(
                      surahNumber: 2,
                      isBookmarked: true,
                      onTap: () {},
                      onBookmarkTap: () {},
                    ),
                    SurahCard(
                      surahNumber: 113,
                      isBookmarked: false,
                      onTap: () {},
                      onBookmarkTap: () {},
                    ),
                  ],
                ),
              ),
              theme: scale == 1.5 ? AppTheme.darkTheme : AppTheme.lightTheme,
              textScale: scale,
              size: const Size(360, 800),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SurahNumberMedallion), findsNWidgets(3));
          expect(find.text('آخر قراءة'), findsOneWidget);
          expect(find.text('مكية'), findsNWidgets(2));
          expect(find.text('مدنية'), findsOneWidget);
          expect(find.textContaining('7 آيات'), findsOneWidget);
          expect(find.textContaining('286 آية'), findsOneWidget);
          expect(
            find.byTooltip('بطاقة التعريف بالسورة ومقاصدها'),
            findsNWidgets(3),
          );
        },
      );
    }
  });
}
