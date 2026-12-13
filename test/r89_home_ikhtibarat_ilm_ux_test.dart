import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/asset_service.dart';
import 'package:talib_ilm/features/home/presentation/widgets/home_quick_actions.dart';
import 'package:talib_ilm/features/home/presentation/widgets/quick_action_button.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/islamic_quiz_catalog.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_progress_service.dart';
import 'package:talib_ilm/features/ilm/presentation/ilm_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/islamic_quiz_hub_page.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_mutun_pillar_view.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_library_pillar_view.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_pillar_bar.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/quiz_fan_card.dart';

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

void _mockConnectivityChannel() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (_) async => ['wifi'],
  );
  messenger.setMockStreamHandler(
    const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
    MockStreamHandler.inline(onListen: (_, _) {}),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _mockConnectivityChannel();
  });

  group('HomeQuickActions — 5 Tiles + الاختبارات', () {
    testWidgets(
      'renders all 5 quick actions, taps الاختبارات, and meets >= 48dp tap size',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.binding.setSurfaceSize(const Size(390, 844));

        bool openedQuizzes = false;
        await tester.pumpWidget(
          _wrapTestApp(
            Padding(
              padding: const EdgeInsets.all(16),
              child: HomeQuickActions(
                onOpenQuran: () {},
                onOpenIlm: () {},
                onOpenQuizzes: () => openedQuizzes = true,
                onOpenAdhkar: () {},
                onOpenQibla: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final label in ['القرآن', 'العلم', 'الاختبارات', 'الأذكار', 'القبلة']) {
          expect(find.text(label), findsOneWidget);
        }

        final tileButtons = find.byType(QuickActionButton);
        expect(tileButtons, findsNWidgets(5));
        for (int i = 0; i < 5; i++) {
          final box = tester.getSize(tileButtons.at(i));
          expect(box.width, greaterThanOrEqualTo(48.0));
          expect(box.height, greaterThanOrEqualTo(48.0));
        }

        await tester.tap(find.text('الاختبارات'));
        await tester.pumpAndSettle();
        expect(openedQuizzes, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'survives widths [320, 360, 390, 412] x scales [1.0, 1.5, 2.0] x Light/Dark',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        for (final width in [320.0, 360.0, 390.0, 412.0]) {
          for (final scale in [1.0, 1.5, 2.0]) {
            for (final isDark in [false, true]) {
              final surface = Size(width, 844);
              await tester.binding.setSurfaceSize(surface);
              await tester.pumpWidget(
                _wrapTestApp(
                  SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: HomeQuickActions(
                        onOpenQuran: () {},
                        onOpenIlm: () {},
                        onOpenQuizzes: () {},
                        onOpenAdhkar: () {},
                        onOpenQibla: () {},
                      ),
                    ),
                  ),
                  isDark: isDark,
                  textScale: scale,
                  size: surface,
                ),
              );
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: 'Failed at width=$width scale=$scale isDark=$isDark',
              );
            }
          }
        }
      },
    );
  });

  group('IlmPillarBar — 3-Pillar Navigation', () {
    testWidgets(
      'switches between المتون / المكتبة / الاختبارات and scales cleanly',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        IlmPillar current = IlmPillar.mutun;

        await tester.binding.setSurfaceSize(const Size(360, 800));
        await tester.pumpWidget(
          _wrapTestApp(
            StatefulBuilder(
              builder: (context, setState) {
                return IlmPillarBar(
                  selectedPillar: current,
                  onPillarChanged: (p) => setState(() => current = p),
                );
              },
            ),
            size: const Size(360, 800),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('المتون'), findsOneWidget);
        expect(find.text('المكتبة'), findsOneWidget);
        expect(find.text('الاختبارات'), findsOneWidget);

        await tester.tap(find.text('المكتبة'));
        await tester.pumpAndSettle();
        expect(current, IlmPillar.library);

        await tester.tap(find.text('الاختبارات'));
        await tester.pumpAndSettle();
        expect(current, IlmPillar.quizzes);

        for (final width in [320.0, 360.0]) {
          for (final scale in [1.0, 1.5, 2.0]) {
            for (final isDark in [false, true]) {
              final surface = Size(width, 800);
              await tester.binding.setSurfaceSize(surface);
              await tester.pumpWidget(
                _wrapTestApp(
                  IlmPillarBar(
                    selectedPillar: IlmPillar.mutun,
                    onPillarChanged: (_) {},
                  ),
                  isDark: isDark,
                  textScale: scale,
                  size: surface,
                ),
              );
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: 'IlmPillarBar overflow at w=$width s=$scale dark=$isDark',
              );
            }
          }
        }
      },
    );
  });

  group('IlmPage — Unified 3-Pillar Structure & Filters', () {
    testWidgets(
      'starts on المتون, switches cleanly to المكتبة (with contextual sub-filters) and الاختبارات',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.binding.setSurfaceSize(const Size(390, 844));

        await tester.runAsync(() async {
          await QuizDumpService.instance.loadDump();
          await AssetService.loadMutunProgram();
        });

        await tester.pumpWidget(
          _wrapTestApp(
            const IlmPage(),
            wrapInScaffold: false,
          ),
        );
        await tester.runAsync(
          () => Future.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(IlmMutunPillarView), findsOneWidget);
        expect(find.text('منهاج متون طالب العلم'), findsOneWidget);
        expect(find.text('ابحث في الكتب والمتون...'), findsOneWidget);

        // Switch to المكتبة pillar
        await tester.tap(find.text('المكتبة'));
        await tester.pumpAndSettle();

        expect(find.byType(IlmLibraryPillarView), findsOneWidget);
        expect(find.text('ابحث في الكتب والمتون...'), findsOneWidget);
        // Sub-filters are hidden on 'الكل'
        expect(find.text('حنبلي'), findsNothing);
        expect(find.text('كتب السنة'), findsNothing);

        // Selecting الفقه وأصوله reveals school sub-filters contextually
        await tester.ensureVisible(find.text('الفقه وأصوله'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('الفقه وأصوله'));
        await tester.pumpAndSettle();
        expect(find.text('حنبلي'), findsOneWidget);
        expect(find.text('شافعي'), findsOneWidget);
        expect(find.text('اختبار الفن'), findsOneWidget);

        // Switch to الاختبارات pillar inside Ilm
        await tester.tap(find.text('الاختبارات'));
        await tester.pumpAndSettle();
        expect(find.byType(IslamicQuizHubPage), findsOneWidget);
        expect(find.text('التحدي اليومي السريع'), findsOneWidget);
        expect(find.text('ابحث في الكتب والمتون...'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('IslamicQuizHubPage — Arabic UX, Grouping & Resume Card', () {
    testWidgets(
      'displays Arabic نقاط, grouped filters, smart resume card, and scales [1.0, 1.5, 2.0] cleanly',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.runAsync(() async {
          await QuizDumpService.instance.loadDump();
          final prefs = await SharedPreferences.getInstance();
          final firstFan = IslamicQuizCatalog.founoun.first;
          final firstLevel = firstFan.levels.first;
          await QuizProgressService(prefs).saveActiveSession(
            firstLevel.id,
            const QuizActiveSession(
              currentIndex: 2,
              correctAnswers: 2,
              currentStreak: 2,
              maxStreak: 2,
              userAnswers: [0, 1],
            ),
          );
        });

        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpWidget(
          _wrapTestApp(
            const IslamicQuizHubPage(showAppBar: true),
            wrapInScaffold: false,
          ),
        );
        await tester.runAsync(
          () => Future.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(find.text('الاختبارات العلمية'), findsOneWidget);
        expect(find.text('متابعة الاختبار المتوقف'), findsOneWidget);
        expect(find.textContaining('XP'), findsNothing);
        expect(find.text('+50 نقطة'), findsOneWidget);
        expect(find.byType(QuizFanCard), findsWidgets);

        // Filter to القرآن والتجويد (2 fans: quran + tajweed)
        final quranTitle = IslamicQuizCatalog.getFan('quran')!.title;
        final tajweedTitle = IslamicQuizCatalog.getFan('tajweed')!.title;
        final aqidahTitle = IslamicQuizCatalog.getFan('aqidah')!.title;

        await tester.tap(find.text('القرآن والتجويد'));
        await tester.pumpAndSettle();
        expect(find.text(aqidahTitle), findsNothing);
        expect(find.text(quranTitle), findsOneWidget);
        final hubListScrollable = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first;
        await tester.scrollUntilVisible(
          find.text(tajweedTitle),
          200,
          scrollable: hubListScrollable,
        );
        expect(find.text(tajweedTitle), findsOneWidget);

        // Scroll back to top and reset to الكل
        await tester.scrollUntilVisible(
          find.text('الكل'),
          -200,
          scrollable: hubListScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('الكل'));
        await tester.pumpAndSettle();

        for (final showAppBar in [true, false]) {
          for (final isDark in [false, true]) {
            for (final scale in [1.0, 1.5, 2.0]) {
              await tester.pumpWidget(
                _wrapTestApp(
                  IslamicQuizHubPage(showAppBar: showAppBar),
                  isDark: isDark,
                  textScale: scale,
                  wrapInScaffold: !showAppBar,
                ),
              );
              await tester.runAsync(
                () => Future.delayed(const Duration(milliseconds: 20)),
              );
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason:
                    'IslamicQuizHubPage failed showAppBar=$showAppBar isDark=$isDark scale=$scale',
              );
            }
          }
        }
      },
    );
  });
}
