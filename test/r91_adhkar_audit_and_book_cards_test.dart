import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/adhkar/data/adhkar_models.dart';
import 'package:talib_ilm/features/adhkar/data/adhkar_service.dart';
import 'package:talib_ilm/features/adhkar/presentation/adhkar_category_registry.dart';
import 'package:talib_ilm/features/adhkar/presentation/adhkar_page.dart';
import 'package:talib_ilm/features/adhkar/presentation/widgets/adhkar_contextual_hero.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/mutun_audio_catalog.dart';
import 'package:talib_ilm/features/ilm/data/models/book_progress_model.dart';
import 'package:talib_ilm/features/ilm/data/models/mutun_models.dart';
import 'package:talib_ilm/features/ilm/data/models/shamela_models.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_mutn_card.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/shamela_book_card.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';

Widget _wrapTestApp(
  Widget child, {
  bool isDark = false,
  double textScale = 1.0,
  Size size = const Size(390, 844),
  bool wrapInScaffold = true,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: isDark ? AppTheme.darkTheme : AppTheme.lightTheme,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
        padding: const EdgeInsets.only(top: 44, bottom: 34),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: wrapInScaffold ? Scaffold(body: child) : child,
      ),
    ),
  );
}

String _normalizeArabic(String s) {
  return s
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640\u06D6-\u06ED]'), '')
      .replaceAll(RegExp(r'[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[^\u0621-\u064A0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('R91 Audit — Clean Azkar Content, Targets & 4 New Sections', () {
    test('verifies all 32 categories, zero duplicates, clean text & Sunnah targets', () async {
      final service = AthkarService();
      service.resetCache();
      final catalog = await service.loadCatalog();

      expect(catalog.categories.length, 32);
      final totalItems = catalog.categories.fold<int>(0, (sum, c) => sum + c.items.length);
      expect(totalItems, greaterThanOrEqualTo(370));

      // Sleeping must contain 14 unique non-repeated Azkar
      final sleeping = catalog.byId('sleeping')!;
      expect(sleeping.items.length, 14);
      final targetById = {
        for (final c in catalog.categories)
          for (final it in c.items) it.id: it.target,
      };
      expect(targetById['sleeping_tasbeeh_fatimah'], 100);
      expect(targetById['sleeping_qini_adhabak'], 3);
      expect(targetById['sleeping_nafth_muawwidhat'], 3);
      expect(targetById['sickness_ruqyah_pain'], 7);
      expect(targetById['prayer_sunan_hisn_40'], 3);
      expect(targetById['distress_hisn_19'], 3);

      // New sections exist with authentic items
      for (final newId in const [
        'night_waking_dreams',
        'clothing_adornment',
        'salawat_nabi',
        'marriage_family',
      ]) {
        final cat = catalog.byId(newId);
        expect(cat, isNotNull, reason: 'Missing new section $newId');
        expect(cat!.items.length, greaterThanOrEqualTo(6));
        expect(adhkarCategoryFromId(newId), isNotNull);
      }

      // Check every item across all 32 categories for duplicates, numerals & formatting
      for (final cat in catalog.categories) {
        final seen = <String, String>{};
        for (final it in cat.items) {
          expect(it.arabic.contains('(('), isFalse, reason: '(( in ${cat.id}/${it.id}');
          expect(it.arabic.contains('))'), isFalse, reason: ')) in ${cat.id}/${it.id}');
          for (final field in [it.arabic, it.countDescription, it.fadl, it.source]) {
            expect(
              RegExp(r'[\u0660-\u0669\u06f0-\u06f9]').hasMatch(field),
              isFalse,
              reason: 'Hindi/Persian digit in ${cat.id}/${it.id}',
            );
            expect(
              RegExp(r'[A-Za-z]').hasMatch(field),
              isFalse,
              reason: 'Latin letter in ${cat.id}/${it.id}',
            );
          }

          final normalized = _normalizeArabic(it.arabic);
          expect(
            seen.containsKey(normalized),
            isFalse,
            reason: 'Exact duplicate in ${cat.id}: ${it.id} == ${seen[normalized]}',
          );
          seen[normalized] = it.id;
        }
      }

      // Registry covers every category without drops
      final tiered = AdhkarCategoryRegistry.partitionByTier(catalog);
      final flattened = tiered.expand((s) => s.categories.map((c) => c.id)).toList();
      expect(flattened.length, 32);
      expect(flattened.toSet().length, 32);
    });
  });

  group('R91 UI/UX — AdhkarContextualHero & AdhkarPage Tiers', () {
    testWidgets('AdhkarContextualHero displays live item count cleanly at night across scales',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final catalog = await tester.runAsync(() => AthkarService().loadCatalog());

      for (final isDark in [false, true]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          await tester.binding.setSurfaceSize(const Size(360, 780));
          await tester.pumpWidget(
            _wrapTestApp(
              SingleChildScrollView(
                child: AdhkarContextualHero(
                  catalog: catalog!,
                  currentTime: DateTime(2026, 12, 13, 22, 30),
                  onOpenCategory: (_, _) {},
                ),
              ),
              isDark: isDark,
              textScale: scale,
              size: const Size(360, 780),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('أذكار النوم'), findsOneWidget);
          expect(find.text('14 ذكراً'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('AdhkarPage shows tier counts, subtitles & new sections without overflow',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        _wrapTestApp(
          const AdhkarPage(),
          wrapInScaffold: false,
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('6 أبواب'), findsOneWidget);

      final scrollable = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('الصلاة على النبي ﷺ وفضائلها'),
        320,
        scrollable: scrollable,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('الصلاة على النبي ﷺ وفضائلها'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('R91 UI/UX — Compact ShamelaBookCard & IlmMutnCard', () {
    testWidgets('ShamelaBookCard renders compactly across widths, scales [1.0, 1.5, 2.0] & themes',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // Parent book that has commentaries (e.g., 12169 كتاب التوحيد or 1694) & audio if any
      const book = ShamelaBook(
        id: 12169,
        title: 'كتاب التوحيد الذي هو حق الله على العبيد',
        author: 'محمد بن عبد الوهاب',
        authorDeath: '1206 هـ',
        category: 'العقيدة',
        categoryId: 1,
        level: 1,
        totalPages: 120,
        description: 'متن مؤصل في توحيد العبادة وأبوابه المستمدة من الكتاب والسنة',
      );

      for (final width in [320.0, 390.0]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          for (final isDark in [false, true]) {
            final surface = Size(width, 844);
            await tester.binding.setSurfaceSize(surface);
            await tester.pumpWidget(
              _wrapTestApp(
                SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ShamelaBookCard(
                      book: book,
                      isDownloaded: false,
                      downloadProgress: null,
                      onOpen: () {},
                      onDownload: () {},
                      onOpenShuruh: (_, _) {},
                    ),
                  ),
                ),
                isDark: isDark,
                textScale: scale,
                size: surface,
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('قراءة'), findsOneWidget);
            expect(find.text('تحميل'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      }

      // Check >= 48dp tap target height on AppButton and download chip
      final readBtnSize = tester.getSize(find.widgetWithText(AppButton, 'قراءة'));
      expect(readBtnSize.height, greaterThanOrEqualTo(48.0));
    });

    testWidgets('IlmMutnCard renders compactly with audio reciter & progress across scales & themes',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final audioBookId = MutunAudioCatalog.entries.keys.firstWhere(
        (k) => !k.startsWith('shamela_'),
      );
      final mutn = IlmBook(
        id: audioBookId,
        title: 'الأصول الثلاثة وأدلتها',
        author: 'محمد بن عبد الوهاب',
        level: 'المستوى الأول',
        subject: 'العقيدة',
        description: 'رسالة مختصرة مؤصلة في معرفة العبد ربه ودينه ونبيه ﷺ',
        totalPages: 24,
        shuruh: const [],
      );
      final progress = BookProgress(
        bookId: audioBookId,
        bookTitle: 'الأصول الثلاثة وأدلتها',
        level: 'المستوى الأول',
        currentPage: 12,
        totalPages: 24,
        lastReadDate: DateTime(2026, 12, 13),
        startedDate: DateTime(2026, 12, 1),
        isFavorite: true,
      );

      for (final width in [320.0, 390.0]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          for (final isDark in [false, true]) {
            final surface = Size(width, 844);
            await tester.binding.setSurfaceSize(surface);
            await tester.pumpWidget(
              _wrapTestApp(
                SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: IlmMutnCard(
                      book: mutn,
                      progress: progress,
                      onOpenReader: () {},
                      onToggleFavorite: () {},
                    ),
                  ),
                ),
                isDark: isDark,
                textScale: scale,
                size: surface,
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('قراءة المتن'), findsOneWidget);
            expect(find.textContaining('50% مكتمل'), findsOneWidget);
            expect(find.textContaining('استماع'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      }
    });
  });
}
