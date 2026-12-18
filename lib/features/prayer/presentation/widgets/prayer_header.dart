import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Clean Calm Scholar Prayer Header matching HomeHeader:
/// Tier 1: Mosque badge + Prayer title/subtitle + warm Hijri date pill.
/// Tier 2: Full-width 2-part [AppLocationDateStrip] pairing Location & Gregorian Date on one line.
class PrayerHeader extends StatelessWidget {
  final String city;
  final String gregorianDate;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback? onOpenPrayerSettings;
  final VoidCallback onOpenQibla;

  const PrayerHeader({
    super.key,
    required this.city,
    required this.gregorianDate,
    required this.onOpenLocationSettings,
    this.onOpenPrayerSettings,
    required this.onOpenQibla,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shortHijri = AppHeaderDateHelper.formatShortHijri(DateTime.now());

    return AppHeaderContainer(
      useSafeAreaTop: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const AppHeaderBadge(icon: Icons.mosque_rounded),
              const SizedBox(width: AppSpace.md),
              const Expanded(
                child: AppHeaderTitleBlock(
                  title: 'مواقيت الصلاة',
                  subtitle: 'أوقات الصلوات الخمس والنوافل',
                  subtitleMaxLines: 1,
                ),
              ),
              if (shortHijri.isNotEmpty) ...[
                const SizedBox(width: AppSpace.xs),
                AppHeaderPillChip(
                  icon: Icons.dark_mode_rounded,
                  label: shortHijri,
                  tooltip: 'التاريخ الهجري اليوم',
                  bgColor: palette.goldSoft,
                  fgColor: palette.gold,
                  iconColor: palette.gold,
                  borderColor: palette.gold.withValues(alpha: 0.35),
                  onTap: () => AppHeaderDateHelper.showCalendarSheet(
                    context,
                    gregorianOverride: gregorianDate,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          AppLocationDateStrip(
            city: city,
            dateText: gregorianDate,
            onLocationTap: onOpenLocationSettings,
            onDateTap: () => AppHeaderDateHelper.showCalendarSheet(
              context,
              gregorianOverride: gregorianDate,
            ),
          ),
        ],
      ),
    );
  }
}
