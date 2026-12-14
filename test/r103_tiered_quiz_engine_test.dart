import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/islamic_quiz_catalog.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/quiz_manhaj_syllabus.dart';
import 'package:talib_ilm/features/ilm/data/models/islamic_quiz_models.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/quiz_session_page.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/custom_quiz_builder_sheet.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/fan_quiz_level_card.dart';
import 'package:talib_ilm/features/ilm/presentation/widgets/quiz_question_navigator_sheet.dart';

Widget _wrapTestApp(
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
        child: Scaffold(body: child),
      ),
    ),
  );
}

QuizQuestion _sampleQuestion({
  required String id,
  String? levelId,
  String? fanId,
  int? difficulty,
  String? cognitiveType,
}) {
  return QuizQuestion(
    id: id,
    levelId: levelId,
    fanId: fanId,
    question: 'سؤال علمي تجريبي ($id)',
    options: const ['خيار صحيح', 'خيار ثانٍ', 'خيار ثالث', 'خيار رابع'],
    correctIndex: 0,
    lesson: 'درس علمي مؤصل في شرح المسألة على منهج السلف.',
    evidence: 'الدليل الشرعي الصحيح من الكتاب والسنة.',
    reference: 'العقيدة الواسطية',
    difficulty: difficulty,
    cognitiveType: cognitiveType,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('R103 — Tiered Difficulty Model, Routing & Shuffler', () {
    test('QuizQuestion difficulty & cognitiveType JSON round-trip and copyWith', () {
      final orig = _sampleQuestion(
        id: 'aq_7_1',
        levelId: 'aqidah_l7',
        fanId: 'aqidah',
        difficulty: 5,
        cognitiveType: 'critique',
      );
      final roundTripped = QuizQuestion.fromJson(orig.toJson());
      expect(roundTripped.difficulty, 5);
      expect(roundTripped.effectiveDifficulty, 5);
      expect(roundTripped.cognitiveType, 'critique');
      expect(QuizQuestion.difficultyLabelFor(1), 'تأسيسي');
      expect(QuizQuestion.difficultyLabelFor(3), 'متوسط');
      expect(QuizQuestion.difficultyLabelFor(5), 'إتقان');

      final shuffled = shuffleQuestionOptions([orig], 42);
      expect(shuffled.single.difficulty, 5);
      expect(shuffled.single.cognitiveType, 'critique');
    });

    test('QuizManhajSyllabus routes strictly by levelId and sorts ascending by difficulty', () {
      final pool = <QuizQuestion>[];
      // Insert reverse order to prove levelId routing + difficulty sorting, NOT raw index slicing
      for (int lvl = 6; lvl >= 1; lvl--) {
        for (int i = 0; i < 16; i++) {
          final diff = (lvl == 6) ? (i.isEven ? 5 : 4) : (lvl == 1 ? 1 : 3);
          pool.add(
            _sampleQuestion(
              id: 'u_${lvl}_${i.toString().padLeft(2, '0')}',
              levelId: 'usul_l$lvl',
              fanId: 'usul',
              difficulty: diff,
            ),
          );
        }
      }

      final levels = QuizManhajSyllabus.partitionQuestionsIntoManhajLevels(
        fanId: 'usul',
        allQuestions: pool,
      );
      expect(levels.length, 6);
      expect(levels[0].difficultyTier, 1);
      expect(levels[0].difficultyLabel, 'تأسيسي');
      expect(levels[5].difficultyTier, 5);
      expect(levels[5].difficultyLabel, 'إتقان');

      // Every L1 question belongs strictly to usul_l1, and every L6 belongs to usul_l6 sorted 4..5
      expect(levels[0].questions.every((q) => q.levelId == 'usul_l1'), isTrue);
      expect(levels[5].questions.every((q) => q.levelId == 'usul_l6'), isTrue);
      expect(levels[5].questions.first.effectiveDifficulty, 4);
      expect(levels[5].questions.last.effectiveDifficulty, 5);
    });

    test('IslamicQuizCatalog.getDailyChallengeQuestions balances Foundation, Intermediate & Mastery tiers', () async {
      QuizDumpService.instance.clear();
      await QuizDumpService.instance.loadDump();

      final daily = IslamicQuizCatalog.getDailyChallengeQuestions(count: 10);
      expect(daily.length, 10);
      expect(daily.map((q) => q.id).toSet().length, 10);

      final foundationCount = daily.where((q) => q.effectiveDifficulty <= 2).length;
      final intermediateCount = daily.where((q) => q.effectiveDifficulty == 3).length;
      final masteryCount = daily.where((q) => q.effectiveDifficulty >= 4).length;

      expect(foundationCount, 3);
      expect(intermediateCount, 4);
      expect(masteryCount, 3);
    });
  });

  group('R103 — UI Difficulty Badges & Custom Quiz Filter', () {
    testWidgets('FanQuizLevelCard and QuizSessionPage render difficulty badges cleanly across scales & themes', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));

      final level = QuizLevel(
        id: 'aqidah_l7',
        levelNumber: 7,
        title: 'المستوى السابع: التمكين العقدي',
        description: 'إعمال النقل الصحيح الموافق للعقل الصريح',
        questions: [
          _sampleQuestion(
            id: 'aq_7_badge',
            levelId: 'aqidah_l7',
            fanId: 'aqidah',
            difficulty: 5,
          ),
        ],
        difficultyTier: 5,
        difficultyLabel: 'إتقان',
      );

      for (final isDark in [false, true]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          await tester.pumpWidget(
            _wrapTestApp(
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: FanQuizLevelCard(
                  level: level,
                  isUnlocked: true,
                  isCompleted: false,
                  hasActiveSession: false,
                  isRecommended: true,
                  stars: 0,
                  highScore: 0,
                  onTap: () {},
                ),
              ),
              isDark: isDark,
              textScale: scale,
            ),
          );
          await tester.pump();
          expect(find.text('إتقان'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }

      await tester.pumpWidget(
        _wrapTestApp(
          QuizSessionPage(
            title: 'العقيدة والتوحيد',
            subtitle: 'المستوى السابع',
            questions: level.questions,
          ),
          textScale: 1.5,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('إتقان'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CustomQuizBuilderSheet filters pool by difficulty tier cleanly', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.runAsync(() async {
        QuizDumpService.instance.clear();
        await QuizDumpService.instance.loadDump();
      });

      await tester.pumpWidget(
        _wrapTestApp(
          Builder(
            builder: (ctx) => Center(
              child: ElevatedButton(
                onPressed: () => CustomQuizBuilderSheet.show(ctx),
                child: const Text('open_sheet'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open_sheet'));
      await tester.pumpAndSettle();

      expect(find.text('مستوى الصعوبة'), findsOneWidget);
      final masteryChip = find.text('متقدم وإتقان');
      expect(masteryChip, findsOneWidget);

      await tester.dragUntilVisible(
        masteryChip,
        find.byType(SingleChildScrollView).last,
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      await tester.tap(masteryChip);
      await tester.pumpAndSettle();

      final startBtn = find.text('ابدأ الاختبار الآن (10 أسئلة)');
      expect(startBtn, findsOneWidget);
      await tester.dragUntilVisible(
        startBtn,
        find.byType(SingleChildScrollView).last,
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      await tester.tap(startBtn);
      await tester.pumpAndSettle();
      expect(find.byType(QuizSessionPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
