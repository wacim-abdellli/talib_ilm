import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:talib_ilm/app/theme/app_palette.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/hadith/data/models/hadith_models.dart';
import 'package:talib_ilm/features/hadith/presentation/pages/hadith_explorer_page.dart';
import 'package:talib_ilm/features/hadith/presentation/widgets/hadith_card.dart';
import 'package:talib_ilm/features/home/presentation/widgets/home_daily_hadith_card.dart';
import 'package:talib_ilm/features/salaf_gems/data/models/salaf_gem.dart';
import 'package:talib_ilm/features/salaf_gems/data/repositories/salaf_gems_repository.dart';
import 'package:talib_ilm/features/salaf_gems/presentation/salaf_gems_explorer_page.dart';
import 'package:talib_ilm/features/salaf_gems/presentation/widgets/home_salaf_gem_card.dart';
import 'package:talib_ilm/features/salaf_gems/presentation/widgets/salaf_gem_card.dart';
import 'package:talib_ilm/shared/widgets/scholarly_card_chrome.dart';
import 'package:talib_ilm/shared/widgets/shimmer_loading.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sampleHadith = GradedHadith(
    id: 'h_r136_01',
    number: 7,
    title: 'الدين النصيحة',
    collection: 'صحيح مسلم',
    category: 'الأخلاق والآداب',
    grade: 'صحيح',
    source: 'صحيح مسلم (55)',
    narrator: 'تميم الداري رضي الله عنه',
    matn: 'الدِّينُ النَّصِيحَةُ، قُلْنَا: لِمَنْ؟ قَالَ: لِلَّهِ وَلِكِتَابِهِ وَلِرَسُولِهِ وَلِأَئِمَّةِ الْمُسْلِمِينَ وَعَامَّتِهِمْ.',
    benefits: 'عظم شأن النصيحة لله ولكتابه ولرسوله وللمسلمين.',
  );

  const sampleGem = SalafGem(
    id: 'g_r136_01',
    author: 'الحسن البصري رحمه الله',
    role: 'إمام التابعين بالبصرة',
    category: 'درر السلف',
    topic: 'حفظ الوقت',
    text: 'يَا ابْنَ آدَمَ، إِنَّمَا أَنْتَ أَيَّامٌ، كُلَّمَا ذَهَبَ يَوْمٌ ذَهَبَ بَعْضُكَ.',
    sourceRef: 'حلية الأولياء لأبي نعيم (2/ 148)',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SalafGemsRepository.instance.setMockGems([sampleGem]);
    SalafGemsRepository.instance.setMockFavorites({});
  });

  Widget wrap(
    Widget child, {
    required ThemeData theme,
    Size size = const Size(390, 844),
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: theme,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: child,
        ),
      ),
    );
  }

  group('R136 Shimmer Explorer Loading ("Empty Boxes with Lamma")', () {
    testWidgets(
      'HadithExplorerPage renders ShimmerScholarlyExplorer (not CircularProgressIndicator) while loading then crossfades to cards',
      (tester) async {
        final completer = Completer<List<GradedHadith>>();
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
          final delayed = Completer<List<GradedHadith>>();
          await tester.pumpWidget(
            wrap(
              HadithExplorerPage(hadithsLoader: () => delayed.future),
              theme: theme,
            ),
          );
          await tester.pump();

          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(find.byType(ShimmerScholarlyExplorer), findsOneWidget);
          expect(find.byType(ShimmerScholarlyCard), findsAtLeastNWidgets(2));
          expect(find.byType(Shimmer), findsAtLeastNWidgets(1));

          delayed.complete([sampleHadith]);
          await tester.pump();
          await tester.pump(AppMotion.base);

          expect(find.byType(HadithCard), findsOneWidget);
          expect(find.textContaining('الدين النصيحة'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        if (!completer.isCompleted) {
          completer.complete(const []);
        }
      },
    );

    testWidgets(
      'SalafGemsExplorerPage renders ShimmerScholarlyExplorer (not CircularProgressIndicator) while loading then crossfades to cards',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
          final delayed = Completer<List<SalafGem>>();
          await tester.pumpWidget(
            wrap(
              SalafGemsExplorerPage(gemsLoader: () => delayed.future),
              theme: theme,
            ),
          );
          await tester.pump();

          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(find.byType(ShimmerScholarlyExplorer), findsOneWidget);
          expect(find.byType(ShimmerScholarlyCard), findsAtLeastNWidgets(2));
          expect(find.byType(Shimmer), findsAtLeastNWidgets(1));

          delayed.complete([sampleGem]);
          await tester.pump();
          await tester.pump(AppMotion.base);

          expect(find.byType(SalafGemCard), findsOneWidget);
          expect(find.textContaining('الحسن البصري'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('R136 Unified Calm-Scholar Home Cards (Hadith & Salaf Quotes)', () {
    testWidgets(
      'HomeDailyHadithCard & HomeSalafGemCard share identical ScholarlyCardShell/Header/QuoteWell/Footer across Light 1.0x and compact Dark 2.0x with zero overflow',
      (tester) async {
        for (final variant in [
          (size: const Size(390, 844), theme: AppTheme.lightTheme, scale: 1.0),
          (size: const Size(360, 640), theme: AppTheme.darkTheme, scale: 1.5),
          (size: const Size(360, 640), theme: AppTheme.darkTheme, scale: 2.0),
        ]) {
          await tester.binding.setSurfaceSize(variant.size);
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            wrap(
              const Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsetsDirectional.all(AppSpace.lg),
                    child: Column(
                      children: [
                        HomeDailyHadithCard(),
                        SizedBox(height: AppSpace.xl),
                        HomeSalafGemCard(),
                      ],
                    ),
                  ),
                ),
              ),
              theme: variant.theme,
              size: variant.size,
              textScale: variant.scale,
            ),
          );
          await tester.pump();
          await tester.pump(AppMotion.base);

          expect(find.byType(ScholarlyCardShell), findsNWidgets(2));
          expect(find.byType(ScholarlyCardHeader), findsNWidgets(2));
          expect(find.byType(ScholarlyQuoteWell), findsNWidgets(2));
          expect(find.byType(ScholarlyActionFooter), findsNWidgets(2));
          expect(find.text('المزيد'), findsOneWidget);
          expect(find.text('تصفح الموسوعة ←'), findsOneWidget);
          expect(find.byIcon(Icons.refresh_rounded), findsNWidgets(2));
          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'HomeDailyHadithCard expands and collapses benefits smoothly',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          wrap(
            const Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsetsDirectional.all(AppSpace.lg),
                  child: HadithCard(hadith: sampleHadith),
                ),
              ),
            ),
            theme: AppTheme.lightTheme,
          ),
        );
        await tester.pump();

        expect(find.text('عرض الفوائد'), findsOneWidget);
        expect(find.text('الفوائد والدروس المستفادة'), findsNothing);

        await tester.tap(find.text('عرض الفوائد'));
        await tester.pump();
        await tester.pump(AppMotion.base);

        expect(find.text('إخفاء الفوائد'), findsOneWidget);
        expect(find.text('الفوائد والدروس المستفادة'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
