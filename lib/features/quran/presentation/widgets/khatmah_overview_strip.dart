import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_card.dart';

/// Compact summary metrics card rendered at the top of `KhatmahPage`.
class KhatmahOverviewStrip extends StatelessWidget {
  final int activeCount;
  final int bestStreak;
  final int totalCompletedPages;

  const KhatmahOverviewStrip({
    super.key,
    required this.activeCount,
    required this.bestStreak,
    required this.totalCompletedPages,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppCard(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: _MetricCell(
              icon: Icons.flag_rounded,
              color: palette.primary,
              value: '$activeCount',
              label: 'نشطة',
            ),
          ),
          Expanded(
            child: _MetricCell(
              icon: Icons.local_fire_department_rounded,
              color: palette.gold,
              value: '$bestStreak ي',
              label: 'أطول التزام',
            ),
          ),
          Expanded(
            child: _MetricCell(
              icon: Icons.auto_stories_rounded,
              color: palette.success,
              value: '$totalCompletedPages',
              label: 'صفحة منجزة',
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _MetricCell({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: AppIcon.sm, color: color),
        const SizedBox(height: AppSpace.xxs),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: text.titleSmall.copyWith(
              color: palette.text,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: text.caption.copyWith(color: palette.textMuted),
          ),
        ),
      ],
    );
  }
}
