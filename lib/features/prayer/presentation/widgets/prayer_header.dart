import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Clean Calm Scholar Prayer Header matching HomeHeader:
/// Tier 1: Mosque badge + Prayer page title & subtitle (zero redundant hero action icons).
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
    return AppHeaderContainer(
      useSafeAreaTop: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppHeaderBadge(icon: Icons.mosque_rounded),
              SizedBox(width: AppSpace.md),
              Expanded(
                child: AppHeaderTitleBlock(
                  title: 'مواقيت الصلاة',
                  subtitle: 'أوقات الصلوات الخمس والنوافل',
                  subtitleMaxLines: 1,
                ),
              ),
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
