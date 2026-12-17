import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Unified Calm Scholar header for the Prayer Times screen matching sibling tab
/// headers inside [AppHeaderShell] and [AppHeaderDock].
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

    return Container(
      color: palette.bg,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.xl,
        AppSpace.sm,
        AppSpace.xl,
        AppSpace.xs,
      ),
      child: SafeArea(
        bottom: false,
        child: AppHeaderShell(
          bottomDock: AppHeaderDock(
            startFlex: 3,
            endFlex: 2,
            start: AppHeaderDockSegment(
              icon: Icons.location_on_rounded,
              iconColor: palette.gold,
              text: city,
              trailingIcon: Icons.keyboard_arrow_down_rounded,
              semanticLabel: 'موقع الصلاة: $city',
              tooltip: 'تغيير موقع الصلاة',
              onTap: onOpenLocationSettings,
            ),
            end: AppHeaderDockSegment(
              icon: Icons.calendar_today_rounded,
              iconColor: palette.gold,
              text: gregorianDate,
              centerContent: true,
              tabularNumbers: true,
            ),
          ),
          child: Row(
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
                onPressed: onOpenPrayerSettings ?? onOpenLocationSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
