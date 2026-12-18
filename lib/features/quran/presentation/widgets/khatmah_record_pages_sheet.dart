import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../core/utils/arabic_digits.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../data/models/khatmah_plan.dart';
import 'khatmah_form_components.dart';
import 'khatmah_page_jump_picker.dart';
import 'khatmah_record_models.dart';
import 'khatmah_shared_form_widgets.dart';

export 'khatmah_record_models.dart';
export 'khatmah_shared_form_widgets.dart';

enum _RecordMode { addPages, setPage }

/// Flexible bottom sheet for logging Khatmah reading:
/// - **إضافة صفحات**: quick presets (`ورد اليوم`, `+1`, `+5`, `+10`, `+جزء`) and
///   gap-aware preview with smart suggestions when entering more than remaining.
/// - **تحديد الصفحة**: jump directly to any Mushaf page (`1..604`), Surah, or Juz
///   and choose explicitly between updating progress (forward or backward rewind)
///   or moving only the reading pointer while keeping progress intact.
class KhatmahRecordPagesSheet extends StatefulWidget {
  final KhatmahPlan plan;
  final bool startInSetPageMode;
  final int? initialTargetPage;

  const KhatmahRecordPagesSheet({
    super.key,
    required this.plan,
    this.startInSetPageMode = false,
    this.initialTargetPage,
  });

  static Future<KhatmahRecordAction?> show(
    BuildContext context, {
    required KhatmahPlan plan,
    bool startInSetPageMode = false,
    int? initialTargetPage,
  }) {
    return AppSheet.show<KhatmahRecordAction>(
      context: context,
      builder: (_) => KhatmahRecordPagesSheet(
        plan: plan,
        startInSetPageMode: startInSetPageMode,
        initialTargetPage: initialTargetPage,
      ),
    );
  }

  @override
  State<KhatmahRecordPagesSheet> createState() =>
      _KhatmahRecordPagesSheetState();
}

class _KhatmahRecordPagesSheetState extends State<KhatmahRecordPagesSheet> {
  late final TextEditingController _addController;
  late final TextEditingController _pageController;
  final FocusNode _focusNode = FocusNode();

  late _RecordMode _mode;
  bool _updateProgressOnJump = true;
  bool _resetRequested = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _mode = widget.plan.isComplete || widget.startInSetPageMode
        ? _RecordMode.setPage
        : _RecordMode.addPages;

    final maxRem = widget.plan.remainingPages.clamp(
      1,
      KhatmahPlan.mushafPageCount,
    );
    final defaultAdd = widget.plan
        .pagesRemainingToday(DateTime.now())
        .clamp(1, maxRem);
    _addController = TextEditingController(text: '$defaultAdd');

    final defaultTarget =
        (widget.initialTargetPage ??
                (widget.plan.mushafCompletedPages > 0
                    ? widget.plan.mushafCompletedPages
                    : widget.plan.nextPage))
            .clamp(1, KhatmahPlan.mushafPageCount);
    _pageController = TextEditingController(text: '$defaultTarget');

    _addController.addListener(_onInputChanged);
    _pageController.addListener(_onInputChanged);
  }

  void _onInputChanged() {
    if (_error != null || _resetRequested) {
      setState(() {
        _error = null;
        _resetRequested = false;
      });
    }
  }

  @override
  void dispose() {
    _addController.removeListener(_onInputChanged);
    _pageController.removeListener(_onInputChanged);
    _addController.dispose();
    _pageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  int? _parseController(TextEditingController controller) =>
      int.tryParse(toWesternDigits(controller.text.trim()));

  void _setDigits(TextEditingController controller, int value) {
    HapticFeedback.selectionClick();
    final str = '$value';
    controller.value = TextEditingValue(
      text: str,
      selection: TextSelection.collapsed(offset: str.length),
    );
    setState(() {
      _error = null;
      _resetRequested = false;
    });
  }

  void _switchToSetPage(int page) {
    HapticFeedback.selectionClick();
    final clamped = page.clamp(1, KhatmahPlan.mushafPageCount);
    final str = '$clamped';
    _pageController.value = TextEditingValue(
      text: str,
      selection: TextSelection.collapsed(offset: str.length),
    );
    setState(() {
      _mode = _RecordMode.setPage;
      _resetRequested = false;
      _error = null;
    });
  }

  Future<void> _pickSurah() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final startPage = await KhatmahSurahPickerSheet.show(context);
    if (startPage != null && mounted) {
      _setDigits(_pageController, startPage);
    }
  }

  Future<void> _pickJuz() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final startPage = await KhatmahJuzPickerSheet.show(context);
    if (startPage != null && mounted) {
      _setDigits(_pageController, startPage);
    }
  }

  void _submit() {
    if (_mode == _RecordMode.addPages) {
      final maxRem = widget.plan.remainingPages;
      final parsed = _parseController(_addController);
      if (parsed == null || parsed < 1 || parsed > maxRem) {
        setState(() {
          _error = 'أدخل عددًا بين 1 و $maxRem.';
        });
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.of(context).pop(KhatmahAddPages(parsed));
      return;
    }

    if (_resetRequested) {
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.of(context).pop(const KhatmahResetPlan(startPage: 1));
      return;
    }

    final target = _parseController(_pageController);
    if (target == null || target < 1 || target > KhatmahPlan.mushafPageCount) {
      setState(() {
        _error = 'أدخل رقم صفحة بين 1 و ${KhatmahPlan.mushafPageCount}.';
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    if (_updateProgressOnJump || widget.plan.isComplete) {
      Navigator.of(context).pop(KhatmahSetProgressPage(target));
    } else {
      Navigator.of(context).pop(KhatmahMovePointerPage(target));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final plan = widget.plan;
    final reached = plan.mushafCompletedPages;
    final currentPct = (plan.progress * 100).round();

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
                      runSpacing: AppSpace.xxs,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          'موضعك: ${KhatmahPageMetadata.labelForPage(plan.nextPage)}',
                          style: text.captionBold.copyWith(color: palette.text),
                        ),
                        Text(
                          '$reached من ${KhatmahPlan.mushafPageCount} ($currentPct%)',
                          style: text.captionBold.copyWith(
                            color: palette.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!plan.isComplete) ...[
                    const SizedBox(height: AppSpace.md),
                    Row(
                      children: [
                        Expanded(
                          child: KhatmahModeOptionButton(
                            icon: Icons.add_task_rounded,
                            label: 'إضافة صفحات',
                            selected: _mode == _RecordMode.addPages,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _mode = _RecordMode.addPages;
                                _resetRequested = false;
                                _error = null;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: KhatmahModeOptionButton(
                            icon: Icons.location_on_outlined,
                            label: 'تحديد الصفحة',
                            selected: _mode == _RecordMode.setPage,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _mode = _RecordMode.setPage;
                                _error = null;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpace.md),
                  if (_mode == _RecordMode.addPages)
                    _buildAddPagesSection(palette, text)
                  else
                    _buildSetPageSection(palette, text),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _pageController,
            builder: (context, _, _) {
              final cta = _resolveCtaSpec();
              return AppButton(
                label: cta.label,
                icon: cta.icon,
                onPressed: _submit,
              );
            },
          ),
        ],
      ),
    );
  }

  ({String label, IconData icon}) _resolveCtaSpec() {
    if (_mode == _RecordMode.addPages) {
      return (label: 'تسجيل التقدم', icon: Icons.check_rounded);
    }
    if (_resetRequested) {
      return (label: 'إعادة ضبط الختمة', icon: Icons.restart_alt_rounded);
    }
    final target = _parseController(_pageController);
    if (target == null || target < 1 || target > KhatmahPlan.mushafPageCount) {
      return (label: 'حفظ الموضع', icon: Icons.check_rounded);
    }
    if (!_updateProgressOnJump && !widget.plan.isComplete) {
      return (
        label: 'نقل الموضع إلى ص $target',
        icon: Icons.bookmark_border_rounded,
      );
    }
    if (target < widget.plan.mushafCompletedPages) {
      return (label: 'إرجاع التقدم إلى ص $target', icon: Icons.replay_rounded);
    }
    return (label: 'تحديث التقدم إلى ص $target', icon: Icons.check_rounded);
  }

  Widget _buildAddPagesSection(AppPalette palette, AppTextTheme text) {
    final plan = widget.plan;
    final remToday = plan.pagesRemainingToday(DateTime.now());
    final maxRem = plan.remainingPages;
    final presets = <({String label, int value})>[
      if (remToday > 0 && remToday <= maxRem)
        (label: 'أتممت ورد اليوم ($remToday ص)', value: remToday),
      (label: '+1 صفحة', value: 1),
      if (maxRem >= 5) (label: '+5 صفحات', value: 5),
      if (maxRem >= 10) (label: '+10 صفحات', value: 10),
      if (maxRem >= 20) (label: '+جزء (20 ص)', value: 20),
    ];

    final firstUnread = plan.nextUnreadPages(1).firstOrNull ?? plan.nextPage;
    final startHint = firstUnread == plan.nextPage
        ? 'الصفحات التالية في خطتك تبدأ من الصفحة ${plan.nextPage} من ${KhatmahPlan.mushafPageCount}.'
        : 'موضع توقفك ص ${plan.nextPage} مقروء مسبقًا؛ ستُحسب الصفحات غير المقروءة ابتداءً من ص $firstUnread.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(startHint, style: text.bodySmall.copyWith(color: palette.textMuted)),
        const SizedBox(height: AppSpace.md),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final p in presets)
              KhatmahQuickChip(
                label: p.label,
                highlighted: true,
                onTap: () => _setDigits(_addController, p.value),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        KhatmahFieldLabel(
          text:
              'عدد الصفحات المقروءة (متبقي حتى ص ${KhatmahPlan.mushafPageCount}: $maxRem)',
        ),
        const SizedBox(height: AppSpace.xs),
        KhatmahNumberStepperField(
          controller: _addController,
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
          valueListenable: _addController,
          builder: (context, value, _) {
            final entered = int.tryParse(toWesternDigits(value.text.trim()));
            if (entered == null || entered < 1) return const SizedBox.shrink();
            if (entered > maxRem) {
              return Wrap(
                spacing: AppSpace.xs,
                runSpacing: AppSpace.xs,
                children: [
                  KhatmahQuickChip(
                    label: 'إتمام الباقي ($maxRem ص)',
                    onTap: () => _setDigits(_addController, maxRem),
                  ),
                  if (entered <= KhatmahPlan.mushafPageCount)
                    KhatmahQuickChip(
                      label: 'هل تقصد ص $entered؟ انتقل إليها',
                      highlighted: true,
                      onTap: () => _switchToSetPage(entered),
                    ),
                ],
              );
            }
            final unread = plan.nextUnreadPages(entered);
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
    );
  }

  Widget _buildSetPageSection(AppPalette palette, AppTextTheme text) {
    final plan = widget.plan;
    final reached = plan.mushafCompletedPages;
    final oldPct = (plan.progress * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KhatmahFieldLabel(
          text: 'إلى أي صفحة وصلت؟ (1 إلى 604)',
        ),
        const SizedBox(height: AppSpace.xs),
        KhatmahNumberStepperField(
          controller: _pageController,
          focusNode: _focusNode,
          minValue: 1,
          maxValue: KhatmahPlan.mushafPageCount,
          hintText: '$reached',
          errorText: _error,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            KhatmahQuickChip(label: 'اختر سورة', onTap: _pickSurah),
            KhatmahQuickChip(label: 'اختر جزءًا', onTap: _pickJuz),
            if (reached > 0)
              KhatmahQuickChip(
                label: 'العودة للبداية (ص 1)',
                highlighted: _resetRequested,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _resetRequested = true;
                    _error = null;
                  });
                },
              ),
            if (!plan.isComplete)
              KhatmahQuickChip(
                label: 'إتمام الختمة (604)',
                onTap: () => _setDigits(
                  _pageController,
                  KhatmahPlan.mushafPageCount,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        if (_resetRequested)
          Container(
            padding: const EdgeInsetsDirectional.all(AppSpace.md),
            decoration: BoxDecoration(
              color: palette.goldSoft,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: palette.gold.withValues(alpha: 0.4)),
            ),
            child: Text(
              'سيُعاد شريط التقدم إلى 0 من ${KhatmahPlan.mushafPageCount} (0%) وتبدأ من الصفحة 1. يمكنك التراجع لاحقًا من السجل.',
              style: text.captionBold.copyWith(color: palette.gold),
            ),
          )
        else
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _pageController,
            builder: (context, value, _) {
              final target = int.tryParse(toWesternDigits(value.text.trim()));
              if (target == null ||
                  target < 1 ||
                  target > KhatmahPlan.mushafPageCount) {
                return const SizedBox.shrink();
              }
              final info = KhatmahPageMetadata.infoForPage(target);
              final delta = target - reached;
              final newPct = ((target / KhatmahPlan.mushafPageCount) * 100)
                  .round();
              final nextResume = target >= KhatmahPlan.mushafPageCount
                  ? KhatmahPlan.mushafPageCount
                  : target + 1;
              final isRewind = delta < 0;
              final isSame = delta == 0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.sm,
                    ),
                    decoration: BoxDecoration(
                      color: isRewind ? palette.goldSoft : palette.primarySoft,
                      borderRadius: AppRadius.mdRadius,
                    ),
                    child: Wrap(
                      spacing: AppSpace.sm,
                      runSpacing: AppSpace.xxs,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          info.surahName.isEmpty ? 'صفحة $target • الجزء ${info.juz}' : 'سورة ${info.surahName} • الجزء ${info.juz} • ص $target',
                          style: text.captionBold.copyWith(color: isRewind ? palette.gold : palette.onPrimarySoft),
                        ),
                        if (!isSame)
                          Text(delta > 0 ? '+$delta ص' : '$delta ص', style: text.captionHeavy.copyWith(color: isRewind ? palette.gold : palette.onPrimarySoft)),
                      ],
                    ),
                  ),
                  if (!isSame && !plan.isComplete) ...[
                    const SizedBox(height: AppSpace.sm),
                    KhatmahChoiceTile(
                      icon: isRewind
                          ? Icons.replay_rounded
                          : Icons.trending_up_rounded,
                      title: isRewind
                          ? 'إرجاع التقدم إلى ص $target'
                          : 'تحديث التقدم حتى ص $target',
                      subtitle: isRewind
                          ? 'يتغيّر شريط التقدم من $oldPct% إلى $newPct% ($target من 604) وتستأنف من ص $nextResume. يمكنك التراجع من السجل.'
                          : target >= KhatmahPlan.mushafPageCount
                          ? 'سيتم تحديد الختمة مكتملة (604 من 604 — 100%).'
                          : 'يتحدّث شريط التقدم إلى $target من 604 ($newPct%) وتستأنف القراءة من ص $nextResume.',
                      selected: _updateProgressOnJump,
                      isWarning: isRewind,
                      onTap: () =>
                          setState(() => _updateProgressOnJump = true),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    KhatmahChoiceTile(
                      icon: Icons.bookmark_border_rounded,
                      title: 'نقل موضع التوقف فقط',
                      subtitle:
                          'تبقى نسبة إنجازك ($reached من 604 — $oldPct%) محفوظة كما هي وتستأنف القراءة من ص $target.',
                      selected: !_updateProgressOnJump,
                      onTap: () =>
                          setState(() => _updateProgressOnJump = false),
                    ),
                  ] else if (isRewind && plan.isComplete) ...[
                    const SizedBox(height: AppSpace.sm),
                    Text(
                      'سيُعاد فتح الختمة عند ص $target من 604 ($newPct%) وتستأنف القراءة من ص $nextResume. يمكنك التراجع من السجل.',
                      style: text.caption.copyWith(color: palette.gold),
                    ),
                  ] else if (isSame) ...[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      'أنت بالفعل عند الصفحة $target من ${KhatmahPlan.mushafPageCount}.',
                      style: text.caption.copyWith(color: palette.textMuted),
                    ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }
}
