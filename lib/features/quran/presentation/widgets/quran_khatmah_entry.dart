import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_progress.dart';
import '../../data/models/khatmah_plan.dart';
import '../../data/services/khatmah_plan_service.dart';
import '../khatmah_page.dart';

/// Live-synced entry banner for managing and resuming daily Khatmah progress.
class QuranKhatmahEntry extends StatefulWidget {
  final int suggestedStartPage;
  final Future<void> Function(int page) onOpenPage;
  final Future<void> Function(int page, String? planId)? onOpenKhatmahPage;

  const QuranKhatmahEntry({
    super.key,
    required this.suggestedStartPage,
    required this.onOpenPage,
    this.onOpenKhatmahPage,
  });

  @override
  State<QuranKhatmahEntry> createState() => _QuranKhatmahEntryState();
}

class _QuranKhatmahEntryState extends State<QuranKhatmahEntry> {
  List<KhatmahPlan> _plans = const <KhatmahPlan>[];
  String? _selectedPlanId;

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
      final plans = await KhatmahPlanService.getPlans();
      if (!mounted) return;
      setState(() {
        _plans = plans;
      });
    } catch (_) {
      // Entry stays usable with cached plans on transient storage failure.
    }
  }

  Future<void> _openPlanner() async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push<void>(
      buildFadeRoute(
        page: KhatmahPage(
          suggestedStartPage: widget.suggestedStartPage,
          onOpenPage: widget.onOpenPage,
          onOpenKhatmahPage: widget.onOpenKhatmahPage,
        ),
      ),
    );
    await _loadPlans();
  }

  Future<void> _startTodayWird(KhatmahPlan plan) async {
    HapticFeedback.lightImpact();
    if (widget.onOpenKhatmahPage != null) {
      await widget.onOpenKhatmahPage!(plan.nextPage, plan.id);
    } else {
      await widget.onOpenPage(plan.nextPage);
    }
    await _loadPlans();
  }

  String _surahForPage(int page) {
    final data = quran.getPageData(page);
    if (data.isEmpty) return '';
    final surah = data.first['surah'] as int?;
    if (surah == null) return '';
    return quran.getSurahNameArabic(surah);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final plans = _plans;
    final current = plans
        .where((plan) => !plan.isComplete && !plan.isPaused)
        .firstOrNull;
    final pausedOrDone = plans.where((plan) => !plan.isComplete).firstOrNull ??
        plans.firstOrNull;
    final selectedPlan = _selectedPlanId == null
        ? null
        : plans.where((p) => p.id == _selectedPlanId).firstOrNull;
    final featured = selectedPlan ?? current ?? pausedOrDone;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.xs,
        AppSpace.lg,
        AppSpace.sm,
      ),
      child: Builder(
        builder: (context) {
          if (featured == null) {
            return _EmptyKhatmahBanner(
              palette: palette,
              text: text,
              onTap: _openPlanner,
            );
          }

          final today = DateTime.now();
          final remainingToday = featured.pagesRemainingToday(today);
          final streak = featured.currentStreakDays(today);
          final pct = (featured.progress * 100).round();
          final nextSurah = _surahForPage(featured.nextPage);
          final nextLocation = nextSurah.isEmpty
              ? 'صفحة ${featured.nextPage}'
              : 'سورة $nextSurah • ص ${featured.nextPage}';

          final String statusPill;
          final Color statusBg;
          final Color statusFg;
          if (featured.isComplete) {
            statusPill = 'ختمة مكتملة';
            statusBg = palette.goldSoft;
            statusFg = palette.gold;
          } else if (featured.isPaused) {
            statusPill = 'متوقفة مؤقتًا';
            statusBg = palette.surfaceMuted;
            statusFg = palette.textMuted;
          } else if (remainingToday == 0) {
            statusPill = 'أتممت ورد اليوم';
            statusBg = palette.success.withValues(alpha: 0.14);
            statusFg = palette.success;
          } else {
            statusPill = 'بقي اليوم $remainingToday ص';
            statusBg = palette.primarySoft;
            statusFg = palette.onPrimarySoft;
          }

          return AppCard(
            onTap: _openPlanner,
            padding: const EdgeInsetsDirectional.all(AppSpace.lg),
            border: Border.all(
              color: palette.border,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: AppSize.headerBadge,
                      height: AppSize.headerBadge,
                      decoration: BoxDecoration(
                        color: palette.primarySoft,
                        borderRadius: AppRadius.mdRadius,
                      ),
                      child: Icon(
                        Icons.flag_rounded,
                        color: palette.onPrimarySoft,
                        size: AppIcon.md,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: AppSpace.sm,
                            runSpacing: AppSpace.xxs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: AppSpace.sm,
                                  vertical: AppSpace.xxs,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.primarySoft,
                                  borderRadius: AppRadius.pillRadius,
                                ),
                                child: Text(
                                  'خطة الختمة',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.captionHeavy.copyWith(
                                    color: palette.onPrimarySoft,
                                  ),
                                ),
                              ),
                              Text(
                                featured.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall.copyWith(
                                  color: palette.text,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpace.xxs),
                          Text(
                            featured.isComplete
                                ? 'تقبل الله، أتممت ${KhatmahPlan.mushafPageCount} صفحة'
                                : '$nextLocation • ${featured.mushafCompletedPages} من ${KhatmahPlan.mushafPageCount} ($pct%)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.caption.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: palette.textMuted,
                      size: AppIcon.md,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                AppProgress(
                  progress: featured.progress,
                  color: featured.isComplete ? palette.gold : palette.primary,
                ),
                const SizedBox(height: AppSpace.sm),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final scale = MediaQuery.textScalerOf(context).scale(1);
                    final stackControls =
                        constraints.maxWidth < 310 || scale > 1.35;

                    final statusBadges = Wrap(
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.sm,
                            vertical: AppSpace.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: AppRadius.pillRadius,
                          ),
                          child: Text(
                            statusPill,
                            style: text.captionBold.copyWith(color: statusFg),
                          ),
                        ),
                        if (featured.hasPendingJump)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: palette.goldSoft,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.alt_route_rounded,
                                  size: AppIcon.xs,
                                  color: palette.gold,
                                ),
                                const SizedBox(width: AppSpace.xxs),
                                Flexible(
                                  child: Text(
                                    'تم رصد ص ${featured.pendingJumpPage}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.captionBold.copyWith(
                                      color: palette.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (streak > 0)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: palette.goldSoft,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  size: AppIcon.xs,
                                  color: palette.gold,
                                ),
                                const SizedBox(width: AppSpace.xxs),
                                Flexible(
                                  child: Text(
                                    '$streak ي',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.captionBold.copyWith(
                                      color: palette.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );

                    final actionButton = !featured.isComplete && !featured.isPaused
                        ? AppButton.tonal(
                            label: remainingToday == 0
                                ? 'مواصلة الختمة'
                                : 'ابدأ الورد',
                            icon: Icons.menu_book_rounded,
                            size: AppButtonSize.sm,
                            fullWidth: stackControls,
                            onPressed: () => _startTodayWird(featured),
                          )
                        : AppButton.outline(
                            label: 'إدارة الخطط',
                            icon: Icons.tune_rounded,
                            size: AppButtonSize.sm,
                            fullWidth: stackControls,
                            onPressed: _openPlanner,
                          );

                    if (stackControls) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          statusBadges,
                          const SizedBox(height: AppSpace.sm),
                          actionButton,
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: statusBadges),
                        const SizedBox(width: AppSpace.sm),
                        actionButton,
                      ],
                    );
                  },
                ),
                if (plans.length > 1) ...[
                  const SizedBox(height: AppSpace.sm),
                  _buildPlanSwitcher(palette, text, plans, featured),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlanSwitcher(
    AppPalette palette,
    AppTextTheme text,
    List<KhatmahPlan> plans,
    KhatmahPlan featured,
  ) {
    final activeCount =
        plans.where((p) => !p.isArchived && !p.isComplete).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: AppSpace.md, color: palette.border),
        Text(
          'الخطط النشطة ($activeCount)',
          style: text.captionBold.copyWith(color: palette.textMuted),
        ),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final plan in plans)
              Semantics(
                button: true,
                selected: plan.id == featured.id,
                label: 'التبديل إلى ${plan.title}',
                child: Material(
                  color: plan.id == featured.id
                      ? palette.primarySoft
                      : palette.surfaceMuted,
                  borderRadius: AppRadius.pillRadius,
                  child: InkWell(
                    borderRadius: AppRadius.pillRadius,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedPlanId = plan.id);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSize.tap,
                        minWidth: AppSize.tap,
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.md,
                          vertical: AppSpace.xs,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                '${plan.title} • ص ${plan.nextPage}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.captionBold.copyWith(
                                  color: plan.id == featured.id
                                      ? palette.onPrimarySoft
                                      : palette.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _EmptyKhatmahBanner extends StatelessWidget {
  final AppPalette palette;
  final AppTextTheme text;
  final VoidCallback onTap;

  const _EmptyKhatmahBanner({
    required this.palette,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.all(AppSpace.md),
      child: Row(
        children: [
          Container(
            width: AppSize.headerBadge,
            height: AppSize.headerBadge,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: AppRadius.mdRadius,
            ),
            child: Icon(
              Icons.flag_rounded,
              color: palette.onPrimarySoft,
              size: AppIcon.md,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خطة ختم القرآن',
                  style: text.titleSmall.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  'حدّد وردك اليومي وتابع إنجازك وتحدي الختمة',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.caption.copyWith(color: palette.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.xs,
            ),
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: AppRadius.pillRadius,
            ),
            child: Text(
              'ابدأ',
              style: text.captionHeavy.copyWith(color: palette.onPrimarySoft),
            ),
          ),
        ],
      ),
    );
  }
}
