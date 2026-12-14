import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../data/catalogs/islamic_quiz_catalog.dart';
import '../../data/models/islamic_quiz_models.dart';
import '../../data/services/quiz_progress_service.dart';
import 'quiz_session_page.dart';

/// The celebratory and educational results screen displayed at the conclusion of a quiz.
class QuizResultPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? levelId;
  final List<QuizQuestion> questions;
  final List<int?> userAnswers;
  final int correctCount;
  final int maxStreak;
  final QuizRecordResult? recordResult;
  final bool isDailyChallenge;

  const QuizResultPage({
    super.key,
    required this.title,
    required this.subtitle,
    this.levelId,
    required this.questions,
    required this.userAnswers,
    required this.correctCount,
    required this.maxStreak,
    this.recordResult,
    this.isDailyChallenge = false,
  });

  @override
  State<QuizResultPage> createState() => _QuizResultPageState();
}

class _QuizResultPageState extends State<QuizResultPage> {
  bool _isReviewing = false;

  int get _total => widget.questions.length;
  double get _percentage => _total > 0 ? (widget.correctCount / _total) * 100 : 0.0;
  bool get _hasPassed => _percentage >= 70.0;

  int get _stars {
    if (widget.recordResult != null) return widget.recordResult!.earnedStars;
    if (_percentage >= 99.9) return 3;
    if (_percentage >= 80.0) return 2;
    if (_percentage >= 70.0) return 1;
    return 0;
  }

  void _retakeQuiz() {
    HapticFeedback.selectionClick();
    Navigator.of(context).pushReplacement(
      buildFadeRoute(
        page: QuizSessionPage(
          title: widget.title,
          subtitle: widget.subtitle,
          levelId: widget.levelId,
          questions: widget.questions,
          isDailyChallenge: widget.isDailyChallenge,
        ),
      ),
    );
  }

  void _proceedToNextLevel() {
    if (widget.levelId == null) return;
    final fan = IslamicQuizCatalog.getFanForLevel(widget.levelId!);
    if (fan == null) return;

    final currentIndex = fan.levels.indexWhere((lvl) => lvl.id == widget.levelId);
    if (currentIndex != -1 && currentIndex + 1 < fan.levels.length) {
      final nextLevel = fan.levels[currentIndex + 1];
      HapticFeedback.selectionClick();
      Navigator.of(context).pushReplacement(
        buildFadeRoute(
          page: QuizSessionPage(
            title: fan.title,
            subtitle: nextLevel.title,
            levelId: nextLevel.id,
            questions: nextLevel.questions,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: palette.bg,
        appBar: AppBar(
          backgroundColor: palette.surface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: 'إغلاق النتيجة',
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: Text(
            _isReviewing ? 'مراجعة الإجابات والدروس' : 'نتيجة الاختبار',
            style: textTheme.titleSmall,
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: palette.border),
          ),
        ),
        body: _isReviewing
            ? _buildReviewList(palette: palette, textTheme: textTheme)
            : _buildSummaryView(palette: palette, textTheme: textTheme),
      ),
    );
  }

  Widget _buildSummaryView({
    required AppPalette palette,
    required dynamic textTheme,
  }) {
    final nextLevelAvailable = widget.recordResult?.newlyUnlockedNextLevel ?? false;

    return ListView(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.xl,
        vertical: AppSpace.lg,
      ),
      children: [
        // Trophy / Result Card
        Container(
          padding: const EdgeInsetsDirectional.all(AppSpace.xl),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: AppRadius.xlRadius,
            border: Border.all(color: palette.border),
            boxShadow: palette.shadow,
          ),
          child: Column(
            children: [
              Container(
                width: AppSpace.xxxl * 2,
                height: AppSpace.xxxl * 2,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _hasPassed ? palette.goldSoft : palette.primarySoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _hasPassed
                        ? palette.gold.withValues(alpha: 0.4)
                        : palette.border,
                  ),
                ),
                child: Icon(
                  _hasPassed
                      ? Icons.workspace_premium_rounded
                      : Icons.auto_stories_rounded,
                  color: _hasPassed ? palette.gold : palette.onPrimarySoft,
                  size: AppIcon.hero,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                _hasPassed ? 'مبارك! اجتزت الاختبار بنجاح' : 'محاولة طيبة! داوم على الطلب',
                style: textTheme.title,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                widget.title,
                style: textTheme.bodySmall.copyWith(color: palette.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpace.lg),

              // Stars Row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  final active = index < _stars;
                  return Padding(
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.xs),
                    child: Icon(
                      active ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: active ? palette.gold : palette.border,
                      size: AppIcon.xl,
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpace.lg),

              // Score Breakdown
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.md,
                ),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStatColumn(
                        label: 'الدرجة',
                        value: '${_percentage.toInt()}%',
                        color: _hasPassed ? palette.primary : palette.error,
                        palette: palette,
                        textTheme: textTheme,
                      ),
                    ),
                    Expanded(
                      child: _buildStatColumn(
                        label: 'الصواب',
                        value: '${widget.correctCount} / $_total',
                        color: palette.text,
                        palette: palette,
                        textTheme: textTheme,
                      ),
                    ),
                    Expanded(
                      child: _buildStatColumn(
                        label: 'النتيجة',
                        value: _hasPassed ? 'متقن' : 'مستمر',
                        color: _hasPassed ? palette.primary : palette.textSubtle,
                        palette: palette,
                        textTheme: textTheme,
                      ),
                    ),
                  ],
                ),
              ),

              if (widget.maxStreak >= 2) ...[
                const SizedBox(height: AppSpace.md),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.md,
                    vertical: AppSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: palette.goldSoft,
                    borderRadius: AppRadius.pillRadius,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        color: palette.gold,
                        size: AppIcon.sm,
                      ),
                      const SizedBox(width: AppSpace.xs),
                      Flexible(
                        child: Text(
                          'أطول سلسلة إجابات صحيحة: ${widget.maxStreak} أسئلة متتالية',
                          style: textTheme.captionBold.copyWith(color: palette.gold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Unlocked next level banner
        if (nextLevelAvailable) ...[
          const SizedBox(height: AppSpace.md),
          Container(
            padding: const EdgeInsetsDirectional.all(AppSpace.md),
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: AppRadius.lgRadius,
              border: Border.all(color: palette.primary.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_open_rounded,
                  color: palette.onPrimarySoft,
                  size: AppIcon.lg,
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تم فتح المستوى التالي!',
                        style: textTheme.labelBold.copyWith(color: palette.onPrimarySoft),
                      ),
                      if (widget.recordResult?.nextLevelTitle != null)
                        Text(
                          widget.recordResult!.nextLevelTitle!,
                          style: textTheme.caption.copyWith(color: palette.text),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: AppSpace.xl),

        AppButton(
          label: 'مراجعة الأسئلة والدروس',
          icon: Icons.school_rounded,
          onPressed: () => setState(() => _isReviewing = true),
        ),
        const SizedBox(height: AppSpace.sm),

        if (nextLevelAvailable) ...[
          AppButton.outline(
            label: 'بدء المستوى التالي',
            icon: Icons.arrow_forward_rounded,
            onPressed: _proceedToNextLevel,
          ),
          const SizedBox(height: AppSpace.sm),
        ],

        AppButton.tonal(
          label: 'إعادة الاختبار لتثبيت المعرفة',
          icon: Icons.refresh_rounded,
          onPressed: _retakeQuiz,
        ),
        const SizedBox(height: AppSpace.sm),

        AppButton.text(
          label: 'العودة لقائمة المسابقات',
          onPressed: () => Navigator.of(context).pop(),
        ),

        SizedBox(height: AppSize.navClearance(context)),
      ],
    );
  }

  Widget _buildReviewList({
    required AppPalette palette,
    required dynamic textTheme,
  }) {
    return ListView(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.xl,
        vertical: AppSpace.lg,
      ),
      children: [
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'مراجعة جميع الأسئلة ($_total)',
              style: textTheme.titleSmall,
            ),
            AppButton.text(
              label: 'العودة للنتيجة',
              size: AppButtonSize.sm,
              fullWidth: false,
              icon: Icons.arrow_forward_rounded,
              onPressed: () => setState(() => _isReviewing = false),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        ...List.generate(widget.questions.length, (index) {
          final question = widget.questions[index];
          final userAnswer = index < widget.userAnswers.length ? widget.userAnswers[index] : null;
          final isCorrect = userAnswer == question.correctIndex;

          return Container(
            margin: const EdgeInsetsDirectional.only(bottom: AppSpace.lg),
            padding: const EdgeInsetsDirectional.all(AppSpace.lg),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: AppRadius.lgRadius,
              border: Border.all(
                color: isCorrect ? palette.border : palette.error.withValues(alpha: 0.45),
              ),
              boxShadow: palette.shadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xs,
                      ),
                      decoration: BoxDecoration(
                        color: isCorrect ? palette.primarySoft : palette.errorSoft,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isCorrect ? Icons.check_rounded : Icons.close_rounded,
                            size: AppIcon.sm,
                            color: isCorrect ? palette.onPrimarySoft : palette.error,
                          ),
                          const SizedBox(width: AppSpace.xxs),
                          Text(
                            isCorrect ? 'إجابة صحيحة' : 'إجابة خاطئة',
                            style: textTheme.captionBold.copyWith(
                              color: isCorrect ? palette.onPrimarySoft : palette.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'سؤال ${index + 1}',
                      style: textTheme.caption.copyWith(color: palette.textSubtle),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  question.question,
                  style: textTheme.body.copyWith(color: palette.text),
                ),
                const SizedBox(height: AppSpace.md),

                // Selected & Correct options comparison
                Container(
                  padding: const EdgeInsetsDirectional.all(AppSpace.md),
                  decoration: BoxDecoration(
                    color: palette.surfaceMuted,
                    borderRadius: AppRadius.mdRadius,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isCorrect && userAnswer != null) ...[
                        Text(
                          'إجابتك: ${question.options[userAnswer]}',
                          style: textTheme.bodySmall.copyWith(color: palette.error),
                        ),
                        const SizedBox(height: AppSpace.xs),
                      ],
                      Text(
                        'الإجابة الصحيحة: ${question.options[question.correctIndex]}',
                        style: textTheme.bodySmall.copyWith(color: palette.primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.md),

                // Scholarly lesson & proof
                Text(
                  'الدرس المستفاد:',
                  style: textTheme.label.copyWith(color: palette.text),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  question.lesson,
                  style: textTheme.bodySmall.copyWith(color: palette.textMuted, height: 1.5),
                ),

                if (question.evidence.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    'الدليل: ${question.evidence}',
                    style: textTheme.sacred.copyWith(color: palette.text, height: 1.6),
                  ),
                ],

                if (question.reference.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.xs),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      'المصدر: ${question.reference}',
                      style: textTheme.caption.copyWith(color: palette.textSubtle),
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
        SizedBox(height: AppSize.navClearance(context)),
      ],
    );
  }

  Widget _buildStatColumn({
    required String label,
    required String value,
    required Color color,
    required AppPalette palette,
    required dynamic textTheme,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: textTheme.titleSmall.copyWith(color: color),
        ),
        const SizedBox(height: AppSpace.xxs),
        Text(
          label,
          style: textTheme.caption.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}
