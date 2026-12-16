import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/utils/arabic_digits.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import 'khatmah_record_pages_sheet.dart';

const List<String> khatmahArabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _khatmahArabicWeekdays = [
  'الإثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const List<String> _khatmahCalendarHeaders = [
  'س',
  'ح',
  'ن',
  'ث',
  'ر',
  'خ',
  'ج',
];

/// Formats a date using Arabic month names and Western digits (e.g. `15 يناير 2027`).
String formatKhatmahArabicDate(DateTime date) {
  return '${date.day} ${khatmahArabicMonths[date.month - 1]} ${date.year}';
}

/// Formats a date with its Arabic weekday name and month (e.g. `الجمعة، 15 يناير 2027`).
String formatKhatmahArabicWeekdayDate(DateTime date) {
  final dayName = _khatmahArabicWeekdays[date.weekday - 1];
  return '$dayName، ${formatKhatmahArabicDate(date)}';
}

/// Smooth capsule stepper `[ − ] [ 10 ] [ + ]` for Khatmah page inputs.
///
/// Users can tap `+`/`−` without opening the software keyboard, or tap the
/// centered field directly (cursor jumps cleanly to the right end of digits).
class KhatmahNumberStepperField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final int minValue;
  final int maxValue;
  final String hintText;
  final String decrementTooltip;
  final String incrementTooltip;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final String? errorText;

  const KhatmahNumberStepperField({
    super.key,
    required this.controller,
    required this.focusNode,
    this.minValue = 1,
    this.maxValue = 604,
    required this.hintText,
    this.decrementTooltip = 'إنقاص الرقم',
    this.incrementTooltip = 'زيادة الرقم',
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.errorText,
  });

  @override
  State<KhatmahNumberStepperField> createState() =>
      _KhatmahNumberStepperFieldState();
}

class _KhatmahNumberStepperFieldState extends State<KhatmahNumberStepperField> {
  static final FilteringTextInputFormatter _digitsFormatter =
      FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]'));

  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(KhatmahNumberStepperField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_handleFocusChange);
      widget.focusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_handleFocusChange);
    super.dispose();
  }

  void _handleFocusChange() {
    final focused = widget.focusNode.hasFocus;
    if (_hasFocus != focused) {
      setState(() => _hasFocus = focused);
    }
    if (focused) {
      _moveCursorToEnd();
    }
  }

  void _moveCursorToEnd() {
    final len = widget.controller.text.length;
    if (widget.controller.selection.baseOffset != len ||
        !widget.controller.selection.isCollapsed) {
      widget.controller.selection = TextSelection.collapsed(offset: len);
    }
  }

  int? _currentParsed() {
    final normalized = toWesternDigits(widget.controller.text.trim());
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  void _stepBy(int delta) {
    HapticFeedback.selectionClick();
    final fallback = int.tryParse(widget.hintText) ?? widget.minValue;
    final base = _currentParsed() ?? fallback;
    final next = (base + delta).clamp(widget.minValue, widget.maxValue);
    final str = '$next';
    widget.controller.value = TextEditingValue(
      text: str,
      selection: TextSelection.collapsed(offset: str.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final borderColor = hasError
        ? palette.error
        : (_hasFocus ? palette.primary : palette.border);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: AppSize.tap + AppSpace.xxs),
          decoration: BoxDecoration(
            color: palette.surfaceMuted,
            borderRadius: AppRadius.mdRadius,
            border: Border.all(
              color: borderColor,
              width: _hasFocus || hasError ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              _StepperActionButton(
                icon: Icons.add_rounded,
                tooltip: widget.incrementTooltip,
                onTap: () => _stepBy(1),
              ),
              Container(
                width: 1,
                height: AppSpace.xl,
                color: palette.border,
              ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: text.titleSmall.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.bold,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  inputFormatters: [_digitsFormatter],
                  textInputAction: widget.textInputAction,
                  onTap: _moveCursorToEnd,
                  onSubmitted: widget.onSubmitted,
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: text.bodySmall.copyWith(color: palette.textSubtle),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    filled: false,
                    isDense: false,
                    contentPadding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.sm,
                      vertical: AppSpace.md,
                    ),
                  ),
                ),
              ),
              Container(
                width: 1,
                height: AppSpace.xl,
                color: palette.border,
              ),
              _StepperActionButton(
                icon: Icons.remove_rounded,
                tooltip: widget.decrementTooltip,
                onTap: () => _stepBy(-1),
              ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpace.xs),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpace.sm),
            child: Text(
              widget.errorText!,
              style: text.caption.copyWith(color: palette.error),
            ),
          ),
        ],
      ],
    );
  }
}

class _StepperActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _StepperActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      width: AppSize.tap,
      height: AppSize.tap,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(
          icon,
          size: AppIcon.md,
          color: palette.primary,
        ),
      ),
    );
  }
}

/// Fast, Arabic-native target date selector sheet with full month names
/// (`يناير، فبراير، مارس...`) and Western digits (`0-9`).
class KhatmahDatePickerSheet extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;

  const KhatmahDatePickerSheet({
    super.key,
    required this.initialDate,
    required this.firstDate,
  });

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialDate,
    required DateTime firstDate,
  }) {
    return AppSheet.show<DateTime>(
      context: context,
      builder: (_) => KhatmahDatePickerSheet(
        initialDate: initialDate,
        firstDate: firstDate,
      ),
    );
  }

  @override
  State<KhatmahDatePickerSheet> createState() => _KhatmahDatePickerSheetState();
}

class _KhatmahDatePickerSheetState extends State<KhatmahDatePickerSheet> {
  late DateTime _selectedDate;
  late DateTime _displayedMonth;

  static const List<({String label, int days})> _quickDurations = [
    (label: 'أسبوع', days: 7),
    (label: 'أسبوعان', days: 14),
    (label: 'شهر', days: 30),
    (label: 'شهران', days: 60),
    (label: '3 أشهر', days: 90),
  ];

  @override
  void initState() {
    super.initState();
    final minDate = DateUtils.dateOnly(widget.firstDate);
    final initDate = DateUtils.dateOnly(widget.initialDate);
    _selectedDate = initDate.isBefore(minDate) ? minDate : initDate;
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    final nextMonth = DateTime(_displayedMonth.year, _displayedMonth.month + delta);
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    if (nextMonth.isBefore(minMonth)) return;
    setState(() => _displayedMonth = nextMonth);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final minDate = DateUtils.dateOnly(widget.firstDate);
    final minMonth = DateTime(minDate.year, minDate.month);
    final canGoPrev = _displayedMonth.isAfter(minMonth);

    final daysInMonth = DateUtils.getDaysInMonth(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    // Saturday = 0, Sunday = 1, ..., Friday = 6
    final firstWeekday = DateTime(_displayedMonth.year, _displayedMonth.month, 1).weekday;
    final leadingEmpty = (firstWeekday + 1) % 7;

    return AppSheet(
      titleText: 'اختر موعد الختم',
      icon: Icons.calendar_month_rounded,
      showCloseButton: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              for (final d in _quickDurations)
                KhatmahQuickChip(
                  label: d.label,
                  highlighted: _selectedDate.difference(minDate).inDays + 1 == d.days,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    final picked = DateUtils.dateOnly(
                      minDate.add(Duration(days: d.days - 1)),
                    );
                    Navigator.of(context).pop(picked);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.sm,
              vertical: AppSpace.xs,
            ),
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: palette.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'الشهر السابق',
                  onPressed: canGoPrev ? () => _changeMonth(-1) : null,
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    size: AppIcon.md,
                    color: canGoPrev ? palette.text : palette.textSubtle,
                  ),
                ),
                Text(
                  '${khatmahArabicMonths[_displayedMonth.month - 1]} ${_displayedMonth.year}',
                  style: text.titleSmall.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  tooltip: 'الشهر التالي',
                  onPressed: () => _changeMonth(1),
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    size: AppIcon.md,
                    color: palette.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: [
              for (final h in _khatmahCalendarHeaders)
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        vertical: AppSpace.xxs,
                      ),
                      child: Text(
                        h,
                        style: text.captionBold.copyWith(color: palette.textMuted),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xxs),
          Flexible(
            child: SingleChildScrollView(
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: leadingEmpty + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: AppSpace.xxs,
                  crossAxisSpacing: AppSpace.xxs,
                  childAspectRatio: 1.05,
                ),
                itemBuilder: (context, index) {
                  if (index < leadingEmpty) {
                    return const SizedBox.shrink();
                  }
                  final day = index - leadingEmpty + 1;
                  final cellDate = DateTime(
                    _displayedMonth.year,
                    _displayedMonth.month,
                    day,
                  );
                  final isDisabled = cellDate.isBefore(minDate);
                  final isSelected = DateUtils.isSameDay(cellDate, _selectedDate);
                  final isToday = DateUtils.isSameDay(cellDate, minDate);

                  return Material(
                    color: isSelected ? palette.primary : Colors.transparent,
                    borderRadius: AppRadius.smRadius,
                    child: InkWell(
                      borderRadius: AppRadius.smRadius,
                      onTap: isDisabled
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedDate = cellDate);
                            },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: isToday && !isSelected
                            ? BoxDecoration(
                                borderRadius: AppRadius.smRadius,
                                border: Border.all(color: palette.primary),
                              )
                            : null,
                        child: Text(
                          '$day',
                          style: text.bodySmall.copyWith(
                            color: isSelected
                                ? palette.onPrimary
                                : isDisabled
                                ? palette.textSubtle.withValues(alpha: 0.45)
                                : palette.text,
                            fontWeight: isSelected || isToday
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: 'تأكيد (${formatKhatmahArabicDate(_selectedDate)})',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(context).pop(_selectedDate),
          ),
        ],
      ),
    );
  }
}
