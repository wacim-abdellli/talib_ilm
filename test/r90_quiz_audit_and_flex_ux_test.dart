import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/islamic_quiz_catalog.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_progress_service.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/fan_quiz_levels_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/islamic_quiz_hub_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/quiz_session_page.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/custom_quiz_builder_sheet.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/quiz_lesson_explanation_card.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/quiz_option_tile.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/quiz_question_navigator_sheet.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';

import 'golden/golden_test_helper.dart';

Widget _wrapTestApp(
  Widget child, {
  bool isDark = false,
  double textScale = 1.0,
  Size size = const Size(390, 844),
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
        child: child,
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('R90 Audit — Full Quiz Bank Integrity & Balance', () {
    testWidgets(
      'all 11 sciences pass structure, Arabic content, reference & balance checks',
      (tester) async {
        await tester.runAsync(() async {
          QuizDumpService.instance.clear();
          await QuizDumpService.instance.loadDump();
        });

        final founoun = IslamicQuizCatalog.founoun;
        expect(founoun.length, 11);
        expect(IslamicQuizCatalog.totalQuestionsCount, greaterThanOrEqualTo(1470));

        final singularVerseRe = RegExp(r'\b([3-9]|10)\s+آية\b');

        for (final fan in founoun) {
          final indexCounts = [0, 0, 0, 0];
          int fanQuestionCount = 0;

          for (final level in fan.levels) {
            for (final q in level.questions) {
              fanQuestionCount++;
              expect(q.options.length, 4, reason: 'Bad option count in ${q.id}');
              expect(
                q.correctIndex,
                inInclusiveRange(0, 3),
                reason: 'Bad correctIndex in ${q.id}',
              );

              final trimmed = q.options.map((o) => o.trim()).toList();
              for (final opt in trimmed) {
                expect(
                  opt.length,
                  greaterThanOrEqualTo(2),
                  reason: '1-char/empty option "$opt" in ${q.id}',
                );
              }
              expect(
                trimmed.toSet().length,
                4,
                reason: 'Duplicate options in ${q.id}: ${q.options}',
              );

              expect(
                q.lesson.trim().length,
                greaterThanOrEqualTo(20),
                reason: 'Short lesson in ${q.id}',
              );
              expect(
                q.evidence.trim().length,
                greaterThanOrEqualTo(10),
                reason: 'Short evidence in ${q.id}',
              );
              expect(
                q.reference.trim().length,
                greaterThanOrEqualTo(5),
                reason: 'Short reference in ${q.id}',
              );

              final combined =
                  '${q.question}\n${q.options.join("\n")}\n${q.lesson}\n${q.evidence}';
              expect(
                combined.contains('قال تعالى: ['),
                isFalse,
                reason: 'Bracketed verse citation in ${q.id}',
              );
              expect(
                singularVerseRe.hasMatch(combined),
                isFalse,
                reason: 'Arabic singular/plural bug (3-10 آية) in ${q.id}',
              );
              expect(
                combined.contains('الحسيب والعظيم ('),
                isFalse,
                reason: 'Wording bug in ${q.id}',
              );
              expect(
                combined.contains('في أي سنة هجرية وقع حدث ('),
                isFalse,
                reason: 'Malformed Seerah template in ${q.id}',
              );
              expect(
                RegExp(r'\{[^}]+\}').hasMatch(combined),
                isFalse,
                reason: 'Raw curly braces in ${q.id}',
              );

              indexCounts[q.correctIndex]++;
            }
          }

          for (int idx = 0; idx < 4; idx++) {
            expect(
              indexCounts[idx],
              greaterThan(0),
              reason: 'Fan ${fan.id} missing correctIndex=$idx',
            );
            expect(
              indexCounts[idx] / fanQuestionCount,
              lessThanOrEqualTo(0.45),
              reason:
                  'Fan ${fan.id} skewed toward correctIndex=$idx ($indexCounts / $fanQuestionCount)',
            );
          }
        }

        // Adab & Azkar Level 1 must specifically avoid positional bias.
        final adab = IslamicQuizCatalog.getFan('adab')!;
        final adabL1 = adab.levels.first;
        final adabL1Indices = adabL1.questions.map((q) => q.correctIndex).toSet();
        expect(adabL1Indices, containsAll([0, 1, 2, 3]));
      },
    );
  });

  group('R90 — Option Shuffling, Mistakes Bank & Active Session Seed', () {
    testWidgets(
      'shuffles options cleanly, tracks Mistakes Bank, and round-trips shuffleSeed',
      (tester) async {
        await tester.runAsync(() async {
          QuizDumpService.instance.clear();
          await QuizDumpService.instance.loadDump();
        });

        final adabQuestions =
            IslamicQuizCatalog.getFan('adab')!.levels.first.questions.take(10).toList();
        final shuffledA = shuffleQuestionOptions(adabQuestions, 101);
        final shuffledB = shuffleQuestionOptions(adabQuestions, 909);

        bool foundIndexDifference = false;
        for (int i = 0; i < adabQuestions.length; i++) {
          final orig = adabQuestions[i];
          final sA = shuffledA[i];
          final sB = shuffledB[i];
          expect(
            sA.options[sA.correctIndex],
            orig.options[orig.correctIndex],
            reason: 'Correct text altered on shuffle for ${orig.id}',
          );
          expect(
            sB.options[sB.correctIndex],
            orig.options[orig.correctIndex],
            reason: 'Correct text altered on seed 909 for ${orig.id}',
          );
          if (sA.correctIndex != sB.correctIndex) {
            foundIndexDifference = true;
          }
        }
        expect(foundIndexDifference, isTrue);

        late QuizProgressService service;
        await tester.runAsync(() async {
          final prefs = await SharedPreferences.getInstance();
          service = QuizProgressService(prefs);

          final adabId = adabQuestions.first.id;
          final aqidahId =
              IslamicQuizCatalog.getFan('aqidah')!.levels.first.questions.first.id;

          await service.recordQuestionOutcome(adabId, isCorrect: false);
          await service.recordQuestionOutcome(aqidahId, isCorrect: false);
          expect(service.getWrongQuestionIds(), containsAll([adabId, aqidahId]));
          expect(service.getWrongQuestions(fanId: 'adab').map((q) => q.id), [adabId]);

          await service.recordQuestionOutcome(adabId, isCorrect: true);
          expect(service.getWrongQuestionIds(), [aqidahId]);
          expect(service.getWrongQuestions(fanId: 'adab'), isEmpty);

          await service.saveActiveSession(
            'adab_l1',
            const QuizActiveSession(
              currentIndex: 2,
              correctAnswers: 1,
              currentStreak: 1,
              maxStreak: 1,
              userAnswers: [0, null, 2, null, null],
              sessionId: 'sess_r90',
              shuffleSeed: 4242,
            ),
          );
          final restored = service.getActiveSession('adab_l1');
          expect(restored, isNotNull);
          expect(restored!.shuffleSeed, 4242);
          expect(restored.userAnswers, [0, null, 2, null, null]);
        });
      },
    );
  });

  group('R90 — Flexible QuizSessionPage Navigation & Question Map', () {
    testWidgets(
      'supports skipping, jumping via خريطة الأسئلة, stepping back, and answering without double count across scales',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.runAsync(() async {
          QuizDumpService.instance.clear();
          await QuizDumpService.instance.loadDump();
        });

        final sampleQuestions =
            IslamicQuizCatalog.getFan('adab')!.levels.first.questions.take(5).toList();
        final q4CorrectText =
            sampleQuestions[3].options[sampleQuestions[3].correctIndex];

        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpWidget(
          _wrapTestApp(
            QuizSessionPage(
              title: 'اختبار مرن',
              subtitle: 'الآداب والأذكار',
              questions: sampleQuestions,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('السؤال 1 من 5'), findsOneWidget);
        expect(find.text('الصواب: 0'), findsOneWidget);

        // Skip Q1 -> Q2
        await tester.tap(
          find.widgetWithText(AppButton, 'تخطي والانتقال للتالي'),
        );
        await tester.pumpAndSettle();
        expect(find.text('السؤال 2 من 5'), findsOneWidget);

        // Open خريطة الأسئلة and jump directly to question 5
        await tester.tap(find.text('السؤال 2 من 5'));
        await tester.pumpAndSettle();
        expect(find.text('خريطة الأسئلة'), findsOneWidget);
        await tester.tap(find.text('5').last);
        await tester.pumpAndSettle();
        expect(find.text('السؤال 5 من 5'), findsOneWidget);

        // Go back to Q4 via السابق
        await tester.tap(find.widgetWithText(AppButton, 'السابق'));
        await tester.pumpAndSettle();
        expect(find.text('السؤال 4 من 5'), findsOneWidget);

        // Tap the exact correct option (accounting for runtime shuffling)
        final tiles = tester
            .widgetList<QuizOptionTile>(find.byType(QuizOptionTile))
            .toList();
        expect(tiles.any((t) => t.text == q4CorrectText), isTrue);
        final correctFinder = find.text(q4CorrectText).first;
        await tester.ensureVisible(correctFinder);
        await tester.pumpAndSettle();
        await tester.tap(correctFinder);
        await tester.pumpAndSettle();

        expect(find.byType(QuizLessonExplanationCard), findsOneWidget);

        // Scroll back to header chip if auto-scroll moved it off-screen
        await tester.scrollUntilVisible(
          find.text('الصواب: 1'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('الصواب: 1'), findsOneWidget);

        // Stepping back to Q3 and tapping skip smartly jumps past answered Q4 to Q5
        await tester.tap(find.widgetWithText(AppButton, 'السابق'));
        await tester.pumpAndSettle();
        expect(find.text('السؤال 3 من 5'), findsOneWidget);
        await tester.tap(
          find.widgetWithText(AppButton, 'تخطي والانتقال للتالي'),
        );
        await tester.pumpAndSettle();
        expect(find.text('السؤال 5 من 5'), findsOneWidget);

        // Returning to Q4 shows it remained answered without double counting
        await tester.tap(find.widgetWithText(AppButton, 'السابق'));
        await tester.pumpAndSettle();
        expect(find.text('السؤال 4 من 5'), findsOneWidget);
        expect(find.text('الصواب: 1'), findsOneWidget);

        // Check textScale 1.5 & 2.0 on the session view without overflow
        for (final scale in [1.5, 2.0]) {
          await tester.pumpWidget(
            _wrapTestApp(
              QuizSessionPage(
                title: 'اختبار مرن',
                subtitle: 'الآداب والأذكار',
                questions: sampleQuestions,
              ),
              textScale: scale,
            ),
          );
          await tester.pumpAndSettle();
          final scaleErr = tester.takeException();
          expect(
            scaleErr,
            isNull,
            reason: 'QuizSessionPage overflowed at scale=$scale: $scaleErr',
          );
        }
      },
    );
  });

  group('R90 — Open-Access Levels & Custom Quiz Builder UX', () {
    testWidgets(
      'FanQuizLevelsPage has zero locks, recommends Level 1, filters stages, and launches Level 3 freely',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.runAsync(() async {
          QuizDumpService.instance.clear();
          await QuizDumpService.instance.loadDump();
        });

        final adab = IslamicQuizCatalog.getFan('adab')!;
        expect(adab.levels.length, greaterThanOrEqualTo(3));

        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpWidget(_wrapTestApp(FanQuizLevelsPage(fan: adab)));
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.lock_rounded), findsNothing);
        expect(find.text('جميع المستويات متاحة بحرية'), findsOneWidget);
        expect(find.text('الموصى به الآن'), findsOneWidget);
        expect(find.text('اختبار سريع (10 أسئلة)'), findsOneWidget);
        expect(find.text('الكل'), findsOneWidget);

        // Tap Level 3 directly on a brand-new profile — no lock!
        final level3Title = adab.levels[2].title;
        await tester.scrollUntilVisible(
          find.text(level3Title),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(level3Title));
        await tester.pumpAndSettle();
        expect(find.byType(QuizSessionPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'IslamicQuizHubPage renders flexible actions & CustomQuizBuilderSheet across Light/Dark & scales',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.runAsync(ensureBundledFontsLoaded);
        await tester.runAsync(() async {
          QuizDumpService.instance.clear();
          await QuizDumpService.instance.loadDump();
          final prefs = await SharedPreferences.getInstance();
          final adabId =
              IslamicQuizCatalog.getFan('adab')!.levels.first.questions.first.id;
          await QuizProgressService(prefs).recordQuestionOutcome(
            adabId,
            isCorrect: false,
          );
        });

        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpWidget(_wrapTestApp(const IslamicQuizHubPage(showAppBar: true)));
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
        await tester.pumpAndSettle();

        expect(find.text('اختبار حر مخصص'), findsOneWidget);
        expect(find.text('مراجعة أخطائي (1)'), findsOneWidget);

        // Both quick action pills must sit side-by-side with equal flex width at 1.0x
        final pillFinder = find.byType(QuizCompactActionPill);
        expect(pillFinder, findsNWidgets(2));
        final customRect = tester.getRect(pillFinder.at(0));
        final mistakesRect = tester.getRect(pillFinder.at(1));
        expect(
          (customRect.top - mistakesRect.top).abs(),
          lessThanOrEqualTo(1.0),
          reason: 'Free test & mistakes buttons must share the same horizontal row',
        );
        expect(
          (customRect.width - mistakesRect.width).abs(),
          lessThanOrEqualTo(1.0),
          reason: 'Side-by-side quick action buttons must share equal width',
        );
        expect(customRect.height, greaterThanOrEqualTo(48.0));
        expect(mistakesRect.height, greaterThanOrEqualTo(48.0));

        // Also verify side-by-side equal flex on 360dp compact width and zero overflow across scales [1.0, 1.5, 2.0]
        for (final size in [const Size(360, 800), const Size(390, 844)]) {
          for (final isDark in [false, true]) {
            for (final scale in [1.0, 1.5, 2.0]) {
              await tester.binding.setSurfaceSize(size);
              await tester.pumpWidget(
                _wrapTestApp(
                  const IslamicQuizHubPage(showAppBar: false),
                  isDark: isDark,
                  textScale: scale,
                  size: size,
                ),
              );
              await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: 'Hub quick actions failed at size=$size isDark=$isDark scale=$scale',
              );
              if (scale == 1.0) {
                final r0 = tester.getRect(find.byType(QuizCompactActionPill).at(0));
                final r1 = tester.getRect(find.byType(QuizCompactActionPill).at(1));
                expect((r0.top - r1.top).abs(), lessThanOrEqualTo(1.0));
                expect((r0.width - r1.width).abs(), lessThanOrEqualTo(1.0));
              }
            }
          }
        }

        // Restore 390x844 with AppBar and open CustomQuizBuilderSheet
        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpWidget(_wrapTestApp(const IslamicQuizHubPage(showAppBar: true)));
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('اختبار حر مخصص'));
        await tester.pumpAndSettle();
        expect(find.byType(CustomQuizBuilderSheet), findsOneWidget);
        expect(find.text('بناء اختبار حر مخصص'), findsOneWidget);
        expect(find.text('جميع الفنون'), findsOneWidget);
        expect(find.text('5 أسئلة'), findsOneWidget);
        expect(find.text('10 أسئلة'), findsOneWidget);
        expect(find.text('20 أسئلة'), findsOneWidget);
        expect(find.textContaining('ابدأ الاختبار الآن'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Verify scaling & Light/Dark themes on CustomQuizBuilderSheet
        for (final isDark in [false, true]) {
          for (final scale in [1.0, 1.5, 2.0]) {
            await tester.pumpWidget(
              _wrapTestApp(
                const Scaffold(body: CustomQuizBuilderSheet()),
                isDark: isDark,
                textScale: scale,
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'CustomQuizBuilderSheet failed at isDark=$isDark scale=$scale',
            );
          }
        }
      },
    );
  });
}
