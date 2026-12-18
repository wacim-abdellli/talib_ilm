import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/utils/async_lock.dart';
import '../models/khatmah_plan.dart';
import 'khatmah_history_helper.dart';
import 'khatmah_session_sync.dart';

/// Persists local Khatmah plans, page-completion records, safe jump detection,
/// chronological reading history, and exact undo snapshots.
class KhatmahPlanService {
  KhatmahPlanService._();

  static const String _storageKey = 'quran_khatmah_plans_v1';
  static const int _schemaVersion = 1;
  static final AsyncLock _lock = AsyncLock();
  static int _idCounter = 0;

  /// Broadcasts every Khatmah creation, edit, pause, archive, delete, or page
  /// change so entry cards and managers stay synced in real time.
  static final ValueNotifier<int> plansUpdateNotifier = ValueNotifier<int>(0);

  static String _generateUniqueId(List<KhatmahPlan> existingPlans) {
    final existingIds = existingPlans.map((p) => p.id).toSet();
    String candidate;
    do {
      _idCounter++;
      candidate =
          '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}_$_idCounter';
    } while (existingIds.contains(candidate));
    return candidate;
  }

  static Future<List<KhatmahPlan>> getPlans({bool includeArchived = false}) =>
      _lock.synchronized(() async {
        final prefs = await SharedPreferences.getInstance();
        final plans = _decodePlans(prefs.getString(_storageKey));
        final visible = includeArchived
            ? plans
            : plans.where((plan) => !plan.isArchived).toList();
        visible.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return visible;
      });

  static Future<KhatmahPlan> createPlan({
    required String title,
    required int startPage,
    required int pagesPerDay,
    DateTime? targetDate,
    DateTime? now,
  }) async {
    final createdAt = _dateOnly(now ?? DateTime.now());
    final cleanTitle = _validateTitle(title);
    _validatePageGoal(startPage, pagesPerDay);
    final cleanTarget = targetDate == null ? null : _dateOnly(targetDate);
    if (cleanTarget != null && cleanTarget.isBefore(createdAt)) {
      throw ArgumentError('Target date must be today or later.');
    }

    return _transaction((plans) {
      final id = _generateUniqueId(plans);
      final plan = KhatmahPlan(
        id: id,
        title: cleanTitle,
        startPage: startPage,
        pagesPerDay: pagesPerDay,
        completedPageNumbers: const {},
        createdAt: createdAt,
        targetDate: cleanTarget,
      );
      plans.add(plan);
      return plan;
    });
  }

  static Future<KhatmahPlan> updatePlan({
    required String id,
    required String title,
    required int pagesPerDay,
    DateTime? targetDate,
    required bool useTargetDate,
  }) async {
    final cleanTitle = _validateTitle(title);
    final cleanTarget = useTargetDate && targetDate != null
        ? _dateOnly(targetDate)
        : null;
    final today = _dateOnly(DateTime.now());
    if (cleanTarget != null && cleanTarget.isBefore(today)) {
      throw ArgumentError('Target date must be today or later.');
    }

    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final current = plans[index];
      _validatePageGoal(current.startPage, pagesPerDay);
      final updated = current.copyWith(
        title: cleanTitle,
        pagesPerDay: pagesPerDay,
        targetDate: cleanTarget,
        clearTargetDate: cleanTarget == null,
      );
      plans[index] = updated;
      return updated;
    });
  }

  /// Marks the next [pages] unread pages complete, advances `currentPage`
  /// smoothly (wrapping to earlier gaps if needed), and records an undoable
  /// entry in [KhatmahPlan.history].
  static Future<KhatmahPlan> recordPages({
    required String id,
    required int pages,
    DateTime? date,
  }) {
    if (pages < 1 || pages > KhatmahPlan.mushafPageCount) {
      throw ArgumentError('Pages to record must be between 1 and 604.');
    }

    final timestamp = date ?? DateTime.now();
    final recordedDate = _dateOnly(timestamp);
    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final current = plans[index];
      if (current.isArchived || current.isPaused || current.isComplete) {
        throw StateError('This Khatmah plan cannot record progress.');
      }
      final pagesToRecord = current.nextUnreadPages(pages);
      if (pagesToRecord.isEmpty) return current;

      final snapshot = KhatmahHistoryHelper.captureSnapshot(current);
      final fromPage = current.nextPage;
      var updated = _markPagesComplete(current, pagesToRecord, recordedDate);
      final nextStop = _resolveNextStopAfterRecord(updated, pagesToRecord);
      final delta = updated.completedPages - current.completedPages;
      final entry = KhatmahHistoryEntry(
        id: KhatmahHistoryHelper.nextEntryId(timestamp),
        timestamp: timestamp,
        type: KhatmahHistoryType.manualAdd,
        fromPage: fromPage,
        toPage: updated.isComplete ? KhatmahPlan.mushafPageCount : nextStop,
        pageDelta: delta,
        undoSnapshot: snapshot,
      );

      updated = updated.copyWith(
        currentPage: nextStop,
        clearPendingJumpPage: true,
        history: KhatmahHistoryHelper.prependEntry(updated.history, entry),
      );
      plans[index] = updated;
      return updated;
    });
  }

  /// Sets exact Mushaf progress so pages `1..targetPage` are treated as read,
  /// updating the progress bar forward OR backward (e.g., `500 -> 200`),
  /// adjusting today's count without negatives, and capturing an Undo snapshot.
  /// Works even on completed plans so accidental completions can be rewound.
  static Future<KhatmahPlan> setProgressToPage({
    required String id,
    required int targetPage,
    DateTime? date,
  }) {
    if (targetPage < 1 || targetPage > KhatmahPlan.mushafPageCount) {
      throw ArgumentError('Target page must be between 1 and 604.');
    }

    final timestamp = date ?? DateTime.now();
    final recordedDate = _dateOnly(timestamp);
    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final current = plans[index];
      if (current.isArchived) {
        throw StateError('Archived Khatmah plans cannot be modified.');
      }

      final snapshot = KhatmahHistoryHelper.captureSnapshot(current);
      final previousReached = current.mushafCompletedPages;
      final newStartPage = targetPage < current.startPage
          ? 1
          : current.startPage;
      final newCompleted = <int>{
        for (var p = newStartPage; p <= targetPage; p++) p,
      };
      final delta = targetPage - previousReached;
      final isDone = targetPage >= KhatmahPlan.mushafPageCount;
      final nextStop = isDone ? KhatmahPlan.mushafPageCount : targetPage + 1;
      final dailyProgress = KhatmahHistoryHelper.adjustDailyProgress(
        current: current.dailyProgress,
        date: recordedDate,
        delta: delta,
      );
      final historyType = delta > 0
          ? KhatmahHistoryType.jumpForward
          : (delta < 0
                ? KhatmahHistoryType.rewind
                : KhatmahHistoryType.movePointer);
      final entry = KhatmahHistoryEntry(
        id: KhatmahHistoryHelper.nextEntryId(timestamp),
        timestamp: timestamp,
        type: historyType,
        fromPage: previousReached,
        toPage: targetPage,
        pageDelta: delta,
        undoSnapshot: snapshot,
      );

      final updated = current.copyWith(
        startPage: newStartPage,
        currentPage: nextStop,
        completedPageNumbers: newCompleted,
        dailyProgress: dailyProgress,
        completedAt: isDone ? recordedDate : null,
        clearCompletedAt: !isDone,
        clearPendingJumpPage: true,
        history: KhatmahHistoryHelper.prependEntry(current.history, entry),
      );
      plans[index] = updated;
      return updated;
    });
  }

  /// Moves only the "continue reading" pointer to [targetPage] (`1..604`)
  /// without changing completed pages, `startPage`, or the progress bar.
  static Future<KhatmahPlan> movePointerToPage({
    required String id,
    required int targetPage,
    DateTime? date,
  }) {
    if (targetPage < 1 || targetPage > KhatmahPlan.mushafPageCount) {
      throw ArgumentError('Target page must be between 1 and 604.');
    }

    final timestamp = date ?? DateTime.now();
    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final current = plans[index];
      if (current.isArchived || current.isComplete) {
        throw StateError('This Khatmah plan cannot move its pointer.');
      }

      final snapshot = KhatmahHistoryHelper.captureSnapshot(current);
      final fromPage = current.nextPage;
      final entry = KhatmahHistoryEntry(
        id: KhatmahHistoryHelper.nextEntryId(timestamp),
        timestamp: timestamp,
        type: KhatmahHistoryType.movePointer,
        fromPage: fromPage,
        toPage: targetPage,
        pageDelta: 0,
        undoSnapshot: snapshot,
      );
      final updated = current.copyWith(
        currentPage: targetPage,
        clearPendingJumpPage: true,
        history: KhatmahHistoryHelper.prependEntry(current.history, entry),
      );
      plans[index] = updated;
      return updated;
    });
  }

  /// Resets completed progress back to [startPage] (`0` read if `startPage=1`)
  /// while keeping a reversible Undo snapshot in history.
  static Future<KhatmahPlan> resetProgress({
    required String id,
    int startPage = 1,
    DateTime? date,
  }) {
    if (startPage < 1 || startPage > KhatmahPlan.mushafPageCount) {
      throw ArgumentError('Start page must be between 1 and 604.');
    }
    final timestamp = date ?? DateTime.now();
    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final current = plans[index];
      if (current.isArchived) {
        throw StateError('Archived Khatmah plans cannot be reset.');
      }

      final snapshot = KhatmahHistoryHelper.captureSnapshot(current);
      final entry = KhatmahHistoryEntry(
        id: KhatmahHistoryHelper.nextEntryId(timestamp),
        timestamp: timestamp,
        type: KhatmahHistoryType.reset,
        fromPage: current.mushafCompletedPages,
        toPage: startPage,
        pageDelta: -current.completedPages,
        undoSnapshot: snapshot,
      );
      final updated = current.copyWith(
        startPage: startPage,
        currentPage: startPage,
        completedPageNumbers: const {},
        dailyProgress: const {},
        clearCompletedAt: true,
        clearPendingJumpPage: true,
        history: KhatmahHistoryHelper.prependEntry(current.history, entry),
      );
      plans[index] = updated;
      return updated;
    });
  }

  /// Clears a pending Mushaf jump prompt without changing saved progress.
  static Future<KhatmahPlan> dismissPendingJump(String id) {
    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final updated = plans[index].copyWith(clearPendingJumpPage: true);
      plans[index] = updated;
      return updated;
    });
  }

  /// Restores the exact pre-mutation snapshot for the latest undoable history
  /// entry (optionally verified by [entryId]).
  static Future<KhatmahPlan> undoLatest({
    required String id,
    String? entryId,
  }) {
    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final current = plans[index];
      final targetIndex = current.history.indexWhere((e) => e.canUndo);
      if (targetIndex < 0) return current;
      final entry = current.history[targetIndex];
      if (entryId != null && entry.id != entryId) {
        throw StateError('Only the latest reversible change can be undone.');
      }
      final remainingHistory = targetIndex + 1 < current.history.length
          ? current.history.sublist(targetIndex + 1)
          : <KhatmahHistoryEntry>[];
      final restored = KhatmahHistoryHelper.restoreSnapshot(
        current,
        entry.undoSnapshot!,
        remainingHistory,
      );
      plans[index] = restored;
      return restored;
    });
  }

  /// Syncs active Khatmah plan progress to [stoppedPage] reached in the Mushaf.
  ///
  /// Uses the trailing contiguous segment of [visitedPages]:
  /// - Contiguous reading near the plan anchor advances progress cleanly.
  /// - Large non-sequential jumps during a targeted Khatmah session (e.g.,
  ///   `500 -> 200` or `50 -> 500`) NEVER silently overwrite `currentPage` or
  ///   progress; instead they record [KhatmahPlan.pendingJumpPage] so the user
  ///   can confirm rewind, pointer-only move, or dismiss in one tap.
  static Future<void> syncSessionPosition({
    required int stoppedPage,
    required List<int> visitedPages,
    String? khatmahPlanId,
    DateTime? date,
  }) {
    if (stoppedPage < 1 || stoppedPage > KhatmahPlan.mushafPageCount) {
      throw ArgumentError('Stopped page must be between 1 and 604.');
    }

    final timestamp = date ?? DateTime.now();
    return _lock.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final plans = _decodePlans(prefs.getString(_storageKey));
      final result = KhatmahSessionSync.applySessionPosition(
        sourcePlans: plans,
        stoppedPage: stoppedPage,
        visitedPages: visitedPages,
        khatmahPlanId: khatmahPlanId,
        timestamp: timestamp,
        markPagesComplete: _markPagesComplete,
      );
      if (result.changed) {
        await _persist(prefs, result.plans);
      }
    });
  }

  /// Automatically credits a page after the reader confirms active viewing.
  /// Credits every matching active plan and merges into that day's history row.
  static Future<void> recordPageRead({
    required int page,
    String? khatmahPlanId,
    DateTime? date,
  }) {
    if (page < 1 || page > KhatmahPlan.mushafPageCount) {
      throw ArgumentError('Page must be between 1 and 604.');
    }

    final timestamp = date ?? DateTime.now();
    return _lock.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final plans = _decodePlans(prefs.getString(_storageKey));
      final result = KhatmahSessionSync.applyAutoPageRead(
        sourcePlans: plans,
        page: page,
        khatmahPlanId: khatmahPlanId,
        timestamp: timestamp,
        markPagesComplete: _markPagesComplete,
      );
      if (result.changed) {
        await _persist(prefs, result.plans);
      }
    });
  }

  static int _resolveNextStopAfterRecord(
    KhatmahPlan updated,
    List<int> recordedPages,
  ) {
    if (updated.isComplete) return KhatmahPlan.mushafPageCount;
    final highestRecorded = recordedPages.reduce((a, b) => a > b ? a : b);
    var nextStop = highestRecorded + 1;
    while (nextStop <= KhatmahPlan.mushafPageCount &&
        updated.completedPageNumbers.contains(nextStop)) {
      nextStop++;
    }
    if (nextStop > KhatmahPlan.mushafPageCount) {
      for (var p = updated.startPage; p <= KhatmahPlan.mushafPageCount; p++) {
        if (!updated.completedPageNumbers.contains(p)) {
          return p;
        }
      }
      return KhatmahPlan.mushafPageCount;
    }
    return nextStop;
  }

  static KhatmahPlan _markPagesComplete(
    KhatmahPlan current,
    Iterable<int> pages,
    DateTime date,
  ) {
    final completedPageNumbers = Set<int>.of(current.completedPageNumbers);
    var newlyCompleted = 0;
    for (final page in pages) {
      if (current.includesPage(page) && completedPageNumbers.add(page)) {
        newlyCompleted++;
      }
    }
    if (newlyCompleted == 0) return current;

    final dailyProgress = KhatmahHistoryHelper.adjustDailyProgress(
      current: current.dailyProgress,
      date: date,
      delta: newlyCompleted,
    );
    final completed = completedPageNumbers.length == current.planTotalPages;
    return current.copyWith(
      completedPageNumbers: completedPageNumbers,
      dailyProgress: dailyProgress,
      completedAt: completed ? _dateOnly(date) : null,
      clearCompletedAt: !completed,
    );
  }

  static Future<KhatmahPlan> setPaused({
    required String id,
    required bool paused,
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final current = plans[index];
      if (current.isArchived || current.isComplete) return current;
      if (paused && !current.isPaused) {
        final updated = current.copyWith(pausedAt: today);
        plans[index] = updated;
        return updated;
      }
      if (!paused && current.isPaused) {
        final pausedAt = current.pausedAt!;
        final pausedDays = today.difference(pausedAt).inDays;
        final shiftedTarget = current.targetDate?.add(
          Duration(days: pausedDays < 0 ? 0 : pausedDays),
        );
        final updated = current.copyWith(
          pausedAt: null,
          clearPausedAt: true,
          targetDate: shiftedTarget,
          clearTargetDate: shiftedTarget == null,
        );
        plans[index] = updated;
        return updated;
      }
      return current;
    });
  }

  static Future<KhatmahPlan> setArchived({
    required String id,
    required bool archived,
  }) {
    return _transaction((plans) {
      final index = plans.indexWhere((plan) => plan.id == id);
      if (index < 0) throw StateError('Khatmah plan not found.');
      final updated = plans[index].copyWith(isArchived: archived);
      plans[index] = updated;
      return updated;
    });
  }

  static Future<void> deletePlan(String id) {
    return _transaction((plans) {
      plans.removeWhere((plan) => plan.id == id);
    });
  }

  static Future<void> _persist(
    SharedPreferences prefs,
    List<KhatmahPlan> plans,
  ) async {
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'version': _schemaVersion,
        'plans': plans.map((plan) => plan.toJson()).toList(),
      }),
    );
    plansUpdateNotifier.value++;
  }

  static Future<T> _transaction<T>(
    FutureOr<T> Function(List<KhatmahPlan> plans) action,
  ) {
    return _lock.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final plans = _decodePlans(prefs.getString(_storageKey));
      final result = await action(plans);
      await _persist(prefs, plans);
      return result;
    });
  }

  static List<KhatmahPlan> _decodePlans(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['version'] != _schemaVersion) return [];
      final rawPlans = decoded['plans'];
      if (rawPlans is! List) return [];
      final plans = <KhatmahPlan>[];
      for (final rawPlan in rawPlans) {
        if (rawPlan is! Map) continue;
        try {
          plans.add(
            KhatmahPlan.fromJson(
              rawPlan.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        } on FormatException {
          // Skip an invalid record while retaining healthy plans.
        }
      }
      return plans;
    } on FormatException {
      return [];
    }
  }

  static String _validateTitle(String title) {
    final clean = title.trim();
    if (clean.isEmpty || clean.length > 60) {
      throw ArgumentError('Plan title must contain 1 to 60 characters.');
    }
    return clean;
  }

  static void _validatePageGoal(int startPage, int pagesPerDay) {
    if (startPage < 1 || startPage > KhatmahPlan.mushafPageCount) {
      throw ArgumentError('Start page must be between 1 and 604.');
    }
    if (pagesPerDay < 1 || pagesPerDay > KhatmahPlan.mushafPageCount) {
      throw ArgumentError('Daily pages must be between 1 and 604.');
    }
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
