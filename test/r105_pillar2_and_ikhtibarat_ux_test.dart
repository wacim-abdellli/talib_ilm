import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/islamic_quiz_catalog.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/quiz_manhaj_syllabus.dart';
import 'package:talib_ilm/features/ilm/data/models/islamic_quiz_models.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_progress_service.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/fan_quiz_levels_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/islamic_quiz_hub_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/quiz_result_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/quiz_session_page.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/custom_quiz_builder_sheet.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/ilm_quiz_banner_card.dart';

Widget _wrapPage(
  Widget child, {
  bool isDark = false,
  double textScale = 1.0,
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
        size: const Size(390, 844),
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
  TestWidgetsFlutterBinding.ensureInitialized();

  const expectedTotals = <String, ({int levels, int total})>{
    'quran': (levels: 16, total: 288),
    'tajweed': (levels: 6, total: 104),
    'arabic': (levels: 7, total: 122),
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    QuizDumpService.instance.clear();
  });

  group('R105 — Pillar 2 Pre-Dump Anchors & Post-Dump Curriculum', () {
    test('each Pillar 2 Dart catalog preserves 30 base questions across l1..l3 with metadata', () {
      for (final fanId in expectedTotals.keys) {
        final baseFan = IslamicQuizCatalog.getFan(fanId);
        expect(baseFan, isNotNull, reason: 'Missing base fan $fanId');
        expect(baseFan!.levels.length, 3, reason: '$fanId base Dart catalog keeps 3 levels');
        final rawQuestions = baseFan.levels.expand((l) => l.questions).toList();
        expect(
          rawQuestions.length,
          30,
          reason: '$fanId Dart anchor bank must preserve 30 questions',
        );
        final counts = <String, int>{};
        for (final q in rawQuestions) {
          expect(q.fanId, fanId, reason: '${q.id} must declare fanId');
          expect(
            q.levelId,
            anyOf('${fanId}_l1', '${fanId}_l2', '${fanId}_l3'),
            reason: '${q.id} must declare Dart anchor levelId',
          );
          expect(q.difficulty, inInclusiveRange(1, 5));
          expect(q.cognitiveType, isNotNull);
          counts[q.levelId!] = (counts[q.levelId!] ?? 0) + 1;
        }
        expect(counts['${fanId}_l1'], 10);
        expect(counts['${fanId}_l2'], 10);
        expect(counts['${fanId}_l3'], 10);
      }
    });

    test('post-dump Pillar 2 fans enforce strict routing, escalation, balanced lengths, and clean Arabic', () async {
      final baseByFan = <String, List<QuizQuestion>>{
        for (final fanId in expectedTotals.keys)
          fanId: IslamicQuizCatalog.getFan(fanId)!.levels.expand((l) => l.questions).toList(),
      };

      await QuizDumpService.instance.loadDump();
      expect(IslamicQuizCatalog.totalQuestionsCount, greaterThanOrEqualTo(1479));

      final hindiOrPersianDigits = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');
      final latinLetters = RegExp(r'[A-Za-z]');
      final rawBraces = RegExp(r'[{}]');

      for (final entry in expectedTotals.entries) {
        final fanId = entry.key;
        final spec = entry.value;
        final fan = IslamicQuizCatalog.getFan(fanId);
        expect(fan, isNotNull, reason: 'Missing fan $fanId');
        expect(fan!.levels.length, spec.levels, reason: '$fanId level count');
        expect(fan.totalQuestions, spec.total, reason: '$fanId total questions');

        final mergedPool = [
          ...baseByFan[fanId]!,
          ...QuizDumpService.instance.getQuestionsForFan(fanId),
        ];
        expect(mergedPool.length, spec.total);

        final strictLevels = QuizManhajSyllabus.partitionQuestionsIntoManhajLevels(
          fanId: fanId,
          allQuestions: mergedPool,
        );
        expect(strictLevels.length, spec.levels);

        final foundationDiffs = <int>[];
        final intermediateDiffs = <int>[];
        final masteryDiffs = <int>[];

        for (int i = 0; i < strictLevels.length; i++) {
          final level = strictLevels[i];
          final expectedLevelId = '${fanId}_l${i + 1}';
          expect(level.id, expectedLevelId);
          expect(
            level.questions.length,
            inInclusiveRange(15, 20),
            reason: '$expectedLevelId size ${level.questions.length} out of 15..20',
          );

          final ciCounts = <int, int>{0: 0, 1: 0, 2: 0, 3: 0};
          int prevDiff = 0;
          int longestInLevel = 0;
          for (final q in level.questions) {
            expect(q.levelId, expectedLevelId, reason: '${q.id} drifted levelId');
            expect(q.fanId, fanId);
            expect(q.difficulty, inInclusiveRange(1, 5));
            expect(q.cognitiveType, isNotNull);

            expect(q.effectiveDifficulty >= prevDiff, isTrue);
            prevDiff = q.effectiveDifficulty;

            ciCounts[q.correctIndex] = (ciCounts[q.correctIndex] ?? 0) + 1;

            final correctLen = q.options[q.correctIndex].trim().length;
            final wrongLens = [
              for (int k = 0; k < 4; k++)
                if (k != q.correctIndex) q.options[k].trim().length,
            ];
            final maxWrongLen = wrongLens.reduce((a, b) => a > b ? a : b);
            final meanWrongLen = wrongLens.reduce((a, b) => a + b) / 3.0;
            if (correctLen >= 25) {
              expect(
                correctLen <= 1.55 * meanWrongLen,
                isTrue,
                reason: '${q.id} correct=$correctLen exceeds 1.55*mean=$meanWrongLen',
              );
            }
            if (correctLen > 1.15 * maxWrongLen) {
              longestInLevel++;
            }

            for (final textField in [
              q.question,
              ...q.options,
              q.lesson,
              q.evidence,
              q.reference,
            ]) {
              expect(hindiOrPersianDigits.hasMatch(textField), isFalse, reason: q.id);
              expect(latinLetters.hasMatch(textField), isFalse, reason: q.id);
              expect(rawBraces.hasMatch(textField), isFalse, reason: q.id);
            }

            if (level.difficultyTier <= 2) {
              foundationDiffs.add(q.effectiveDifficulty);
            } else if (level.difficultyTier == 3) {
              intermediateDiffs.add(q.effectiveDifficulty);
            } else {
              expect(
                q.effectiveDifficulty >= 3,
                isTrue,
                reason: '$expectedLevelId mastery question ${q.id} dropped <= 2',
              );
              masteryDiffs.add(q.effectiveDifficulty);
            }
          }

          expect(
            longestInLevel / level.questions.length,
            lessThanOrEqualTo(0.35),
            reason: '$expectedLevelId longest rate too high: $longestInLevel/${level.questions.length}',
          );

          for (int optIdx = 0; optIdx < 4; optIdx++) {
            expect(
              ciCounts[optIdx]! >= 1 && ciCounts[optIdx]! / level.questions.length <= 0.40,
              isTrue,
              reason: '$expectedLevelId unbalanced option $optIdx: $ciCounts',
            );
          }
        }

        double avg(List<int> xs) => xs.reduce((a, b) => a + b) / xs.length;
        final fAvg = avg(foundationDiffs);
        final iAvg = avg(intermediateDiffs);
        final mAvg = avg(masteryDiffs);

        expect(fAvg, lessThanOrEqualTo(2.40), reason: '$fanId Foundation avg $fAvg');
        expect(iAvg, greaterThan(fAvg), reason: '$fanId Intermediate $iAvg vs $fAvg');
        expect(mAvg, greaterThanOrEqualTo(4.10), reason: '$fanId Mastery avg $mAvg');
        expect(mAvg, greaterThan(iAvg), reason: '$fanId Mastery $mAvg vs $iAvg');
      }
    });
  });

  group('R105 — Calm Scholar Ikhtibarat UI/UX Verification', () {
    testWidgets('IslamicQuizHubPage renders cleanly in Light 1.0 and Dark 1.5/2.0 & filters cleanly', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.runAsync(() => QuizDumpService.instance.loadDump());

      await tester.pumpWidget(_wrapPage(const IslamicQuizHubPage(), isDark: false, textScale: 1.0));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('تقدم الإتقان المنهجي'), findsOneWidget);

      await tester.tap(find.text('القرآن والتجويد'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(find.text('القرآن الكريم وعلومه'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -220));
      await tester.pumpAndSettle();
      expect(find.text('علم التجويد وأحكام التلاوة'), findsOneWidget);

      for (final scale in [1.5, 2.0]) {
        await tester.pumpWidget(_wrapPage(const IslamicQuizHubPage(), isDark: true, textScale: scale));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Hub overflow at scale $scale');
      }
    });

    testWidgets('IlmQuizBannerCard displays dynamic level count for multi-level fan', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.runAsync(() => QuizDumpService.instance.loadDump());

      await tester.pumpWidget(
        _wrapPage(
          const Scaffold(body: IlmQuizBannerCard(currentCategory: 'quran')),
          isDark: false,
          textScale: 1.5,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('16 مستويات متدرجة'), findsOneWidget);
      expect(find.textContaining('3 مستويات'), findsNothing);
    });

    testWidgets('FanQuizLevelsPage for Quran & Tajweed renders without overflow at 1.0 and 2.0', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.runAsync(() => QuizDumpService.instance.loadDump());

      for (final fanId in ['quran', 'tajweed']) {
        final fan = IslamicQuizCatalog.getFan(fanId)!;
        for (final scale in [1.0, 2.0]) {
          await tester.pumpWidget(
            _wrapPage(
              FanQuizLevelsPage(fan: fan),
              isDark: scale > 1.0,
              textScale: scale,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$fanId levels failed at scale $scale');
        }
      }
    });

    testWidgets('QuizSessionPage removes duplicate navigator icon & shows icon-based streak cleanly', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.runAsync(() => QuizDumpService.instance.loadDump());

      final arabicFan = IslamicQuizCatalog.getFan('arabic')!;
      final level = arabicFan.levels.first;

      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          _wrapPage(
            QuizSessionPage(
              title: level.title,
              subtitle: arabicFan.title,
              levelId: level.id,
              questions: level.questions,
            ),
            isDark: scale > 1.0,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'Session overflow at scale $scale');
        expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
        expect(find.textContaining('🔥'), findsNothing);
      }
    });

    testWidgets('CustomQuizBuilderSheet pins Start CTA without overflow at 1.0 and 2.0', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.runAsync(() => QuizDumpService.instance.loadDump());

      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          _wrapPage(
            const Scaffold(body: CustomQuizBuilderSheet()),
            isDark: scale > 1.0,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'Sheet overflow at scale $scale');
        expect(find.textContaining('ابدأ الاختبار الآن'), findsOneWidget);
      }
    });

    testWidgets('QuizResultPage replaces emoji scaling with Calm Scholar icon halo at 1.0 and 2.0', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.runAsync(() => QuizDumpService.instance.loadDump());

      final tajweedFan = IslamicQuizCatalog.getFan('tajweed')!;
      final firstLevel = tajweedFan.levels.first;
      final questions = firstLevel.questions.take(4).toList();
      final answers = [for (final q in questions) q.correctIndex];

      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          _wrapPage(
            QuizResultPage(
              title: firstLevel.title,
              subtitle: tajweedFan.title,
              levelId: firstLevel.id,
              questions: questions,
              userAnswers: answers,
              correctCount: 4,
              maxStreak: 4,
              recordResult: const QuizRecordResult(
                earnedXp: 90,
                earnedStars: 3,
                isNewHighScore: true,
                newlyUnlockedNextLevel: false,
                scorePercentage: 100.0,
                hasPassed: true,
              ),
            ),
            isDark: scale > 1.0,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'Result overflow at scale $scale');
        expect(find.byIcon(Icons.workspace_premium_rounded), findsOneWidget);
        expect(find.textContaining('🎉'), findsNothing);
        expect(find.textContaining('📖'), findsNothing);
      }
    });
  });
}
