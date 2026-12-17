import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../app/theme/app_palette.dart';
import 'app_sheet.dart';

/// Clean, open editorial header container shared across primary navigation tabs.
///
/// Sits directly on [AppPalette.bg] with uniform [AppSpace.xl] horizontal alignment
/// so cards below carry the visual weight without card-on-card boxiness.
class AppHeaderContainer extends StatelessWidget {
  final Widget child;
  final bool useSafeAreaTop;
  final bool showBottomDivider;
  final EdgeInsetsGeometry? padding;

  const AppHeaderContainer({
    super.key,
    required this.child,
    this.useSafeAreaTop = false,
    this.showBottomDivider = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final effectivePadding = padding ??
        const EdgeInsetsDirectional.fromSTEB(
          AppSpace.xl,
          AppSpace.sm,
          AppSpace.xl,
          AppSpace.xs,
        );

    final inner = Padding(
      padding: effectivePadding,
      child: child,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.bg,
        border: showBottomDivider
            ? Border(
                bottom: BorderSide(
                  color: palette.border.withValues(alpha: 0.4),
                ),
              )
            : null,
      ),
      child: useSafeAreaTop ? SafeArea(bottom: false, child: inner) : inner,
    );
  }
}

/// Shared Hijri & Gregorian formatting and interactive calendar sheet used by
/// both Home and Prayer headers without duplication.
class AppHeaderDateHelper {
  AppHeaderDateHelper._();

  static int _cachedDay = -1;
  static int _cachedMonth = -1;
  static int _cachedYear = -1;
  static String _cachedHijriStr = '';

  static String formatHijri(DateTime date) {
    if (_cachedDay == date.day &&
        _cachedMonth == date.month &&
        _cachedYear == date.year &&
        _cachedHijriStr.isNotEmpty) {
      return _cachedHijriStr;
    }
    try {
      HijriCalendar.setLocal('ar');
      final h = HijriCalendar.fromDate(date);
      _cachedHijriStr = '${h.hDay} ${h.longMonthName} ${h.hYear} هـ';
      _cachedDay = date.day;
      _cachedMonth = date.month;
      _cachedYear = date.year;
    } catch (_) {
      _cachedHijriStr = '';
    }
    return _cachedHijriStr;
  }

  static void showCalendarSheet(
    BuildContext context, {
    DateTime? date,
    String? hijriOverride,
    String? gregorianOverride,
  }) {
    final palette = context.palette;
    final textTheme = context.text;
    final now = date ?? DateTime.now();
    final resolvedHijri =
        (hijriOverride != null && hijriOverride.isNotEmpty)
            ? hijriOverride
            : formatHijri(now);
    final resolvedGregorian =
        (gregorianOverride != null && gregorianOverride.isNotEmpty)
            ? gregorianOverride
            : '${now.day}/${now.month}/${now.year}';

    AppSheet.show<void>(
      context: context,
      builder: (ctx) => AppSheet(
        showHandle: true,
        padding: const EdgeInsets.all(AppSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_month_rounded,
              size: AppIcon.hero,
              color: palette.gold,
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              'التاريخ اليوم',
              style: textTheme.titleSmall.copyWith(
                fontWeight: AppFontWeight.bold,
                color: palette.text,
              ),
            ),
            if (resolvedHijri.isNotEmpty) ...[
              const SizedBox(height: AppSpace.sm),
              Text(
                resolvedHijri,
                style: textTheme.title.copyWith(
                  fontWeight: AppFontWeight.bold,
                  color: palette.gold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: AppSpace.xs),
            Text(
              'الموافق ميلادياً: $resolvedGregorian م',
              style: textTheme.caption.copyWith(
                color: palette.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.md),
          ],
        ),
      ),
    );
  }
}

/// Full-width 2-part horizontal strip grouping Location (Part 1) and Date
/// (Part 2) on a single unified line for both Home and Prayer headers.
class AppLocationDateStrip extends StatelessWidget {
  final String city;
  final String dateText;
  final VoidCallback onLocationTap;
  final VoidCallback? onDateTap;

  const AppLocationDateStrip({
    super.key,
    required this.city,
    required this.dateText,
    required this.onLocationTap,
    this.onDateTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: palette.border),
      ),
      child: ClipRRect(
        borderRadius: AppRadius.mdRadius,
        child: Row(
          children: [
            Expanded(
              child: _StripSegment(
                icon: Icons.location_on_rounded,
                text: city,
                trailingIcon: Icons.keyboard_arrow_down_rounded,
                semanticLabel: 'موقع الصلاة: $city. اضغط لتغيير المدينة',
                tooltip: 'مواقيت الصلاة في $city',
                onTap: onLocationTap,
              ),
            ),
            if (dateText.isNotEmpty) ...[
              Container(
                width: AppSpace.xxs / 2,
                height: AppSpace.xl,
                color: palette.border,
              ),
              Expanded(
                child: _StripSegment(
                  icon: Icons.calendar_today_rounded,
                  text: dateText,
                  tabularNumbers: true,
                  semanticLabel: 'التاريخ: $dateText',
                  tooltip: 'التاريخ اليوم',
                  onTap: onDateTap,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StripSegment extends StatelessWidget {
  final IconData icon;
  final String text;
  final IconData? trailingIcon;
  final String semanticLabel;
  final String tooltip;
  final VoidCallback? onTap;
  final bool tabularNumbers;

  const _StripSegment({
    required this.icon,
    required this.text,
    this.trailingIcon,
    required this.semanticLabel,
    required this.tooltip,
    this.onTap,
    this.tabularNumbers = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final inner = Container(
      constraints: const BoxConstraints(minHeight: AppSize.tap),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: AppIcon.sm,
            color: palette.gold,
          ),
          const SizedBox(width: AppSpace.xs),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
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
        ? inner
        : Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onTap?.call();
              },
              child: inner,
            ),
          );

    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: Tooltip(
        message: tooltip,
        child: wrapped,
      ),
    );
  }
}

/// Clean 40x40 leading badge aligned flush with the start screen margin
/// while preserving a >= 48dp hit target when interactive.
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
              color: palette.surfaceMuted,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(
                color: palette.border.withValues(alpha: 0.6),
              ),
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
              child: Align(
                alignment: AlignmentDirectional.centerStart,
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

/// Clean borderless header icon button (>= 48dp touch area, 20dp crisp glyph).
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

/// Lightweight flat tonal pill chip (36dp visual height inside >= 48dp touch
/// area when interactive) used for compact counts and theme/streak indicators.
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
    final resolvedBg = bgColor ?? palette.surfaceMuted;
    final resolvedFg = fgColor ?? palette.primary;
    final resolvedIcon = iconColor ?? resolvedFg;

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
        border: borderColor != null ? Border.all(color: borderColor!) : null,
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

/// Consistent Title + calm Subtitle lockup shared by all 5 primary page headers.
class AppHeaderTitleBlock extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? customSubtitle;
  final bool singleLineTitle;
  final int subtitleMaxLines;
  final bool compactTitle;

  const AppHeaderTitleBlock({
    super.key,
    required this.title,
    this.subtitle,
    this.customSubtitle,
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
        if (customSubtitle != null) ...[
          const SizedBox(height: AppSpace.xxs),
          customSubtitle!,
        ] else if (subtitle != null && subtitle!.isNotEmpty) ...[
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
