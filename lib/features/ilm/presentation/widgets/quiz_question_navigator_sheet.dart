import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../data/models/islamic_quiz_models.dart';

/// Deterministically shuffles the answer options for each question using [seed]
/// while preserving exact [QuizQuestion.correctIndex] alignment and keeping
/// positional summary choices anchored if present.
List<QuizQuestion> shuffleQuestionOptions(
  List<QuizQuestion> questions,
  int seed,
) {
  return questions.map((q) {
    if (q.options.length != 4 ||
        q.correctIndex < 0 ||
        q.correctIndex >= q.options.length) {
      return q;
    }

    final hasAnchoredOption = q.options.any(
      (o) =>
          o.contains('جميع ما سبق') ||
          o.contains('كل ما سبق') ||
          o.contains('لا شيء مما سبق'),
    );
    if (hasAnchoredOption) return q;

    final indexed = List.generate(
      q.options.length,
      (i) => (idx: i, text: q.options[i]),
    );
    final rng = Random(seed ^ q.id.hashCode);
    indexed.shuffle(rng);

    final newCorrect = indexed.indexWhere((e) => e.idx == q.correctIndex);
    return QuizQuestion(
      id: q.id,
      levelId: q.levelId,
      fanId: q.fanId,
      question: q.question,
      options: indexed.map((e) => e.text).toList(growable: false),
      correctIndex: newCorrect >= 0 ? newCorrect : 0,
      lesson: q.lesson,
      evidence: q.evidence,
      reference: q.reference,
    );
  }).toList(growable: false);
}

/// Interactive bottom sheet showing all questions in the active quiz session so
/// the student can jump directly to any question, review completed ones, or
/// revisit skipped items.
class QuizQuestionNavigatorSheet extends StatelessWidget {
  final List<QuizQuestion> questions;
  final List<int?> userAnswers;
  final int currentIndex;

  const QuizQuestionNavigatorSheet({
    super.key,
    required this.questions,
    required this.userAnswers,
    required this.currentIndex,
  });

  static Future<int?> show(
    BuildContext context, {
    required List<QuizQuestion> questions,
    required List<int?> userAnswers,
    required int currentIndex,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: QuizQuestionNavigatorSheet(
          questions: questions,
          userAnswers: userAnswers,
          currentIndex: currentIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final answeredCount = userAnswers.where((a) => a != null).length;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: AppSpace.xxxl,
                  height: AppSpace.xs,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'خريطة الأسئلة',
                    style: textTheme.titleSmall.copyWith(color: palette.text),
                  ),
                  Text(
                    'تمت الإجابة على $answeredCount من ${questions.length}',
                    style: textTheme.captionBold.copyWith(
                      color: palette.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Wrap(
                spacing: AppSpace.md,
                runSpacing: AppSpace.xs,
                children: [
                  _buildLegendDot(context, palette.primary, 'الحالي'),
                  _buildLegendDot(context, palette.success, 'صحيح'),
                  _buildLegendDot(context, palette.error, 'خطأ'),
                  _buildLegendDot(context, palette.border, 'لم يُجب'),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.sm,
                    children: List.generate(questions.length, (i) {
                      final ans = i < userAnswers.length ? userAnswers[i] : null;
                      final isCurrent = i == currentIndex;
                      final isCorrect =
                          ans != null && questions[i].isCorrect(ans);
                      final isWrong = ans != null && !isCorrect;

                      final Color bg = isCurrent
                          ? palette.primarySoft
                          : (isCorrect
                              ? palette.success.withValues(alpha: 0.14)
                              : (isWrong
                                  ? palette.errorSoft
                                  : palette.surfaceMuted));
                      final Color fg = isCurrent
                          ? palette.onPrimarySoft
                          : (isCorrect
                              ? palette.success
                              : (isWrong ? palette.error : palette.textMuted));
                      final Color border = isCurrent
                          ? palette.primary
                          : (isCorrect
                              ? palette.success
                              : (isWrong ? palette.error : palette.border));

                      return Semantics(
                        button: true,
                        selected: isCurrent,
                        label: 'الانتقال إلى السؤال ${i + 1}',
                        child: Material(
                          color: bg,
                          borderRadius: AppRadius.mdRadius,
                          child: InkWell(
                            borderRadius: AppRadius.mdRadius,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(context).pop(i);
                            },
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: AppSize.tap,
                                minHeight: AppSize.tap,
                              ),
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSpace.sm,
                                vertical: AppSpace.xs,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.mdRadius,
                                border: Border.all(
                                  color: border,
                                  width: isCurrent ? 1.5 : 1.0,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${i + 1}',
                                    style: textTheme.labelBold.copyWith(
                                      color: fg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegendDot(BuildContext context, Color color, String label) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppSpace.sm,
          height: AppSpace.sm,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpace.xs),
        Text(
          label,
          style: context.text.caption.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

/// Bottom navigation bar for [QuizSessionPage] supporting backward review,
/// question skipping, advancing, and finishing the quiz.
class QuizSessionBottomBar extends StatelessWidget {
  final int currentIndex;
  final int total;
  final bool isAnswered;
  final bool allAnswered;
  final VoidCallback? onPrevious;
  final VoidCallback onNextOrFinish;
  final VoidCallback onSkip;

  const QuizSessionBottomBar({
    super.key,
    required this.currentIndex,
    required this.total,
    required this.isAnswered,
    required this.allAnswered,
    required this.onPrevious,
    required this.onNextOrFinish,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.md),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Flexible(
                  flex: 2,
                  child: AppButton.outline(
                    label: 'السابق',
                    size: AppButtonSize.sm,
                    icon: Icons.arrow_back_ios_rounded,
                    onPressed: currentIndex > 0 ? onPrevious : null,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  flex: 3,
                  child: isAnswered
                      ? AppButton(
                          label: (allAnswered || currentIndex + 1 >= total)
                              ? 'عرض النتيجة النهائية'
                              : 'السؤال التالي',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: onNextOrFinish,
                        )
                      : AppButton.tonal(
                          label: currentIndex + 1 < total
                              ? 'تخطي والانتقال للتالي'
                              : 'إنهاء وعرض النتيجة',
                          icon: Icons.skip_next_rounded,
                          onPressed: currentIndex + 1 < total
                              ? onSkip
                              : onNextOrFinish,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Prompts the student when finishing while skipped questions remain.
Future<bool?> showQuizSkippedFinishDialog(
  BuildContext context, {
  required int skippedCount,
  required VoidCallback onReviewFirstSkipped,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      final palette = ctx.palette;
      final textTheme = ctx.text;
      return Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: palette.surfaceRaised,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.xlRadius),
          title: Text('أسئلة لم تُجب بعد', style: textTheme.titleSmall),
          content: Text(
            'لا يزال هناك $skippedCount أسئلة دون إجابة. هل تود مراجعتها أم إنهاء الاختبار؟',
            style: textTheme.bodySmall,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop(false);
                onReviewFirstSkipped();
              },
              child: Text(
                'مراجعة المتبقي',
                style: textTheme.label.copyWith(color: palette.primary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                'إنهاء وعرض النتيجة',
                style: textTheme.label.copyWith(color: palette.textMuted),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Prompts the student to save progress and exit the quiz session.
Future<void> showQuizExitDialog(
  BuildContext context, {
  required Future<void> Function() onSaveAndExit,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final palette = ctx.palette;
      final textTheme = ctx.text;
      return Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: palette.surfaceRaised,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.xlRadius),
          title: Text('حفظ ومتابعة لاحقاً؟', style: textTheme.titleSmall),
          content: Text(
            'سيتم حفظ تقدمك تلقائياً لتستأنف الاختبار من نفس السؤال عند عودتك.',
            style: textTheme.bodySmall,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'متابعة الاختبار',
                style: textTheme.label.copyWith(color: palette.primary),
              ),
            ),
            TextButton(
              onPressed: () async {
                await onSaveAndExit();
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text(
                'خروج وحفظ',
                style: textTheme.label.copyWith(color: palette.error),
              ),
            ),
          ],
        ),
      );
    },
  );
}
