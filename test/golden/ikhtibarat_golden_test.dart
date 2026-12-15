import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/islamic_quiz_catalog.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_dump_service.dart';
import 'package:talib_ilm/features/ilm/data/services/quiz_progress_service.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/islamic_quiz_hub_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/quiz_result_page.dart';
import 'package:talib_ilm/features/ilm/presentation/pages/quiz_session_page.dart';

import 'golden_test_helper.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    QuizDumpService.instance.clear();
  });

  group('Ikhtibarat Calm Scholar Goldens', () {
    testWidgets('IslamicQuizHubPage — Light 1.0 & Dark 1.5', (tester) async {
      await tester.runAsync(() => QuizDumpService.instance.loadDump());

      await testGoldenWidget(
        tester: tester,
        widget: const IslamicQuizHubPage(),
        fileName: 'goldens/ikhtibarat_hub_light_1_0',
        isDark: false,
        textScale: 1.0,
        fullScreen: true,
      );

      await testGoldenWidget(
        tester: tester,
        widget: const IslamicQuizHubPage(),
        fileName: 'goldens/ikhtibarat_hub_dark_1_5',
        isDark: true,
        textScale: 1.5,
        fullScreen: true,
      );
    });

    testWidgets('IslamicQuizHubPage with Mistakes — Dark 1.0', (tester) async {
      await tester.runAsync(() async {
        await QuizDumpService.instance.loadDump();
        final prefs = await SharedPreferences.getInstance();
        final progress = QuizProgressService(prefs);
        final sampleIds = [
          IslamicQuizCatalog.getFan('aqidah')!.levels.first.questions.first.id,
          IslamicQuizCatalog.getFan('fiqh')!.levels.first.questions.first.id,
          IslamicQuizCatalog.getFan('hadith')!.levels.first.questions.first.id,
        ];
        for (final id in sampleIds) {
          await progress.recordQuestionOutcome(id, isCorrect: false);
        }
      });

      await testGoldenWidget(
        tester: tester,
        widget: const IslamicQuizHubPage(),
        fileName: 'goldens/ikhtibarat_hub_actions_dark_1_0',
        isDark: true,
        textScale: 1.0,
        fullScreen: true,
      );
    });

    testWidgets('QuizSessionPage — Light 1.0', (tester) async {
      await tester.runAsync(() async {
        await QuizDumpService.instance.loadDump();
        final prefs = await SharedPreferences.getInstance();
        final tajweedFan = IslamicQuizCatalog.getFan('tajweed')!;
        final firstLevel = tajweedFan.levels.first;
        await QuizProgressService(prefs).saveActiveSession(
          firstLevel.id,
          const QuizActiveSession(
            currentIndex: 1,
            correctAnswers: 1,
            currentStreak: 1,
            maxStreak: 1,
            userAnswers: [0],
            shuffleSeed: 42,
          ),
        );
      });
      final tajweedFan = IslamicQuizCatalog.getFan('tajweed')!;
      final firstLevel = tajweedFan.levels.first;

      await testGoldenWidget(
        tester: tester,
        widget: QuizSessionPage(
          title: firstLevel.title,
          subtitle: tajweedFan.title,
          levelId: firstLevel.id,
          questions: firstLevel.questions,
        ),
        fileName: 'goldens/ikhtibarat_session_light_1_0',
        isDark: false,
        textScale: 1.0,
        fullScreen: true,
      );
    });

    testWidgets('QuizResultPage — Dark 1.5', (tester) async {
      await tester.runAsync(() => QuizDumpService.instance.loadDump());
      final quranFan = IslamicQuizCatalog.getFan('quran')!;
      final firstLevel = quranFan.levels.first;
      final questions = firstLevel.questions.take(5).toList();
      final userAnswers = [
        for (int i = 0; i < questions.length; i++)
          i == 0 ? (questions[i].correctIndex + 1) % 4 : questions[i].correctIndex,
      ];

      await testGoldenWidget(
        tester: tester,
        widget: QuizResultPage(
          title: firstLevel.title,
          subtitle: quranFan.title,
          levelId: firstLevel.id,
          questions: questions,
          userAnswers: userAnswers,
          correctCount: 4,
          maxStreak: 4,
          recordResult: const QuizRecordResult(
            earnedXp: 65,
            earnedStars: 2,
            isNewHighScore: true,
            newlyUnlockedNextLevel: false,
            scorePercentage: 80.0,
            hasPassed: true,
          ),
        ),
        fileName: 'goldens/ikhtibarat_result_dark_1_5',
        isDark: true,
        textScale: 1.5,
        fullScreen: true,
      );
    });
  });
}
