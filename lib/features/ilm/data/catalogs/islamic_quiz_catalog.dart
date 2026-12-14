import 'dart:async';
import 'dart:math';

import '../models/islamic_quiz_models.dart';
import 'quiz_adab_catalog.dart';
import 'quiz_aqidah_catalog.dart';
import 'quiz_arabic_catalog.dart';
import 'quiz_fiqh_catalog.dart';
import 'quiz_hadith_catalog.dart';
import 'quiz_prophets_catalog.dart';
import 'quiz_quran_catalog.dart';
import 'quiz_sahaba_catalog.dart';
import 'quiz_seerah_catalog.dart';
import 'quiz_tajweed_catalog.dart';
import 'quiz_usul_catalog.dart';

import '../services/quiz_dump_service.dart';

import 'quiz_manhaj_syllabus.dart';

/// The master catalog aggregating all authentic Islamic disciplines, levels, and questions.
class IslamicQuizCatalog {
  IslamicQuizCatalog._();

  static List<FanQuiz> get _baseFounoun => [
        QuizAqidahCatalog.aqidahFan,
        QuizFiqhCatalog.fiqhFan,
        QuizUsulCatalog.usulFan,
        QuizHadithCatalog.hadithFan,
        QuizQuranCatalog.quranFan,
        QuizTajweedCatalog.tajweedFan,
        QuizSeerahCatalog.seerahFan,
        QuizSahabaCatalog.sahabaFan,
        QuizProphetsCatalog.prophetsNamesFan,
        QuizAdabCatalog.adabFan,
        QuizArabicCatalog.arabicFan,
      ];

  static List<FanQuiz> get founoun {
    final dumpService = QuizDumpService.instance;
    if (!dumpService.isLoaded) {
      unawaited(dumpService.loadDump());
      return _baseFounoun;
    }

    return _baseFounoun.map((fan) {
      final dumpQuestions = dumpService.getQuestionsForFan(fan.id);
      if (dumpQuestions.isEmpty) return fan;

      // When the full offline syllabus dump is loaded, partition into authentic manhaj levels (<= 20 questions)
      if (dumpService.totalDumpQuestionsCount > 50) {
        final allQuestions = <QuizQuestion>[];
        for (final lvl in fan.levels) {
          for (final q in lvl.questions) {
            allQuestions.add(
              q.copyWith(
                levelId: q.levelId ?? lvl.id,
                fanId: q.fanId ?? fan.id,
              ),
            );
          }
        }
        allQuestions.addAll(dumpQuestions);

        final manhajLevels = QuizManhajSyllabus.partitionQuestionsIntoManhajLevels(
          fanId: fan.id,
          allQuestions: allQuestions,
        );

        return FanQuiz(
          id: fan.id,
          title: fan.title,
          subtitle: fan.subtitle,
          icon: fan.icon,
          levels: manhajLevels.isNotEmpty ? manhajLevels : fan.levels,
        );
      }

      // Fallback for targeted test dumps with 1-2 questions
      final specs = QuizManhajSyllabus.descriptors[fan.id] ?? const [];
      final updatedLevels = fan.levels.map((level) {
        final levelDump = dumpService.getQuestionsForLevel(level.id);
        final spec = (level.levelNumber >= 1 && level.levelNumber <= specs.length)
            ? specs[level.levelNumber - 1]
            : null;
        return QuizLevel(
          id: level.id,
          levelNumber: level.levelNumber,
          title: level.title,
          description: level.description,
          questions: [...level.questions, ...levelDump],
          passingPercentage: level.passingPercentage,
          difficultyTier: spec?.difficultyTier ?? level.difficultyTier,
          difficultyLabel: spec?.difficultyLabel ?? level.difficultyLabel,
        );
      }).toList();

      return FanQuiz(
        id: fan.id,
        title: fan.title,
        subtitle: fan.subtitle,
        icon: fan.icon,
        levels: updatedLevels,
      );
    }).toList();
  }

  static FanQuiz? getFan(String id) {
    for (final fan in founoun) {
      if (fan.id == id) return fan;
    }
    return null;
  }

  static QuizLevel? getLevel(String levelId) {
    for (final fan in founoun) {
      for (final level in fan.levels) {
        if (level.id == levelId) {
          return level;
        }
      }
    }
    return null;
  }

  static FanQuiz? getFanForLevel(String levelId) {
    for (final fan in founoun) {
      for (final level in fan.levels) {
        if (level.id == levelId) return fan;
      }
    }
    return null;
  }

  static int get totalQuestionsCount =>
      founoun.fold(0, (sum, fan) => sum + fan.totalQuestions);

  static int get totalLevelsCount =>
      founoun.fold(0, (sum, fan) => sum + fan.levels.length);

  /// Generates a curated, non-repeating rotating daily challenge across all Islamic disciplines.
  /// Balances Foundation (30%), Intermediate (40%), and Mastery (30%) difficulty tiers cleanly.
  static List<QuizQuestion> getDailyChallengeQuestions({int count = 10}) {
    final allQuestions = <QuizQuestion>[];
    for (final fan in founoun) {
      for (final level in fan.levels) {
        allQuestions.addAll(level.questions);
      }
    }

    if (allQuestions.isEmpty) return [];

    final foundation = <QuizQuestion>[];
    final intermediate = <QuizQuestion>[];
    final mastery = <QuizQuestion>[];
    for (final q in allQuestions) {
      final d = q.effectiveDifficulty;
      if (d <= 2) {
        foundation.add(q);
      } else if (d == 3) {
        intermediate.add(q);
      } else {
        mastery.add(q);
      }
    }

    List<QuizQuestion> permute(List<QuizQuestion> list, int seed) {
      return (List<QuizQuestion>.from(list)
            ..sort((a, b) => a.id.compareTo(b.id)))
          ..shuffle(Random(seed));
    }

    final mixedFoundation = permute(foundation, 13579);
    final mixedIntermediate = permute(intermediate, 24680);
    final mixedMastery = permute(mastery, 35791);
    final mixedAll = permute(allQuestions, 13579);

    final now = DateTime.now();
    final epoch = DateTime(2025, 1, 1);
    final dayIndex = now.difference(epoch).inDays.abs();

    final safeCount = count.clamp(1, allQuestions.length);
    final fTarget = (safeCount * 0.30).round();
    final mTarget = (safeCount * 0.30).round();
    final iTarget = safeCount - fTarget - mTarget;

    final selected = <QuizQuestion>[];
    final seenIds = <String>{};

    void takeFrom(List<QuizQuestion> pool, int quota) {
      if (pool.isEmpty || quota <= 0 || selected.length >= safeCount) return;
      final total = pool.length;
      final start = (dayIndex * quota) % total;
      int added = 0;
      for (int offset = 0;
          offset < total && added < quota && selected.length < safeCount;
          offset++) {
        final item = pool[(start + offset) % total];
        if (seenIds.add(item.id)) {
          selected.add(item);
          added++;
        }
      }
    }

    takeFrom(mixedFoundation, fTarget);
    takeFrom(mixedIntermediate, iTarget);
    takeFrom(mixedMastery, mTarget);

    if (selected.length < safeCount) {
      final start = (dayIndex * safeCount) % mixedAll.length;
      for (int offset = 0;
          offset < mixedAll.length && selected.length < safeCount;
          offset++) {
        final item = mixedAll[(start + offset) % mixedAll.length];
        if (seenIds.add(item.id)) {
          selected.add(item);
        }
      }
    }

    return selected;
  }
}
