import 'package:flutter/material.dart';

/// Single multiple-choice question with rich educational lesson, evidence, and reference.
class QuizQuestion {
  final String id;
  final String? levelId;
  final String? fanId;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String lesson;
  final String evidence;
  final String reference;
  final int? difficulty;
  final String? cognitiveType;

  const QuizQuestion({
    required this.id,
    this.levelId,
    this.fanId,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.lesson,
    required this.evidence,
    required this.reference,
    this.difficulty,
    this.cognitiveType,
  });

  int get effectiveDifficulty => (difficulty ?? 1).clamp(1, 5);

  static String difficultyLabelFor(int tier) {
    return switch (tier.clamp(1, 5)) {
      1 => 'تأسيسي',
      2 => 'تمهيدي',
      3 => 'متوسط',
      4 => 'متقدم',
      _ => 'إتقان',
    };
  }

  QuizQuestion copyWith({
    String? id,
    String? levelId,
    String? fanId,
    String? question,
    List<String>? options,
    int? correctIndex,
    String? lesson,
    String? evidence,
    String? reference,
    int? difficulty,
    String? cognitiveType,
  }) {
    return QuizQuestion(
      id: id ?? this.id,
      levelId: levelId ?? this.levelId,
      fanId: fanId ?? this.fanId,
      question: question ?? this.question,
      options: options ?? this.options,
      correctIndex: correctIndex ?? this.correctIndex,
      lesson: lesson ?? this.lesson,
      evidence: evidence ?? this.evidence,
      reference: reference ?? this.reference,
      difficulty: difficulty ?? this.difficulty,
      cognitiveType: cognitiveType ?? this.cognitiveType,
    );
  }

  bool isCorrect(int selectedIndex) => selectedIndex == correctIndex;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final rawDiff = json['difficulty'];
    final parsedDiff = rawDiff is num ? rawDiff.toInt().clamp(1, 5) : null;
    return QuizQuestion(
      id: json['id'] as String? ?? '',
      levelId: json['levelId'] as String?,
      fanId: json['fanId'] as String?,
      question: json['question'] as String? ?? '',
      options: (json['options'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      correctIndex: json['correctIndex'] as int? ?? 0,
      lesson: json['lesson'] as String? ?? '',
      evidence: json['evidence'] as String? ?? '',
      reference: json['reference'] as String? ?? '',
      difficulty: parsedDiff,
      cognitiveType: json['cognitiveType'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (levelId != null) 'levelId': levelId,
        if (fanId != null) 'fanId': fanId,
        'question': question,
        'options': options,
        'correctIndex': correctIndex,
        'lesson': lesson,
        'evidence': evidence,
        'reference': reference,
        if (difficulty != null) 'difficulty': difficulty,
        if (cognitiveType != null) 'cognitiveType': cognitiveType,
      };
}

/// A level containing a curated set of questions within an Islamic science.
class QuizLevel {
  final String id;
  final int levelNumber;
  final String title;
  final String description;
  final List<QuizQuestion> questions;
  final int passingPercentage;
  final int difficultyTier;
  final String difficultyLabel;

  const QuizLevel({
    required this.id,
    required this.levelNumber,
    required this.title,
    required this.description,
    required this.questions,
    this.passingPercentage = 70,
    this.difficultyTier = 1,
    this.difficultyLabel = '',
  });

  int get totalQuestions => questions.length;
}

/// An Islamic discipline (فن من فنون العلم الشرعي) containing progressive levels.
class FanQuiz {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<QuizLevel> levels;

  const FanQuiz({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.levels,
  });

  int get totalQuestions =>
      levels.fold(0, (sum, level) => sum + level.totalQuestions);
}

/// Progress data for a specific level.
class QuizLevelProgress {
  final String levelId;
  final bool isUnlocked;
  final int highScore;
  final int totalQuestions;
  final int stars; // 0..3
  final bool isCompleted;

  const QuizLevelProgress({
    required this.levelId,
    required this.isUnlocked,
    required this.highScore,
    required this.totalQuestions,
    required this.stars,
    required this.isCompleted,
  });

  double get scorePercentage =>
      totalQuestions > 0 ? (highScore / totalQuestions) * 100 : 0.0;

  Map<String, dynamic> toJson() => {
        'levelId': levelId,
        'isUnlocked': isUnlocked,
        'highScore': highScore,
        'totalQuestions': totalQuestions,
        'stars': stars,
        'isCompleted': isCompleted,
      };

  factory QuizLevelProgress.fromJson(Map<String, dynamic> json) =>
      QuizLevelProgress(
        levelId: json['levelId'] as String? ?? '',
        isUnlocked: json['isUnlocked'] as bool? ?? false,
        highScore: json['highScore'] as int? ?? 0,
        totalQuestions: json['totalQuestions'] as int? ?? 0,
        stars: json['stars'] as int? ?? 0,
        isCompleted: json['isCompleted'] as bool? ?? false,
      );
}

/// Aggregated user quiz stats and scholarly ranking.
class UserQuizStats {
  final int totalXp;
  final int totalQuizzesTaken;
  final int totalQuestionsAnswered;
  final int totalCorrectAnswers;
  final Map<String, QuizLevelProgress> levelProgress;

  const UserQuizStats({
    required this.totalXp,
    required this.totalQuizzesTaken,
    required this.totalQuestionsAnswered,
    required this.totalCorrectAnswers,
    required this.levelProgress,
  });

  int get totalStars =>
      levelProgress.values.fold(0, (sum, p) => sum + p.stars);

  int get completedLevelsCount =>
      levelProgress.values.where((p) => p.isCompleted).length;

  double get accuracyRate => totalQuestionsAnswered > 0
      ? (totalCorrectAnswers / totalQuestionsAnswered) * 100
      : 0.0;

  /// Scholarly rank based on earned XP
  String get rankTitle {
    if (totalXp >= 1500) return 'علّامة باحث ومتقن';
    if (totalXp >= 900) return 'مؤصل في فنون الشريعة';
    if (totalXp >= 500) return 'حافظ متقن للمتون';
    if (totalXp >= 250) return 'طالب علم مجتهد';
    if (totalXp >= 100) return 'ساعٍ في طلب العلم';
    return 'مبتدئ في رياض المعرفة';
  }

  String get rankIcon {
    if (totalXp >= 1500) return '👑';
    if (totalXp >= 900) return '📜';
    if (totalXp >= 500) return '⭐';
    if (totalXp >= 250) return '🌿';
    if (totalXp >= 100) return '📖';
    return '🌱';
  }

  IconData get rankIconData {
    if (totalXp >= 1500) return Icons.workspace_premium_rounded;
    if (totalXp >= 900) return Icons.military_tech_rounded;
    if (totalXp >= 500) return Icons.auto_stories_rounded;
    if (totalXp >= 250) return Icons.school_rounded;
    if (totalXp >= 100) return Icons.menu_book_rounded;
    return Icons.spa_rounded;
  }
}
