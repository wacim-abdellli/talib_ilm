import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_palette.dart';

/// Unified Calm Scholar header surface shared across all 5 primary navigation
/// pages (Home, Prayer, 'Ilm, Adhkar, and More).
///
/// Renders a luminous gradient surface with a soft atmospheric halo, hairline
/// accent border, optional recessed bottom status dock, and a lightweight
/// settle-safe entrance transition.
class AppHeaderShell extends StatelessWidget {
  final Widget child;
  final Widget? bottomDock;
  final bool goldAccent;
  final bool animateEntrance;

  const AppHeaderShell({
    super.key,
    required this.child,
    this.bottomDock,
    this.goldAccent = false,
    this.animateEntrance = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final banner = Container(
      decoration: BoxDecoration(
        gradient: palette.headerGradient(goldAccent: goldAccent),
        borderRadius: AppRadius.lgRadius,
        border: Border.all(
          color: goldAccent
              ? palette.gold.withValues(alpha: 0.28)
              : palette.border,
        ),
        boxShadow: palette.shadow,
      ),
      child: ClipRRect(
        borderRadius: AppRadius.lgRadius,
        child: Stack(
          children: [
            PositionedDirectional(
              top: -AppSpace.xl,
              end: -AppSpace.lg,
              child: IgnorePointer(
                child: Container(
                  width: AppSize.navH + AppSpace.xxxl,
                  height: AppSize.navH + AppSpace.xxxl,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.headerHaloColor(goldAccent: goldAccent),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: -AppSpace.xxl,
              start: AppSpace.xl,
              child: IgnorePointer(
                child: Container(
                  width: AppSize.navH + AppSpace.md,
                  height: AppSize.navH + AppSpace.md,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette
                        .headerHaloColor(goldAccent: goldAccent)
                        .withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpace.md,
                    AppSpace.md,
                    AppSpace.md,
                    bottomDock != null ? AppSpace.sm : AppSpace.md,
                  ),
                  child: child,
                ),
                if (bottomDock != null) ...[
                  Divider(
                    height: AppSpace.xxs / 2,
                    color: palette.border.withValues(alpha: 0.55),
                  ),
                  bottomDock!,
                ],
              ],
            ),
          ],
        ),
      ),
    );

    if (!animateEntrance || disableAnimations) {
      return banner;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: AppMotion.base,
      curve: AppMotion.smoothOut,
      child: banner,
      builder: (context, progress, childWidget) {
        return Opacity(
          opacity: 0.86 + (0.14 * progress),
          child: Transform.translate(
            offset: Offset(0, (1.0 - progress) * AppSpace.xs),
            child: childWidget,
          ),
        );
      },
    );
  }
}

/// Recessed two-segment status/dock strip anchored cleanly inside the bottom
/// of [AppHeaderShell].
class AppHeaderDock extends StatelessWidget {
  final Widget start;
  final Widget? end;
  final int startFlex;
  final int endFlex;

  const AppHeaderDock({
    super.key,
    required this.start,
    this.end,
    this.startFlex = 1,
    this.endFlex = 1,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      color: palette.headerDockBg,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(flex: startFlex, child: start),
          if (end != null) ...[
            Container(
              width: AppSpace.xxs / 2,
              height: AppSpace.xl,
              color: palette.border.withValues(alpha: 0.75),
            ),
            Expanded(flex: endFlex, child: end!),
          ],
        ],
      ),
    );
  }
}

/// Single segment inside [AppHeaderDock] supporting optional tap ripple,
/// semantic label, tooltip, leading/trailing icons, and scale-safe typography.
class AppHeaderDockSegment extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String text;
  final IconData? trailingIcon;
  final String? semanticLabel;
  final String? tooltip;
  final VoidCallback? onTap;
  final bool centerContent;
  final bool tabularNumbers;

  const AppHeaderDockSegment({
    super.key,
    required this.icon,
    this.iconColor,
    required this.text,
    this.trailingIcon,
    this.semanticLabel,
    this.tooltip,
    this.onTap,
    this.centerContent = false,
    this.tabularNumbers = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final row = Container(
      constraints: BoxConstraints(
        minHeight: onTap != null ? AppSize.tap : AppSize.headerPill,
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      child: Row(
        mainAxisAlignment:
            centerContent ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: AppIcon.sm,
            color: iconColor ?? palette.gold,
          ),
          const SizedBox(width: AppSpace.xs),
          Flexible(
            fit: centerContent ? FlexFit.loose : FlexFit.tight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: centerContent
                  ? AlignmentDirectional.center
                  : AlignmentDirectional.centerStart,
              child: Text(
                text,
                style: textTheme.captionBold.copyWith(
                  color: palette.text,
                  fontFeatures: tabularNumbers
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
                maxLines: 1,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: AppSpace.xxs),
            Icon(
              trailingIcon,
              size: AppIcon.sm,
              color: palette.textMuted,
            ),
          ],
        ],
      ),
    );

    final Widget wrapped = onTap == null
        ? row
        : Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onTap?.call();
              },
              child: row,
            ),
          );

    if (tooltip == null && semanticLabel == null) {
      return wrapped;
    }

    return Semantics(
      button: onTap != null,
      label: semanticLabel ?? tooltip ?? text,
      child: tooltip != null
          ? Tooltip(message: tooltip!, child: wrapped)
          : wrapped,
    );
  }
}

/// Unified 40x40 leading badge shared across all 5 primary navigation headers.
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

    final badgeBox = assetPath != null
        ? Container(
            width: AppSize.headerBadge,
            height: AppSize.headerBadge,
            padding: const EdgeInsetsDirectional.all(AppSpace.xs),
            decoration: BoxDecoration(
              color: palette.surfaceRaised,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(
                color: goldAccent
                    ? palette.gold.withValues(alpha: 0.35)
                    : palette.border,
              ),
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
              border: Border.all(
                color: (goldAccent ? palette.gold : palette.primary)
                    .withValues(alpha: 0.25),
              ),
            ),
            child: Center(
              child: Icon(
                icon,
                size: AppIcon.md,
                color: goldAccent ? palette.gold : palette.onPrimarySoft,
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
        ),
      ),
    );
  }
}

/// Sculpted circular header icon button (>= 48dp touch area, 36dp circle dish,
/// 20dp crisp glyph).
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
                child: Container(
                  width: AppSize.headerPill,
                  height: AppSize.headerPill,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.surfaceRaised.withValues(alpha: 0.9),
                    border: Border.all(
                      color: palette.border.withValues(alpha: 0.75),
                    ),
                  ),
                  alignment: AlignmentDirectional.center,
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
      ),
    );
  }
}

/// Unified raised pill action/status chip (with >= 48dp touch area when interactive)
/// used across primary tab headers.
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
      constraints: BoxConstraints(
        minHeight: AppSize.headerPill,
        minWidth: AppSize.headerPill,
        maxWidth: AppSize.navH + AppSpace.lg,
      ),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: label == null ? AppSpace.sm : AppSpace.md,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: resolvedBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: AppIcon.sm, color: resolvedIcon),
          if (label != null) ...[
            const SizedBox(width: AppSpace.xs),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label!,
                  style: context.text.captionBold.copyWith(color: resolvedFg),
                  maxLines: 1,
                ),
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

/// Consistent Title + calm 1-line/2-line Subtitle block shared by primary page headers.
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
        fontWeight: AppFontWeight.bold,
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
