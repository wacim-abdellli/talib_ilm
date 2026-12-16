import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/quran/data/models/khatmah_plan.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_form_components.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_plan_card.dart';

void main() {
  group('R125 Khatmah Arabic Date Formatting & Stepper Reform', () {
    test('formatKhatmahArabicDate uses full Arabic months and 0-9 Western digits', () {
      const expectedMonths = [
        'يناير',
        'فبراير',
        'مارس',
        'أبريل',
        'مايو',
        'يونيو',
        'يوليو',
        'أغسطس',
        'سبتمبر',
        'أكتوبر',
        'نوفمبر',
        'ديسمبر',
      ];
      for (var m = 1; m <= 12; m++) {
        final formatted = formatKhatmahArabicDate(DateTime(2027, m, 15));
        expect(formatted, equals('15 ${expectedMonths[m - 1]} 2027'));
      }
      final weekdayFormatted = formatKhatmahArabicWeekdayDate(DateTime(2027, 1, 15));
      expect(weekdayFormatted, equals('الجمعة، 15 يناير 2027'));
    });

    testWidgets('KhatmahNumberStepperField steps + and - cleanly and keeps cursor at end on focus', (tester) async {
      final controller = TextEditingController(text: '10');
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: KhatmahNumberStepperField(
                controller: controller,
                focusNode: focus,
                hintText: '10',
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('زيادة الرقم'));
      await tester.pump();
      expect(controller.text, equals('11'));

      await tester.tap(find.byTooltip('إنقاص الرقم'));
      await tester.pump();
      expect(controller.text, equals('10'));

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(controller.selection.baseOffset, equals(2));
    });

    testWidgets('KhatmahDatePickerSheet renders Arabic month headers and quick duration chips', (tester) async {
      DateTime? picked;
      final firstDate = DateTime(2027, 1, 10);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    picked = await KhatmahDatePickerSheet.show(
                      context,
                      initialDate: DateTime(2027, 1, 15),
                      firstDate: firstDate,
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('يناير 2027'), findsOneWidget);
      expect(find.text('تأكيد (15 يناير 2027)'), findsOneWidget);

      await tester.tap(find.byTooltip('الشهر التالي'));
      await tester.pumpAndSettle();
      expect(find.text('فبراير 2027'), findsOneWidget);

      await tester.tap(find.text('شهر'));
      await tester.pumpAndSettle();
      expect(picked, equals(DateTime(2027, 2, 8)));
    });

    testWidgets('KhatmahPlanCard displays target date with Arabic month name and Western digits', (tester) async {
      final plan = KhatmahPlan(
        id: 'p1',
        title: 'ختمة يناير',
        startPage: 1,
        pagesPerDay: 20,
        targetDate: DateTime(2027, 3, 20),
        createdAt: DateTime(2027, 1, 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: KhatmahPlanCard(
                  plan: plan,
                  onStartReading: () {},
                  onRecordPages: () {},
                  onEdit: () {},
                  onPause: () {},
                  onResume: () {},
                  onArchive: () {},
                  onRestore: () {},
                  onDelete: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('20 مارس 2027'), findsOneWidget);
    });
  });
}
