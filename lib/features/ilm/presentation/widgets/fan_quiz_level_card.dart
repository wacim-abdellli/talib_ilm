import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_progress.dart';
import '../../data/models/islamic_quiz_models.dart';
import '../../data/services/quiz_progress_service.dart';

/// Card representing an open-access curriculum level in an Islamic science.
class FanQuizLevelCard extends StatelessWidget {
  final QuizLevel level;
  final bool isUnlocked;
  final bool isCompleted;
  final bool hasActiveSession;
  final bool isRecommended;
  final QuizActiveSession? activeSession;
  final int stars;
  final int highScore;
  final VoidCallback onTap;

  const FanQuizLevelCard({
    super.key,
    required this.level,
    required this.isUnlocked,
    required this.isCompleted,
    required this.hasActiveSession,
    this.isRecommended = false,
    this.activeSession,
    required this.stars,
    required this.highScore,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final fanId = level.id.split('_').first;
    final fanTheme = palette.fanColor(fanId);

    final cardBorderColor = hasActiveSession
        ? fanTheme.primary.withValues(alpha: 0.6)
        : (isRecommended && !isCompleted
            ? palette.gold.withValues(alpha: 0.55)
            : (isCompleted
                ? fanTheme.border.withValues(alpha: 0.6)
                : palette.border));

    return Semantics(
      button: true,
      label: level.title,
      child: Material(
        color: palette.surface,
        borderRadius: AppRadius.lgRadius,
        child: InkWell(
          borderRadius: AppRadius.lgRadius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsetsDirectional.all(AppSpace.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgRadius,
              border: Border.all(
                color: cardBorderColor,
                width: (hasActiveSession || isRecommended) ? 1.2 : 1.0,
              ),
              boxShadow: palette.shadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: AppSize.headerBadge,
                      height: AppSize.headerBadge,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: hasActiveSession || isCompleted
                            ? fanTheme.softBg
                            : fanTheme.softBg.withValues(alpha: 0.55),
                        borderRadius: AppRadius.mdRadius,
                        border: Border.all(
                          color: hasActiveSession
                              ? fanTheme.primary
                              : fanTheme.border,
                        ),
                      ),
                      child: hasActiveSession
                          ? Icon(
                              Icons.play_arrow_rounded,
                              color: fanTheme.primary,
                              size: AppIcon.md,
                            )
                          : (isCompleted
                              ? Icon(
                                  Icons.check_rounded,
                                  color: fanTheme.primary,
                                  size: AppIcon.md,
                                )
                              : Text(
                                  '${level.levelNumber}',
                                  style: textTheme.labelBold.copyWith(
                                    color: fanTheme.primary,
                                  ),
                                )),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            level.title,
                            style: textTheme.titleSmall.copyWith(
                              color: palette.text,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xxs),
                          Wrap(
                            spacing: AppSpace.xs,
                            runSpacing: AppSpace.xxs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: AppSpace.xs,
                                  vertical: AppSpace.xxs,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.surfaceMuted,
                                  borderRadius: AppRadius.pillRadius,
                                ),
                                child: Text(
                                  '${level.totalQuestions} سؤالاً منهجياً',
                                  style: textTheme.caption.copyWith(
                                    color: palette.textMuted,
                                  ),
                                ),
                              ),
                              if (level.difficultyLabel.isNotEmpty)
                                Builder(
                                  builder: (_) {
                                    final tier = level.difficultyTier;
                                    final bg = tier >= 4
                                        ? palette.goldSoft
                                        : (tier == 3
                                            ? palette.primarySoft
                                            : palette.surfaceMuted);
                                    final fg = tier >= 4
                                        ? palette.gold
                                        : (tier == 3
                                            ? palette.onPrimarySoft
                                            : palette.textMuted);
                                    return Container(
                                      padding:
                                          const EdgeInsetsDirectional.symmetric(
                                        horizontal: AppSpace.sm,
                                        vertical: AppSpace.xxs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: bg,
                                        borderRadius: AppRadius.pillRadius,
                                        border: tier >= 4
                                            ? Border.all(
                                                color: palette.gold
                                                    .withValues(alpha: 0.35),
                                              )
                                            : null,
                                      ),
                                      child: Text(
                                        level.difficultyLabel,
                                        style: textTheme.captionBold.copyWith(
                                          color: fg,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              if (isRecommended &&
                                  !isCompleted &&
                                  !hasActiveSession)
                                Container(
                                  padding:
                                      const EdgeInsetsDirectional.symmetric(
                                    horizontal: AppSpace.sm,
                                    vertical: AppSpace.xxs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.goldSoft,
                                    borderRadius: AppRadius.pillRadius,
                                  ),
                                  child: Text(
                                    'الموصى به الآن',
                                    style: textTheme.captionBold.copyWith(
                                      color: palette.gold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isCompleted) ...[
                      const SizedBox(width: AppSpace.xs),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(3, (i) {
                          return Icon(
                            i < stars
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: i < stars ? palette.gold : palette.border,
                            size: AppIcon.sm,
                          );
                        }),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  level.description,
                  style: textTheme.bodySmall.copyWith(
                    color: palette.textMuted,
                    height: 1.5,
                  ),
                ),

                if (hasActiveSession && activeSession != null) ...[
                  const SizedBox(height: AppSpace.md),
                  Container(
                    padding: const EdgeInsetsDirectional.all(AppSpace.md),
                    decoration: BoxDecoration(
                      color: palette.goldSoft,
                      borderRadius: AppRadius.mdRadius,
                      border: Border.all(
                        color: palette.gold.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      children: [
                        Wrap(
                          spacing: AppSpace.xs,
                          runSpacing: AppSpace.xxs,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.timelapse_rounded,
                                  color: palette.gold,
                                  size: AppIcon.sm,
                                ),
                                const SizedBox(width: AppSpace.xs),
                                Flexible(
                                  child: Text(
                                    'توقفت عند السؤال ${activeSession!.currentIndex + 1} من ${level.totalQuestions}',
                                    style: textTheme.captionBold.copyWith(
                                      color: palette.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '${activeSession!.currentIndex + 1} / ${level.totalQuestions}',
                              style: textTheme.captionBold.copyWith(
                                color: palette.gold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.xs),
                        AppProgress(
                          progress: (activeSession!.currentIndex + 1) /
                              level.totalQuestions,
                          color: fanTheme.primary,
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpace.md),

                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (isCompleted && highScore > 0)
                      Text(
                        'أفضل نتيجة: $highScore / ${level.totalQuestions}',
                        style: textTheme.captionBold.copyWith(
                          color: fanTheme.primary,
                        ),
                      )
                    else if (hasActiveSession)
                      Text(
                        'جلسة غير مكتملة',
                        style: textTheme.captionBold.copyWith(
                          color: fanTheme.primary,
                        ),
                      )
                    else
                      Text(
                        'متاح للبدء فوراً',
                        style: textTheme.caption.copyWith(
                          color: palette.textSubtle,
                        ),
                      ),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.md,
                        vertical: AppSpace.xs,
                      ),
                      decoration: BoxDecoration(
                        color: isCompleted ? fanTheme.softBg : fanTheme.primary,
                        borderRadius: AppRadius.pillRadius,
                        border: Border.all(
                          color: isCompleted
                              ? fanTheme.border
                              : fanTheme.primary,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              hasActiveSession
                                  ? 'متابعة الاختبار'
                                  : (isCompleted
                                      ? 'إعادة الاختبار'
                                      : 'بدء الاختبار'),
                              style: textTheme.captionBold.copyWith(
                                color: isCompleted
                                    ? fanTheme.primary
                                    : palette.onPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Icon(
                            hasActiveSession
                                ? Icons.play_arrow_rounded
                                : (isCompleted
                                    ? Icons.refresh_rounded
                                    : Icons.arrow_forward_rounded),
                            color: isCompleted
                                ? fanTheme.primary
                                : palette.onPrimary,
                            size: AppIcon.sm,
                          ),
                        ],
                      ),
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
