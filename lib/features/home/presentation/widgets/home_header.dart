import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/app_shell.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../favorites/presentation/favorites_page.dart';

/// Re-architected Home Header: Dual-tier luxury Islamic editorial layout
/// Tier 1: Brand emblem badge + Personalized greeting & du'a + Quick actions (Search & Qibla)
/// Tier 2: Interactive Location pill & Gregorian/Hijri Calendar pill
class HomeHeader extends StatelessWidget {
  final String city;
  final String greeting;
  final String? greetingSubtitle;
  final VoidCallback? onLocationTap;
  final VoidCallback? onSearchTap;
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
    this.onSearchTap,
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
                  width: 1.5,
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
              'تطبيق إسلامي شامل لطلب العلم الشرعي، حفظ المتون، القرآن الكريم، ومواقيت الصلاة.',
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
    final now = DateTime.now();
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
        // ==========================================
        // Tier 1: Brand & Greeting + Action Controls
        // ==========================================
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
            const SizedBox(width: AppSpace.xs),

            AppHeaderCircleAction(
              icon: Icons.search_rounded,
              tooltip: 'البحث في المتون والكتب',
              onPressed: onSearchTap ?? () => AppShell.switchToTab(context, 2),
            ),
            AppHeaderCircleAction(
              icon: Icons.bookmark_border_rounded,
              tooltip: 'المفضلة والمحفوظات',
              onPressed: onFavoritesTap ?? () {
                Navigator.push(
                  context,
                  buildFadeRoute(page: const FavoritesPage()),
                );
              },
            ),
          ],
        ),

        const SizedBox(height: AppSpace.sm),

        // ==========================================
        // Tier 2: Dedicated Interactive Status Strip
        // ==========================================
        Row(
          children: [
            // Interactive Location Pill
            Expanded(
              flex: 2,
              child: _HeaderLocationChip(
                city: city,
                onTap: onLocationTap ?? () => AppShell.switchToTab(context, 1),
              ),
            ),
            if (hijriStr.isNotEmpty) ...[
              const SizedBox(width: AppSpace.sm),
              // Hijri Date Pill (Calendar icon, clean typography, no star)
              Expanded(
                flex: 3,
                child: _HeaderDateChip(
                  hijriStr: hijriStr,
                  onTap: onDateTap ?? () => _defaultDateTap(context, hijriStr),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _HeaderLocationChip extends StatelessWidget {
  final String city;
  final VoidCallback? onTap;

  const _HeaderLocationChip({
    required this.city,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Semantics(
      label: 'موقع الصلاة: $city. اضغط لتفاصيل مواقيت الصلاة',
      button: true,
      child: Tooltip(
        message: 'مواقيت الصلاة في $city',
        child: Material(
          color: palette.surfaceRaised,
          borderRadius: AppRadius.pillRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillRadius,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSize.tap),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.sm,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.pillRadius,
                border: Border.all(color: palette.border),
                boxShadow: palette.shadow,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    size: AppIcon.sm,
                    color: palette.gold,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        city,
                        style: textTheme.caption.copyWith(
                          color: palette.text,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.xxs),
                  Icon(
                    Icons.unfold_more_rounded,
                    size: AppIcon.sm,
                    color: palette.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderDateChip extends StatelessWidget {
  final String hijriStr;
  final VoidCallback? onTap;

  const _HeaderDateChip({
    required this.hijriStr,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Semantics(
      label: 'التاريخ الهجري: $hijriStr',
      button: true,
      child: Tooltip(
        message: 'التاريخ الهجري',
        child: Material(
          color: palette.surfaceRaised,
          borderRadius: AppRadius.pillRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillRadius,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSize.tap),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.sm,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.pillRadius,
                border: Border.all(color: palette.border),
                boxShadow: palette.shadow,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: AppIcon.sm,
                    color: palette.gold,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        hijriStr,
                        style: textTheme.caption.copyWith(
                          color: palette.text,
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

