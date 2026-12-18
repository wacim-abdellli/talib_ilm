import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/dhikr_overlay_palettes.dart';
import '../../../../core/services/dhikr_moment_service.dart';

/// Clean customization controls for the floating "لحظة ذكر" pop-up:
/// colors, font size, Arabic typeface, card width, opacity, position,
/// display duration, and content structure toggles.
class DhikrAppearanceSection extends StatelessWidget {
  final DhikrMomentStyle style;
  final ValueChanged<DhikrMomentStyle> onChanged;

  const DhikrAppearanceSection({
    super.key,
    required this.style,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'مظهر البطاقة العائمة',
                style: text.titleSmall.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onChanged(const DhikrMomentStyle());
              },
              child: Text(
                'الافتراضي',
                style: text.captionBold.copyWith(color: palette.primary),
              ),
            ),
          ],
        ),
        Text(
          'خصّص اللون، الخط، الحجم، ومكان الظهور بما يريح عينك.',
          style: text.caption.copyWith(color: palette.textMuted),
        ),
        const SizedBox(height: AppSpace.md),

        _GroupLabel(text: 'لون البطاقة'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final theme in DhikrOverlayPalette.all)
              _ColorSwatchChip(
                swatch: theme,
                selected: style.colorThemeKey == theme.key,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(style.copyWith(colorThemeKey: theme.key));
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),

        _GroupLabel(text: 'حجم الخط'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final entry in const [
              (value: DhikrOverlayFontSize.small, label: 'صغير'),
              (value: DhikrOverlayFontSize.medium, label: 'متوسط'),
              (value: DhikrOverlayFontSize.large, label: 'كبير'),
              (value: DhikrOverlayFontSize.xlarge, label: 'كبير جداً'),
            ])
              _OptionPill(
                label: entry.label,
                selected: style.fontSize == entry.value,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(style.copyWith(fontSize: entry.value));
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),

        _GroupLabel(text: 'نوع الخط'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final entry in const [
              (
                value: DhikrOverlayFontFamily.amiri,
                label: 'الأميري',
                family: 'Amiri',
              ),
              (
                value: DhikrOverlayFontFamily.cairo,
                label: 'القاهرة',
                family: 'Cairo',
              ),
              (
                value: DhikrOverlayFontFamily.scheherazade,
                label: 'شهرزاد',
                family: 'Scheherazade New',
              ),
              (
                value: DhikrOverlayFontFamily.system,
                label: 'الجهاز',
                family: null,
              ),
            ])
              _OptionPill(
                label: entry.label,
                previewFontFamily: entry.family,
                selected: style.fontFamily == entry.value,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(style.copyWith(fontFamily: entry.value));
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),

        _GroupLabel(text: 'حجم البطاقة'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final entry in const [
              (value: DhikrOverlayCardWidth.compact, label: 'مدمج'),
              (value: DhikrOverlayCardWidth.normal, label: 'عادي'),
              (value: DhikrOverlayCardWidth.wide, label: 'عريض'),
            ])
              _OptionPill(
                label: entry.label,
                selected: style.cardWidth == entry.value,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(style.copyWith(cardWidth: entry.value));
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),

        _GroupLabel(text: 'شفافية الخلفية'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final pct in DhikrMomentStyle.opacityPresetsPct)
              _OptionPill(
                label: '$pct%',
                selected: (style.opacity * 100).round() == pct,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(style.copyWith(opacity: pct / 100.0));
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),

        _GroupLabel(text: 'موقع الظهور على الشاشة'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final entry in const [
              (value: DhikrOverlayPosition.top, label: 'أعلى الشاشة'),
              (value: DhikrOverlayPosition.center, label: 'منتصف الشاشة'),
              (value: DhikrOverlayPosition.bottom, label: 'أسفل الشاشة'),
            ])
              _OptionPill(
                label: entry.label,
                selected: style.position == entry.value,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(style.copyWith(position: entry.value));
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),

        _GroupLabel(text: 'مدة الظهور'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final sec in DhikrMomentStyle.durationPresets)
              _OptionPill(
                label: '$sec ثوانٍ',
                selected: style.durationSeconds == sec,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(style.copyWith(durationSeconds: sec));
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),

        _GroupLabel(text: 'محتوى البطاقة'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            _ToggleChip(
              label: 'عنوان القسم',
              selected: style.showCategory,
              onTap: () => onChanged(
                style.copyWith(showCategory: !style.showCategory),
              ),
            ),
            _ToggleChip(
              label: 'المعنى أو المصدر',
              selected: style.showMeaning,
              onTap: () =>
                  onChanged(style.copyWith(showMeaning: !style.showMeaning)),
            ),
            _ToggleChip(
              label: 'توسيط النص',
              selected: style.centerText,
              onTap: () =>
                  onChanged(style.copyWith(centerText: !style.centerText)),
            ),
            _ToggleChip(
              label: 'شريط المدة',
              selected: style.showProgressBar,
              onTap: () => onChanged(
                style.copyWith(showProgressBar: !style.showProgressBar),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  final String text;
  const _GroupLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Text(
      text,
      style: context.text.captionBold.copyWith(color: palette.textMuted),
    );
  }
}

class _ColorSwatchChip extends StatelessWidget {
  final DhikrOverlayPalette swatch;
  final bool selected;
  final VoidCallback onTap;

  const _ColorSwatchChip({
    required this.swatch,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Semantics(
      button: true,
      selected: selected,
      label: 'لون ${swatch.label}',
      child: Material(
        color: selected ? palette.primarySoft : palette.surfaceMuted,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.headerPill),
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.xs,
              AppSpace.xs,
              AppSpace.md,
              AppSpace.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillRadius,
              border: Border.all(
                color: selected ? palette.primary : palette.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: AppIcon.md,
                  height: AppIcon.md,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: swatch.buildGradient(),
                    border: Border.all(color: swatch.border, width: 1.5),
                  ),
                  child: selected
                      ? Icon(
                          Icons.check_rounded,
                          size: AppIcon.xs,
                          color: swatch.text,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpace.xs),
                Text(
                  swatch.label,
                  style: text.captionBold.copyWith(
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

class _OptionPill extends StatelessWidget {
  final String label;
  final String? previewFontFamily;
  final bool selected;
  final VoidCallback onTap;

  const _OptionPill({
    required this.label,
    this.previewFontFamily,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final baseStyle = context.text.captionBold;
    final labelStyle = previewFontFamily != null
        ? DhikrOverlayPalette.buildFontChipStyle(
            color: selected ? palette.onPrimarySoft : palette.text,
            fontFamily: previewFontFamily,
          )
        : baseStyle.copyWith(
            color: selected ? palette.onPrimarySoft : palette.text,
          );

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
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [Text(label, style: labelStyle)],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Semantics(
      button: true,
      toggled: selected,
      label: label,
      child: Material(
        color: selected ? palette.primarySoft : palette.surfaceMuted,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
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
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: AppIcon.sm,
                  color: selected ? palette.onPrimarySoft : palette.textMuted,
                ),
                const SizedBox(width: AppSpace.xs),
                Text(
                  label,
                  style: text.captionBold.copyWith(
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
