import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_palette.dart';

/// Unified 40x40 leading badge shared across all 5 primary navigation headers.
///
/// Renders a single clean Calm Scholar container: either a soft borderless
/// tinted icon badge (Prayer, Ilm, Adhkar) or a crisp emblem tile (Home, More).
class AppHeaderBadge extends StatelessWidget {
  final IconData? icon;
  final String? assetPath;
  final String? tooltip;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool goldAccent;

  const AppHeaderBadge({
    super.key,
    this.icon,
    this.assetPath,
    this.tooltip,
    this.onTap,
    this.onLongPress,
    this.goldAccent = false,
  }) : assert(icon != null || assetPath != null);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final badgeBox = assetPath != null
        ? Container(
            width: AppSize.headerBadge,
            height: AppSize.headerBadge,
            padding: const EdgeInsetsDirectional.all(AppSpace.xs),
            decoration: BoxDecoration(
              color: palette.surfaceRaised,
              borderRadius: AppRadius.mdRadius,
              boxShadow: palette.shadow,
            ),
            child: ClipRRect(
              borderRadius: AppRadius.smRadius,
              child: Image.asset(
                assetPath!,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  icon ?? Icons.auto_stories_rounded,
                  size: AppIcon.md,
                  color: palette.gold,
                ),
              ),
            ),
          )
        : Container(
            width: AppSize.headerBadge,
            height: AppSize.headerBadge,
            decoration: BoxDecoration(
              color: goldAccent ? palette.goldSoft : palette.primarySoft,
              borderRadius: AppRadius.mdRadius,
            ),
            child: Center(
              child: Icon(
                icon,
                size: AppIcon.md,
                color: goldAccent ? palette.gold : palette.onPrimarySoft,
              ),
            ),
          );

    if (onTap == null && onLongPress == null) return badgeBox;

    final inkChild = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap?.call();
              },
        onLongPress: onLongPress,
        splashColor: onTap == null ? Colors.transparent : null,
        highlightColor: onTap == null ? Colors.transparent : null,
        hoverColor: onTap == null ? Colors.transparent : null,
        borderRadius: AppRadius.mdRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSize.tap,
            minHeight: AppSize.tap,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: badgeBox,
          ),
        ),
      ),
    );

    if (onTap == null) return inkChild;

    return Semantics(
      button: true,
      label: tooltip ?? '',
      child: Tooltip(
        message: tooltip ?? '',
        child: inkChild,
      ),
    );
  }
}

/// Clean borderless header icon button (>= 48dp touch area, no white circle border).
class AppHeaderIconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;

  const AppHeaderIconAction({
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSize.tap,
            minHeight: AppSize.tap,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkResponse(
              onTap: () {
                HapticFeedback.lightImpact();
                onPressed();
              },
              radius: AppSpace.xl,
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Icon(
                  icon,
                  size: AppIcon.md,
                  color: iconColor ?? palette.textMuted,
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
        minHeight: AppSize.headerPill,
        minWidth: AppSize.headerPill,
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

    return Semantics(
      button: onTap != null,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: onTap == null
            ? pill
            : Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onTap?.call();
                  },
                  borderRadius: AppRadius.pillRadius,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSize.tap,
                      minWidth: AppSize.tap,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: pill,
                    ),
                  ),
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
