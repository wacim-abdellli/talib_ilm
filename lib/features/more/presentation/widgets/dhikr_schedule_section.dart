import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/services/dhikr_moment_service.dart';

/// Schedule & honest daily-count section for "لحظة ذكر":
/// shows live `ظهر اليوم: X من N`, exact interval, quick presets including
/// 13/14-friendly stepper `[+] N [-]`, slider `1..50`, and time window presets.
class DhikrScheduleSection extends StatelessWidget {
  final DhikrMomentSettings settings;
  final int shownToday;
  final ValueChanged<DhikrMomentSettings> onChanged;
  final Future<void> Function(bool isStart) onPickTime;

  const DhikrScheduleSection({
    super.key,
    required this.settings,
    required this.shownToday,
    required this.onChanged,
    required this.onPickTime,
  });

  static const List<int> _presets = [5, 10, 13, 15, 20, 30, 40, 50];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final inWindow = DhikrMomentService.isWithinWindow(settings);
    final intervalMin = DhikrMomentService.computeIntervalMinutes(settings);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'متى تحب أن تراها؟',
          style: text.titleSmall.copyWith(
            color: palette.text,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          _frequencyDescription(intervalMin),
          style: text.bodySmall.copyWith(color: palette.textMuted),
        ),
        const SizedBox(height: AppSpace.sm),

        // Live honest status strip confirming exact daily cap & active window.
        Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.sm,
          ),
          decoration: BoxDecoration(
            color: palette.surfaceMuted,
            borderRadius: AppRadius.mdRadius,
            border: Border.all(color: palette.border),
          ),
          child: Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.today_rounded,
                    size: AppIcon.sm,
                    color: palette.primary,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Text(
                    'ظهر اليوم: $shownToday من ${settings.timesPerDay}',
                    style: text.captionBold.copyWith(color: palette.text),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.sm,
                  vertical: AppSpace.xxs,
                ),
                decoration: BoxDecoration(
                  color: inWindow
                      ? palette.success.withValues(alpha: 0.14)
                      : palette.goldSoft,
                  borderRadius: AppRadius.pillRadius,
                ),
                child: Text(
                  !settings.enabled
                      ? 'متوقف حالياً'
                      : inWindow
                      ? 'ضمن وقت الظهور'
                      : 'خارج الفترة — متوقف مؤقتاً',
                  style: text.captionBold.copyWith(
                    color: !settings.enabled
                        ? palette.textMuted
                        : inWindow
                        ? palette.success
                        : palette.gold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final count in _presets) ...[
                ChoiceChip(
                  label: Text('$count'),
                  selected: settings.timesPerDay == count,
                  onSelected: (selected) {
                    if (selected) {
                      HapticFeedback.selectionClick();
                      onChanged(settings.copyWith(timesPerDay: count));
                    }
                  },
                  selectedColor: palette.primarySoft,
                  labelStyle: text.captionBold.copyWith(
                    color: settings.timesPerDay == count
                        ? palette.onPrimarySoft
                        : palette.text,
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xs),

        // Exact stepper [+] N [-] alongside 1..50 slider for arbitrary counts like 13 or 14.
        Row(
          children: [
            IconButton(
              tooltip: 'زيادة عدد المرات',
              onPressed: settings.timesPerDay >=
                      DhikrMomentService.maxAppearancesPerDay
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      onChanged(
                        settings.copyWith(
                          timesPerDay: settings.timesPerDay + 1,
                        ),
                      );
                    },
              icon: Icon(Icons.add_circle_outline_rounded, color: palette.primary),
            ),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Slider(
                  value: settings.timesPerDay.toDouble(),
                  min: 1,
                  max: DhikrMomentService.maxAppearancesPerDay.toDouble(),
                  divisions: DhikrMomentService.maxAppearancesPerDay - 1,
                  label: '${settings.timesPerDay}',
                  onChanged: (value) => onChanged(
                    settings.copyWith(timesPerDay: value.round()),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'إنقاص عدد المرات',
              onPressed: settings.timesPerDay <= 1
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      onChanged(
                        settings.copyWith(
                          timesPerDay: settings.timesPerDay - 1,
                        ),
                      );
                    },
              icon: Icon(
                Icons.remove_circle_outline_rounded,
                color: palette.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),

        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            _WindowPresetChip(
              label: 'طوال اليوم (24 س)',
              selected: settings.isAllDay,
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(settings.copyWith(startMinutes: 0, endMinutes: 1440));
              },
            ),
            _WindowPresetChip(
              label: '8 ص – 10 م',
              selected: settings.startMinutes == 8 * 60 &&
                  settings.endMinutes == 22 * 60,
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(
                  settings.copyWith(startMinutes: 8 * 60, endMinutes: 22 * 60),
                );
              },
            ),
            _WindowPresetChip(
              label: '6 ص – 11 م',
              selected: settings.startMinutes == 6 * 60 &&
                  settings.endMinutes == 23 * 60,
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(
                  settings.copyWith(startMinutes: 6 * 60, endMinutes: 23 * 60),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onPickTime(true),
                icon: const Icon(Icons.wb_sunny_outlined, size: AppIcon.sm),
                label: Text('من ${_formatMomentTime(settings.startMinutes)}'),
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onPickTime(false),
                icon: const Icon(Icons.nights_stay_outlined, size: AppIcon.sm),
                label: Text(
                  settings.isAllDay
                      ? 'إلى 12:00 ص'
                      : 'إلى ${_formatMomentTime(settings.endMinutes)}',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _frequencyDescription(int intervalMinutes) {
    final timesLabel = settings.timesPerDay == 1
        ? 'مرة واحدة'
        : settings.timesPerDay == 2
        ? 'مرتان'
        : settings.timesPerDay <= 10
        ? '${settings.timesPerDay} مرات'
        : '${settings.timesPerDay} مرة';
    final gapLabel = intervalMinutes <= 0
        ? ''
        : intervalMinutes < 60
        ? ' (تذكير كل $intervalMinutes دقيقة تقريباً)'
        : ' (تذكير كل ${intervalMinutes ~/ 60} س'
              '${intervalMinutes % 60 > 0 ? ' و${intervalMinutes % 60} د' : ''} تقريباً)';
    return '$timesLabel يومياً كحد أقصى$gapLabel';
  }

  static String _formatMomentTime(int minutes) {
    final normalized = minutes % 1440;
    final hour = (normalized ~/ 60) % 24;
    final minute = normalized % 60;
    final period = hour < 12 ? 'ص' : 'م';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }
}

class _WindowPresetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _WindowPresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? palette.primarySoft : palette.surfaceMuted,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.headerPill),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillRadius,
              border: Border.all(
                color: selected ? palette.primary : palette.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: context.text.captionBold.copyWith(
                    color: selected ? palette.onPrimarySoft : palette.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
