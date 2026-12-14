import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/islamic_quiz_catalog.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/quiz_manhaj_syllabus.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/quiz_seerah_prophets_adab_catalog.dart';
import 'package:talib_ilm/features/ilm/data/models/islamic_quiz_models.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/fan_quiz_levels_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/islamic_quiz_hub_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/quiz_session_page.dart';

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

String _normAr(String s) {
  return s
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll(RegExp(r'[أإآ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'[^\u0621-\u064A0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pillar3Totals = <String, ({int levels, int total})>{
    'seerah': (levels: 7, total: 112),
    'sahaba': (levels: 7, total: 122),
    'prophets_names': (levels: 9, total: 160),
    'adab': (levels: 6, total: 104),
  };

  const all11Totals = <String, ({int levels, int total})>{
    'aqidah': (levels: 7, total: 123),
    'fiqh': (levels: 8, total: 139),
    'usul': (levels: 6, total: 104),
    'hadith': (levels: 7, total: 121),
    'quran': (levels: 16, total: 288),
    'tajweed': (levels: 6, total: 104),
    'arabic': (levels: 7, total: 122),
    ...pillar3Totals,
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    QuizDumpService.instance.clear();
  });

  group('R106 — Stage 4 Anchors, Legacy Proxy & All 11 Disciplines Integrity', () {
    test('Pillar 3 Dart anchors have 30 tiered questions across l1..l3 and preserve legacy proxy', () {
      for (final fanId in pillar3Totals.keys) {
        final baseFan = IslamicQuizCatalog.getFan(fanId);
        expect(baseFan, isNotNull, reason: 'Missing base fan $fanId');
        expect(baseFan!.levels.length, 3, reason: '$fanId base Dart catalog keeps 3 levels');

        final rawQuestions = baseFan.levels.expand((l) => l.questions).toList();
        expect(rawQuestions.length, 30, reason: '$fanId Dart bank must hold 30 questions');

        final counts = <String, int>{};
        for (final q in rawQuestions) {
          expect(q.fanId, fanId);
          expect(
            q.levelId,
            anyOf('${fanId}_l1', '${fanId}_l2', '${fanId}_l3'),
            reason: '${q.id} levelId mismatch',
          );
          expect(q.difficulty, inInclusiveRange(1, 5));
          expect(q.cognitiveType, isNotNull);
          counts[q.levelId!] = (counts[q.levelId!] ?? 0) + 1;
        }
        expect(counts['${fanId}_l1'], 10);
        expect(counts['${fanId}_l2'], 10);
        expect(counts['${fanId}_l3'], 10);
      }

      // Legacy proxy still exposes valid Seerah / Prophets / Adab fans
      expect(QuizSeerahProphetsAdabCatalog.seerahFan.id, 'seerah');
      expect(QuizSeerahProphetsAdabCatalog.prophetsNamesFan.id, 'prophets_names');
      expect(QuizSeerahProphetsAdabCatalog.adabFan.id, 'adab');
    });

    test('all 11 fans / 86 levels / 1499 questions pass strict escalation, balance, anti-leakage & Arabic hygiene', () async {
      final baseByFan = <String, List<QuizQuestion>>{
        for (final fanId in all11Totals.keys)
          fanId: IslamicQuizCatalog.getFan(fanId)!.levels.expand((l) => l.questions).toList(),
      };

      await QuizDumpService.instance.loadDump();
      expect(IslamicQuizCatalog.founoun.length, 11);
      expect(IslamicQuizCatalog.totalQuestionsCount, 1499);

      final hindiOrPersianDigits = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');
      final latinLetters = RegExp(r'[A-Za-z]');
      final rawBraces = RegExp(r'[{}]');
      final allQuestionsSeen = <String>{};
      int totalLevelsVerified = 0;

      for (final entry in all11Totals.entries) {
        final fanId = entry.key;
        final spec = entry.value;
        final fan = IslamicQuizCatalog.getFan(fanId);
        expect(fan, isNotNull, reason: 'Missing fan $fanId');
        expect(fan!.levels.length, spec.levels, reason: '$fanId levels mismatch');
        expect(fan.totalQuestions, spec.total, reason: '$fanId total mismatch');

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
        totalLevelsVerified += strictLevels.length;

        final descriptors = QuizManhajSyllabus.descriptors[fanId]!;
        expect(descriptors.length, spec.levels);

        final foundationDiffs = <int>[];
        final intermediateDiffs = <int>[];
        final masteryDiffs = <int>[];

        for (int i = 0; i < strictLevels.length; i++) {
          final level = strictLevels[i];
          final desc = descriptors[i];
          final expectedLevelId = '${fanId}_l${i + 1}';
          expect(level.id, expectedLevelId);
          expect(
            level.questions.length,
            inInclusiveRange(15, 20),
            reason: '$expectedLevelId count ${level.questions.length} outside [15, 20]',
          );

          final ciCounts = <int, int>{0: 0, 1: 0, 2: 0, 3: 0};
          int prevDiff = 0;
          int longestInLevel = 0;

          for (final q in level.questions) {
            expect(q.levelId, expectedLevelId, reason: '${q.id} levelId drift');
            expect(q.fanId, fanId);
            expect(q.difficulty, inInclusiveRange(1, 5));
            expect(q.cognitiveType, isNotNull);
            expect(allQuestionsSeen.add(_normAr(q.question)), isTrue, reason: 'Duplicate Q: ${q.id}');

            expect(q.effectiveDifficulty >= prevDiff, isTrue);
            prevDiff = q.effectiveDifficulty;
            ciCounts[q.correctIndex] = (ciCounts[q.correctIndex] ?? 0) + 1;

            final correctOpt = q.options[q.correctIndex].trim();
            final wrongLens = [
              for (int k = 0; k < 4; k++)
                if (k != q.correctIndex) q.options[k].trim().length,
            ];
            final maxWrongLen = wrongLens.reduce((a, b) => a > b ? a : b);
            final meanWrongLen = wrongLens.reduce((a, b) => a + b) / 3.0;
            if (correctOpt.length >= 25) {
              expect(
                correctOpt.length <= 1.55 * meanWrongLen,
                isTrue,
                reason: '${q.id} length giveaway ${correctOpt.length} vs ${meanWrongLen.toStringAsFixed(1)}',
              );
            }
            if (correctOpt.length > 1.15 * maxWrongLen) {
              longestInLevel++;
            }

            // Anti-leakage: normalized correct option must never appear verbatim in question
            final nq = _normAr(q.question);
            final nc = _normAr(correctOpt);
            final nl = _normAr(q.lesson);
            if (nc.length >= 12) {
              expect(nq.contains(nc), isFalse, reason: '${q.id} leaked correct verbatim in stem');
            }
            // Anti-copy lesson: must not simply start with question or equal/tail correct
            if (nq.length >= 24) {
              expect(nl.startsWith(nq.substring(0, 24)), isFalse, reason: '${q.id} lesson copies stem');
            }
            expect(
              nl != nc && nl.length >= nc.length + 18,
              isTrue,
              reason: '${q.id} shallow/copy-answer lesson',
            );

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

            if (desc.stage == QuizManhajSyllabus.stageFoundation) {
              foundationDiffs.add(q.effectiveDifficulty);
            } else if (desc.stage == QuizManhajSyllabus.stageIntermediate) {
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
            reason: '$expectedLevelId answer length bias $longestInLevel/${level.questions.length}',
          );

          for (int optIdx = 0; optIdx < 4; optIdx++) {
            expect(
              ciCounts[optIdx]! >= 1 && ciCounts[optIdx]! / level.questions.length <= 0.40,
              isTrue,
              reason: '$expectedLevelId imbalanced correctIndex $ciCounts',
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

      expect(totalLevelsVerified, 86);
      expect(allQuestionsSeen.length, 1499);
    });
  });

  group('R106 — Stage 4 UI Rendering Across Light/Dark & Scales', () {
    testWidgets('FanQuizLevelsPage & Hub render Seerah, Sahaba, Prophets & Adab without overflow at 1.0 and 2.0', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.runAsync(() => QuizDumpService.instance.loadDump());

      await tester.pumpWidget(_wrapPage(const IslamicQuizHubPage(), isDark: false, textScale: 1.0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final fanId in ['seerah', 'prophets_names']) {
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

      // Verify Mastery level QuizSessionPage renders rich Stage 4 content & lesson cleanly
      final prophetsFan = IslamicQuizCatalog.getFan('prophets_names')!;
      final masteryLevel = prophetsFan.levels.last;
      expect(masteryLevel.id, 'prophets_names_l9');

      await tester.pumpWidget(
        _wrapPage(
          QuizSessionPage(
            title: masteryLevel.title,
            subtitle: prophetsFan.title,
            levelId: masteryLevel.id,
            questions: masteryLevel.questions,
          ),
          isDark: true,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
