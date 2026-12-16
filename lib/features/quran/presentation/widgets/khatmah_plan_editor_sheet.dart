import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../core/utils/arabic_digits.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../data/models/khatmah_plan.dart';
import 'khatmah_record_pages_sheet.dart';

enum _PlanGoalMode { dailyPages, targetDate }

/// Draft values submitted from [KhatmahPlanEditorSheet].
class KhatmahPlanDraft {
  final String title;
  final int startPage;
  final int pagesPerDay;
  final DateTime? targetDate;

  const KhatmahPlanDraft({
    required this.title,
    required this.startPage,
    required this.pagesPerDay,
    required this.targetDate,
  });
}

/// Modal editor sheet for creating or editing a [KhatmahPlan] with clear
/// external labels, RTL/Arabic numeral tolerance, quick presets, and zero
/// full-tree rebuilds while typing.
class KhatmahPlanEditorSheet extends StatefulWidget {
  final KhatmahPlan? plan;
  final int suggestedStartPage;

  const KhatmahPlanEditorSheet({
    super.key,
    this.plan,
    required this.suggestedStartPage,
  });

  static Future<KhatmahPlanDraft?> show({
    required BuildContext context,
    KhatmahPlan? plan,
    required int suggestedStartPage,
  }) {
    return AppSheet.show<KhatmahPlanDraft>(
      context: context,
      builder: (_) => KhatmahPlanEditorSheet(
        plan: plan,
        suggestedStartPage: suggestedStartPage,
      ),
    );
  }

  @override
  State<KhatmahPlanEditorSheet> createState() => _KhatmahPlanEditorSheetState();
}

class _KhatmahPlanEditorSheetState extends State<KhatmahPlanEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _startPageController;
  late final TextEditingController _dailyPagesController;

  final FocusNode _titleFocus = FocusNode();
  final FocusNode _startPageFocus = FocusNode();
  final FocusNode _dailyPagesFocus = FocusNode();

  late _PlanGoalMode _goalMode;
  late DateTime _targetDate;
  String? _error;

  static const List<int> _dailyWirdPresets = [5, 10, 20, 40];

  bool get _isEditing => widget.plan != null;

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    final today = DateUtils.dateOnly(DateTime.now());
    _titleController = TextEditingController(
      text: plan?.title ?? 'ختمتي الجديدة',
    );
    final initialStart =
        '${(plan?.startPage ?? widget.suggestedStartPage).clamp(1, KhatmahPlan.mushafPageCount)}';
    _startPageController = TextEditingController(text: initialStart);
    final initialDaily = '${(plan?.pagesPerDay ?? 10).clamp(1, KhatmahPlan.mushafPageCount)}';
    _dailyPagesController = TextEditingController(text: initialDaily);
    _goalMode = plan?.targetDate == null
        ? _PlanGoalMode.dailyPages
        : _PlanGoalMode.targetDate;
    final savedTarget = plan?.targetDate;
    _targetDate = savedTarget != null && !savedTarget.isBefore(today)
        ? savedTarget
        : today.add(const Duration(days: 30));
    _attachEndCursorOnFocus(_startPageFocus, _startPageController);
    _attachEndCursorOnFocus(_dailyPagesFocus, _dailyPagesController);
  }

  void _attachEndCursorOnFocus(
    FocusNode node,
    TextEditingController controller,
  ) {
    node.addListener(() {
      if (!node.hasFocus) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !node.hasFocus) return;
        final len = controller.text.length;
        controller.selection = TextSelection.collapsed(offset: len);
      });
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _startPageController.dispose();
    _dailyPagesController.dispose();
    _titleFocus.dispose();
    _startPageFocus.dispose();
    _dailyPagesFocus.dispose();
    super.dispose();
  }

  int? _parsePositiveInt(String raw) {
    final normalized = toWesternDigits(raw.trim());
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  Future<void> _chooseTargetDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate.isBefore(today) ? today : _targetDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 3650)),
      helpText: 'اختر موعد الختم',
      cancelText: 'إلغاء',
      confirmText: 'اختيار',
    );
    if (picked != null && mounted) {
      setState(() {
        _targetDate = DateUtils.dateOnly(picked);
        _error = null;
      });
    }
  }

  void _setControllerDigits(TextEditingController controller, int value) {
    HapticFeedback.selectionClick();
    final textValue = value.toString();
    controller.value = TextEditingValue(
      text: textValue,
      selection: TextSelection.collapsed(offset: textValue.length),
    );
    if (_error != null) {
      setState(() => _error = null);
    }
  }

  void _submit() {
    final title = _titleController.text.trim();
    final startPage = _isEditing
        ? widget.plan!.startPage
        : _parsePositiveInt(_startPageController.text);

    if (title.isEmpty || title.length > 60) {
      setState(() => _error = 'اكتب اسمًا للخطة من حرف واحد إلى 60 حرفًا.');
      _titleFocus.requestFocus();
      return;
    }
    if (startPage == null ||
        startPage < 1 ||
        startPage > KhatmahPlan.mushafPageCount) {
      setState(() => _error = 'رقم صفحة البداية يجب أن يكون بين 1 و 604.');
      if (!_isEditing) _startPageFocus.requestFocus();
      return;
    }

    int pagesPerDay;
    DateTime? targetDate;
    if (_goalMode == _PlanGoalMode.targetDate) {
      targetDate = _targetDate;
      final days =
          (targetDate.difference(DateUtils.dateOnly(DateTime.now())).inDays + 1)
              .clamp(1, 3650);
      final remainingPages = _isEditing
          ? widget.plan!.remainingPages.clamp(1, KhatmahPlan.mushafPageCount)
          : (KhatmahPlan.mushafPageCount - startPage + 1);
      pagesPerDay = ((remainingPages + days - 1) ~/ days).clamp(
        1,
        KhatmahPlan.mushafPageCount,
      );
    } else {
      final enteredPages = _parsePositiveInt(_dailyPagesController.text);
      if (enteredPages == null ||
          enteredPages < 1 ||
          enteredPages > KhatmahPlan.mushafPageCount) {
        setState(() => _error = 'عدد الصفحات اليومي يجب أن يكون بين 1 و 604.');
        _dailyPagesFocus.requestFocus();
        return;
      }
      pagesPerDay = enteredPages;
    }

    Navigator.of(context).pop(
      KhatmahPlanDraft(
        title: title,
        startPage: startPage,
        pagesPerDay: pagesPerDay,
        targetDate: targetDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final suggestedClamped =
        widget.suggestedStartPage.clamp(1, KhatmahPlan.mushafPageCount);
    final digitsFormatter =
        FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]'));

    return AppSheet(
      titleText: _isEditing ? 'تعديل خطة الختمة' : 'إنشاء خطة ختمة',
      icon: Icons.flag_rounded,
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
            KhatmahFieldLabel(text: 'اسم الخطة'),
            const SizedBox(height: AppSpace.xs),
            TextField(
              controller: _titleController,
              focusNode: _titleFocus,
              maxLength: 60,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: text.body.copyWith(color: palette.text),
              textInputAction: TextInputAction.next,
              onSubmitted: (_) {
                if (!_isEditing) {
                  _startPageFocus.requestFocus();
                } else if (_goalMode == _PlanGoalMode.dailyPages) {
                  _dailyPagesFocus.requestFocus();
                }
              },
              decoration: buildKhatmahInputDecoration(
                context,
                hintText: 'مثال: ختمة الفجر أو ختمة رمضان',
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _titleController,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return IconButton(
                      tooltip: 'مسح النص',
                      icon: Icon(
                        Icons.close_rounded,
                        size: AppIcon.sm,
                        color: palette.textMuted,
                      ),
                      onPressed: () {
                        _titleController.clear();
                        _titleFocus.requestFocus();
                      },
                    );
                  },
                ),
              ),
            ),

            if (!_isEditing) ...[
              const SizedBox(height: AppSpace.md),
              const KhatmahFieldLabel(text: 'تبدأ من صفحة (1 إلى 604)'),
              const SizedBox(height: AppSpace.xs),
              TextField(
                controller: _startPageController,
                focusNode: _startPageFocus,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: text.titleSmall.copyWith(
                  color: palette.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                inputFormatters: [digitsFormatter],
                textInputAction: _goalMode == _PlanGoalMode.dailyPages
                    ? TextInputAction.next
                    : TextInputAction.done,
                onSubmitted: (_) {
                  if (_goalMode == _PlanGoalMode.dailyPages) {
                    _dailyPagesFocus.requestFocus();
                  } else {
                    _submit();
                  }
                },
                decoration: buildKhatmahInputDecoration(
                  context,
                  hintText: '1',
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _startPageController,
                    builder: (context, value, _) {
                      if (value.text.isEmpty) return const SizedBox.shrink();
                      return IconButton(
                        tooltip: 'مسح الرقم',
                        icon: Icon(
                          Icons.close_rounded,
                          size: AppIcon.sm,
                          color: palette.textMuted,
                        ),
                        onPressed: () {
                          _startPageController.clear();
                          _startPageFocus.requestFocus();
                        },
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Wrap(
                spacing: AppSpace.xs,
                runSpacing: AppSpace.xs,
                children: [
                  KhatmahQuickChip(
                    label: 'بداية المصحف (1)',
                    onTap: () => _setControllerDigits(_startPageController, 1),
                  ),
                  if (suggestedClamped > 1)
                    KhatmahQuickChip(
                      label: 'موضع قراءتك ($suggestedClamped)',
                      onTap: () => _setControllerDigits(
                        _startPageController,
                        suggestedClamped,
                      ),
                    ),
                ],
              ),
            ],

            const SizedBox(height: AppSpace.lg),
            const KhatmahFieldLabel(text: 'كيف تريد تحديد هدف الختمة؟'),
            const SizedBox(height: AppSpace.xs),
            Row(
              children: [
                Expanded(
                  child: KhatmahModeOptionButton(
                    icon: Icons.menu_book_rounded,
                    label: 'صفحات يومية',
                    selected: _goalMode == _PlanGoalMode.dailyPages,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _goalMode = _PlanGoalMode.dailyPages;
                        _error = null;
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: KhatmahModeOptionButton(
                    icon: Icons.event_available_rounded,
                    label: 'موعد للختم',
                    selected: _goalMode == _PlanGoalMode.targetDate,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _goalMode = _PlanGoalMode.targetDate;
                        _error = null;
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpace.md),
            if (_goalMode == _PlanGoalMode.dailyPages) ...[
              const KhatmahFieldLabel(text: 'عدد الصفحات يوميًا (جزء = 20 صفحة)'),
              const SizedBox(height: AppSpace.xs),
              TextField(
                controller: _dailyPagesController,
                focusNode: _dailyPagesFocus,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: text.titleSmall.copyWith(
                  color: palette.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                inputFormatters: [digitsFormatter],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: buildKhatmahInputDecoration(
                  context,
                  hintText: '10',
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _dailyPagesController,
                    builder: (context, value, _) {
                      if (value.text.isEmpty) return const SizedBox.shrink();
                      return IconButton(
                        tooltip: 'مسح الرقم',
                        icon: Icon(
                          Icons.close_rounded,
                          size: AppIcon.sm,
                          color: palette.textMuted,
                        ),
                        onPressed: () {
                          _dailyPagesController.clear();
                          _dailyPagesFocus.requestFocus();
                        },
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Wrap(
                spacing: AppSpace.xs,
                runSpacing: AppSpace.xs,
                children: [
                  for (final preset in _dailyWirdPresets)
                    KhatmahQuickChip(
                      label: preset == 20
                          ? 'جزء (20 ص)'
                          : preset == 40
                          ? 'جزءان (40 ص)'
                          : '$preset صفحات',
                      onTap: () =>
                          _setControllerDigits(_dailyPagesController, preset),
                    ),
                ],
              ),
            ] else
              AnimatedBuilder(
                animation: _startPageController,
                builder: (context, _) {
                  final start = _isEditing
                      ? widget.plan!.startPage
                      : (_parsePositiveInt(_startPageController.text) ?? 1)
                            .clamp(1, KhatmahPlan.mushafPageCount);
                  final remainingPages = _isEditing
                      ? widget.plan!.remainingPages.clamp(
                          1,
                          KhatmahPlan.mushafPageCount,
                        )
                      : KhatmahPlan.mushafPageCount - start + 1;
                  final days =
                      (_targetDate
                                  .difference(DateUtils.dateOnly(DateTime.now()))
                                  .inDays +
                              1)
                          .clamp(1, 3650);
                  final suggestedPages =
                      ((remainingPages + days - 1) ~/ days).clamp(
                        1,
                        KhatmahPlan.mushafPageCount,
                      );
                  return KhatmahTargetDateTile(
                    date: _targetDate,
                    suggestedPages: suggestedPages,
                    onTap: _chooseTargetDate,
                  );
                },
              ),

            const SizedBox(height: AppSpace.md),
            AnimatedBuilder(
              animation: Listenable.merge([
                _startPageController,
                _dailyPagesController,
              ]),
              builder: (context, _) {
                final start = _isEditing
                    ? widget.plan!.startPage
                    : (_parsePositiveInt(_startPageController.text) ?? 1)
                          .clamp(1, KhatmahPlan.mushafPageCount);
                final remainingPages = _isEditing
                    ? widget.plan!.remainingPages
                    : KhatmahPlan.mushafPageCount - start + 1;

                String summary;
                if (_goalMode == _PlanGoalMode.targetDate) {
                  final days =
                      (_targetDate
                                  .difference(DateUtils.dateOnly(DateTime.now()))
                                  .inDays +
                              1)
                          .clamp(1, 3650);
                  final perDay = ((remainingPages + days - 1) ~/ days).clamp(
                    1,
                    KhatmahPlan.mushafPageCount,
                  );
                  summary =
                      'المطلوب قراءة $perDay صفحة يوميًا لإتمام $remainingPages صفحة خلال $days يومًا.';
                } else {
                  final perDay =
                      (_parsePositiveInt(_dailyPagesController.text) ?? 0)
                          .clamp(0, KhatmahPlan.mushafPageCount);
                  if (perDay <= 0) {
                    summary = 'أدخل عدد الصفحات اليومي لحساب مدة الختمة.';
                  } else {
                    final days = (remainingPages + perDay - 1) ~/ perDay;
                    summary =
                        'بهذا الورد ستُتم $remainingPages صفحة خلال $days يومًا تقريبًا.';
                  }
                }

                return Container(
                  padding: const EdgeInsetsDirectional.all(AppSpace.md),
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: AppRadius.mdRadius,
                    border: Border.all(
                      color: palette.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    summary,
                    style: text.captionBold.copyWith(
                      color: palette.onPrimarySoft,
                    ),
                  ),
                );
              },
            ),
                ],
              ),
            ),
          ),

          if (_error != null) ...[
            const SizedBox(height: AppSpace.sm),
            Text(_error!, style: text.caption.copyWith(color: palette.error)),
          ],
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: _isEditing ? 'حفظ التعديلات' : 'إنشاء الخطة',
            icon: _isEditing ? Icons.check_rounded : Icons.add_rounded,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
