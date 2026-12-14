import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';

/// Compact action tile rendered inside [AyahActionMenuSheet].
class AyahActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const AyahActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 160 || textScale > 1.25;
        final iconBadge = Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: AppIcon.sm, color: color),
        );
        final textContent = Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: stacked
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Text(
              title,
              textAlign: stacked ? TextAlign.center : TextAlign.start,
              style: textTheme.bodySmall.copyWith(
                color: palette.text,
                fontWeight: FontWeight.bold,
              ),
              maxLines: stacked ? 2 : 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              textAlign: stacked ? TextAlign.center : TextAlign.start,
              style: textTheme.caption.copyWith(color: palette.textMuted),
              maxLines: stacked ? 2 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );

        return Semantics(
          button: true,
          label: '$title: $subtitle',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadius.mdRadius,
              child: Container(
                constraints: BoxConstraints(minHeight: stacked ? 84 : 64),
                padding: const EdgeInsetsDirectional.all(AppSpace.sm),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(
                    color: palette.border.withValues(alpha: 0.7),
                  ),
                ),
                child: stacked
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          iconBadge,
                          const SizedBox(height: AppSpace.xs),
                          textContent,
                        ],
                      )
                    : Row(
                        children: [
                          iconBadge,
                          const SizedBox(width: AppSpace.xs),
                          Expanded(child: textContent),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
