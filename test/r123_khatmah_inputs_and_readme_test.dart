import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/quran/data/models/khatmah_plan.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_plan_editor_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/khatmah_record_pages_sheet.dart';

void main() {
  group('R123 README Logo & Khatma Inputs Verification', () {
    test('README uses updated symbol_on_light / symbol_on_dark / ios_icon_1024 logos', () {
      final readme = File('README.md').readAsStringSync();
      expect(readme, contains('assets/branding/symbol_on_dark.png'));
      expect(readme, contains('assets/branding/symbol_on_light.png'));
      expect(readme, contains('assets/branding/ios_icon_1024.png'));
      expect(readme, isNot(contains('assets/branding/lockup_on_')));
    });

    testWidgets('KhatmahPlanEditorSheet numeric fields align right with LTR digit flow and generous padding', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: KhatmahPlanEditorSheet(suggestedStartPage: 1),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields.length, greaterThanOrEqualTo(3));

      // Title field stays RTL; numeric fields (startPage & dailyPages) use LTR digits centered,
      // place cursor at end on focus, and remove star icon from duration summary
      expect(fields[0].textDirection, TextDirection.rtl);
      expect(fields[0].textAlign, TextAlign.right);

      expect(fields[1].textDirection, TextDirection.ltr);
      expect(fields[1].textAlign, TextAlign.center);
      expect(fields[1].decoration?.isDense, isFalse);

      expect(fields[2].textDirection, TextDirection.ltr);
      expect(fields[2].textAlign, TextAlign.center);
      expect(fields[2].decoration?.isDense, isFalse);

      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);

      // Focusing numeric field places cursor at the end of existing digits
      await tester.tap(find.byType(TextField).at(2));
      await tester.pump();
      expect(fields[2].controller?.selection.baseOffset, fields[2].controller?.text.length);

      await tester.enterText(find.byType(TextField).at(1), '245');
      await tester.pump();
      expect(find.text('245'), findsOneWidget);
    });

    testWidgets('KhatmahRecordPagesSheet numeric field centers LTR digits cleanly', (tester) async {
      final now = DateTime.now();
      final plan = KhatmahPlan(
        id: 'p1',
        title: 'ختمة اختبار',
        startPage: 1,
        currentPage: 10,
        pagesPerDay: 20,
        createdAt: now,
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

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.textDirection, TextDirection.ltr);
      expect(field.textAlign, TextAlign.center);
      expect(field.decoration?.isDense, isFalse);

      await tester.enterText(find.byType(TextField), '15');
      await tester.pump();
      expect(find.text('15'), findsOneWidget);
    });
  });
}
