import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_progress.dart';
import '../../data/models/khatmah_plan.dart';
import 'khatmah_form_components.dart';

enum _PlanAction { record, edit, pause, resume, archive, restore, delete }

/// Card representing an individual [KhatmahPlan] with pace status, streak,
/// milestone motivator, and direct actions for reading or logging outside pages.
class KhatmahPlanCard extends StatelessWidget {
  final KhatmahPlan plan;
  final VoidCallback onStartReading;
  final VoidCallback onRecordPages;
  final VoidCallback onEdit;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onArchive;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  const KhatmahPlanCard({
    super.key,
    required this.plan,
    required this.onStartReading,
    required this.onRecordPages,
    required this.onEdit,
    required this.onPause,
    required this.onResume,
    required this.onArchive,
    required this.onRestore,
    required this.onDelete,
  });

  static final Map<int, String> _surahNameCache = {};

  String _nextSurahName(int page) {
    final cached = _surahNameCache[page];
    if (cached != null) return cached;
    final pageData = quran.getPageData(page);
    if (pageData.isEmpty) {
      _surahNameCache[page] = '';
      return '';
    }
    final surah = pageData.first['surah'] as int?;
    if (surah == null) {
      _surahNameCache[page] = '';
      return '';
    }
    final name = quran.getSurahNameArabic(surah);
    _surahNameCache[page] = name;
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final today = DateTime.now();
    final todayPages = plan.pagesPlannedFor(today);
    final remainingToday = plan.pagesRemainingToday(today);
    final streak = plan.currentStreakDays(today);
    final paceDelta = plan.paceDeltaPages(today);
    final milestone = plan.nextMilestone();
    final isActionable = !plan.isArchived && !plan.isPaused && !plan.isComplete;
    final estimatedDate = plan.estimatedFinishDate(today);
    final surahName = _nextSurahName(plan.nextPage);
    final nextPageLabel = surahName.isEmpty
        ? 'الصفحة ${plan.nextPage}'
        : 'سورة $surahName • الصفحة ${plan.nextPage}';

    final targetLabel = plan.isComplete
        ? 'اكتملت الختمة${plan.completedAt == null ? '' : ' • ${formatKhatmahArabicDate(plan.completedAt!)}'}'
        : plan.targetDate != null
        ? 'موعد الختم: ${formatKhatmahArabicDate(plan.targetDate!)}'
        : estimatedDate == null
        ? 'موعد الإكمال غير محدد'
        : 'موعد متوقع: ${formatKhatmahArabicDate(estimatedDate)}';

    String assignmentLabel;
    if (plan.isComplete) {
      assignmentLabel = 'تقبل الله، أتممت صفحات الخطة كلها';
    } else if (plan.isArchived) {
      assignmentLabel = 'الخطة مؤرشفة';
    } else if (plan.isPaused) {
      assignmentLabel = 'الخطة متوقفة مؤقتًا';
    } else if (remainingToday == 0) {
      assignmentLabel = 'أتممت ورد اليوم • $nextPageLabel';
    } else {
      assignmentLabel = 'الورد التالي: $nextPageLabel';
    }

    return AppCard(
      padding: const EdgeInsetsDirectional.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              PopupMenuButton<_PlanAction>(
                tooltip: 'إدارة الخطة',
                icon: Icon(Icons.more_vert_rounded, color: palette.textMuted),
                onSelected: (action) {
                  switch (action) {
                    case _PlanAction.record:
                      onRecordPages();
                    case _PlanAction.edit:
                      onEdit();
                    case _PlanAction.pause:
                      onPause();
                    case _PlanAction.resume:
                      onResume();
                    case _PlanAction.archive:
                      onArchive();
                    case _PlanAction.restore:
                      onRestore();
                    case _PlanAction.delete:
                      onDelete();
                  }
                },
                itemBuilder: (context) => [
                  if (isActionable)
                    const PopupMenuItem(
                      value: _PlanAction.record,
                      child: Text('تسجيل قراءة خارج التطبيق'),
                    ),
                  if (!plan.isArchived && !plan.isComplete) ...[
                    const PopupMenuItem(
                      value: _PlanAction.edit,
                      child: Text('تعديل الخطة'),
                    ),
                    PopupMenuItem(
                      value: plan.isPaused
                          ? _PlanAction.resume
                          : _PlanAction.pause,
                      child: Text(
                        plan.isPaused ? 'متابعة الخطة' : 'إيقاف مؤقت',
                      ),
                    ),
                  ],
                  PopupMenuItem(
                    value: plan.isArchived
                        ? _PlanAction.restore
                        : _PlanAction.archive,
                    child: Text(
                      plan.isArchived ? 'إعادة إلى خططي' : 'أرشفة الخطة',
                    ),
                  ),
                  const PopupMenuItem(
                    value: _PlanAction.delete,
                    child: Text('حذف الخطة'),
                  ),
                ],
              ),
            ],
          ),

          if (isActionable && (streak > 0 || paceDelta != 0 || milestone != null)) ...[
            const SizedBox(height: AppSpace.xs),
            Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                if (streak > 0)
                  _PlanBadge(
                    icon: Icons.local_fire_department_rounded,
                    label: '$streak أيام متتالية',
                    bg: palette.goldSoft,
                    fg: palette.gold,
                  ),
                if (paceDelta > 0)
                  _PlanBadge(
                    icon: Icons.trending_up_rounded,
                    label: 'متقدم بـ $paceDelta ص',
                    bg: palette.success.withValues(alpha: 0.14),
                    fg: palette.success,
                  )
                else if (paceDelta == 0)
                  _PlanBadge(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'على المسار',
                    bg: palette.primarySoft,
                    fg: palette.onPrimarySoft,
                  )
                else
                  _PlanBadge(
                    icon: Icons.schedule_rounded,
                    label: 'للتدارك ${paceDelta.abs()} ص',
                    bg: palette.goldSoft,
                    fg: palette.gold,
                  ),
                if (milestone != null)
                  _PlanBadge(
                    icon: Icons.flag_outlined,
                    label: '${milestone.title} بعد ${milestone.pagesLeft} ص',
                    bg: palette.surfaceMuted,
                    fg: palette.textMuted,
                  ),
              ],
            ),
          ],

          const SizedBox(height: AppSpace.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${plan.mushafCompletedPages} من ${KhatmahPlan.mushafPageCount} صفحة',
                  style: text.bodySmall.copyWith(color: palette.textMuted),
                ),
              ),
              Text(
                '${(plan.progress * 100).round()}%',
                style: text.label.copyWith(
                  color: plan.isComplete ? palette.gold : palette.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          AppProgress(
            progress: plan.progress,
            color: plan.isComplete ? palette.gold : palette.primary,
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            assignmentLabel,
            style: text.body.copyWith(
              color: isActionable ? palette.text : palette.textMuted,
              fontWeight: isActionable ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          if (isActionable) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              'ورد اليوم: أُنجز ${plan.pagesRecordedOn(today)} من $todayPages • بقي $remainingToday',
              style: text.caption.copyWith(
                color: remainingToday == 0
                    ? palette.success
                    : palette.textMuted,
                fontWeight: remainingToday == 0
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.xs),
          Text(
            targetLabel,
            style: text.caption.copyWith(color: palette.textMuted),
          ),

          if (isActionable) ...[
            const SizedBox(height: AppSpace.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(1);
                final stacked = constraints.maxWidth < 310 || scale > 1.35;
                final startBtn = AppButton(
                  label: remainingToday == 0 ? 'تابع القراءة' : 'ابدأ ورد اليوم',
                  icon: Icons.menu_book_rounded,
                  onPressed: onStartReading,
                );
                final logBtn = AppButton.tonal(
                  label: 'سجّل قراءتك',
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: onRecordPages,
                );
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      startBtn,
                      const SizedBox(height: AppSpace.sm),
                      logBtn,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 3, child: startBtn),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(flex: 2, child: logBtn),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  const _PlanBadge({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppIcon.xs, color: fg),
          const SizedBox(width: AppSpace.xxs),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.captionBold.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
