import 'package:flutter/material.dart';

import '../../../../app/app.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/app_shell.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../../../shared/widgets/app_sheet.dart';

/// Clean Calm Scholar Home Header:
/// Tier 1: Flush brand emblem + time-of-day greeting & subtitle + warm live period pill.
/// Tier 2: Full-width 2-part [AppLocationDateStrip] pairing Location & Hijri Date on one line.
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

  static ({IconData icon, String label}) _momentForHour(int hour) {
    if (hour >= 4 && hour < 7) {
      return (icon: Icons.wb_twilight_rounded, label: 'الفجر');
    }
    if (hour >= 7 && hour < 12) {
      return (icon: Icons.wb_sunny_rounded, label: 'الصباح');
    }
    if (hour >= 12 && hour < 15) {
      return (icon: Icons.light_mode_rounded, label: 'الظهر');
    }
    if (hour >= 15 && hour < 18) {
      return (icon: Icons.wb_cloudy_rounded, label: 'العصر');
    }
    if (hour >= 18 && hour < 20) {
      return (icon: Icons.nights_stay_outlined, label: 'المساء');
    }
    return (icon: Icons.bedtime_rounded, label: 'الليل');
  }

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
                fontWeight: AppFontWeight.bold,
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final date = currentDate ?? DateTime.now();
    final hijriStr = AppHeaderDateHelper.formatHijri(date);
    final moment = _momentForHour(date.hour);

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
            const SizedBox(width: AppSpace.xs),
            AppHeaderPillChip(
              icon: moment.icon,
              label: moment.label,
              tooltip: 'أذكار هذا الوقت',
              bgColor: palette.goldSoft,
              fgColor: palette.gold,
              iconColor: palette.gold,
              borderColor: palette.gold.withValues(alpha: 0.35),
              onTap: () => AppShell.switchToTab(context, 3),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        AppLocationDateStrip(
          city: city,
          dateText: hijriStr,
          onLocationTap: onLocationTap ?? () => AppShell.switchToTab(context, 1),
          onDateTap: onDateTap ??
              () => AppHeaderDateHelper.showCalendarSheet(
                    context,
                    date: date,
                    hijriOverride: hijriStr,
                  ),
        ),
      ],
    );
  }
}
