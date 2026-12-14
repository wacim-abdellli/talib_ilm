import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../data/services/bookmark_service.dart';

class QuranLastReadBanner extends StatelessWidget {
  final LastRead lastRead;
  final VoidCallback onTap;

  const QuranLastReadBanner({
    super.key,
    required this.lastRead,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final surahName = quran.getSurahNameArabic(lastRead.surah);
    final iconBadge = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.goldSoft,
        border: Border.all(
          color: palette.gold.withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      child: Icon(
        Icons.auto_stories_rounded,
        color: palette.gold,
        size: AppIcon.md,
      ),
    );
    final positionDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xxs,
          children: [
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.sm,
                vertical: AppSpace.xs,
              ),
              decoration: BoxDecoration(
                color: palette.goldSoft,
                borderRadius: AppRadius.pillRadius,
              ),
              child: Text(
                'آخر قراءة',
                style: textTheme.captionHeavy.copyWith(
                  color: palette.onPrimarySoft,
                ),
              ),
            ),
            Text(
              'صفحة ${lastRead.page} • آية ${lastRead.ayah}',
              style: textTheme.captionBold.copyWith(color: palette.gold),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          'سورة $surahName',
          style: textTheme.sacred.copyWith(
            color: palette.text,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    final continuePill = Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: palette.goldSoft,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: palette.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'تابع القراءة',
            style: textTheme.captionHeavy.copyWith(color: palette.gold),
          ),
          const SizedBox(width: AppSpace.xs),
          Icon(
            Icons.chevron_right_rounded,
            size: AppIcon.md,
            color: palette.gold,
          ),
        ],
      ),
    );

    return AppCard(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      padding: const EdgeInsetsDirectional.all(AppSpace.lg),
      border: Border.all(
        color: palette.gold.withValues(alpha: 0.35),
        width: 1.2,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final text = Expanded(child: positionDetails);
          if (constraints.maxWidth < 460) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    iconBadge,
                    const SizedBox(width: AppSpace.md),
                    text,
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: continuePill,
                ),
              ],
            );
          }
          return Row(
            children: [
              iconBadge,
              const SizedBox(width: AppSpace.md),
              text,
              continuePill,
            ],
          );
        },
      ),
    );
  }
}

class QuranStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final String? subtitle;
  final VoidCallback? onTap;

  const QuranStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.all(AppSpace.xs),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: iconColor.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Icon(icon, color: iconColor, size: AppIcon.sm),
          ),
          const SizedBox(height: AppSpace.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: textTheme.titleSmall.copyWith(
                color: palette.text,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: textTheme.caption.copyWith(color: palette.textMuted),
              maxLines: 1,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpace.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                subtitle!,
                style: textTheme.captionBold.copyWith(color: iconColor),
                maxLines: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Three-column summary row showing streak, daily Quran minutes, and bookmarks.
class QuranDailyStatsRow extends StatelessWidget {
  final int streak;
  final int minutesToday;
  final int dailyGoalMinutes;
  final int bookmarksCount;
  final VoidCallback onBookmarksTap;

  const QuranDailyStatsRow({
    super.key,
    required this.streak,
    required this.minutesToday,
    required this.dailyGoalMinutes,
    required this.bookmarksCount,
    required this.onBookmarksTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final progressPct = dailyGoalMinutes > 0
        ? (minutesToday / dailyGoalMinutes * 100).clamp(0, 100).toInt()
        : 0;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.xs,
        AppSpace.lg,
        AppSpace.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: QuranStatCard(
              label: 'أيام التتابع',
              value: '$streak',
              icon: Icons.local_fire_department_rounded,
              iconColor: palette.gold,
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: QuranStatCard(
              label: 'قراءة اليوم',
              value: '$minutesToday د',
              icon: Icons.timer_outlined,
              iconColor: palette.primary,
              subtitle: '$progressPct% من الهدف',
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: QuranStatCard(
              label: 'المحفوظات',
              value: '$bookmarksCount',
              icon: Icons.bookmark_rounded,
              iconColor: palette.gold,
              onTap: onBookmarksTap,
            ),
          ),
        ],
      ),
    );
  }
}
