import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../app/theme/app_palette.dart';
import 'app_sheet.dart';

/// Shared Hijri & Gregorian formatting and interactive calendar sheet used by
/// both Home and Prayer headers without duplication.
class AppHeaderDateHelper {
  AppHeaderDateHelper._();

  static int _cachedDay = -1;
  static int _cachedMonth = -1;
  static int _cachedYear = -1;
  static String _cachedHijriStr = '';
  static String _cachedShortHijriStr = '';

  static void _ensureHijriCache(DateTime date) {
    if (_cachedDay == date.day &&
        _cachedMonth == date.month &&
        _cachedYear == date.year &&
        _cachedHijriStr.isNotEmpty) {
      return;
    }
    try {
      HijriCalendar.setLocal('ar');
      final h = HijriCalendar.fromDate(date);
      _cachedHijriStr = '${h.hDay} ${h.longMonthName} ${h.hYear} هـ';
      _cachedShortHijriStr = '${h.hDay} ${h.longMonthName}';
      _cachedDay = date.day;
      _cachedMonth = date.month;
      _cachedYear = date.year;
    } catch (_) {
      _cachedHijriStr = '';
      _cachedShortHijriStr = '';
    }
  }

  static String formatHijri(DateTime date) {
    _ensureHijriCache(date);
    return _cachedHijriStr;
  }

  static String formatShortHijri(DateTime date) {
    _ensureHijriCache(date);
    return _cachedShortHijriStr;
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
