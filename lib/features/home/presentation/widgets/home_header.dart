import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../../../app/app.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/app_shell.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../../../shared/widgets/app_sheet.dart';

/// Clean, open Calm Scholar Home Header:
/// Tier 1: Tappable brand emblem + time-of-day greeting & peaceful subtitle.
/// Tier 2: Compact inline tonal metadata chips for prayer city & Hijri date.
class HomeHeader extends StatelessWidget {
  final String city;
  final String greeting;
  final String? greetingSubtitle;
  final VoidCallback? onLocationTap;
  final VoidCallback? onFavoritesTap;
  final VoidCallback? onQiblaTap;
  final VoidCallback? onEmblemTap;
  final VoidCallback? onDateTap;
  @visibleForTesting
  final DateTime? currentDate;

  const HomeHeader({
    super.key,
    required this.city,
    required this.greeting,
    this.greetingSubtitle,
    this.onLocationTap,
    this.onFavoritesTap,
    this.onQiblaTap,
    this.onEmblemTap,
    this.onDateTap,
    this.currentDate,
  });

  void _defaultEmblemTap(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    AppSheet.show<void>(
      context: context,
      builder: (ctx) => AppSheet(
        showHandle: true,
        padding: const EdgeInsets.all(AppSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSize.navH,
              height: AppSize.navH,
              padding: const EdgeInsetsDirectional.all(AppSpace.xs),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: AppRadius.lgRadius,
                border: Border.all(
                  color: palette.gold,
                  width: AppSpace.xxs * 0.75,
                ),
                boxShadow: palette.shadow,
              ),
              child: ClipRRect(
                borderRadius: AppRadius.mdRadius,
                child: Image.asset(
                  palette.logoSymbol,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              'طالب العلم',
              style: textTheme.title.copyWith(
                fontWeight: FontWeight.bold,
                color: palette.text,
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              '«مَن سَلَكَ طَرِيقاً يَلْتَمِسُ فِيهِ عِلْماً، سَهَّلَ اللَّهُ لَهُ بِهِ طَرِيقاً إِلَى الجَنَّةِ»',
              textAlign: TextAlign.center,
              style: textTheme.sacred.copyWith(
                color: palette.gold,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              ilmVisibilityService.isIlmHidden
                  ? 'تطبيق إسلامي شامل للقرآن الكريم، الأذكار اليومية، ومواقيت الصلاة.'
                  : 'تطبيق إسلامي شامل لطلب العلم الشرعي، حفظ المتون، القرآن الكريم، ومواقيت الصلاة.',
              textAlign: TextAlign.center,
              style: textTheme.caption.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: AppSpace.md),
          ],
        ),
      ),
    );
  }

  void _defaultDateTap(BuildContext context, String hijri) {
    final palette = context.palette;
    final textTheme = context.text;
    final now = currentDate ?? DateTime.now();
    final gregorian = '${now.day}/${now.month}/${now.year} م';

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
                fontWeight: FontWeight.bold,
                color: palette.text,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              hijri,
              style: textTheme.title.copyWith(
                fontWeight: FontWeight.bold,
                color: palette.gold,
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              'الموافق ميلادياً: $gregorian',
              style: textTheme.caption.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: AppSpace.md),
          ],
        ),
      ),
    );
  }

  static int _cachedDay = -1;
  static int _cachedMonth = -1;
  static int _cachedYear = -1;
  static String _cachedHijriStr = '';

  static String _formatHijri(DateTime date) {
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final date = currentDate ?? DateTime.now();
    final hijriStr = _formatHijri(date);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AppHeaderBadge(
              assetPath: palette.logoSymbol,
              tooltip: 'طالب العلم',
              goldAccent: true,
              onTap: onEmblemTap ?? () => _defaultEmblemTap(context),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: AppHeaderTitleBlock(
                title: greeting,
                subtitle:
                    greetingSubtitle ?? 'حيّاك الله في رياض العلم والخير',
                singleLineTitle: false,
                subtitleMaxLines: 2,
                compactTitle: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          children: [
            AppHeaderMetaChip(
              icon: Icons.location_on_rounded,
              iconColor: palette.gold,
              text: city,
              trailingIcon: Icons.keyboard_arrow_down_rounded,
              semanticLabel: 'موقع الصلاة: $city. اضغط لتفاصيل مواقيت الصلاة',
              tooltip: 'مواقيت الصلاة في $city',
              onTap: onLocationTap ?? () => AppShell.switchToTab(context, 1),
            ),
            if (hijriStr.isNotEmpty)
              AppHeaderMetaChip(
                icon: Icons.calendar_today_rounded,
                iconColor: palette.gold,
                text: hijriStr,
                tabularNumbers: true,
                semanticLabel: 'التاريخ الهجري: $hijriStr',
                tooltip: 'التاريخ الهجري',
                onTap: onDateTap ?? () => _defaultDateTap(context, hijriStr),
              ),
          ],
        ),
      ],
    );
  }
}
