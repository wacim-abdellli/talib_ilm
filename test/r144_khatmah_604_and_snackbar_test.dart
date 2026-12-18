import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_palette.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/quran/data/models/khatmah_plan.dart';
import 'package:talib_ilm/features/quran/data/services/khatmah_plan_service.dart';
import 'package:talib_ilm/features/quran/presentation/khatmah_page.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_plan_card.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_record_pages_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/quran_khatmah_entry.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';
import 'package:talib_ilm/shared/widgets/app_snackbar.dart';
import 'package:talib_ilm/shared/widgets/nav_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppSnackbar.dismiss();
  });

  group('R144 Part 1 — Khatma Always Points to 604 & Start-Page Position', () {
    test('KhatmahPlan created at page 200 preserves totalPages = 604, starts progress at 199, and completes cleanly at 604', () async {
      final created = await KhatmahPlanService.createPlan(
        title: 'ختمة الجزء السادس عشر',
        startPage: 200,
        pagesPerDay: 10,
      );

      expect(created.totalPages, equals(604));
      expect(created.planTotalPages, equals(405));
      expect(created.remainingPages, equals(405));
      expect(created.mushafCompletedPages, equals(199));
      expect(created.nextPage, equals(200));
      expect(created.progress, closeTo(199 / 604, 0.001));

      // Saving 1 page advances from page 200 -> 201 and shows 200 of 604.
      final afterOne = await KhatmahPlanService.recordPages(
        id: created.id,
        pages: 1,
      );
      expect(afterOne.totalPages, equals(604));
      expect(afterOne.mushafCompletedPages, equals(200));
      expect(afterOne.nextPage, equals(201));
      expect(afterOne.remainingPages, equals(404));
      expect(afterOne.isComplete, isFalse);

      // Completing remaining 404 pages marks plan complete at 604 of 604.
      final completed = await KhatmahPlanService.recordPages(
        id: created.id,
        pages: 404,
      );
      expect(completed.isComplete, isTrue);
      expect(completed.mushafCompletedPages, equals(604));
      expect(completed.totalPages, equals(604));
      expect(completed.progress, equals(1.0));
    });

    testWidgets('KhatmahPlanCard & QuranKhatmahEntry always show 604 total and point to user progress from page 200', (tester) async {
      final plan = await KhatmahPlanService.createPlan(
        title: 'ختمة الصفحة ٢٠٠',
        startPage: 200,
        pagesPerDay: 15,
      );
      final afterRead = await KhatmahPlanService.recordPages(
        id: plan.id,
        pages: 1,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    KhatmahPlanCard(
                      plan: afterRead,
                      onStartReading: () {},
                      onRecordPages: () {},
                      onEdit: () {},
                      onPause: () {},
                      onResume: () {},
                      onArchive: () {},
                      onRestore: () {},
                      onDelete: () {},
                    ),
                    QuranKhatmahEntry(
                      suggestedStartPage: 200,
                      onOpenPage: (_) async {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Must always point to 604 (never minimized to 405) and show 200 reached.
      expect(find.text('200 من 604 صفحة'), findsOneWidget);
      expect(find.textContaining('200 من 604'), findsWidgets);
      expect(find.textContaining('405 صفحة'), findsNothing);
    });

    testWidgets('KhatmahRecordPagesSheet shows 604 anchor and live reached-page preview when typing count', (tester) async {
      final plan = KhatmahPlan(
        id: 'p319',
        title: 'ختمتي',
        startPage: 1,
        currentPage: 320,
        completedPageNumbers: {for (var i = 1; i <= 319; i++) i},
        createdAt: DateTime(2026, 12, 1),
        pagesPerDay: 20,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: KhatmahRecordPagesSheet(plan: plan),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('الصفحات التالية في خطتك تبدأ من الصفحة 320 من 604.'),
        findsOneWidget,
      );
      expect(
        find.text('عدد الصفحات المقروءة (متبقي حتى ص 604: 285)'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), '190');
      await tester.pump();
      expect(
        find.text('ستصل بهذه القراءة إلى الصفحة 509 من 604.'),
        findsOneWidget,
      );
    });

    testWidgets('KhatmahPage pluralizes recorded-page toast and submits cleanly without double toast', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final plan = await KhatmahPlanService.createPlan(
        title: 'ختمة 1',
        startPage: 1,
        pagesPerDay: 5,
      );
      expect(plan.startPage, equals(1));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: KhatmahPage(
              suggestedStartPage: 1,
              onOpenPage: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final logBtn = find.widgetWithText(AppButton, 'سجّل قراءتك');
      await tester.scrollUntilVisible(
        logBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(logBtn);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '1');
      await tester.pump();
      final saveBtn = find.widgetWithText(AppButton, 'تسجيل التقدم');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('تم تسجيل صفحة واحدة في خطتك.'), findsOneWidget);
      expect(find.byType(Dismissible), findsOneWidget);
      AppSnackbar.dismiss();
      await tester.pump();
    });
  });

  group('R144 Part 2 — AppSnackbar Keyboard Reveal, NavBar Auto-Placement & Single Toast', () {
    testWidgets('Same-frame rapid calls produce a single toast without duplicate overlays', (tester) async {
      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      // Fire twice within the exact same frame before Overlay builds first entry.
      AppSnackbar.info(hostContext, 'الرسالة الأولى');
      AppSnackbar.success(hostContext, 'الرسالة الثانية');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('الرسالة الأولى'), findsNothing);
      expect(find.text('الرسالة الثانية'), findsOneWidget);
      expect(find.byType(Dismissible), findsOneWidget);
      AppSnackbar.dismiss();
      await tester.pump();
    });

    testWidgets('Toast triggered right as open keyboard closes waits until viewInsets drop and lands at bottom', (tester) async {
      var viewInsetsBottom = 300.0;
      late StateSetter updateMedia;
      late BuildContext hostContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) {
            return StatefulBuilder(
              builder: (context, setState) {
                updateMedia = setState;
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    viewInsets: EdgeInsets.only(bottom: viewInsetsBottom),
                  ),
                  child: child!,
                );
              },
            );
          },
          home: Scaffold(
            body: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      // Simulate saving while keyboard was just dismissed (primaryFocus == null, viewInsets == 300).
      AppSnackbar.success(hostContext, 'تم تسجيل 190 صفحة في خطتك.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      // While keyboard is still lowering, toast stays hidden instead of appearing mid-screen.
      final hiddenVisibility = tester.widget<Visibility>(
        find.byType(Visibility),
      );
      expect(hiddenVisibility.visible, isFalse);

      // Keyboard finishes getting down -> viewInsets reaches 0.
      updateMedia(() => viewInsetsBottom = 0.0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      final shownVisibility = tester.widget<Visibility>(
        find.byType(Visibility),
      );
      expect(shownVisibility.visible, isTrue);

      final animatedPadding = tester.widget<AnimatedPadding>(
        find.byType(AnimatedPadding),
      );
      expect(
        animatedPadding.padding.resolve(TextDirection.rtl).bottom,
        lessThan(60.0),
      );

      AppSnackbar.dismiss();
      await tester.pump();
    });

    testWidgets('AppSnackbar clears NavBar inside AppNavBarScope and sits near bottom outside it', (tester) async {
      late BuildContext insideNavCtx;
      late BuildContext pushedCtx;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AppNavBarScope(
            hasNavBar: true,
            child: Scaffold(
              body: Builder(
                builder: (ctx) {
                  insideNavCtx = ctx;
                  return ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            body: Builder(
                              builder: (subCtx) {
                                pushedCtx = subCtx;
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('push'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      AppSnackbar.info(insideNavCtx, 'داخل الرئيسية');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final navPadding = tester.widget<AnimatedPadding>(
        find.byType(AnimatedPadding),
      );
      expect(
        navPadding.padding.resolve(TextDirection.rtl).bottom,
        greaterThanOrEqualTo(AppSize.navH),
      );
      AppSnackbar.dismiss();
      await tester.pump();

      await tester.tap(find.text('push'));
      await tester.pumpAndSettle();

      AppSnackbar.info(pushedCtx, 'صفحة فرعية');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final subPadding = tester.widget<AnimatedPadding>(
        find.byType(AnimatedPadding),
      );
      expect(
        subPadding.padding.resolve(TextDirection.rtl).bottom,
        lessThan(AppSize.navH),
      );
      AppSnackbar.dismiss();
      await tester.pump();
    });
  });
}
