import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../core/utils/arabic_digits.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../data/models/khatmah_plan.dart';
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

/// Mode selector button for switching between daily pages and target finish date.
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

/// Quick-log bottom sheet for marking today's Khatmah wird or outside-app
/// reading pages completed using one-tap presets or numeral input.
class KhatmahRecordPagesSheet extends StatefulWidget {
  final KhatmahPlan plan;

  const KhatmahRecordPagesSheet({super.key, required this.plan});

  static Future<int?> show(BuildContext context, {required KhatmahPlan plan}) {
    return AppSheet.show<int>(
      context: context,
      builder: (_) => KhatmahRecordPagesSheet(plan: plan),
    );
  }

  @override
  State<KhatmahRecordPagesSheet> createState() =>
      _KhatmahRecordPagesSheetState();
}

class _KhatmahRecordPagesSheetState extends State<KhatmahRecordPagesSheet> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  String? _error;

  @override
  void initState() {
    super.initState();
    final defaultPages = widget.plan
        .pagesRemainingToday(DateTime.now())
        .clamp(1, widget.plan.remainingPages);
    _controller = TextEditingController(text: '$defaultPages');
    _controller.addListener(_clearErrorOnEdit);
  }

  void _clearErrorOnEdit() {
    if (_error != null) setState(() => _error = null);
  }

  @override
  void dispose() {
    _controller.removeListener(_clearErrorOnEdit);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _selectPreset(int count) {
    HapticFeedback.selectionClick();
    final clamped = count.clamp(1, widget.plan.remainingPages);
    final str = '$clamped';
    _controller.value = TextEditingValue(
      text: str,
      selection: TextSelection.collapsed(offset: str.length),
    );
    if (_error != null) setState(() => _error = null);
  }

  void _submit() {
    final parsed = int.tryParse(toWesternDigits(_controller.text.trim()));
    if (parsed == null || parsed < 1 || parsed > widget.plan.remainingPages) {
      setState(() {
        _error = 'أدخل عددًا بين 1 و ${widget.plan.remainingPages}.';
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final remToday = widget.plan.pagesRemainingToday(DateTime.now());
    final maxRem = widget.plan.remainingPages;
    final presets = <({String label, int value})>[
      if (remToday > 0 && remToday <= maxRem)
        (label: 'أتممت ورد اليوم ($remToday ص)', value: remToday),
      (label: '+1 صفحة', value: 1),
      if (maxRem >= 5) (label: '+5 صفحات', value: 5),
      if (maxRem >= 20) (label: '+جزء (20 ص)', value: 20),
    ];

    return AppSheet(
      titleText: 'تسجيل القراءة',
      icon: Icons.check_circle_outline_rounded,
      showCloseButton: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'الصفحات التالية في خطتك تبدأ من الصفحة ${widget.plan.nextPage} من ${KhatmahPlan.mushafPageCount}.',
                    style: text.bodySmall.copyWith(color: palette.textMuted),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xs,
                    children: [
                      for (final p in presets)
                        KhatmahQuickChip(
                          label: p.label,
                          highlighted: true,
                          onTap: () => _selectPreset(p.value),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.md),
                  KhatmahFieldLabel(
                    text: 'عدد الصفحات المقروءة (متبقي حتى ص ${KhatmahPlan.mushafPageCount}: $maxRem)',
                  ),
                  const SizedBox(height: AppSpace.xs),
                  KhatmahNumberStepperField(
                    controller: _controller,
                    focusNode: _focusNode,
                    minValue: 1,
                    maxValue: maxRem,
                    hintText: '1',
                    errorText: _error,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) {
                      final entered = int.tryParse(
                        toWesternDigits(value.text.trim()),
                      );
                      if (entered == null || entered < 1 || entered > maxRem) {
                        return const SizedBox.shrink();
                      }
                      final unread = widget.plan.nextUnreadPages(entered);
                      final targetPage = unread.isEmpty
                          ? KhatmahPlan.mushafPageCount
                          : unread.last;
                      final preview = targetPage >= KhatmahPlan.mushafPageCount
                          ? 'ستُتم بهذه التلاوة آخر صفحة في المصحف (${KhatmahPlan.mushafPageCount}).'
                          : 'ستصل بهذه القراءة إلى الصفحة $targetPage من ${KhatmahPlan.mushafPageCount}.';
                      return Text(
                        preview,
                        style: text.caption.copyWith(color: palette.primary),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          AppButton(
            label: 'تسجيل التقدم',
            icon: Icons.check_rounded,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
