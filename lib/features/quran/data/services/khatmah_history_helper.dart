import '../models/khatmah_plan.dart';

/// Pure helpers for Khatmah history capping, undo snapshots, daily auto-read
/// rollups, and contiguous Mushaf session jump detection.
class KhatmahHistoryHelper {
  KhatmahHistoryHelper._();

  static const int maxHistoryEntries = 30;
  static const int maxUndoSnapshots = 5;
  static const int defaultJumpTolerance = 3;

  static int _seq = 0;

  static String nextEntryId(DateTime timestamp) {
    _seq++;
    return 'kh_${timestamp.microsecondsSinceEpoch.toRadixString(36)}_$_seq';
  }

  static KhatmahUndoSnapshot captureSnapshot(KhatmahPlan plan) =>
      KhatmahUndoSnapshot(
        startPage: plan.startPage,
        currentPage: plan.currentPage,
        completedRanges: KhatmahUndoSnapshot.encodeRanges(
          plan.completedPageNumbers,
        ),
        dailyProgress: Map<String, int>.of(plan.dailyProgress),
        completedAt: plan.completedAt,
      );

  static KhatmahPlan restoreSnapshot(
    KhatmahPlan plan,
    KhatmahUndoSnapshot snapshot,
    List<KhatmahHistoryEntry> remainingHistory,
  ) {
    return plan.copyWith(
      startPage: snapshot.startPage,
      currentPage: snapshot.currentPage,
      clearCurrentPage: snapshot.currentPage == null,
      completedPageNumbers: snapshot.completedPageNumbers,
      dailyProgress: Map<String, int>.of(snapshot.dailyProgress),
      completedAt: snapshot.completedAt,
      clearCompletedAt: snapshot.completedAt == null,
      clearPendingJumpPage: true,
      history: trimHistory(remainingHistory),
    );
  }

  static List<KhatmahHistoryEntry> prependEntry(
    List<KhatmahHistoryEntry> existing,
    KhatmahHistoryEntry entry,
  ) => trimHistory([entry, ...existing]);

  /// Merges consecutive automatic Mushaf reads on the same calendar day into a
  /// single row so reading 20 pages never floods the timeline with 20 items.
  static List<KhatmahHistoryEntry> mergeAutoRead(
    List<KhatmahHistoryEntry> existing, {
    required DateTime timestamp,
    required int fromPage,
    required int toPage,
    required int addedCount,
  }) {
    if (addedCount <= 0) return existing;
    if (existing.isNotEmpty) {
      final latest = existing.first;
      if (latest.type == KhatmahHistoryType.autoRead &&
          _isSameDay(latest.timestamp, timestamp)) {
        final merged = latest.copyWith(
          timestamp: timestamp,
          toPage: toPage,
          pageDelta: latest.pageDelta + addedCount,
        );
        return trimHistory([merged, ...existing.sublist(1)]);
      }
    }
    return prependEntry(
      existing,
      KhatmahHistoryEntry(
        id: nextEntryId(timestamp),
        timestamp: timestamp,
        type: KhatmahHistoryType.autoRead,
        fromPage: fromPage,
        toPage: toPage,
        pageDelta: addedCount,
      ),
    );
  }

  static List<KhatmahHistoryEntry> trimHistory(
    List<KhatmahHistoryEntry> entries,
  ) {
    final trimmed = entries.length > maxHistoryEntries
        ? entries.sublist(0, maxHistoryEntries)
        : List<KhatmahHistoryEntry>.of(entries);
    var keptSnapshots = 0;
    for (var i = 0; i < trimmed.length; i++) {
      final entry = trimmed[i];
      if (entry.undoSnapshot != null) {
        if (keptSnapshots < maxUndoSnapshots) {
          keptSnapshots++;
        } else {
          trimmed[i] = entry.copyWith(clearUndoSnapshot: true);
        }
      }
    }
    return trimmed;
  }

  /// Extracts the trailing contiguous reading segment ending at [stoppedPage].
  ///
  /// For example, `[50, 200, 50, 51, 52]` ending at `52` yields `[50, 51, 52]`,
  /// while `[500, 200, 201, 202]` ending at `202` yields `[200, 201, 202]`,
  /// distinguishing a quick peek-and-return from jumping away and stopping elsewhere.
  static List<int> extractTrailingContiguousSegment(
    List<int> visitedPages,
    int stoppedPage, {
    int maxStep = defaultJumpTolerance,
  }) {
    final normalized = <int>[
      for (final p in visitedPages)
        if (p >= 1 && p <= KhatmahPlan.mushafPageCount) p,
    ];
    if (normalized.isEmpty || normalized.last != stoppedPage) {
      normalized.add(stoppedPage);
    }
    var startIndex = normalized.length - 1;
    while (startIndex > 0 &&
        (normalized[startIndex] - normalized[startIndex - 1]).abs() <= maxStep) {
      startIndex--;
    }
    return normalized.sublist(startIndex);
  }

  static bool connectsToAnchor(
    List<int> trailingSegment,
    int anchorPage, {
    int tolerance = defaultJumpTolerance,
  }) {
    return trailingSegment.any((p) => (p - anchorPage).abs() <= tolerance);
  }

  /// Adjusts `dailyProgress` after a manual forward jump or backward rewind
  /// without ever allowing negative daily counts.
  static Map<String, int> adjustDailyProgress({
    required Map<String, int> current,
    required DateTime date,
    required int delta,
  }) {
    if (delta == 0) return current;
    final next = Map<String, int>.of(current);
    final key =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final updated = (next[key] ?? 0) + delta;
    if (updated <= 0) {
      next.remove(key);
    } else {
      next[key] = updated;
    }
    return next;
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
