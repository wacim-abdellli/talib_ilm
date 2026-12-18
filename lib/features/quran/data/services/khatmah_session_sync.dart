import '../models/khatmah_plan.dart';
import 'khatmah_history_helper.dart';

/// Pure session-sync and auto-read credit transforms for active Khatmah plans.
class KhatmahSessionSync {
  KhatmahSessionSync._();

  static ({bool changed, List<KhatmahPlan> plans}) applySessionPosition({
    required List<KhatmahPlan> sourcePlans,
    required int stoppedPage,
    required List<int> visitedPages,
    required String? khatmahPlanId,
    required DateTime timestamp,
    required KhatmahPlan Function(KhatmahPlan, Iterable<int>, DateTime)
    markPagesComplete,
  }) {
    final recordedDate = DateTime(timestamp.year, timestamp.month, timestamp.day);
    final trailingSegment =
        KhatmahHistoryHelper.extractTrailingContiguousSegment(
          visitedPages,
          stoppedPage,
        );
    final plans = List<KhatmahPlan>.of(sourcePlans);
    var changed = false;

    for (var index = 0; index < plans.length; index++) {
      final current = plans[index];
      if (current.isArchived || current.isPaused || current.isComplete) {
        continue;
      }

      final previousAnchor = current.nextPage;
      final isExplicitTarget =
          khatmahPlanId != null && current.id == khatmahPlanId;
      if (khatmahPlanId != null && !isExplicitTarget) continue;

      if (isExplicitTarget) {
        final effectiveAnchor =
            (current.currentPage == null && visitedPages.isNotEmpty)
            ? visitedPages.first.clamp(1, KhatmahPlan.mushafPageCount)
            : previousAnchor;
        final connected = KhatmahHistoryHelper.connectsToAnchor(
          trailingSegment,
          effectiveAnchor,
        );
        if (!connected) {
          if (current.pendingJumpPage != stoppedPage) {
            plans[index] = current.copyWith(pendingJumpPage: stoppedPage);
            changed = true;
          }
          continue;
        }

        if (!current.includesPage(stoppedPage) &&
            stoppedPage < current.startPage) {
          if (current.currentPage != stoppedPage ||
              current.pendingJumpPage != null) {
            plans[index] = current.copyWith(
              currentPage: stoppedPage,
              clearPendingJumpPage: true,
            );
            changed = true;
          }
          continue;
        }

        final forwardPassedPages = trailingSegment
            .where((p) => p >= current.startPage && p < stoppedPage)
            .toSet();
        var updated = forwardPassedPages.isEmpty
            ? current
            : markPagesComplete(current, forwardPassedPages, recordedDate);
        final addedCount = updated.completedPages - current.completedPages;
        final nextHistory = addedCount > 0
            ? KhatmahHistoryHelper.mergeAutoRead(
                updated.history,
                timestamp: timestamp,
                fromPage: previousAnchor,
                toPage: stoppedPage,
                addedCount: addedCount,
              )
            : updated.history;
        if (updated.currentPage != stoppedPage ||
            updated.pendingJumpPage != null ||
            addedCount > 0) {
          updated = updated.copyWith(
            currentPage: stoppedPage,
            clearPendingJumpPage: true,
            history: nextHistory,
          );
          plans[index] = updated;
          changed = true;
        }
        continue;
      }

      // General free Mushaf session (no khatmahPlanId): only touch plans
      // whose frontier connects directly to the contiguous reading trail.
      if (!current.includesPage(stoppedPage) ||
          !KhatmahHistoryHelper.connectsToAnchor(
            trailingSegment,
            previousAnchor,
            tolerance: 2,
          )) {
        continue;
      }

      final minTrackStart = (previousAnchor - 2).clamp(
        current.startPage,
        KhatmahPlan.mushafPageCount,
      );
      final forwardPassedPages = trailingSegment
          .where((p) => p >= minTrackStart && p < stoppedPage)
          .toSet();
      var updated = forwardPassedPages.isEmpty
          ? current
          : markPagesComplete(current, forwardPassedPages, recordedDate);
      final addedCount = updated.completedPages - current.completedPages;
      final nextHistory = addedCount > 0
          ? KhatmahHistoryHelper.mergeAutoRead(
              updated.history,
              timestamp: timestamp,
              fromPage: previousAnchor,
              toPage: stoppedPage,
              addedCount: addedCount,
            )
          : updated.history;
      if (updated.currentPage != stoppedPage ||
          updated.pendingJumpPage != null ||
          addedCount > 0) {
        updated = updated.copyWith(
          currentPage: stoppedPage,
          clearPendingJumpPage: true,
          history: nextHistory,
        );
        plans[index] = updated;
        changed = true;
      }
    }

    return (changed: changed, plans: plans);
  }

  static ({bool changed, List<KhatmahPlan> plans}) applyAutoPageRead({
    required List<KhatmahPlan> sourcePlans,
    required int page,
    required String? khatmahPlanId,
    required DateTime timestamp,
    required KhatmahPlan Function(KhatmahPlan, Iterable<int>, DateTime)
    markPagesComplete,
  }) {
    final recordedDate = DateTime(timestamp.year, timestamp.month, timestamp.day);
    final plans = List<KhatmahPlan>.of(sourcePlans);
    var changed = false;
    for (var index = 0; index < plans.length; index++) {
      final current = plans[index];
      if (khatmahPlanId != null && current.id != khatmahPlanId) continue;
      if (current.isArchived ||
          current.isPaused ||
          current.isComplete ||
          !current.includesPage(page) ||
          current.completedPageNumbers.contains(page)) {
        continue;
      }
      final updated = markPagesComplete(current, [page], recordedDate);
      plans[index] = updated.copyWith(
        history: KhatmahHistoryHelper.mergeAutoRead(
          updated.history,
          timestamp: timestamp,
          fromPage: page,
          toPage: page,
          addedCount: 1,
        ),
      );
      changed = true;
    }
    return (changed: changed, plans: plans);
  }
}
