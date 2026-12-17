import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Clean single-row Calm Scholar header for the Prayer Times screen matching
/// sibling tab headers across alignment, typography, and trailing icon actions.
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AppHeaderBadge(icon: Icons.mosque_rounded),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: AppHeaderTitleBlock(
              title: 'مواقيت الصلاة',
              customSubtitle: Semantics(
                button: true,
                label: 'موقع الصلاة: $city، اضغط للتغيير',
                child: Tooltip(
                  message: 'تغيير موقع الصلاة',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onOpenLocationSettings();
                      },
                      borderRadius: AppRadius.smRadius,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          vertical: AppSpace.xxs,
                        ),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpace.xs,
                          runSpacing: AppSpace.xxs,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: AppIcon.sm,
                                  color: palette.gold,
                                ),
                                const SizedBox(width: AppSpace.xxs),
                                Flexible(
                                  child: Text(
                                    city,
                                    style: context.text.captionBold.copyWith(
                                      color: palette.primary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: AppIcon.sm,
                                  color: palette.primary,
                                ),
                              ],
                            ),
                            Text(
                              '·  $gregorianDate',
                              style: context.text.caption.copyWith(
                                color: palette.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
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
    );
  }
}
