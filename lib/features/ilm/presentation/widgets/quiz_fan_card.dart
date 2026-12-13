import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_progress.dart';
import '../../data/models/islamic_quiz_models.dart';
import '../../data/services/quiz_progress_service.dart';

/// Scale-safe, accessible Calm Scholar card representing a quiz discipline (Fan).
class QuizFanCard extends StatelessWidget {
  final FanQuiz fan;
  final int earnedStars;
  final int completedLevels;
  final int totalQuestions;
  final QuizActiveSession? activeSession;
  final QuizLevel? activeLevel;
  final VoidCallback onTap;

  const QuizFanCard({
    super.key,
    required this.fan,
    required this.earnedStars,
    required this.completedLevels,
    required this.totalQuestions,
    required this.activeSession,
    required this.activeLevel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final maxStars = fan.levels.length * 3;
    final progressFraction = fan.levels.isEmpty
        ? 0.0
        : (completedLevels / fan.levels.length).clamp(0.0, 1.0);
    final hasActiveResume = activeSession != null && activeLevel != null;
    final fanTheme = palette.fanColor(fan.id);

    return Semantics(
      button: true,
      label: 'اختبارات ${fan.title}',
      child: Material(
        color: palette.surface,
        borderRadius: AppRadius.xlRadius,
        child: InkWell(
          borderRadius: AppRadius.xlRadius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsetsDirectional.all(AppSpace.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadius.xlRadius,
              border: Border.all(
                color: hasActiveResume
                    ? fanTheme.primary.withValues(alpha: 0.65)
                    : fanTheme.border.withValues(alpha: 0.5),
              ),
              boxShadow: palette.shadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: AppSize.tap,
                      height: AppSize.tap,
                      decoration: BoxDecoration(
                        color: fanTheme.softBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: fanTheme.border),
                      ),
                      child: Icon(
                        fan.icon,
                        color: fanTheme.primary,
                        size: AppIcon.md,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fan.title,
                            style: textTheme.titleSmall.copyWith(
                              color: palette.text,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xxs),
                          Text(
                            fan.subtitle,
                            style: textTheme.caption.copyWith(
                              color: palette.textMuted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: fanTheme.primary,
                      size: AppIcon.sm,
                    ),
                  ],
                ),

                if (hasActiveResume) ...[
                  const SizedBox(height: AppSpace.sm),
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      color: fanTheme.softBg,
                      borderRadius: AppRadius.mdRadius,
                      border: Border.all(color: fanTheme.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.play_circle_fill_rounded,
                          color: fanTheme.primary,
                          size: AppIcon.sm,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Expanded(
                          child: Text(
                            'متابعة: المستوى ${activeLevel!.levelNumber} (السؤال ${activeSession!.currentIndex + 1} من ${activeLevel!.totalQuestions})',
                            style: textTheme.captionBold.copyWith(
                              color: fanTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.sm,
                            vertical: AppSpace.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: fanTheme.primary,
                            borderRadius: AppRadius.pillRadius,
                          ),
                          child: Text(
                            'استئناف',
                            style: textTheme.captionBold.copyWith(
                              color: palette.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpace.sm),
                AppProgress(
                  progress: progressFraction,
                  color: fanTheme.primary,
                ),
                const SizedBox(height: AppSpace.sm),

                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$completedLevels من ${fan.levels.length} مستويات',
                      style: textTheme.caption.copyWith(
                        color: palette.textSubtle,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: fanTheme.softBg,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: Text(
                        '$totalQuestions سؤالاً',
                        style: textTheme.captionBold.copyWith(
                          color: fanTheme.primary,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          color: palette.gold,
                          size: AppIcon.sm,
                        ),
                        const SizedBox(width: AppSpace.xxs),
                        Text(
                          '$earnedStars / $maxStars',
                          style: textTheme.captionBold.copyWith(
                            color: palette.gold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
