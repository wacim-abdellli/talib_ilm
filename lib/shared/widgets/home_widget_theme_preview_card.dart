import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/widget_preview_palette.dart';
import '../../core/services/home_widget_snapshot.dart';

/// Live mini preview of the home-screen prayer widget showing how the card
/// renders under Auto / Light / Dark widget theme settings.
class HomeWidgetThemePreviewCard extends StatelessWidget {
  final WidgetThemeMode mode;

  const HomeWidgetThemePreviewCard({super.key, required this.mode});

  static const _samplePrayers = <(String, String, IconData, bool)>[
    ('الفجر', '05:20', Icons.wb_twilight_rounded, false),
    ('الظهر', '12:07', Icons.wb_sunny_rounded, true),
    ('العصر', '03:11', Icons.wb_sunny_outlined, false),
    ('المغرب', '05:38', Icons.nights_stay_outlined, false),
    ('العشاء', '07:05', Icons.dark_mode_rounded, false),
  ];

  @override
  Widget build(BuildContext context) {
    final hostPalette = context.palette;
    final preview = resolveWidgetPreviewPalette(context, mode);
    final text = context.text;
    final summary = widgetThemeModeSummary(context, mode);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'معاينة أداة الصلاة: $summary',
          child: AnimatedContainer(
            duration: AppMotion.base,
            padding: const EdgeInsetsDirectional.all(AppSpace.md),
            decoration: BoxDecoration(
              color: preview.surface,
              borderRadius: AppRadius.lgRadius,
              border: Border.all(color: preview.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top header: Hijri date & city
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.xxs,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: AppIcon.xs,
                          color: preview.gold,
                        ),
                        const SizedBox(width: AppSpace.xxs),
                        Text(
                          '10 رجب 1448 هـ',
                          style: text.captionBold.copyWith(color: preview.text),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: AppIcon.xs,
                          color: preview.gold,
                        ),
                        const SizedBox(width: AppSpace.xxs),
                        Text(
                          'مكة المكرمة',
                          style: text.caption.copyWith(
                            color: preview.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),

                // Hero prayer band
                AnimatedContainer(
                  duration: AppMotion.base,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: AppSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: preview.surfaceMuted,
                    borderRadius: AppRadius.mdRadius,
                    border: Border.all(color: preview.border),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.xs,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsetsDirectional.all(
                              AppSpace.xs,
                            ),
                            decoration: BoxDecoration(
                              color: preview.goldSoft,
                              borderRadius: AppRadius.smRadius,
                            ),
                            child: Icon(
                              Icons.wb_sunny_rounded,
                              size: AppIcon.sm,
                              color: preview.gold,
                            ),
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الصلاة القادمة • 12:07 م',
                                style: text.caption.copyWith(
                                  color: preview.textMuted,
                                ),
                              ),
                              Text(
                                'صلاة الظهر',
                                style: text.labelBold.copyWith(
                                  color: preview.text,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.sm,
                          vertical: AppSpace.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: preview.surface,
                          borderRadius: AppRadius.smRadius,
                          border: Border.all(color: preview.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'الوقت المتبقي',
                              style: text.caption.copyWith(
                                color: preview.textMuted,
                              ),
                            ),
                            Text(
                              '02:14:35',
                              style: text.captionHeavy.copyWith(
                                color: preview.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.sm),

                // 5-prayer proportional mini strip
                Row(
                  children: [
                    for (final entry in _samplePrayers)
                      Expanded(
                        child: AnimatedContainer(
                          duration: AppMotion.base,
                          margin: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.xxs,
                          ),
                          padding: const EdgeInsetsDirectional.symmetric(
                            vertical: AppSpace.xs,
                            horizontal: AppSpace.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: entry.$4
                                ? preview.goldSoft
                                : Colors.transparent,
                            borderRadius: AppRadius.smRadius,
                            border: entry.$4
                                ? Border.all(color: preview.gold)
                                : null,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  entry.$3,
                                  size: AppIcon.xs,
                                  color: entry.$4
                                      ? preview.gold
                                      : preview.textMuted,
                                ),
                                const SizedBox(height: AppSpace.xxs),
                                Text(
                                  entry.$1,
                                  style: text.captionBold.copyWith(
                                    color: entry.$4
                                        ? preview.gold
                                        : preview.text,
                                  ),
                                ),
                                Text(
                                  entry.$2,
                                  style: text.caption.copyWith(
                                    color: entry.$4
                                        ? preview.text
                                        : preview.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: AppIcon.xs,
              color: hostPalette.textMuted,
            ),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              child: Text(
                summary,
                style: text.caption.copyWith(color: hostPalette.textMuted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
