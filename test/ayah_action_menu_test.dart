import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/quran/data/services/quran_audio_service.dart';
import 'package:talib_ilm/features/quran/data/services/quran_tafsir_service.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/ayah_action_menu_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/ayah_details_tabs.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildTestApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: child,
          ),
        ),
      ),
    );
  }

  group('AyahActionMenuSheet Tests', () {
    testWidgets(
      'Renders prioritized primary actions and expands secondary study tools cleanly',
      (tester) async {
        final audioService = QuranAudioService();

        await tester.pumpWidget(
          buildTestApp(
            AyahActionMenuSheet(
              surahNumber: 1,
              ayahNumber: 1,
              audioService: audioService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Header info
        expect(find.textContaining('سورة الفاتحة • الآية 1'), findsOneWidget);

        // Prioritized visible actions (no 13-card clutter wall)
        expect(find.text('تفسير الآية'), findsOneWidget);
        expect(find.text('تلاوة مستمرة'), findsOneWidget);
        expect(find.text('استماع للآية'), findsOneWidget);
        expect(find.text('تكرار الآية'), findsOneWidget);
        expect(find.text('موضع قراءة'), findsOneWidget);
        expect(find.text('الفواصل'), findsOneWidget);
        expect(find.text('نسخ'), findsOneWidget);
        expect(find.text('مشاركة'), findsOneWidget);

        // Secondary scholarly tools start collapsed under study drawer
        expect(find.text('أدوات الدراسة والتدبر'), findsOneWidget);
        expect(find.text('معاني الكلمات'), findsNothing);
        expect(find.text('خيارات التلاوة'), findsNothing);

        // Expand secondary tools tray
        await tester.ensureVisible(find.text('أدوات الدراسة والتدبر'));
        await tester.tap(find.text('أدوات الدراسة والتدبر'));
        await tester.pumpAndSettle();

        expect(find.text('معاني الكلمات'), findsOneWidget);
        expect(find.text('المتشابهات والضوابط'), findsOneWidget);
        expect(find.text('أحكام الوقف'), findsOneWidget);
        expect(find.text('تدبر وملاحظات'), findsOneWidget);
        expect(find.text('خيارات التلاوة'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping continuous reading triggers audioService playContinuous',
      (tester) async {
        final audioService = QuranAudioService();

        await tester.pumpWidget(
          buildTestApp(
            AyahActionMenuSheet(
              surahNumber: 1,
              ayahNumber: 2,
              audioService: audioService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('تلاوة مستمرة'));
        await tester.pump();

        expect(audioService.isContinuous, isTrue);
        expect(audioService.repeatModeNotifier.value, AudioRepeatMode.none);
      },
    );
  });

  group('AyahTafsirTabView Scroll & Zoom Tests', () {
    testWidgets('Renders scroll controller and font size zoom stepper', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          AyahTafsirTabView(
            selectedScholar: TafsirScholar.muyassar,
            tafsirText:
                'تفسير تجريبي للآية الكريمة\n\nفقرة ثانية للتوضيح والبيان.',
            loadingTafsir: false,
            onScholarChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify scrollbar and scroll view are present
      expect(find.byType(Scrollbar), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsAtLeastNWidgets(1));

      // Stepper elements: A-, 100%, A+
      expect(find.text('A-'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('A+'), findsOneWidget);

      // Tap A+ to increase zoom
      await tester.tap(find.text('A+'));
      await tester.pumpAndSettle();

      expect(find.text('110%'), findsOneWidget);
    });
  });
}
