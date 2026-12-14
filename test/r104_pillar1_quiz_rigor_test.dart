import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/islamic_quiz_catalog.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/quiz_manhaj_syllabus.dart';
import 'package:talib_ilm/features/ilm/data/models/islamic_quiz_models.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/fan_quiz_levels_page.dart';

Widget _wrapLevelsPage(
  FanQuiz fan, {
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
        child: FanQuizLevelsPage(fan: fan),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const expectedTotals = <String, ({int levels, int total})>{
    'aqidah': (levels: 7, total: 123),
    'fiqh': (levels: 8, total: 139),
    'usul': (levels: 6, total: 104),
    'hadith': (levels: 7, total: 121),
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    QuizDumpService.instance.clear();
  });

  group('R104 — Pillar 1 Pre-Dump Anchors & Post-Dump Curriculum', () {
    test('each Pillar 1 Dart catalog preserves 30 base questions across l1..l3 with metadata', () {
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

    test('post-dump Pillar 1 fans enforce strict routing, calibrated escalation, and textual hygiene', () async {
      final baseByFan = <String, List<QuizQuestion>>{
        for (final fanId in expectedTotals.keys)
          fanId: IslamicQuizCatalog.getFan(fanId)!.levels.expand((l) => l.questions).toList(),
      };

      await QuizDumpService.instance.loadDump();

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
          for (final q in level.questions) {
            expect(q.levelId, expectedLevelId, reason: '${q.id} drifted levelId');
            expect(q.fanId, fanId);
            expect(q.difficulty, inInclusiveRange(1, 5));
            expect(q.cognitiveType, isNotNull);

            // Ascending sort invariant inside each level
            expect(q.effectiveDifficulty >= prevDiff, isTrue);
            prevDiff = q.effectiveDifficulty;

            ciCounts[q.correctIndex] = (ciCounts[q.correctIndex] ?? 0) + 1;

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

  group('R104 — FanQuizLevelsPage UI Verification', () {
    testWidgets('Aqidah levels page renders cleanly in Light mode at 1.0 scale', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.runAsync(() async {
        QuizDumpService.instance.clear();
        await QuizDumpService.instance.loadDump();
      });
      final aqidahFan = IslamicQuizCatalog.getFan('aqidah')!;

      await tester.pumpWidget(_wrapLevelsPage(aqidahFan, isDark: false, textScale: 1.0));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('العقيدة والتوحيد'), findsWidgets);
    });

    testWidgets('Aqidah levels page renders cleanly in Dark mode at 1.5 and 2.0 scales', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.runAsync(() async {
        QuizDumpService.instance.clear();
        await QuizDumpService.instance.loadDump();
      });
      final aqidahFan = IslamicQuizCatalog.getFan('aqidah')!;

      for (final scale in [1.5, 2.0]) {
        await tester.pumpWidget(_wrapLevelsPage(aqidahFan, isDark: true, textScale: scale));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'Scale $scale overflowed');
        expect(find.textContaining('العقيدة والتوحيد'), findsWidgets);
      }
    });
  });
}
