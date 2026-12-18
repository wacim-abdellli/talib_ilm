import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_ui.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/primary_app_bar.dart';
import '../data/models/khatmah_plan.dart';
import '../data/services/khatmah_plan_service.dart';
import 'widgets/khatmah_history_sheet.dart';
import 'widgets/khatmah_overview_strip.dart';
import 'widgets/khatmah_plan_card.dart';
import 'widgets/khatmah_plan_editor_sheet.dart';
import 'widgets/khatmah_record_pages_sheet.dart';

/// Full Khatmah plan manager: overview stats, 1-tap reading & logging,
/// motivational streaks/milestones, and pause/archive controls.
class KhatmahPage extends StatefulWidget {
  final int suggestedStartPage;
  final Future<void> Function(int page) onOpenPage;
  final Future<void> Function(int page, String? planId)? onOpenKhatmahPage;

  const KhatmahPage({
    super.key,
    required this.suggestedStartPage,
    required this.onOpenPage,
    this.onOpenKhatmahPage,
  });

  @override
  State<KhatmahPage> createState() => _KhatmahPageState();
}

class _KhatmahPageState extends State<KhatmahPage> {
  List<KhatmahPlan> _plans = [];
  bool _isLoading = true;
  bool _showArchived = false;

  @override
  void initState() {
    super.initState();
    _loadPlans();
    KhatmahPlanService.plansUpdateNotifier.addListener(_loadPlans);
  }

  @override
  void dispose() {
    KhatmahPlanService.plansUpdateNotifier.removeListener(_loadPlans);
    super.dispose();
  }

  Future<void> _loadPlans() async {
    try {
      final plans = await KhatmahPlanService.getPlans(includeArchived: true);
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppSnackbar.error(context, 'تعذر تحميل خطط الختمة. حاول مرة أخرى.');
    }
  }

  Future<void> _createPlan() async {
    final draft = await KhatmahPlanEditorSheet.show(
      context: context,
      suggestedStartPage: widget.suggestedStartPage,
    );
    if (draft == null || !mounted) return;

    try {
      await KhatmahPlanService.createPlan(
        title: draft.title,
        startPage: draft.startPage,
        pagesPerDay: draft.pagesPerDay,
        targetDate: draft.targetDate,
      );
      if (mounted) {
        AppSnackbar.success(context, 'تم إنشاء خطة الختمة.');
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(
          context,
          'تعذر إنشاء الخطة. راجع البيانات وحاول مرة أخرى.',
        );
      }
    }
  }

  Future<void> _editPlan(KhatmahPlan plan) async {
    final draft = await KhatmahPlanEditorSheet.show(
      context: context,
      plan: plan,
      suggestedStartPage: plan.nextPage,
    );
    if (draft == null || !mounted) return;

    try {
      await KhatmahPlanService.updatePlan(
        id: plan.id,
        title: draft.title,
        pagesPerDay: draft.pagesPerDay,
        targetDate: draft.targetDate,
        useTargetDate: draft.targetDate != null,
      );
      if (mounted) {
        AppSnackbar.success(context, 'تم تحديث خطة الختمة.');
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(
          context,
          'تعذر تحديث الخطة. راجع الموعد والورد اليومي.',
        );
      }
    }
  }

  Future<void> _recordPages(
    KhatmahPlan plan, {
    bool startInSetPageMode = false,
  }) async {
    final action = await KhatmahRecordPagesSheet.show(
      context,
      plan: plan,
      startInSetPageMode: startInSetPageMode,
    );
    if (action == null || !mounted) return;

    try {
      switch (action) {
        case KhatmahAddPages(:final pages):
          final updated = await KhatmahPlanService.recordPages(
            id: plan.id,
            pages: pages,
          );
          final recordedPages = updated.completedPages - plan.completedPages;
          if (!mounted) return;
          _showUndoableSuccess(
            plan.id,
            updated.isComplete
                ? 'تقبل الله، أتممت هذه الختمة.'
                : 'تم تسجيل ${KhatmahPageMetadata.formatPagesCount(recordedPages)} في خطتك.',
          );
        case KhatmahSetProgressPage(:final targetPage):
          final updated = await KhatmahPlanService.setProgressToPage(
            id: plan.id,
            targetPage: targetPage,
          );
          if (!mounted) return;
          final isRewind = targetPage < plan.mushafCompletedPages;
          final msg = updated.isComplete
              ? 'تقبل الله، أتممت هذه الختمة (604 من 604).'
              : isRewind
              ? 'تم إرجاع التقدم إلى ص $targetPage من 604.'
              : 'تم تحديث التقدم إلى ص $targetPage من 604.';
          _showUndoableSuccess(plan.id, msg);
        case KhatmahMovePointerPage(:final targetPage):
          await KhatmahPlanService.movePointerToPage(
            id: plan.id,
            targetPage: targetPage,
          );
          if (!mounted) return;
          _showUndoableSuccess(
            plan.id,
            'تم نقل موضع التوقف إلى ص $targetPage دون تغيير التقدم.',
          );
        case KhatmahResetPlan(:final startPage):
          await KhatmahPlanService.resetProgress(
            id: plan.id,
            startPage: startPage,
          );
          if (!mounted) return;
          _showUndoableSuccess(
            plan.id,
            'تمت إعادة ضبط الختمة إلى الصفحة $startPage.',
          );
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(context, 'تعذر حفظ التقدم في هذه الخطة.');
      }
    }
  }

  void _showUndoableSuccess(String planId, String message) {
    AppSnackbar.success(
      context,
      message,
      actionLabel: 'تراجع',
      onAction: () => _undoLatest(planId),
    );
  }

  Future<void> _undoLatest(String planId, {String? entryId}) async {
    try {
      final restored = await KhatmahPlanService.undoLatest(
        id: planId,
        entryId: entryId,
      );
      if (!mounted) return;
      AppSnackbar.info(
        context,
        'تم التراجع — التقدم الآن ${restored.mushafCompletedPages} من ${KhatmahPlan.mushafPageCount}.',
      );
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(context, 'تعذر التراجع عن هذا التعديل.');
      }
    }
  }

  Future<void> _openHistory(KhatmahPlan plan) async {
    final undoEntryId = await KhatmahHistorySheet.show(context, plan: plan);
    if (undoEntryId == null || !mounted) return;
    await _undoLatest(plan.id, entryId: undoEntryId);
  }

  Future<void> _applyJumpProgress(KhatmahPlan plan) async {
    final target = plan.pendingJumpPage;
    if (target == null) return;
    try {
      if (target <= 1) {
        await KhatmahPlanService.resetProgress(id: plan.id, startPage: 1);
        if (!mounted) return;
        _showUndoableSuccess(plan.id, 'تمت إعادة التقدم إلى بداية المصحف (ص 1).');
      } else {
        final reached = target - 1;
        await KhatmahPlanService.setProgressToPage(
          id: plan.id,
          targetPage: reached,
        );
        if (!mounted) return;
        final isRewind = reached < plan.mushafCompletedPages;
        _showUndoableSuccess(
          plan.id,
          isRewind
              ? 'تم إرجاع التقدم إلى ص $reached — القراءة القادمة ص $target.'
              : 'تم تحديث التقدم إلى ص $reached — القراءة القادمة ص $target.',
        );
      }
    } catch (_) {
      if (mounted) AppSnackbar.error(context, 'تعذر تحديث موضع الختمة.');
    }
  }

  Future<void> _applyJumpPointerOnly(KhatmahPlan plan) async {
    final target = plan.pendingJumpPage;
    if (target == null) return;
    try {
      await KhatmahPlanService.movePointerToPage(
        id: plan.id,
        targetPage: target,
      );
      if (!mounted) return;
      _showUndoableSuccess(
        plan.id,
        'تم نقل موضع التوقف إلى ص $target مع حفظ تقدمك.',
      );
    } catch (_) {
      if (mounted) AppSnackbar.error(context, 'تعذر نقل موضع التوقف.');
    }
  }

  Future<void> _dismissJump(KhatmahPlan plan) async {
    try {
      await KhatmahPlanService.dismissPendingJump(plan.id);
    } catch (_) {
      if (mounted) AppSnackbar.error(context, 'تعذر إخفاء التنبيه.');
    }
  }

  Future<void> _confirmReset(KhatmahPlan plan) async {
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إعادة ضبط الختمة؟'),
        content: Text(
          'سيُعاد تقدم «${plan.title}» إلى 0 من ${KhatmahPlan.mushafPageCount} وتبدأ من الصفحة 1. يمكنك التراجع من السجل.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('إعادة الضبط'),
          ),
        ],
      ),
    );
    if (shouldReset != true || !mounted) return;
    try {
      await KhatmahPlanService.resetProgress(id: plan.id, startPage: 1);
      if (mounted) {
        _showUndoableSuccess(plan.id, 'تمت إعادة ضبط الختمة إلى الصفحة 1.');
      }
    } catch (_) {
      if (mounted) AppSnackbar.error(context, 'تعذر إعادة ضبط الخطة.');
    }
  }

  Future<void> _togglePause(KhatmahPlan plan, {required bool paused}) async {
    try {
      await KhatmahPlanService.setPaused(id: plan.id, paused: paused);
      if (mounted) {
        AppSnackbar.success(
          context,
          paused ? 'تم إيقاف الخطة مؤقتًا.' : 'تمت متابعة الخطة.',
        );
      }
    } catch (_) {
      if (mounted) AppSnackbar.error(context, 'تعذر تحديث حالة الخطة.');
    }
  }

  Future<void> _toggleArchive(
    KhatmahPlan plan, {
    required bool archived,
  }) async {
    try {
      await KhatmahPlanService.setArchived(id: plan.id, archived: archived);
      if (mounted) {
        AppSnackbar.success(
          context,
          archived ? 'تمت أرشفة الخطة.' : 'أعيدت الخطة إلى خططك.',
        );
      }
    } catch (_) {
      if (mounted) AppSnackbar.error(context, 'تعذر تحديث أرشيف الخطط.');
    }
  }

  Future<void> _deletePlan(KhatmahPlan plan) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف خطة الختمة؟'),
        content: Text('سيتم حذف «${plan.title}» وتقدمها المسجل من هذا الجهاز.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    try {
      await KhatmahPlanService.deletePlan(plan.id);
      if (mounted) AppSnackbar.success(context, 'تم حذف الخطة.');
    } catch (_) {
      if (mounted) AppSnackbar.error(context, 'تعذر حذف الخطة.');
    }
  }

  Future<void> _startReading(KhatmahPlan plan) async {
    if (widget.onOpenKhatmahPage != null) {
      await widget.onOpenKhatmahPage!(plan.nextPage, plan.id);
    } else {
      await widget.onOpenPage(plan.nextPage);
    }
    await _loadPlans();
  }

  List<KhatmahPlan> get _visiblePlans => _plans.where((plan) {
    return _showArchived ? plan.isArchived : !plan.isArchived;
  }).toList();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final visiblePlans = _visiblePlans;
    final activePlans = _plans
        .where((p) => !p.isArchived && !p.isComplete)
        .toList();
    final today = DateTime.now();
    var bestStreak = 0;
    var totalCompletedPages = 0;
    for (final p in _plans) {
      totalCompletedPages += p.completedPages;
      bestStreak = math.max(bestStreak, p.currentStreakDays(today));
    }

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: const PrimaryAppBar(title: 'خطة ختم القرآن', showBack: true),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: palette.primary))
          : RefreshIndicator(
              onRefresh: _loadPlans,
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  AppSpace.md,
                  AppSpace.lg,
                  AppSpace.xxxl,
                ),
                children: [
                  Text(
                    'ختمة على وتيرتك',
                    style: text.title.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    'تُحسب الصفحة تلقائيًا بعد بقائها مفتوحة 15 ثانية في المصحف، أو سجّل ما قرأته خارج التطبيق بلمسة واحدة.',
                    style: text.bodySmall.copyWith(color: palette.textMuted),
                  ),
                  if (_plans.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.md),
                    KhatmahOverviewStrip(
                      activeCount: activePlans.length,
                      bestStreak: bestStreak,
                      totalCompletedPages: totalCompletedPages,
                    ),
                  ],
                  const SizedBox(height: AppSpace.lg),
                  AppButton(
                    label: 'إنشاء خطة ختمة',
                    icon: Icons.add_rounded,
                    onPressed: _createPlan,
                  ),
                  const SizedBox(height: AppSpace.lg),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(
                        value: false,
                        icon: Icon(Icons.menu_book_rounded),
                        label: Text('خططي'),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: Icon(Icons.archive_outlined),
                        label: Text('الأرشيف'),
                      ),
                    ],
                    selected: {_showArchived},
                    onSelectionChanged: (selection) {
                      HapticFeedback.selectionClick();
                      setState(() => _showArchived = selection.first);
                    },
                  ),
                  const SizedBox(height: AppSpace.md),
                  if (visiblePlans.isEmpty)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: AppSpace.xxl,
                      ),
                      child: EmptyState(
                        icon: _showArchived
                            ? Icons.archive_outlined
                            : Icons.flag_outlined,
                        title: _showArchived
                            ? 'لا توجد خطط مؤرشفة'
                            : 'لم تنشئ خطة ختمة بعد',
                        subtitle: _showArchived
                            ? 'ستظهر هنا الخطط التي تختار أرشفتها.'
                            : 'اختر وردًا يوميًا أو موعدًا مناسبًا، وتابع تقدمك صفحةً بعد صفحة.',
                        actionLabel: _showArchived ? null : 'إنشاء أول خطة',
                        onAction: _showArchived ? null : _createPlan,
                      ),
                    )
                  else
                    for (final plan in visiblePlans) ...[
                      RepaintBoundary(
                        child: KhatmahPlanCard(
                          key: ValueKey(plan.id),
                          plan: plan,
                          onStartReading: () => _startReading(plan),
                          onRecordPages: () => _recordPages(plan),
                          onEdit: () => _editPlan(plan),
                          onPause: () => _togglePause(plan, paused: true),
                          onResume: () => _togglePause(plan, paused: false),
                          onArchive: () => _toggleArchive(plan, archived: true),
                          onRestore: () => _toggleArchive(plan, archived: false),
                          onDelete: () => _deletePlan(plan),
                          onOpenHistory: () => _openHistory(plan),
                          onApplyJumpProgress: () => _applyJumpProgress(plan),
                          onApplyJumpPointerOnly: () =>
                              _applyJumpPointerOnly(plan),
                          onDismissJump: () => _dismissJump(plan),
                          onResetProgress: () => _confirmReset(plan),
                          onStartNewPlan: _createPlan,
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                    ],
                  if (!_showArchived &&
                      _plans.where((plan) => !plan.isArchived).length >= 5)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: AppSpace.sm,
                      ),
                      child: Text(
                        'للحفاظ على وضوح المتابعة، يمكنك أرشفة الخطط المكتملة أو غير النشطة.',
                        textAlign: TextAlign.center,
                        style: text.caption.copyWith(color: palette.textMuted),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
