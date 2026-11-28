import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/adhkar/data/adhkar_models.dart';
import 'package:talib_ilm/features/adhkar/data/adhkar_service.dart';
import 'package:talib_ilm/features/adhkar/presentation/adhkar_category_registry.dart';
import 'package:talib_ilm/features/adhkar/presentation/adhkar_page.dart';
import 'package:talib_ilm/features/adhkar/presentation/widgets/adhkar_search_results_list.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AthkarService().resetCache();
  });

  Widget buildTestablePage({
    Key? pageKey,
    bool isDark = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: isDark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        );
      },
      home: AdhkarPage(key: pageKey),
    );
  }

  Future<void> pumpAdhkarPage(
    WidgetTester tester, {
    Key? pageKey,
    bool isDark = false,
    double textScale = 1.0,
  }) async {
    await tester.runAsync(() => AthkarService().loadCatalog());
    await tester.pumpWidget(
      buildTestablePage(pageKey: pageKey, isDark: isDark, textScale: textScale),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('Adhkar Priority Tiering & Discovery Tests', () {
    test(
      'partitionByTier promotes daily core in Tier 1 and preserves all 28 categories',
      () async {
        final catalog = await AthkarService().loadCatalog();
        final sections = AdhkarCategoryRegistry.partitionByTier(catalog);

        expect(sections.length, equals(5));
        expect(sections.first.spec.tier, equals(AdhkarPriorityTier.dailyCore));
        expect(sections.first.spec.isPrimaryGrid, isTrue);
        expect(
          sections.first.categories.map((c) => c.id).toList(),
          equals(const [
            'morning',
            'evening',
            'after_prayer',
            'sleeping',
            'tasbeeh',
            'istighfar',
          ]),
        );

        final flattenedIds = sections
            .expand((section) => section.categories.map((c) => c.id))
            .toList();
        expect(flattenedIds.length, equals(catalog.categories.length));
        expect(flattenedIds.toSet().length, equals(catalog.categories.length));

        final extendedCatalog = AthkarCatalog(
          categories: [
            ...catalog.categories,
            const AthkarCategoryData(
              id: 'custom_extra',
              title: 'باب إضافي',
              subtitle: 'اختبار',
              items: [],
            ),
          ],
        );
        final extendedSections =
            AdhkarCategoryRegistry.partitionByTier(extendedCatalog);
        expect(
          extendedSections.last.categories.any((c) => c.id == 'custom_extra'),
          isTrue,
        );
      },
    );

    test(
      'AdhkarSearchIndex normalizes Arabic letters and ranks matching categories first',
      () async {
        final catalog = await AthkarService().loadCatalog();
        final index = AdhkarSearchIndex();

        final prayerRes = index.search(catalog, 'صلاه');
        expect(prayerRes.matchingCategories, isNotEmpty);
        expect(prayerRes.matchingItems, isNotEmpty);

        final ranks = prayerRes.matchingCategories
            .map((c) => AdhkarCategoryRegistry.priorityRank(c.id))
            .toList();
        final sortedRanks = [...ranks]..sort();
        expect(ranks, equals(sortedRanks));

        final travelRes = index.search(catalog, 'السفر');
        expect(
          travelRes.matchingCategories.any((c) => c.id == 'travel'),
          isTrue,
        );
        expect(travelRes.matchingItems, isNotEmpty);

        final distressRes = index.search(catalog, 'الكرب');
        expect(
          distressRes.matchingCategories.any((c) => c.id == 'distress_relief'),
          isTrue,
        );
      },
    );

    testWidgets(
      'AdhkarPage renders tiered sections cleanly at scales 1.0, 1.5, and 2.0 in light & dark themes',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final errors = <FlutterErrorDetails>[];
        final originalOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
          originalOnError?.call(details);
        };
        addTearDown(() => FlutterError.onError = originalOnError);

        for (final isDark in [false, true]) {
          for (final scale in [1.0, 1.5, 2.0]) {
            errors.clear();
            await pumpAdhkarPage(
              tester,
              pageKey: ValueKey('adhkar_page_${isDark}_$scale'),
              isDark: isDark,
              textScale: scale,
            );

            expect(
              find.byKey(const ValueKey('adhkar_inline_search_field')),
              findsOneWidget,
            );
            expect(find.text('بعد الصلاة'), findsAtLeastNWidgets(1));
            expect(find.text('الكرب والهم'), findsAtLeastNWidgets(1));

            final scrollable = find.byType(Scrollable).last;
            await tester.scrollUntilVisible(
              find.text('الأوراد اليومية الأكثر استخداماً'),
              220,
              scrollable: scrollable,
            );
            await tester.pump(const Duration(milliseconds: 300));
            expect(find.text('الأوراد اليومية الأكثر استخداماً'), findsOneWidget);

            if (!isDark && scale == 1.0) {
              for (final header in const [
                'أذكار الصلاة والمسجد',
                'الحفظ والكرب والرقية',
                'أحوال اليوم والآداب',
                'جوامع الدعاء والمناسبات',
              ]) {
                await tester.scrollUntilVisible(
                  find.text(header),
                  320,
                  scrollable: scrollable,
                );
                await tester.pump(const Duration(milliseconds: 300));
                expect(find.text(header), findsOneWidget);
              }
            }

            expect(
              errors,
              isEmpty,
              reason: 'Unexpected FlutterError at isDark=$isDark scale=$scale',
            );
          }
        }
      },
    );

    testWidgets(
      'Inline search displays matching categories and clearing restores tiered catalog',
      (tester) async {
        await pumpAdhkarPage(tester);

        await tester.enterText(
          find.byKey(const ValueKey('adhkar_inline_search_field')),
          'السفر',
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('الأبواب المطابقة'), findsOneWidget);
        expect(find.text('أذكار السفر والتنقل'), findsAtLeastNWidgets(1));

        await tester.tap(find.byTooltip('مسح البحث'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('الأبواب المطابقة'), findsNothing);
        expect(find.text('الأوراد اليومية الأكثر استخداماً'), findsOneWidget);
      },
    );

    testWidgets(
      'Pre-populated recent category IDs display Recent strip above Tier 1',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'adhkar_recent_category_ids': ['travel', 'tasbeeh'],
        });

        await pumpAdhkarPage(tester);

        expect(find.text('الأخيرة'), findsOneWidget);
        expect(find.text('أذكار السفر والتنقل'), findsAtLeastNWidgets(1));
        expect(
          find.text('التسبيح والتحميد وفضائل الذكر'),
          findsAtLeastNWidgets(1),
        );
      },
    );
  });
}
