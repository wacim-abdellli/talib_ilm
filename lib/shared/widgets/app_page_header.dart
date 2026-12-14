import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_palette.dart';

/// Unified 44x44 leading badge shared across all 5 primary navigation headers.
///
/// Renders either a feature icon inside a soft tinted frame or a brand emblem
/// image (for Home and More) inside the same Calm Scholar squircle geometry.
class AppHeaderBadge extends StatelessWidget {
  final IconData? icon;
  final String? assetPath;
  final String? tooltip;
  final VoidCallback? onTap;
  final bool goldAccent;

  const AppHeaderBadge({
    super.key,
    this.icon,
    this.assetPath,
    this.tooltip,
    this.onTap,
    this.goldAccent = false,
  }) : assert(icon != null || assetPath != null);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderColor = goldAccent
        ? palette.gold.withValues(alpha: 0.35)
        : palette.border;

    final badgeBox = Container(
      width: AppSize.tap,
      height: AppSize.tap,
      padding: const EdgeInsetsDirectional.all(AppSpace.xs),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: palette.shadow,
      ),
      child: assetPath != null
          ? ClipRRect(
              borderRadius: AppRadius.smRadius,
              child: Image.asset(
                assetPath!,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  icon ?? Icons.auto_stories_rounded,
                  size: AppIcon.lg,
                  color: palette.gold,
                ),
              ),
            )
          : Container(
              decoration: BoxDecoration(
                color: goldAccent ? palette.goldSoft : palette.primarySoft,
                borderRadius: AppRadius.smRadius,
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: AppIcon.md,
                  color: goldAccent ? palette.gold : palette.onPrimarySoft,
                ),
              ),
            ),
    );

    if (onTap == null) return badgeBox;

    return Semantics(
      button: true,
      label: tooltip ?? '',
      child: Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap?.call();
            },
            borderRadius: AppRadius.mdRadius,
            child: badgeBox,
          ),
        ),
      ),
    );
  }
}

/// Unified circular action button (<= 48dp accessible hit area) used in page headers.
class AppHeaderCircleAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;

  const AppHeaderCircleAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              onPressed();
            },
            customBorder: const CircleBorder(),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSize.tap,
                minHeight: AppSize.tap,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Container(
                  width: AppSize.buttonSmallMinHeight,
                  height: AppSize.buttonSmallMinHeight,
                  decoration: BoxDecoration(
                    color: palette.surfaceRaised,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.border),
                    boxShadow: palette.shadow,
                  ),
                  child: Center(
                    child: Icon(
                      icon,
                      size: AppIcon.md,
                      color: iconColor ?? palette.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Unified raised pill action/status chip (with >= 48dp touch area) used across headers.
class AppHeaderPillChip extends StatelessWidget {
  final IconData icon;
  final String? label;
  final String tooltip;
  final VoidCallback? onTap;
  final Color? bgColor;
  final Color? fgColor;
  final Color? iconColor;
  final Color? borderColor;

  const AppHeaderPillChip({
    super.key,
    required this.icon,
    required this.tooltip,
    this.label,
    this.onTap,
    this.bgColor,
    this.fgColor,
    this.iconColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final resolvedBg = bgColor ?? palette.surfaceRaised;
    final resolvedFg = fgColor ?? palette.primary;
    final resolvedIcon = iconColor ?? resolvedFg;
    final resolvedBorder = borderColor ?? palette.border;

    final pill = Container(
      constraints: const BoxConstraints(
        minHeight: AppSize.buttonSmallMinHeight,
        minWidth: AppSize.buttonSmallMinHeight,
      ),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: label == null ? AppSpace.sm : AppSpace.md,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: resolvedBorder),
        boxShadow: palette.shadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: AppIcon.sm, color: resolvedIcon),
          if (label != null) ...[
            const SizedBox(width: AppSpace.xs),
            Flexible(
              child: Text(
                label!,
                style: context.text.captionBold.copyWith(color: resolvedFg),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );

    final inner = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSize.tap,
        minWidth: AppSize.tap,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: pill,
      ),
    );

    return Semantics(
      button: onTap != null,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: onTap == null
            ? inner
            : Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onTap?.call();
                  },
                  borderRadius: AppRadius.pillRadius,
                  child: inner,
                ),
              ),
      ),
    );
  }
}

/// Consistent Title + calm 1-line Subtitle block shared by primary page headers.
class AppHeaderTitleBlock extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool singleLineTitle;
  final int subtitleMaxLines;
  final bool compactTitle;

  const AppHeaderTitleBlock({
    super.key,
    required this.title,
    this.subtitle,
    this.singleLineTitle = true,
    this.subtitleMaxLines = 1,
    this.compactTitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final baseStyle = compactTitle ? textTheme.titleSmall : textTheme.title;

    final titleWidget = Text(
      title,
      style: baseStyle.copyWith(
        color: palette.text,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.3,
        height: 1.25,
      ),
      maxLines: singleLineTitle ? 1 : 2,
      overflow: TextOverflow.ellipsis,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (singleLineTitle)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: titleWidget,
          )
        else
          titleWidget,
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xxs),
          Text(
            subtitle!,
            style: textTheme.caption.copyWith(
              color: palette.textMuted,
              height: 1.35,
            ),
            maxLines: subtitleMaxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}
