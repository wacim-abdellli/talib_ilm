import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/quran/data/models/khatmah_plan.dart';
import 'package:talib_ilm/features/quran/data/services/khatmah_history_helper.dart';
import 'package:talib_ilm/features/quran/data/services/khatmah_plan_service.dart';
import 'package:talib_ilm/features/quran/presentation/khatmah_page.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_history_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_page_jump_picker.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_plan_card.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_record_pages_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/quran_khatmah_entry.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';
import 'package:talib_ilm/shared/widgets/app_snackbar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppSnackbar.dismiss();
  });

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
          child: Scaffold(body: child),
        ),
      ),
    );
  }

  group('R145 Part 1 — Safe Jump Detection, Trailing Segments & Below-Start Handling', () {
    test('extractTrailingContiguousSegment distinguishes peek-and-return from diving away', () {
      expect(
        KhatmahHistoryHelper.extractTrailingContiguousSegment(
          [50, 200, 50, 51, 52],
          52,
        ),
        equals([50, 51, 52]),
      );
      expect(
        KhatmahHistoryHelper.extractTrailingContiguousSegment(
          [500, 200, 201, 202],
          202,
        ),
        equals([200, 201, 202]),
      );
      expect(
        KhatmahHistoryHelper.extractTrailingContiguousSegment([500, 200], 200),
        equals([200]),
      );
    });

    test('Diving 500 -> 200 preserves plan state and records pendingJumpPage safely', () async {
      final created = await KhatmahPlanService.createPlan(
        title: 'ختمة كاملة',
        startPage: 1,
        pagesPerDay: 20,
      );
      await KhatmahPlanService.setProgressToPage(
        id: created.id,
        targetPage: 499,
      );

      // Dive 500 -> 200 -> 201 -> 202 inside targeted Khatmah session.
      await KhatmahPlanService.syncSessionPosition(
        stoppedPage: 202,
        visitedPages: [500, 200, 201, 202],
        khatmahPlanId: created.id,
      );
      var plan = (await KhatmahPlanService.getPlans()).single;
      expect(plan.currentPage, equals(500));
      expect(plan.mushafCompletedPages, equals(499));
      expect(plan.pendingJumpPage, equals(202));
      expect(plan.hasPendingJump, isTrue);

      // Dive back to 500 after a peek -> clears pendingJumpPage without damage.
      await KhatmahPlanService.syncSessionPosition(
        stoppedPage: 500,
        visitedPages: [500, 200, 500],
        khatmahPlanId: created.id,
      );
      plan = (await KhatmahPlanService.getPlans()).single;
      expect(plan.currentPage, equals(500));
      expect(plan.pendingJumpPage, isNull);
      expect(plan.hasPendingJump, isFalse);

      // Dive forward 500 -> 600 -> never strands a gap silently.
      await KhatmahPlanService.syncSessionPosition(
        stoppedPage: 600,
        visitedPages: [500, 600],
        khatmahPlanId: created.id,
      );
      plan = (await KhatmahPlanService.getPlans()).single;
      expect(plan.currentPage, equals(500));
      expect(plan.mushafCompletedPages, equals(499));
      expect(plan.pendingJumpPage, equals(600));
    });

    test('Rewind and pointer-only move below startPage stay mathematically exact and persist cleanly', () async {
      final created = await KhatmahPlanService.createPlan(
        title: 'ختمة تبدأ من 200',
        startPage: 200,
        pagesPerDay: 10,
      );
      await KhatmahPlanService.recordPages(id: created.id, pages: 50);

      // Pointer-only revision jump to page 50 (< startPage 200).
      final moved = await KhatmahPlanService.movePointerToPage(
        id: created.id,
        targetPage: 50,
      );
      expect(moved.startPage, equals(200));
      expect(moved.currentPage, equals(50));
      expect(moved.nextPage, equals(50));
      expect(moved.mushafCompletedPages, equals(249));
      expect(moved.nextUnreadPages(1), equals([250]));

      // Confirm JSON round-trip accepts currentPage < startPage.
      final roundTrip = KhatmahPlan.fromJson(moved.toJson());
      expect(roundTrip.nextPage, equals(50));
      expect(roundTrip.mushafCompletedPages, equals(249));

      // Explicit progress rewind to page 50 (< startPage 200).
      final rewound = await KhatmahPlanService.setProgressToPage(
        id: created.id,
        targetPage: 50,
      );
      expect(rewound.startPage, equals(1));
      expect(rewound.mushafCompletedPages, equals(50));
      expect(rewound.nextPage, equals(51));
      expect(rewound.remainingPages, equals(554));

      // Undo restores pointer-only revision state at 249/604!
      final undone = await KhatmahPlanService.undoLatest(id: created.id);
      expect(undone.startPage, equals(200));
      expect(undone.nextPage, equals(50));
      expect(undone.mushafCompletedPages, equals(249));
    });

    test('Daily autoRead merges, completed plan reopens cleanly, and multi-step undo preserves sparse sets', () async {
      final day = DateTime(2026, 12, 18, 9, 0);
      final plan = await KhatmahPlanService.createPlan(
        title: 'ختمة مرنة',
        startPage: 1,
        pagesPerDay: 20,
        now: day,
      );

      // 2 auto-reads on same day merge into a single history entry.
      await KhatmahPlanService.recordPageRead(
        page: 1,
        khatmahPlanId: plan.id,
        date: day,
      );
      await KhatmahPlanService.recordPageRead(
        page: 2,
        khatmahPlanId: plan.id,
        date: day.add(const Duration(minutes: 2)),
      );
      var loaded = (await KhatmahPlanService.getPlans()).single;
      expect(loaded.history.length, equals(1));
      expect(loaded.history.first.type, equals(KhatmahHistoryType.autoRead));
      expect(loaded.history.first.pageDelta, equals(2));

      // Add +10, complete to 604, rewind to 500, reset, then undo step-by-step!
      final afterAdd = await KhatmahPlanService.recordPages(
        id: plan.id,
        pages: 10,
        date: day.add(const Duration(minutes: 5)),
      );
      expect(afterAdd.mushafCompletedPages, equals(12));

      final afterComplete = await KhatmahPlanService.setProgressToPage(
        id: plan.id,
        targetPage: 604,
        date: day.add(const Duration(minutes: 10)),
      );
      expect(afterComplete.isComplete, isTrue);

      final afterReopen = await KhatmahPlanService.setProgressToPage(
        id: plan.id,
        targetPage: 500,
        date: day.add(const Duration(minutes: 12)),
      );
      expect(afterReopen.isComplete, isFalse);
      expect(afterReopen.completedAt, isNull);
      expect(afterReopen.mushafCompletedPages, equals(500));

      final afterReset = await KhatmahPlanService.resetProgress(
        id: plan.id,
        date: day.add(const Duration(minutes: 15)),
      );
      expect(afterReset.mushafCompletedPages, equals(0));
      expect(afterReset.dailyProgress, isEmpty);

      // Undo reset -> back to 500.
      final u1 = await KhatmahPlanService.undoLatest(id: plan.id);
      expect(u1.mushafCompletedPages, equals(500));
      // Undo reopen -> back to 604 complete.
      final u2 = await KhatmahPlanService.undoLatest(id: plan.id);
      expect(u2.isComplete, isTrue);
      // Undo complete -> back to 12.
      final u3 = await KhatmahPlanService.undoLatest(id: plan.id);
      expect(u3.mushafCompletedPages, equals(12));
      // Undo add -> back to 2 auto-read pages.
      final u4 = await KhatmahPlanService.undoLatest(id: plan.id);
      expect(u4.mushafCompletedPages, equals(2));
    });

    test('RLE encode/decode handles sparse sets and history caps snapshots at 5 / entries at 30', () {
      const sparse = {1, 2, 3, 5, 7, 8, 9, 604};
      final encoded = KhatmahUndoSnapshot.encodeRanges(sparse);
      expect(
        encoded,
        equals([
          [1, 3],
          [5, 5],
          [7, 9],
          [604, 604],
        ]),
      );
      expect(KhatmahUndoSnapshot.decodeRanges(encoded), equals(sparse));

      final now = DateTime(2026, 12, 18, 12);
      final dummySnapshot = KhatmahUndoSnapshot(
        startPage: 1,
        currentPage: 1,
        completedRanges: encoded,
        dailyProgress: const {},
        completedAt: null,
      );
      final entries = List.generate(
        35,
        (i) => KhatmahHistoryEntry(
          id: 'e$i',
          timestamp: now.subtract(Duration(minutes: i)),
          type: KhatmahHistoryType.manualAdd,
          fromPage: 1,
          toPage: 2,
          pageDelta: 1,
          undoSnapshot: dummySnapshot,
        ),
      );
      final trimmed = KhatmahHistoryHelper.trimHistory(entries);
      expect(trimmed.length, equals(30));
      expect(trimmed.where((e) => e.canUndo).length, equals(5));
    });

    test('KhatmahPageMetadata.juzStartPages agrees with quran.getJuzNumber for all 30 Ajza', () {
      final starts = KhatmahPageMetadata.juzStartPages();
      expect(starts.length, equals(30));
      expect(starts.first, equals(1));
      for (var juz = 1; juz <= 30; juz++) {
        final page = starts[juz - 1];
        final data = quran.getPageData(page);
        final containsJuz = data.any((entry) {
          final surah = entry['surah'] as int;
          final start = entry['start'] as int;
          final end = entry['end'] as int;
          return quran.getJuzNumber(surah, start) == juz ||
              quran.getJuzNumber(surah, end) == juz;
        });
        expect(containsJuz, isTrue, reason: 'Juz $juz expected on page $page');
      }
    });
  });

  group('R145 Part 2 — Flexible Record Sheet, Pending-Jump Banner, History & Undo Toast UX', () {
    testWidgets('Overflow input 299 offers 1-tap switch to Set Page mode & returns KhatmahSetProgressPage / MovePointer', (tester) async {
      final plan = KhatmahPlan(
        id: 'p319',
        title: 'ختمة',
        startPage: 1,
        currentPage: 320,
        completedPageNumbers: {for (var i = 1; i <= 319; i++) i},
        createdAt: DateTime(2026, 12, 1),
        pagesPerDay: 20,
      );
      KhatmahRecordAction? result;

      await tester.pumpWidget(
        wrapRtl(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await KhatmahRecordPagesSheet.show(
                  context,
                  plan: plan,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '299');
      await tester.pump();
      final switchChip = find.text('هل تقصد ص 299؟ انتقل إليها');
      expect(switchChip, findsOneWidget);
      await tester.ensureVisible(switchChip);
      await tester.pumpAndSettle();
      await tester.tap(switchChip);
      await tester.pumpAndSettle();

      expect(find.text('إرجاع التقدم إلى ص 299'), findsWidgets);
      final pointerOnly = find.text('نقل موضع التوقف فقط');
      await tester.ensureVisible(pointerOnly);
      await tester.tap(pointerOnly);
      await tester.pump();

      final submitBtn = find.widgetWithText(AppButton, 'نقل الموضع إلى ص 299');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(result, isA<KhatmahMovePointerPage>());
      expect((result as KhatmahMovePointerPage).targetPage, equals(299));
    });

    testWidgets('Pending-jump banner and KhatmahHistorySheet render overflow-free at 2.0x dark mode', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final created = await KhatmahPlanService.createPlan(
        title: 'ختمة التدبر',
        startPage: 1,
        pagesPerDay: 20,
      );
      await KhatmahPlanService.setProgressToPage(
        id: created.id,
        targetPage: 499,
      );
      await KhatmahPlanService.syncSessionPosition(
        stoppedPage: 200,
        visitedPages: [500, 200],
        khatmahPlanId: created.id,
      );
      final plan = (await KhatmahPlanService.getPlans()).single;

      await tester.pumpWidget(
        wrapRtl(
          SingleChildScrollView(
            child: Column(
              children: [
                QuranKhatmahEntry(
                  suggestedStartPage: 1,
                  onOpenPage: (_) async {},
                ),
                KhatmahPlanCard(
                  plan: plan,
                  onStartReading: () {},
                  onRecordPages: () {},
                  onEdit: () {},
                  onPause: () {},
                  onResume: () {},
                  onArchive: () {},
                  onRestore: () {},
                  onDelete: () {},
                  onOpenHistory: () {},
                  onApplyJumpProgress: () {},
                  onApplyJumpPointerOnly: () {},
                  onDismissJump: () {},
                ),
                KhatmahHistorySheet(plan: plan),
              ],
            ),
          ),
          theme: AppTheme.darkTheme,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تم رصد ص 200'), findsOneWidget);
      expect(find.text('إرجاع التقدم'), findsOneWidget);
      expect(find.text('نقل التوقف فقط'), findsOneWidget);
      expect(find.text('إبقاء ص 500'), findsOneWidget);
      expect(find.text('تراجع عن آخر تعديل يدوي'), findsOneWidget);
    });

    testWidgets('KhatmahPage Undo button in AppSnackbar restores previous progress immediately', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final plan = await KhatmahPlanService.createPlan(
        title: 'ختمة التراجع',
        startPage: 1,
        pagesPerDay: 5,
      );
      await KhatmahPlanService.setProgressToPage(
        id: plan.id,
        targetPage: 500,
      );

      await tester.pumpWidget(
        wrapRtl(
          KhatmahPage(suggestedStartPage: 1, onOpenPage: (_) async {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('500 من 604 صفحة'), findsOneWidget);

      final logBtn = find.widgetWithText(AppButton, 'سجّل قراءتك');
      await tester.scrollUntilVisible(
        logBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(logBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('تحديد الصفحة'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '200');
      await tester.pump();

      final rewindBtn = find.widgetWithText(AppButton, 'إرجاع التقدم إلى ص 200');
      await tester.ensureVisible(rewindBtn);
      await tester.tap(rewindBtn);
      await tester.pumpAndSettle();

      expect(find.text('200 من 604 صفحة'), findsOneWidget);
      final undoPill = find.text('تراجع');
      expect(undoPill, findsOneWidget);
      final toastHeight = tester.getSize(find.byType(Dismissible)).height;
      expect(toastHeight, lessThan(120.0));
      await tester.tap(undoPill);
      await tester.pumpAndSettle();

      expect(find.text('500 من 604 صفحة'), findsOneWidget);
      AppSnackbar.dismiss();
      await tester.pump();
    });

    testWidgets('Surah and Juz pickers return exact starting pages', (tester) async {
      int? pickedPage;
      await tester.pumpWidget(
        wrapRtl(
          Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () async {
                    pickedPage = await KhatmahSurahPickerSheet.show(context);
                  },
                  child: const Text('surah'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    pickedPage = await KhatmahJuzPickerSheet.show(context);
                  },
                  child: const Text('juz'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('surah'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'الكهف');
      await tester.pump();
      await tester.tap(find.text('سورة الكهف'));
      await tester.pumpAndSettle();
      expect(pickedPage, equals(293));

      await tester.tap(find.text('juz'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الجزء 1'));
      await tester.pumpAndSettle();
      expect(pickedPage, equals(1));
    });
  });
}
