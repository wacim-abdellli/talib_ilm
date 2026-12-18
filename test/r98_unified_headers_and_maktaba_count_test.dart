import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_palette.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/asset_service.dart';
import 'package:talib_ilm/features/adhkar/presentation/widgets/adhkar_header.dart';
import 'package:talib_ilm/features/home/presentation/widgets/home_header.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/turath_catalog.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/presentation/ilm_page.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_header.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_library_filter_sheet.dart';
import 'package:talib_ilm/features/more/presentation/widgets/more_page_header.dart';
import 'package:talib_ilm/features/prayer/presentation/widgets/prayer_header.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';
import 'package:talib_ilm/shared/widgets/app_page_header.dart';
import 'package:talib_ilm/shared/widgets/nav_bar.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('R98 — Exact Book Count Transparency (216 Root + 41 Shuruh = 257; + 18 Mutun = 275)', () {
    testWidgets(
        'Maktaba shows 216 كتاباً (+41 شرحاً) by default and toggles to 257 كتاباً with Shuruh included',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        await QuizDumpService.instance.loadDump();
        await AssetService.loadMutunProgram();
      });

      final totalTurath = TurathCatalog.books.length;
      final rootTurath =
          TurathCatalog.books.where((b) => b.parentBookId == null).length;
      final shuruhTurath = totalTurath - rootTurath;
      expect(totalTurath, 257);
      expect(rootTurath, 216);
      expect(shuruhTurath, 41);

      await tester.pumpWidget(
        _wrapTestApp(const IlmPage(), wrapInScaffold: false),
      );
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      // IlmHeader displays 18 + 257 = 275
      expect(find.text('275'), findsOneWidget);

      await tester.tap(find.text('المكتبة'));
      await tester.pumpAndSettle();

      // Default grouped view transparently explains both numbers
      expect(
        find.text('الكل · 216 كتاباً (+41 شرحاً)'),
        findsOneWidget,
      );

      // Opening filter sheet lets users include standalone Shuruh -> 257
      await tester.tap(find.text('تصفية'));
      await tester.pumpAndSettle();
      expect(find.byType(IlmLibraryFilterSheet), findsOneWidget);
      expect(find.text('تضمين الشروح (41)'), findsOneWidget);

      await tester.tap(find.text('تضمين الشروح (41)'));
      await tester.pumpAndSettle();

      expect(find.text('عرض 257 كتاباً'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(IlmLibraryFilterSheet),
          matching: find.ancestor(
            of: find.text('عرض 257 كتاباً'),
            matching: find.byType(AppButton),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(IlmLibraryFilterSheet), findsNothing);
      expect(find.text('الكل · 257 كتاباً'), findsOneWidget);
    });
  });

  group('R98 — Unified 5-Tab Page Headers Across All Widths, Scales & Themes', () {
    testWidgets(
        'All 5 headers share AppHeaderBadge & AppHeaderTitleBlock and survive [320, 360, 390, 412] x [0.85, 1.0, 1.5, 2.0] x Light/Dark',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final headers = <({String name, Widget Function() builder})>[
        (
          name: 'HomeHeader',
          builder: () => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: HomeHeader(
                  city: 'مكة المكرمة',
                  greeting: 'أصبحنا وأصبح الملك لله',
                  greetingSubtitle: 'حيّاك الله في رياض العلم والخير',
                  currentDate: DateTime(2026, 12, 14),
                ),
              ),
        ),
        (
          name: 'PrayerHeader',
          builder: () => PrayerHeader(
                city: 'الجزائر العاصمة',
                gregorianDate: '14/12/2026',
                onOpenLocationSettings: () {},
                onOpenPrayerSettings: () {},
                onOpenQibla: () {},
              ),
        ),
        (
          name: 'IlmHeader',
          builder: () => IlmHeader(
                dailyMicrocopy: 'العلم صيد والكتابة قيد',
                totalBooksCount: 275,
                completedBooksCount: 4,
                onStatsTap: () {},
                onDownloadsTap: () {},
              ),
        ),
        (
          name: 'AdhkarHeader',
          builder: () => AdhkarHeader(
                streak: 6,
                selectedCategory: 'all',
                onSelectCategory: (_) {},
                onNotifications: () {},
                onSearch: (_) {},
              ),
        ),
        (
          name: 'MorePageHeader',
          builder: () => MorePageHeader(
                streak: 6,
                minutesToday: 18,
                onThemeLongPress: () {},
              ),
        ),
      ];

      for (final h in headers) {
        for (final width in [320.0, 360.0, 390.0, 412.0]) {
          for (final scale in [0.85, 1.0, 1.5, 2.0]) {
            for (final isDark in [false, true]) {
              final surface = Size(width, 844);
              await tester.binding.setSurfaceSize(surface);
              await tester.pumpWidget(
                _wrapTestApp(
                  SingleChildScrollView(child: h.builder()),
                  isDark: isDark,
                  textScale: scale,
                  size: surface,
                ),
              );
              await tester.pump();

              expect(
                tester.takeException(),
                isNull,
                reason: '${h.name} overflowed at w=$width s=$scale dark=$isDark',
              );
              expect(
                find.byType(AppHeaderBadge),
                findsOneWidget,
                reason: '${h.name} must render unified AppHeaderBadge',
              );
              expect(
                find.byType(AppHeaderTitleBlock),
                findsOneWidget,
                reason: '${h.name} must render unified AppHeaderTitleBlock',
              );
            }
          }
        }
      }
    });

    testWidgets(
        'HomeHeader removes Search & Bookmark icons cleanly and uses compact tonal AppHeaderMetaChips; NavBar toggles dual-state icons cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      int selectedIndex = 1;
      await tester.pumpWidget(
        _wrapTestApp(
          StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(20),
                  child: HomeHeader(
                    city: 'مكة المكرمة',
                    greeting: 'طاب يومك بذكر الله',
                    currentDate: DateTime(2026, 12, 14, 9, 0),
                  ),
                ),
                bottomNavigationBar: NavBar(
                  currentIndex: selectedIndex,
                  onTap: (idx) => setState(() => selectedIndex = idx),
                  items: const [
                    NavBarItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'الرئيسية',
                    ),
                    NavBarItem(
                      icon: Icons.mosque_outlined,
                      activeIcon: Icons.mosque_rounded,
                      label: 'الصلاة',
                    ),
                    NavBarItem(
                      icon: Icons.auto_stories_outlined,
                      activeIcon: Icons.auto_stories_rounded,
                      label: 'العلم',
                    ),
                    NavBarItem(
                      icon: Icons.spa_outlined,
                      activeIcon: Icons.spa_rounded,
                      label: 'الأذكار',
                    ),
                    NavBarItem(
                      icon: Icons.grid_view_outlined,
                      activeIcon: Icons.grid_view_rounded,
                      label: 'المزيد',
                    ),
                  ],
                ),
              );
            },
          ),
          wrapInScaffold: false,
        ),
      );
      await tester.pumpAndSettle();

      // HomeHeader must not contain Search or Bookmark icons; renders unified 2-part strip + live period pill
      expect(find.byIcon(Icons.search_rounded), findsNothing);
      expect(find.byIcon(Icons.bookmark_border_rounded), findsNothing);
      expect(find.byType(AppLocationDateStrip), findsOneWidget);
      expect(find.byType(AppHeaderPillChip), findsOneWidget);
      expect(find.text('الصباح'), findsOneWidget);
      expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
      expect(find.textContaining('هـ'), findsOneWidget);

      // Active Prayer tab shows filled mosque icon; inactive Home shows outlined icon
      expect(find.byIcon(Icons.mosque_rounded), findsOneWidget);
      expect(find.byIcon(Icons.mosque_outlined), findsNothing);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      expect(find.byIcon(Icons.home_rounded), findsNothing);

      // Switching to Ilm updates activeIcon cleanly
      await tester.tap(find.text('العلم'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.auto_stories_rounded), findsOneWidget);
      expect(find.byIcon(Icons.mosque_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Header badges (40dp) and action icons (20dp) remain compact across tabs while keeping 48dp interactive tap targets',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrapTestApp(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: HomeHeader(
                  city: 'مكة المكرمة',
                  greeting: 'أصبحنا وأصبح الملك لله',
                  currentDate: DateTime(2026, 12, 14),
                ),
              ),
              PrayerHeader(
                city: 'الجزائر العاصمة',
                gregorianDate: '14/12/2026',
                onOpenLocationSettings: () {},
                onOpenPrayerSettings: () {},
                onOpenQibla: () {},
              ),
              IlmHeader(
                dailyMicrocopy: 'العلم صيد والكتابة قيد',
                totalBooksCount: 275,
                completedBooksCount: 4,
                onStatsTap: () {},
                onDownloadsTap: () {},
              ),
              AdhkarHeader(
                streak: 6,
                selectedCategory: 'all',
                onSelectCategory: (_) {},
                onNotifications: () {},
                showSearchButton: true,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Static Prayer/Ilm/Adhkar AppHeaderBadges are compact 40x40dp visual squares.
      final badges = tester.widgetList<AppHeaderBadge>(find.byType(AppHeaderBadge)).toList();
      expect(badges.length, 4);
      final homeBadgeBox = tester.getSize(find.byType(AppHeaderBadge).at(0));
      expect(homeBadgeBox.width, greaterThanOrEqualTo(AppSize.tap));
      expect(homeBadgeBox.height, greaterThanOrEqualTo(AppSize.tap));

      final homeVisualTile = tester.getSize(
        find.descendant(
          of: find.byType(AppHeaderBadge).at(0),
          matching: find.byType(Container),
        ).first,
      );
      expect(homeVisualTile.width, AppSize.headerBadge);
      expect(homeVisualTile.height, AppSize.headerBadge);

      for (var i = 1; i < 4; i++) {
        final featureBadgeSize = tester.getSize(find.byType(AppHeaderBadge).at(i));
        expect(featureBadgeSize.width, AppSize.headerBadge);
        expect(featureBadgeSize.height, AppSize.headerBadge);
      }

      expect(find.byType(AppHeaderContainer), findsNWidgets(3));
      expect(find.byType(AppLocationDateStrip), findsNWidgets(2));

      // Remaining AppHeaderIconActions (Ilm 1 + Adhkar 2 = 3) render 20dp glyphs inside >= 48dp hit targets.
      final actions = find.byType(AppHeaderIconAction);
      final actionCount = tester.widgetList(actions).length;
      expect(actionCount, 3);
      for (var i = 0; i < actionCount; i++) {
        final target = actions.at(i);
        final tapSize = tester.getSize(target);
        expect(tapSize.width, greaterThanOrEqualTo(AppSize.tap));
        expect(tapSize.height, greaterThanOrEqualTo(AppSize.tap));
        final icon = tester.widget<Icon>(
          find.descendant(of: target, matching: find.byType(Icon)).first,
        );
        expect(icon.size, AppIcon.md);
      }

      // Pill chips keep compact 36dp visual height while clickable Home, Prayer & Ilm pills retain 48dp tap height.
      final homePillHitSize = tester.getSize(find.byType(AppHeaderPillChip).at(0));
      expect(homePillHitSize.height, greaterThanOrEqualTo(AppSize.tap));
      final prayerPillHitSize = tester.getSize(find.byType(AppHeaderPillChip).at(1));
      expect(prayerPillHitSize.height, greaterThanOrEqualTo(AppSize.tap));
      final ilmPillHitSize = tester.getSize(find.byType(AppHeaderPillChip).at(2));
      expect(ilmPillHitSize.height, greaterThanOrEqualTo(AppSize.tap));
      final adhkarPillSize = tester.getSize(find.byType(AppHeaderPillChip).at(3));
      expect(adhkarPillSize.height, lessThan(AppSize.tap));
      expect(tester.takeException(), isNull);
    });
  });
}
