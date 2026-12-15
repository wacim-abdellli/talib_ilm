import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/constants/app_strings.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../core/services/adhan_settings_service.dart';
import '../../../../core/services/iqama_timing_policy.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/section_header.dart';

/// Card inside prayer settings allowing the user to toggle Iqama reminders and
/// customize each prayer's (and Jumua's) Adhan-to-Iqama interval to match their masjid.
class IqamaSettingsCard extends StatelessWidget {
  final AdhanSettings settings;
  final ValueChanged<AdhanSettings> onSettingsChanged;

  const IqamaSettingsCard({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final hasCustomOffsets = settings.iqamaMinutesAfterAdhan.isNotEmpty;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionHeader(
                  title: 'أوقات الإقامة حسب مسجدك',
                  padding: EdgeInsets.zero,
                ),
              ),
              if (hasCustomOffsets)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: palette.primary,
                    minimumSize: const Size(AppSize.tap, AppSize.tap),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.sm,
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onSettingsChanged(
                      settings.copyWith(iqamaMinutesAfterAdhan: const {}),
                    );
                  },
                  child: Text(
                    'استعادة الافتراضي',
                    style: textTheme.captionBold.copyWith(
                      color: palette.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تذكير موعد الإقامة',
                        style: textTheme.bodyBold.copyWith(
                          color: palette.text,
                        ),
                      ),
                      Text(
                        settings.enabled
                            ? 'إرسال تنبيه عند حلول موعد إقامة الصلاة في المسجد'
                            : 'يتطلب إشعار الإقامة تفعيل تنبيهات الصلاة بالأعلى؛ وتستمر مواقيت الإقامة في العد التنازلي',
                        style: textTheme.caption.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: settings.iqamaReminders,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    onSettingsChanged(settings.copyWith(iqamaReminders: val));
                  },
                  activeThumbColor: palette.primary,
                  activeTrackColor: palette.primarySoft,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Divider(color: palette.border, height: 1),
          const SizedBox(height: AppSpace.md),
          IqamaIntervalSettings(
            settings: settings,
            onSettingsChanged: onSettingsChanged,
          ),
        ],
      ),
    );
  }
}

/// Personal mosque interval controls. These are user-entered estimates, not
/// official or automatically sourced congregation schedules.
class IqamaIntervalSettings extends StatelessWidget {
  final AdhanSettings settings;
  final ValueChanged<AdhanSettings> onSettingsChanged;

  const IqamaIntervalSettings({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'الفاصل من الأذان إلى الإقامة حسب مسجدك',
          style: textTheme.bodyBold.copyWith(color: palette.text),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          'هذه إعدادات شخصية تقديرية وليست جدولاً رسمياً. اضبطها وفق مسجدك المحلي؛ والجمعة لها فاصل مستقل.',
          style: textTheme.caption.copyWith(color: palette.textMuted),
        ),
        const SizedBox(height: AppSpace.sm),
        for (final entry in [
          (AppStrings.prayerFajr, AppStrings.prayerFajr, false),
          (AppStrings.prayerDhuhr, AppStrings.prayerDhuhr, false),
          (AppStrings.prayerAsr, AppStrings.prayerAsr, false),
          (AppStrings.prayerMaghrib, AppStrings.prayerMaghrib, false),
          (AppStrings.prayerIsha, AppStrings.prayerIsha, false),
          ('الجمعة', AppStrings.prayerDhuhr, true),
        ])
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpace.xs),
            child: _IqamaOffsetRow(
              label: entry.$1,
              prayerName: entry.$2,
              isJumua: entry.$3,
              settings: settings,
              onSettingsChanged: onSettingsChanged,
            ),
          ),
      ],
    );
  }
}

class _IqamaOffsetRow extends StatelessWidget {
  final String label;
  final String prayerName;
  final bool isJumua;
  final AdhanSettings settings;
  final ValueChanged<AdhanSettings> onSettingsChanged;

  const _IqamaOffsetRow({
    required this.label,
    required this.prayerName,
    required this.isJumua,
    required this.settings,
    required this.onSettingsChanged,
  });

  void _setMinutes(int nextMinutes) {
    final clamped = nextMinutes.clamp(0, 180);
    final key = isJumua ? IqamaTimingPolicy.jumuaKey : prayerName;
    final updated = Map<String, int>.of(settings.iqamaMinutesAfterAdhan)
      ..[key] = clamped;
    onSettingsChanged(settings.copyWith(iqamaMinutesAfterAdhan: updated));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final offsets = settings.iqamaMinutesAfterAdhan;
    final minutes = IqamaTimingPolicy.minutesAfterAdhan(
      prayerName,
      isJumua: isJumua,
      configuredMinutes: offsets,
    );

    final stepper = Container(
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            tooltip: 'إنقاص دقيقة لـ $label',
            enabled: minutes > 0,
            onTap: () {
              HapticFeedback.selectionClick();
              _setMinutes(minutes - 1);
            },
          ),
          Semantics(
            label: 'الفاصل بين الأذان والإقامة لصلاة $label',
            value: '$minutes دقيقة',
            child: DropdownButton<int>(
              value: minutes,
              underline: const SizedBox.shrink(),
              dropdownColor: palette.surfaceRaised,
              icon: Icon(
                Icons.arrow_drop_down_rounded,
                color: palette.primary,
                size: AppIcon.md,
              ),
              style: textTheme.captionBold.copyWith(color: palette.text),
              items: [
                for (var value = 0; value <= 180; value++)
                  DropdownMenuItem<int>(
                    value: value,
                    child: Text('$value دقيقة'),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                HapticFeedback.selectionClick();
                _setMinutes(value);
              },
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            tooltip: 'زيادة دقيقة لـ $label',
            enabled: minutes < 180,
            onTap: () {
              HapticFeedback.selectionClick();
              _setMinutes(minutes + 1);
            },
          ),
        ],
      ),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.tap),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              label,
              style: textTheme.bodyBold.copyWith(color: palette.text),
            ),
            stepper,
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: AppRadius.smRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSize.tap,
              minHeight: AppSize.tap,
            ),
            child: Center(
              child: Icon(
                icon,
                size: AppIcon.md,
                color: enabled ? palette.primary : palette.textSubtle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
