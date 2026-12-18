/// Types of state transitions recorded in a plan's reading history.
enum KhatmahHistoryType {
  autoRead,
  manualAdd,
  jumpForward,
  rewind,
  movePointer,
  reset,
}

/// Compact reversible state snapshot captured before a manual Khatmah mutation.
///
/// Uses run-length encoded `[start, end]` page ranges so restoring any prior
/// position (up to 604 pages) is exact while keeping local storage tiny.
class KhatmahUndoSnapshot {
  final int startPage;
  final int? currentPage;
  final List<List<int>> completedRanges;
  final Map<String, int> dailyProgress;
  final DateTime? completedAt;

  const KhatmahUndoSnapshot({
    required this.startPage,
    required this.currentPage,
    required this.completedRanges,
    required this.dailyProgress,
    required this.completedAt,
  });

  static List<List<int>> encodeRanges(Set<int> pages) {
    if (pages.isEmpty) return const [];
    final sorted = pages.toList()..sort();
    final ranges = <List<int>>[];
    var rangeStart = sorted.first;
    var rangeEnd = sorted.first;
    for (var i = 1; i < sorted.length; i++) {
      final page = sorted[i];
      if (page == rangeEnd + 1) {
        rangeEnd = page;
      } else {
        ranges.add([rangeStart, rangeEnd]);
        rangeStart = page;
        rangeEnd = page;
      }
    }
    ranges.add([rangeStart, rangeEnd]);
    return ranges;
  }

  static Set<int> decodeRanges(List<List<int>> ranges) {
    final result = <int>{};
    for (final pair in ranges) {
      if (pair.length != 2) continue;
      final start = pair[0];
      final end = pair[1];
      if (start < 1 || end > 604 || start > end) continue;
      for (var p = start; p <= end; p++) {
        result.add(p);
      }
    }
    return result;
  }

  Set<int> get completedPageNumbers => decodeRanges(completedRanges);

  int get mushafCompletedPages =>
      (startPage - 1 + completedPageNumbers.length).clamp(0, 604);

  Map<String, dynamic> toJson() => {
    'startPage': startPage,
    'currentPage': currentPage,
    'completedRanges': completedRanges,
    'dailyProgress': dailyProgress,
    'completedAt': completedAt?.toIso8601String(),
  };

  static KhatmahUndoSnapshot? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final startPage = raw['startPage'];
    final currentPage = raw['currentPage'];
    final rawRanges = raw['completedRanges'];
    if (startPage is! int || startPage < 1 || startPage > 604) return null;
    if (currentPage != null &&
        (currentPage is! int || currentPage < 1 || currentPage > 604)) {
      return null;
    }
    if (rawRanges is! List) return null;
    final ranges = <List<int>>[];
    for (final item in rawRanges) {
      if (item is List && item.length == 2 && item[0] is int && item[1] is int) {
        final s = item[0] as int;
        final e = item[1] as int;
        if (s >= 1 && e <= 604 && s <= e) {
          ranges.add([s, e]);
        }
      }
    }
    final rawDaily = raw['dailyProgress'];
    final daily = <String, int>{};
    if (rawDaily is Map) {
      for (final entry in rawDaily.entries) {
        if (entry.value is int && (entry.value as int) > 0) {
          daily[entry.key.toString()] = entry.value as int;
        }
      }
    }
    final rawCompletedAt = raw['completedAt'];
    DateTime? completedAt;
    if (rawCompletedAt is String) {
      final parsed = DateTime.tryParse(rawCompletedAt);
      if (parsed != null) {
        completedAt = DateTime(parsed.year, parsed.month, parsed.day);
      }
    }
    return KhatmahUndoSnapshot(
      startPage: startPage,
      currentPage: currentPage as int?,
      completedRanges: ranges,
      dailyProgress: daily,
      completedAt: completedAt,
    );
  }
}

/// A single recorded change in a Khatmah plan's reading timeline.
class KhatmahHistoryEntry {
  final String id;
  final DateTime timestamp;
  final KhatmahHistoryType type;
  final int fromPage;
  final int toPage;
  final int pageDelta;
  final KhatmahUndoSnapshot? undoSnapshot;

  const KhatmahHistoryEntry({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.fromPage,
    required this.toPage,
    required this.pageDelta,
    this.undoSnapshot,
  });

  bool get canUndo => undoSnapshot != null;

  KhatmahHistoryEntry copyWith({
    DateTime? timestamp,
    int? fromPage,
    int? toPage,
    int? pageDelta,
    KhatmahUndoSnapshot? undoSnapshot,
    bool clearUndoSnapshot = false,
  }) {
    return KhatmahHistoryEntry(
      id: id,
      timestamp: timestamp ?? this.timestamp,
      type: type,
      fromPage: fromPage ?? this.fromPage,
      toPage: toPage ?? this.toPage,
      pageDelta: pageDelta ?? this.pageDelta,
      undoSnapshot: clearUndoSnapshot
          ? null
          : (undoSnapshot ?? this.undoSnapshot),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'type': type.name,
    'fromPage': fromPage,
    'toPage': toPage,
    'pageDelta': pageDelta,
    if (undoSnapshot != null) 'undoSnapshot': undoSnapshot!.toJson(),
  };

  static KhatmahHistoryEntry? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final rawTime = raw['timestamp'];
    final rawType = raw['type'];
    final fromPage = raw['fromPage'];
    final toPage = raw['toPage'];
    final pageDelta = raw['pageDelta'];
    if (id is! String || id.isEmpty || rawTime is! String || rawType is! String) {
      return null;
    }
    final timestamp = DateTime.tryParse(rawTime);
    if (timestamp == null) return null;
    KhatmahHistoryType? type;
    for (final value in KhatmahHistoryType.values) {
      if (value.name == rawType) {
        type = value;
        break;
      }
    }
    if (type == null) return null;
    if (fromPage is! int || toPage is! int || pageDelta is! int) return null;

    return KhatmahHistoryEntry(
      id: id,
      timestamp: timestamp,
      type: type,
      fromPage: fromPage.clamp(0, 604),
      toPage: toPage.clamp(1, 604),
      pageDelta: pageDelta,
      undoSnapshot: KhatmahUndoSnapshot.tryFromJson(raw['undoSnapshot']),
    );
  }
}
