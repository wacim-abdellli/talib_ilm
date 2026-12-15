import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/app.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/models/favorite_item.dart';
import 'package:talib_ilm/core/services/asset_service.dart';
import 'package:talib_ilm/core/services/favorites_service.dart';
import 'package:talib_ilm/core/services/foreground_prayer_service.dart';
import 'package:talib_ilm/core/services/ilm_visibility_service.dart';
import 'package:talib_ilm/core/services/notification_router.dart';
import 'package:talib_ilm/core/services/notification_service.dart';
import 'package:talib_ilm/core/services/prayer_schedule_service.dart';
import 'package:talib_ilm/features/adhkar/data/adhkar_service.dart';
import 'package:talib_ilm/features/favorites/presentation/favorites_page.dart';
import 'package:talib_ilm/features/hadith/data/services/hadith_service.dart';
import 'package:talib_ilm/features/home/presentation/home_page.dart';
import 'package:talib_ilm/features/home/presentation/widgets/continue_learning_card.dart';
import 'package:talib_ilm/features/home/presentation/widgets/home_header.dart';
import 'package:talib_ilm/features/home/presentation/widgets/home_quick_actions.dart';
import 'package:talib_ilm/features/ilm/data/services/mutun_audio_service.dart';
import 'package:talib_ilm/features/ilm/presentation/ilm_page.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/book_audio_mini_player.dart';
import 'package:talib_ilm/features/more/presentation/credits_and_licenses_page.dart';
import 'package:talib_ilm/features/more/presentation/more_page.dart';
import 'package:talib_ilm/features/more/presentation/widgets/app_display_mode_sheet.dart';
import 'package:talib_ilm/features/more/presentation/widgets/more_page_header.dart';
import 'package:talib_ilm/features/salaf_gems/data/repositories/salaf_gems_repository.dart';
import 'package:talib_ilm/features/salaf_gems/presentation/widgets/home_salaf_gem_card.dart';
import 'package:talib_ilm/shared/navigation/app_shell.dart';
import 'package:talib_ilm/shared/widgets/app_drawer.dart';
import 'package:talib_ilm/shared/widgets/app_page_header.dart';
import 'package:talib_ilm/shared/widgets/nav_bar.dart';

Map<String, Object> _seededPrefs({bool compactMode = false}) => {
  'has_shown_notification_onboarding': true,
  'has_prompted_location_first_run': true,
  'manual_location_enabled': true,
  'manual_city': 'مكة المكرمة',
  'manual_lat': 21.4225,
  'manual_lon': 39.8262,
  'last_activity_book': 'bk_adhkar_adab',
  'last_activity_tab': 'mutn',
  'pdf_page:bk_adhkar_adab:mutn:page': 14,
  'pdf_page:bk_adhkar_adab:mutn:total': 60,
  'book_progress': jsonEncode({
    'bk_adhkar_adab': {
      'bookId': 'bk_adhkar_adab',
      'bookTitle': 'الآداب والأذكار',
      'currentPage': 14,
      'totalPages': 60,
      'percent': 23.3,
      'totalLessons': 10,
      'completedLessons': 2,
    },
  }),
  if (compactMode) 'ui_compact_worship_mode_v1': true,
};

Widget _wrapTestApp(
  Widget home, {
  GlobalKey<NavigatorState>? navigatorKey,
  double textScale = 1.0,
}) {
  return MaterialApp(
    navigatorKey: navigatorKey,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Directionality(textDirection: TextDirection.rtl, child: child!),
    ),
    home: home,
  );
}

void _setupPlatformMocks() {
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('dexterous.com/flutter/local_notifications'),
    (call) async {
      if (call.method == 'initialize') return true;
      if (call.method == 'areNotificationsEnabled') return true;
      return null;
    },
  );
  messenger.setMockMethodCallHandler(const MethodChannel('flutter_timezone'), (_) async => 'Asia/Riyadh');
  messenger.setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/connectivity'), (_) async => ['wifi']);
  messenger.setMockStreamHandler(
    const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
    MockStreamHandler.inline(onListen: (_, _) {}),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _setupPlatformMocks();
    SharedPreferences.setMockInitialValues(_seededPrefs());
    ilmVisibilityService.resetForTesting();
    FavoritesService.resetCacheForTesting();
    NotificationRouter.resetStateForTesting();
    NotificationService.resetSharedStateForTesting();
    PrayerScheduleService.resetSharedStateForTesting();
    MutunAudioService().activeBookIdNotifier.value = null;
  });

  tearDown(() {
    ForegroundPrayerService().stop();
    ilmVisibilityService.resetForTesting();
    FavoritesService.resetCacheForTesting();
    MutunAudioService().activeBookIdNotifier.value = null;
  });

  group('R112 — IlmVisibilityService Persistence & Audio Guard', () {
    test('defaults to false, persists toggle non-destructively, and preserves book/favorite data', () async {
      final service = IlmVisibilityService();
      expect(service.isIlmHidden, isFalse);

      var notified = 0;
      service.addListener(() => notified++);

      await service.setIlmHidden(true);
      expect(service.isIlmHidden, isTrue);
      expect(notified, 1);

      final reloaded = IlmVisibilityService();
      await reloaded.load();
      expect(reloaded.isIlmHidden, isTrue);

      await reloaded.setIlmHidden(false);
      expect(reloaded.isIlmHidden, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('last_activity_book'), 'bk_adhkar_adab');
      expect(prefs.getInt('pdf_page:bk_adhkar_adab:mutn:page'), 14);
    });
  });

  group('R112 — MorePage Asymmetric UX + Privacy Trigger & AppDisplayModeSheet', () {
    testWidgets('visible card enables privacy mode easily, hides itself, and restores via header emblem or version long-press', (tester) async {
      await tester.pumpWidget(_wrapTestApp(const MorePage()));
      await tester.pumpAndSettle();

      // User can reach the compact mode option directly under تفضيلات التطبيق, with no diagnostics noise.
      expect(find.text('التشخيص والدعم الفني'), findsNothing);
      final visibleCard = find.text('الوضع المبسط (إخفاء الكتب مؤقتاً)');
      await tester.scrollUntilVisible(visibleCard, 250);
      await tester.pumpAndSettle();
      await tester.tap(visibleCard);
      await tester.pumpAndSettle();

      expect(find.byType(AppDisplayModeSheet), findsOneWidget);
      expect(find.text('تخصيص واجهة التطبيق'), findsOneWidget);
      expect(find.text('طريقة الاستعادة بخصوصية تامة'), findsOneWidget);

      // Enable compact mode inside sheet -> visible entry card vanishes for total privacy.
      await tester.tap(find.descendant(of: find.byType(AppDisplayModeSheet), matching: find.byType(Switch)));
      await tester.pumpAndSettle();

      expect(ilmVisibilityService.isIlmHidden, isTrue);
      expect(find.byType(AppDisplayModeSheet), findsNothing);
      expect(find.text('الوضع المبسط (إخفاء الكتب مؤقتاً)'), findsNothing);
      expect(find.text('بيانات الإسناد ومصادر المحتوى'), findsOneWidget);
      expect(find.text('ذكر الله وطمأنينة القلب 🌿'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('المفضلة والمحفوظات'), -250);
      await tester.pumpAndSettle();
      expect(find.text('موسوعة درر السلف والآثار'), findsNothing);
      expect(find.text('حقيبة المحتوى بدون إنترنت'), findsNothing);
      expect(find.text('إشارات القرآن الكريم، الأذكار، والأحاديث المحفوظة'), findsOneWidget);

      // Restore effortlessly by long-pressing the header emblem badge without scrolling.
      final headerBadge = find.descendant(
        of: find.byType(MorePageHeader),
        matching: find.byType(AppHeaderBadge),
      );
      await tester.longPress(headerBadge);
      await tester.pumpAndSettle();
      expect(find.byType(AppDisplayModeSheet), findsOneWidget);

      await tester.tap(find.descendant(of: find.byType(AppDisplayModeSheet), matching: find.byType(Switch)));
      await tester.pumpAndSettle();

      expect(ilmVisibilityService.isIlmHidden, isFalse);
      expect(find.text('طالب علم • سائر في الطلب 🌿'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('حقيبة المحتوى بدون إنترنت'), 250);
      await tester.pumpAndSettle();
      expect(find.text('حقيبة المحتوى بدون إنترنت'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('موسوعة درر السلف والآثار'), -250);
      await tester.pumpAndSettle();
      expect(find.text('موسوعة درر السلف والآثار'), findsOneWidget);

      // Long-pressing version footer also opens AppDisplayModeSheet cleanly as an alternate gesture.
      final versionFinder = find.text('طالب علم • الإصدار 2.0.0');
      await tester.scrollUntilVisible(versionFinder, 250);
      await tester.pumpAndSettle();
      await tester.longPress(versionFinder);
      await tester.pumpAndSettle();
      expect(find.byType(AppDisplayModeSheet), findsOneWidget);
    });

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('AppDisplayModeSheet renders cleanly at ${scale}x text scale', (tester) async {
        await tester.pumpWidget(_wrapTestApp(const Scaffold(body: AppDisplayModeSheet()), textScale: scale));
        await tester.pumpAndSettle();
        expect(find.text('الوضع المبسط'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('R112 — AppShell 4-Tab / 5-Tab Switching & Routing Invariants', () {
    testWidgets('hides Ilm tab & BookAudioMiniPlayer live, preserves tab indices, and restores cleanly', (tester) async {
      await tester.runAsync(() async {
        await HadithService().getAllHadiths();
        await AthkarService().loadCatalog();
        await AssetService.loadMutunProgram();
        await SalafGemsRepository.instance.getDailyGem();
      });

      await tester.pumpWidget(_wrapTestApp(const AppShell(), navigatorKey: rootNavigatorKey));
      await tester.pump(const Duration(milliseconds: 300));

      // Normal mode shows all 5 NavBar destinations including العلم.
      expect(find.descendant(of: find.byType(NavBar), matching: find.text('العلم')), findsOneWidget);

      // Switch to Ilm tab and simulate active book audio player.
      AppShell.switchTo(null, AppShellTab.ilm);
      MutunAudioService().activeBookIdNotifier.value = 'bk_adhkar_adab';
      await tester.pump(const Duration(milliseconds: 300));
      expect(AppShell.currentTabIndex, AppShellTab.ilm.index);
      expect(find.byType(IlmPage), findsOneWidget);
      expect(find.byType(BookAudioMiniPlayer), findsOneWidget);

      // Enable hidden mode -> redirects off Ilm to Home, unmounts IlmPage & mini player.
      await ilmVisibilityService.setIlmHidden(true);
      await tester.pump(const Duration(milliseconds: 300));

      expect(AppShell.currentTabIndex, AppShellTab.home.index);
      expect(find.descendant(of: find.byType(NavBar), matching: find.text('العلم')), findsNothing);
      expect(find.byType(IlmPage), findsNothing);
      expect(find.byType(BookAudioMiniPlayer), findsNothing);

      // Trying to navigate directly to Ilm tab is blocked while hidden.
      AppShell.switchTo(null, AppShellTab.ilm);
      await tester.pump();
      expect(AppShell.currentTabIndex, AppShellTab.home.index);

      // Adhkar tab logical index 3 still switches accurately in 4-tab NavBar.
      AppShell.switchTo(null, AppShellTab.adhkar);
      await tester.pump(const Duration(milliseconds: 300));
      expect(AppShell.currentTabIndex, AppShellTab.adhkar.index);

      // Tapping المزيد in 4-tab NavBar selects More tab cleanly.
      await tester.tap(find.descendant(of: find.byType(NavBar), matching: find.text('المزيد')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(AppShell.currentTabIndex, AppShellTab.more.index);

      // Restore visibility -> العلم returns cleanly to NavBar.
      await ilmVisibilityService.setIlmHidden(false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.descendant(of: find.byType(NavBar), matching: find.text('العلم')), findsOneWidget);

      // Replace widget tree so AppShell.dispose() cancels startup timers cleanly.
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('R112 — HomePage Last-Read Hiding, Quick Actions Scaling & Leaks', () {
    testWidgets('HomePage hides continue-learning card, العلم, الاختبارات, and SalafGem, then restores all', (tester) async {
      await tester.runAsync(() async {
        await HadithService().getAllHadiths();
        await AthkarService().loadCatalog();
        await AssetService.loadMutunProgram();
        await SalafGemsRepository.instance.getDailyGem();
      });

      await tester.pumpWidget(
        _wrapTestApp(HomePage(currentTime: DateTime(2026, 10, 24, 11, 5))),
      );
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
      await tester.pump(const Duration(milliseconds: 400));

      // Normal state shows Continue Learning, العلم, الاختبارات above the fold and SalafGem below.
      expect(find.text('زاد طالب العلم'), findsOneWidget);
      expect(find.byType(LearningPulseCard), findsOneWidget);
      expect(find.descendant(of: find.byType(HomeQuickActions), matching: find.text('العلم')), findsOneWidget);
      expect(find.descendant(of: find.byType(HomeQuickActions), matching: find.text('الاختبارات')), findsOneWidget);
      await tester.scrollUntilVisible(find.byType(HomeSalafGemCard), 250);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(HomeSalafGemCard), findsOneWidget);

      // Toggle hidden mode ON -> hides all Ilm/Salaf surfaces while keeping Quran/Adhkar/Qibla.
      await ilmVisibilityService.setIlmHidden(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(HomeSalafGemCard), findsNothing);
      await tester.scrollUntilVisible(find.byType(HomeQuickActions), -250);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('زاد طالب العلم'), findsNothing);
      expect(find.byType(LearningPulseCard), findsNothing);
      expect(find.descendant(of: find.byType(HomeQuickActions), matching: find.text('العلم')), findsNothing);
      expect(find.descendant(of: find.byType(HomeQuickActions), matching: find.text('الاختبارات')), findsNothing);
      expect(find.descendant(of: find.byType(HomeQuickActions), matching: find.text('القرآن')), findsOneWidget);
      expect(find.descendant(of: find.byType(HomeQuickActions), matching: find.text('الأذكار')), findsOneWidget);
      expect(find.descendant(of: find.byType(HomeQuickActions), matching: find.text('القبلة')), findsOneWidget);

      // Restore hidden mode OFF -> reloads Continue Learning & all cards cleanly.
      await tester.runAsync(() => ilmVisibilityService.setIlmHidden(false));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.scrollUntilVisible(find.text('زاد طالب العلم'), -250);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('زاد طالب العلم'), findsOneWidget);
      expect(find.byType(LearningPulseCard), findsOneWidget);
      await tester.scrollUntilVisible(find.byType(HomeSalafGemCard), 250);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(HomeSalafGemCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeQuickActions with showIlmActions=false renders cleanly without RangeError at tight widths and 1.0x-2.0x', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final width in [300.0, 390.0]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          await tester.binding.setSurfaceSize(Size(width, 844));
          await tester.pumpWidget(
            _wrapTestApp(
              Scaffold(
                body: HomeQuickActions(
                  onOpenQuran: () {},
                  onOpenIlm: () {},
                  onOpenQuizzes: () {},
                  onOpenAdhkar: () {},
                  onOpenQibla: () {},
                  showIlmActions: false,
                ),
              ),
              textScale: scale,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('القرآن'), findsOneWidget);
          expect(find.text('الأذكار'), findsOneWidget);
          expect(find.text('القبلة'), findsOneWidget);
          expect(find.text('العلم'), findsNothing);
          expect(find.text('الاختبارات'), findsNothing);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('FavoritesPage, AppDrawer, and CreditsAndLicensesPage hide book/Ilm entries cleanly', (tester) async {
      await FavoritesService().add(
        const FavoriteItem(
          type: FavoriteType.book,
          id: 'bk_test',
          title: 'كتاب التوحيد',
          subtitle: 'متن علمي',
        ),
      );
      await FavoritesService().add(
        const FavoriteItem(
          type: FavoriteType.hadith,
          id: 'h_test',
          title: 'إنما الأعمال بالنيات',
          subtitle: 'حديث شريف',
        ),
      );

      await tester.pumpWidget(_wrapTestApp(const FavoritesPage()));
      await tester.pumpAndSettle();
      expect(find.text('إشارات وملاحظات الكتب (0)'), findsOneWidget);
      expect(find.text('كتاب التوحيد'), findsOneWidget);
      expect(find.text('إنما الأعمال بالنيات'), findsOneWidget);

      await ilmVisibilityService.setIlmHidden(true);
      await tester.pumpAndSettle();
      expect(find.textContaining('إشارات وملاحظات الكتب'), findsNothing);
      expect(find.text('كتاب التوحيد'), findsNothing);
      expect(find.text('إنما الأعمال بالنيات'), findsOneWidget);

      // Restore visibility -> saved book favorite comes back untouched.
      await ilmVisibilityService.setIlmHidden(false);
      await tester.pumpAndSettle();
      expect(find.text('كتاب التوحيد'), findsOneWidget);

      // Check AppDrawer and CreditsAndLicensesPage when hidden.
      await ilmVisibilityService.setIlmHidden(true);
      await tester.pumpWidget(_wrapTestApp(const Scaffold(body: AppDrawer(selectedIndex: 0))));
      await tester.pumpAndSettle();
      expect(find.text('طلب العلم'), findsNothing);
      expect(find.text('القرآن الكريم'), findsOneWidget);

      await tester.pumpWidget(_wrapTestApp(const CreditsAndLicensesPage()));
      await tester.pumpAndSettle();
      expect(find.text('تسجيلات المتون العلمية وخزانة التراث الصوتية'), findsNothing);
      expect(find.textContaining('Shamela.ws'), findsNothing);
    });

    testWidgets('cold start with compact mode persisted mounts 4 tabs & hides المتون in HomeHeader info sheet', (tester) async {
      await tester.runAsync(() async {
        await HadithService().getAllHadiths();
        await AthkarService().loadCatalog();
        await AssetService.loadMutunProgram();
        await SalafGemsRepository.instance.getDailyGem();
      });

      SharedPreferences.setMockInitialValues(_seededPrefs(compactMode: true));
      await ilmVisibilityService.load();
      expect(ilmVisibilityService.isIlmHidden, isTrue);

      await tester.pumpWidget(_wrapTestApp(const AppShell(), navigatorKey: rootNavigatorKey));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.descendant(of: find.byType(NavBar), matching: find.text('العلم')), findsNothing);
      expect(find.byType(IlmPage), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());

      await tester.pumpWidget(
        _wrapTestApp(
          Scaffold(
            body: HomeHeader(
              city: 'مكة المكرمة',
              greeting: 'أصبحنا وأصبح الملك لله',
              currentDate: DateTime(2026, 10, 24, 9, 0),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('طالب العلم'));
      await tester.pumpAndSettle();
      expect(find.text('تطبيق إسلامي شامل للقرآن الكريم، الأذكار اليومية، ومواقيت الصلاة.'), findsOneWidget);
      expect(find.textContaining('حفظ المتون'), findsNothing);
    });
  });
}
