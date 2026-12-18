import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../data/models/khatmah_plan.dart';
import 'khatmah_form_components.dart';
import 'khatmah_record_models.dart';

/// Bottom sheet displaying a plan's chronological reading timeline with one-tap
/// Undo for the latest reversible manual change.
class KhatmahHistorySheet extends StatelessWidget {
  final KhatmahPlan plan;

  const KhatmahHistorySheet({super.key, required this.plan});

  /// Returns the entry ID the user chose to undo, or `null` if closed.
  static Future<String?> show(
    BuildContext context, {
    required KhatmahPlan plan,
  }) {
    return AppSheet.show<String>(
      context: context,
      builder: (_) => KhatmahHistorySheet(plan: plan),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final latestUndo = plan.latestUndoableEntry;

    return AppSheet(
      titleText: 'سجل القراءة',
      icon: Icons.history_rounded,
      showCloseButton: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
              runSpacing: AppSpace.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  plan.title,
                  style: text.label.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${plan.mushafCompletedPages} من ${KhatmahPlan.mushafPageCount} (${(plan.progress * 100).round()}%)',
                  style: text.captionBold.copyWith(color: palette.primary),
                ),
              ],
            ),
          ),
          if (latestUndo != null) ...[
            const SizedBox(height: AppSpace.sm),
            AppButton.tonal(
              label: 'تراجع عن آخر تعديل يدوي',
              icon: Icons.undo_rounded,
              onPressed: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).pop(latestUndo.id);
              },
            ),
          ],
          const SizedBox(height: AppSpace.md),
          if (plan.history.isEmpty)
            const Padding(
              padding: EdgeInsetsDirectional.symmetric(vertical: AppSpace.xl),
              child: EmptyState(
                icon: Icons.history_toggle_off_rounded,
                title: 'لا توجد حركات مسجلة بعد',
                subtitle:
                    'ستظهر هنا قراءتك التلقائية داخل المصحف وكل تعديل أو تسجيل يدوي مع إمكانية التراجع.',
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: plan.history.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpace.sm),
                itemBuilder: (context, index) {
                  final entry = plan.history[index];
                  final isUndoTarget = latestUndo?.id == entry.id;
                  return _HistoryRow(
                    entry: entry,
                    showUndo: isUndoTarget,
                    onUndo: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).pop(entry.id);
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final KhatmahHistoryEntry entry;
  final bool showUndo;
  final VoidCallback onUndo;

  const _HistoryRow({
    required this.entry,
    required this.showUndo,
    required this.onUndo,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final visual = _visualFor(entry.type, palette);
    final dateText =
        '${formatKhatmahArabicDate(entry.timestamp)} • ${KhatmahPageMetadata.formatArabicClock(entry.timestamp)}';
    final detail = _detailFor(entry);
    final deltaText = entry.pageDelta > 0
        ? '+${entry.pageDelta} ص'
        : entry.pageDelta < 0
        ? '${entry.pageDelta} ص'
        : 'موضع فقط';

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(
          color: showUndo
              ? palette.primary.withValues(alpha: 0.45)
              : palette.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSize.headerPill,
            height: AppSize.headerPill,
            decoration: BoxDecoration(
              color: visual.bg,
              borderRadius: AppRadius.smRadius,
            ),
            child: Icon(visual.icon, size: AppIcon.sm, color: visual.fg),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpace.xs,
                  runSpacing: AppSpace.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      visual.title,
                      style: text.label.copyWith(
                        color: palette.text,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: visual.bg,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: Text(
                        deltaText,
                        style: text.captionBold.copyWith(color: visual.fg),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  detail,
                  style: text.caption.copyWith(color: palette.textMuted),
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  dateText,
                  style: text.caption.copyWith(color: palette.textSubtle),
                ),
                if (showUndo && entry.undoSnapshot != null) ...[
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    'التراجع يعيد التقدم إلى ${entry.undoSnapshot!.mushafCompletedPages} من ${KhatmahPlan.mushafPageCount}',
                    style: text.caption.copyWith(color: palette.primary),
                  ),
                ],
              ],
            ),
          ),
          if (showUndo)
            IconButton(
              tooltip: 'تراجع',
              onPressed: onUndo,
              icon: Icon(
                Icons.undo_rounded,
                size: AppIcon.md,
                color: palette.primary,
              ),
            ),
        ],
      ),
    );
  }

  ({IconData icon, String title, Color bg, Color fg}) _visualFor(
    KhatmahHistoryType type,
    AppPalette palette,
  ) {
    return switch (type) {
      KhatmahHistoryType.autoRead => (
        icon: Icons.menu_book_rounded,
        title: 'قراءة داخل المصحف',
        bg: palette.success.withValues(alpha: 0.14),
        fg: palette.success,
      ),
      KhatmahHistoryType.manualAdd => (
        icon: Icons.check_circle_outline_rounded,
        title: 'تسجيل صفحات',
        bg: palette.primarySoft,
        fg: palette.onPrimarySoft,
      ),
      KhatmahHistoryType.jumpForward => (
        icon: Icons.fast_forward_rounded,
        title: 'تقدم إلى صفحة',
        bg: palette.primarySoft,
        fg: palette.onPrimarySoft,
      ),
      KhatmahHistoryType.rewind => (
        icon: Icons.replay_rounded,
        title: 'إرجاع التقدم',
        bg: palette.goldSoft,
        fg: palette.gold,
      ),
      KhatmahHistoryType.movePointer => (
        icon: Icons.bookmark_border_rounded,
        title: 'نقل موضع التوقف',
        bg: palette.surfaceMuted,
        fg: palette.textMuted,
      ),
      KhatmahHistoryType.reset => (
        icon: Icons.restart_alt_rounded,
        title: 'إعادة ضبط الختمة',
        bg: palette.errorSoft,
        fg: palette.error,
      ),
    };
  }

  String _detailFor(KhatmahHistoryEntry entry) {
    final targetSurah = KhatmahPageMetadata.surahNameForPage(entry.toPage);
    final toLabel = targetSurah.isEmpty
        ? 'ص ${entry.toPage}'
        : 'ص ${entry.toPage} ($targetSurah)';
    return switch (entry.type) {
      KhatmahHistoryType.autoRead =>
        entry.fromPage == entry.toPage
            ? 'الصفحة $toLabel'
            : 'من ص ${entry.fromPage} إلى $toLabel',
      KhatmahHistoryType.manualAdd =>
        'من ص ${entry.fromPage} إلى $toLabel',
      KhatmahHistoryType.jumpForward =>
        'من ${entry.fromPage} إلى $toLabel',
      KhatmahHistoryType.rewind =>
        'من ${entry.fromPage} إلى $toLabel',
      KhatmahHistoryType.movePointer =>
        'من ص ${entry.fromPage} إلى $toLabel (التقدم محفوظ)',
      KhatmahHistoryType.reset =>
        'أُعيدت الخطة من ${entry.fromPage} إلى ص ${entry.toPage}',
    };
  }
}
