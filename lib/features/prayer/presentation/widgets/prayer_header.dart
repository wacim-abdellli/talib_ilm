import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Unified Calm Scholar header for the Prayer Times screen matching sibling tab
/// headers with the 44x44 badge, title+subtitle lockup, circular actions, and pill bar.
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
        AppSpace.md,
        AppSpace.xl,
        AppSpace.sm,
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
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
                const SizedBox(width: AppSpace.xs),
                AppHeaderCircleAction(
                  icon: Icons.explore_outlined,
                  tooltip: 'بوصلة القبلة',
                  onPressed: onOpenQibla,
                ),
                AppHeaderCircleAction(
                  icon: Icons.tune_rounded,
                  tooltip: 'إعدادات الصلاة والتنبيهات',
                  onPressed: onOpenPrayerSettings ?? onOpenLocationSettings,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),

            // Pill Status Strip matching HomeHeader Tier 2
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Material(
                    color: palette.surfaceRaised,
                    borderRadius: AppRadius.pillRadius,
                    child: InkWell(
                      onTap: onOpenLocationSettings,
                      borderRadius: AppRadius.pillRadius,
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSize.tap,
                        ),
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
                              color: palette.gold,
                              size: AppIcon.sm,
                            ),
                            const SizedBox(width: AppSpace.xs),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  city,
                                  style: context.text.captionBold.copyWith(
                                    color: palette.text,
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpace.xs),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: palette.textMuted,
                              size: AppIcon.sm,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  flex: 2,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: AppSize.tap),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.sm,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceRaised,
                      borderRadius: AppRadius.pillRadius,
                      border: Border.all(color: palette.border),
                      boxShadow: palette.shadow,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          color: palette.gold,
                          size: AppIcon.sm,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              gregorianDate,
                              style: context.text.captionBold.copyWith(
                                color: palette.text,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
