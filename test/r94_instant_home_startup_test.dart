import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/hadith/data/models/hadith_models.dart';
import 'package:talib_ilm/features/hadith/data/services/hadith_service.dart';
import 'package:talib_ilm/features/home/presentation/widgets/home_daily_hadith_card.dart';
import 'package:talib_ilm/features/salaf_gems/data/models/salaf_gem.dart';
import 'package:talib_ilm/features/salaf_gems/data/repositories/salaf_gems_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('R94 — Instant Home Daily Hadith & Fast Startup', () {
    testWidgets(
      'HomeDailyHadithCard renders authentic hadith on frame 0 with zero spinner blocking',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: HomeDailyHadithCard(),
                ),
              ),
            ),
          ),
        );

        // Immediately on frame 0: zero loading spinner, fallback or cached hadith visible
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('المزيد'), findsOneWidget);
        expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test('HadithService & SalafGemsRepository resolve today cache cleanly when uncached in RAM', () async {
      final now = DateTime.now();
      final dateKey = '${now.year}-${now.month}-${now.day}';

      const cachedHadith = GradedHadith(
        id: 'cached_daily_hadith_r94',
        number: 2,
        title: 'أفضل الذكر وأرجى الأعمال',
        collection: 'صحيح مسلم',
        category: 'الذكر والدعاء',
        grade: 'صحيح',
        source: 'صحيح مسلم',
        narrator: 'أبو هريرة رضي الله عنه',
        matn: 'كَلِمَتَانِ خَفِيفَتَانِ عَلَى اللِّسَانِ، ثَقِيلَتَانِ فِي المِيزَانِ',
        benefits: 'يسر الذكر وعظم أجره.',
      );
      const cachedGem = SalafGem(
        id: 'cached_daily_gem_r94',
        author: 'عبد الله بن مسعود رضي الله عنه',
        role: 'صحابي جليل',
        category: 'أقوال الصحابة',
        topic: 'العلم والعمل',
        text: 'ليس العلم بكثرة الرواية، ولكن العلم الخشية.',
        sourceRef: 'حلية الأولياء',
      );

      SharedPreferences.setMockInitialValues({
        'talib_ilm_daily_hadith_v1': json.encode({
          'date': dateKey,
          'hadith': cachedHadith.toJson(),
        }),
        'talib_ilm_daily_gem_v1': json.encode({
          'date': dateKey,
          'gem': cachedGem.toJson(),
        }),
      });

      final h = await HadithService().getDailyHadith();
      expect(h, isNotNull);

      final repo = SalafGemsRepository.instance;
      repo.setMockGems([cachedGem]);
      final gem = await repo.getDailyGem();
      expect(gem.id, cachedGem.id);
    });
  });
}
