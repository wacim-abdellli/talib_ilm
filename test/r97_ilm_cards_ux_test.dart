import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/asset_service.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/mutun_audio_catalog.dart';
import 'package:talib_ilm/features/ilm/data/models/book_progress_model.dart';
import 'package:talib_ilm/features/ilm/data/models/mutun_models.dart';
import 'package:talib_ilm/features/ilm/data/models/shamela_models.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/presentation/ilm_page.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_library_filter_sheet.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_library_pillar_view.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_mutn_card.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/shamela_book_card.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';

Widget _wrapRtlTestApp(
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('R97 — AppButton Intrinsic vs Full Width', () {
    testWidgets(
        'fullWidth: false hugs content width while preserving >= 48dp hit target',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrapRtlTestApp(
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppButton(
                  label: 'حفظ',
                  onPressed: () {},
                ),
                const SizedBox(height: 12),
                Wrap(
                  children: [
                    AppButton(
                      label: 'قراءة',
                      icon: Icons.menu_book_rounded,
                      size: AppButtonSize.sm,
                      fullWidth: false,
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fullSize = tester.getSize(find.widgetWithText(AppButton, 'حفظ'));
      final compactSize =
          tester.getSize(find.widgetWithText(AppButton, 'قراءة'));

      expect(fullSize.width, greaterThanOrEqualTo(340));
      expect(compactSize.width, lessThan(160));
      expect(compactSize.height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    });
  });

  group('R97 — Single-Row Inline Actions on IlmMutnCard & ShamelaBookCard', () {
    testWidgets(
        'IlmMutnCard keeps قراءة المتن and استماع inline on one row and avoids redundant level badge when grouped',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final audioBookId = MutunAudioCatalog.entries.keys.firstWhere(
        (k) => !k.startsWith('shamela_'),
      );
      final book = IlmBook(
        id: audioBookId,
        title: 'الأصول الثلاثة وأدلتها',
        author: 'محمد بن عبد الوهاب',
        level: 'المستوى الأول',
        subject: 'العقيدة',
        description:
            'رسالة مختصرة مؤصلة في معرفة العبد ربه ودينه ونبيه محمد صلى الله عليه وسلم',
        totalPages: 24,
        shuruh: const [],
      );
      final progress = BookProgress(
        bookId: audioBookId,
        bookTitle: 'الأصول الثلاثة وأدلتها',
        level: 'المستوى الأول',
        currentPage: 12,
        totalPages: 24,
        lastReadDate: DateTime(2026, 12, 14),
        startedDate: DateTime(2026, 12, 1),
        isFavorite: false,
      );

      for (final width in [320.0, 360.0, 390.0, 412.0]) {
        for (final scale in [0.85, 1.0, 1.5, 2.0]) {
          for (final isDark in [false, true]) {
            final surface = Size(width, 844);
            await tester.binding.setSurfaceSize(surface);
            await tester.pumpWidget(
              _wrapRtlTestApp(
                SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: IlmMutnCard(
                      book: book,
                      progress: progress,
                      showLevelBadge: false,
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

            expect(tester.takeException(), isNull);
            expect(find.text('المستوى الأول'), findsNothing);

            if (scale <= 1.0 && width >= 390.0) {
              final cardRect = tester.getRect(find.byType(IlmMutnCard));
              final readBtn =
                  tester.getRect(find.widgetWithText(AppButton, 'قراءة المتن'));
              final listenBtn = tester.getRect(
                find.ancestor(
                  of: find.textContaining('استماع'),
                  matching: find.byType(AppButton),
                ),
              );
              expect(readBtn.width, lessThan(cardRect.width * 0.70));
              expect(listenBtn.width, lessThan(cardRect.width * 0.70));
              if (scale == 0.85 && width >= 412.0) {
                expect((readBtn.center.dy - listenBtn.center.dy).abs(),
                    lessThan(4.0));
              }
            }
          }
        }
      }
    });

    testWidgets(
        'ShamelaBookCard places قراءة and تحميل on the same row without duplicated محفوظ/دون إنترنت tags',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const book = ShamelaBook(
        id: 12169,
        title: 'أصول الإيمان في ضوء الكتاب والسنة',
        author: 'نخبة من العلماء (إشراف: صالح بن عبد العزيز آل الشيخ)',
        authorDeath: 'علماء معاصرون',
        category: 'العقيدة والتوحيد',
        categoryId: 1,
        level: 1,
        totalPages: 215,
        description:
            'بيان شامل وميسر لأركان الإيمان الستة ومسائل التوحيد والعقيدة الإسلامية',
      );

      for (final width in [320.0, 360.0, 390.0, 412.0]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          for (final isDark in [false, true]) {
            final surface = Size(width, 844);
            await tester.binding.setSurfaceSize(surface);
            await tester.pumpWidget(
              _wrapRtlTestApp(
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

            expect(tester.takeException(), isNull);
            expect(find.textContaining('215 صفحة'), findsOneWidget);

            if (scale == 1.0 && width >= 360.0) {
              final cardRect = tester.getRect(find.byType(ShamelaBookCard));
              final readBtn =
                  tester.getRect(find.widgetWithText(AppButton, 'قراءة'));
              final downloadBtn = tester.getRect(find.text('تحميل'));
              expect(readBtn.width, lessThan(cardRect.width * 0.45));
              expect((readBtn.center.dy - downloadBtn.center.dy).abs(),
                  lessThan(4.0));
            }
          }
        }
      }

      // Active download progress state shows inline percentage without stacked loading boxes
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _wrapRtlTestApp(
          Padding(
            padding: const EdgeInsets.all(16),
            child: ShamelaBookCard(
              book: book,
              isDownloaded: false,
              downloadProgress: 0.45,
              onOpen: () {},
              onDownload: () {},
              onOpenShuruh: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('45%'), findsOneWidget);
      expect(find.text('قراءة'), findsOneWidget);
      expect(find.text('تحميل'), findsNothing);
      expect(find.text('دون إنترنت'), findsNothing);
    });
  });

  group('R97 — Calm Ilm Library Filter Sheet & Uncluttered Navigation', () {
    testWidgets(
        'IlmLibraryPillarView hides second filter row and opens IlmLibraryFilterSheet cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        await QuizDumpService.instance.loadDump();
        await AssetService.loadMutunProgram();
      });

      await tester.pumpWidget(
        _wrapRtlTestApp(
          const IlmPage(),
          wrapInScaffold: false,
        ),
      );
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('المكتبة'));
      await tester.pumpAndSettle();

      expect(find.byType(IlmLibraryPillarView), findsOneWidget);
      // Permanent bulky level strip is no longer permanently stacked above books
      expect(find.text('جميع المستويات'), findsNothing);
      expect(find.text('تصفية'), findsOneWidget);

      // Open filter sheet and choose تأصيلي level
      await tester.tap(find.text('تصفية'));
      await tester.pumpAndSettle();

      expect(find.byType(IlmLibraryFilterSheet), findsOneWidget);
      expect(find.text('تصفية كتب المكتبة'), findsOneWidget);
      expect(find.text('تأصيلي'), findsOneWidget);

      await tester.tap(find.text('تأصيلي'));
      await tester.pumpAndSettle();

      // Dismiss sheet via action button
      await tester.tap(
        find.descendant(
          of: find.byType(IlmLibraryFilterSheet),
          matching: find.ancestor(
            of: find.textContaining('عرض '),
            matching: find.byType(AppButton),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(IlmLibraryFilterSheet), findsNothing);
      expect(find.text('تصفية (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
