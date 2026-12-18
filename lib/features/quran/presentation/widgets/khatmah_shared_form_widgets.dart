import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import 'khatmah_form_components.dart';

/// Shared form field header rendered cleanly outside input borders in Khatmah forms.
class KhatmahFieldLabel extends StatelessWidget {
  final String text;

  const KhatmahFieldLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.text;
    return Text(
      text,
      style: typo.label.copyWith(
        color: palette.text,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

/// Shared tokenized decoration builder for Khatmah text fields.
InputDecoration buildKhatmahInputDecoration(
  BuildContext context, {
  required String hintText,
  Widget? suffixIcon,
  String? errorText,
}) {
  final palette = context.palette;
  final text = context.text;
  return InputDecoration(
    hintText: hintText,
    hintStyle: text.bodySmall.copyWith(color: palette.textSubtle),
    counterText: '',
    errorText: errorText,
    filled: true,
    fillColor: palette.surfaceMuted,
    isDense: false,
    contentPadding: const EdgeInsetsDirectional.symmetric(
      horizontal: AppSpace.lg,
      vertical: AppSpace.md,
    ),
    suffixIcon: suffixIcon,
    border: OutlineInputBorder(
      borderRadius: AppRadius.mdRadius,
      borderSide: BorderSide(color: palette.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: AppRadius.mdRadius,
      borderSide: BorderSide(color: palette.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: AppRadius.mdRadius,
      borderSide: BorderSide(color: palette.primary, width: 1.5),
    ),
  );
}

/// Accessible quick-pick pill chip for numeric Khatmah presets.
class KhatmahQuickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  const KhatmahQuickChip({
    super.key,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: highlighted ? palette.primarySoft : palette.surfaceMuted,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillRadius,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.headerPill),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillRadius,
              border: Border.all(
                color: highlighted ? palette.primary : palette.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.captionBold.copyWith(
                      color: highlighted ? palette.onPrimarySoft : palette.text,
                    ),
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

/// Mode selector button for switching between Khatmah form modes.
class KhatmahModeOptionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const KhatmahModeOptionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final bg = selected ? palette.primarySoft : palette.surfaceMuted;
    final fg = selected ? palette.onPrimarySoft : palette.textMuted;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: bg,
        borderRadius: AppRadius.mdRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdRadius,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.sm,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdRadius,
              border: Border.all(
                color: selected ? palette.primary : palette.border,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: AppIcon.sm, color: fg),
                const SizedBox(width: AppSpace.xs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.captionBold.copyWith(color: fg),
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

/// Selectable calendar tile showing required daily pace for a chosen finish date.
class KhatmahTargetDateTile extends StatelessWidget {
  final DateTime date;
  final int suggestedPages;
  final VoidCallback onTap;

  const KhatmahTargetDateTile({
    super.key,
    required this.date,
    required this.suggestedPages,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final formatted = formatKhatmahArabicWeekdayDate(date);

    return Material(
      color: palette.surfaceMuted,
      borderRadius: AppRadius.mdRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.tap),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpace.lg),
            child: Row(
              children: [
                Icon(Icons.calendar_month_rounded, color: palette.primary),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatted,
                        style: text.body.copyWith(color: palette.text),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        'المطلوب تقريبًا $suggestedPages صفحة يوميًا',
                        style: text.caption.copyWith(color: palette.textMuted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.edit_calendar_rounded, color: palette.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Selectable option card describing an exact page-jump consequence.
class KhatmahChoiceTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool isWarning;
  final VoidCallback onTap;

  const KhatmahChoiceTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.isWarning = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final activeBg = isWarning ? palette.goldSoft : palette.primarySoft;
    final activeFg = isWarning ? palette.gold : palette.onPrimarySoft;
    final border = selected
        ? (isWarning ? palette.gold : palette.primary)
        : palette.border;

    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: selected ? activeBg : palette.surfaceMuted,
        borderRadius: AppRadius.mdRadius,
        child: InkWell(
          borderRadius: AppRadius.mdRadius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsetsDirectional.all(AppSpace.md),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: border, width: selected ? 1.5 : 1.0),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: AppIcon.md,
                  color: selected ? activeFg : palette.textMuted,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            icon,
                            size: AppIcon.sm,
                            color: selected ? activeFg : palette.text,
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Flexible(
                            child: Text(
                              title,
                              style: text.label.copyWith(
                                color: selected ? activeFg : palette.text,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        subtitle,
                        style: text.caption.copyWith(
                          color: selected ? activeFg : palette.textMuted,
                        ),
                      ),
                    ],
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
