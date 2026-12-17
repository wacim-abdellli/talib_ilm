import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Clean, open Calm Scholar header for the Prayer Times screen matching
/// sibling tab headers across Tier 1 title/actions and Tier 2 metadata chips.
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
                  subtitle: 'الصلوات الخمس والقبلة',
                  subtitleMaxLines: 2,
                ),
              ),
              AppHeaderIconAction(
                icon: Icons.explore_outlined,
                tooltip: 'بوصلة القبلة',
                iconColor: palette.primary,
                onPressed: onOpenQibla,
              ),
              AppHeaderIconAction(
                icon: Icons.tune_rounded,
                tooltip: 'إعدادات الصلاة والتنبيهات',
                iconColor: palette.textMuted,
                onPressed: onOpenPrayerSettings ?? onOpenLocationSettings,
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
                semanticLabel: 'موقع الصلاة: $city',
                tooltip: 'تغيير موقع الصلاة',
                onTap: onOpenLocationSettings,
              ),
              AppHeaderMetaChip(
                icon: Icons.calendar_today_rounded,
                iconColor: palette.gold,
                text: gregorianDate,
                tabularNumbers: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
