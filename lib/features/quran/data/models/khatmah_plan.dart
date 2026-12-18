import 'khatmah_history_entry.dart';

export 'khatmah_history_entry.dart';

/// A local Quran completion plan based on a continuous range of Hafs Mushaf pages.
class KhatmahPlan {
  final String id;
  final String title;
  final int startPage;
  final int pagesPerDay;
  final int? currentPage;
  final Set<int> completedPageNumbers;
  final DateTime createdAt;
  final DateTime? targetDate;
  final DateTime? pausedAt;
  final DateTime? completedAt;
  final bool isArchived;
  final Map<String, int> dailyProgress;
  final int? pendingJumpPage;
  final List<KhatmahHistoryEntry> history;

  const KhatmahPlan({
    required this.id,
    required this.title,
    required this.startPage,
    required this.pagesPerDay,
    this.currentPage,
    this.completedPageNumbers = const {},
    required this.createdAt,
    this.targetDate,
    this.pausedAt,
    this.completedAt,
    this.isArchived = false,
    this.dailyProgress = const {},
    this.pendingJumpPage,
    this.history = const [],
  });

  static const int mushafPageCount = 604;

  /// Number of pages spanned by this plan from [startPage] through page 604.
  int get planTotalPages => mushafPageCount - startPage + 1;

  /// Total Quran Mushaf pages — always anchored at 604 regardless of [startPage].
  int get totalPages => mushafPageCount;

  /// Number of pages completed inside this plan since [startPage].
  int get completedPages => completedPageNumbers.length;

  /// Cumulative Mushaf page progress including pages prior to [startPage].
  int get mushafCompletedPages =>
      (startPage - 1 + completedPages).clamp(0, mushafPageCount);

  int get remainingPages =>
      (planTotalPages - completedPages).clamp(0, planTotalPages);

  double get progress =>
      mushafPageCount == 0 ? 0 : mushafCompletedPages / mushafPageCount;

  bool get isPaused => pausedAt != null;

  bool get isComplete => remainingPages == 0;

  int pagesPlannedFor(DateTime date) {
    if (isPaused || isArchived || isComplete) return 0;
    if (targetDate == null) return pagesPerDay.clamp(1, remainingPages);

    final today = _dateOnly(date);
    final target = _dateOnly(targetDate!);
    final daysRemaining = target.difference(today).inDays + 1;
    final effectiveDays = daysRemaining < 1 ? 1 : daysRemaining;
    final recalculatedDailyPages =
        (remainingPages + effectiveDays - 1) ~/ effectiveDays;
    return recalculatedDailyPages.clamp(1, remainingPages);
  }

  /// The exact page where the reader last stopped (or earliest unread page
  /// when no stopped anchor has been saved yet). Allows pointer-only review
  /// bookmarks anywhere in 1..604 without mutating [startPage] or progress.
  int get nextPage {
    if (isComplete) return mushafPageCount;
    final bookmark = currentPage;
    if (bookmark != null && bookmark >= 1 && bookmark <= mushafPageCount) {
      return bookmark;
    }
    for (var page = startPage; page <= mushafPageCount; page++) {
      if (!completedPageNumbers.contains(page)) return page;
    }
    return mushafPageCount;
  }

  /// True when a targeted Khatmah session ended after a non-sequential jump
  /// away from [nextPage] and awaits the user's decision.
  bool get hasPendingJump =>
      !isArchived &&
      !isPaused &&
      pendingJumpPage != null &&
      pendingJumpPage! >= 1 &&
      pendingJumpPage! <= mushafPageCount &&
      pendingJumpPage != nextPage;

  /// Latest reversible manual action recorded in [history], if any.
  KhatmahHistoryEntry? get latestUndoableEntry {
    for (final entry in history) {
      if (entry.canUndo) return entry;
    }
    return null;
  }

  /// Returns the next [count] unread pages starting from `max(startPage, nextPage)`,
  /// wrapping to earlier unread gaps in `startPage..604` so no remaining page is stranded.
  List<int> nextUnreadPages(int count) {
    if (count <= 0 || isComplete) return const [];
    final pages = <int>[];
    final anchor = nextPage < startPage ? startPage : nextPage;
    for (
      var page = anchor;
      page <= mushafPageCount && pages.length < count;
      page++
    ) {
      if (!completedPageNumbers.contains(page)) pages.add(page);
    }
    if (pages.length < count && anchor > startPage) {
      for (
        var page = startPage;
        page < anchor && pages.length < count;
        page++
      ) {
        if (!completedPageNumbers.contains(page)) pages.add(page);
      }
    }
    return pages;
  }

  bool includesPage(int page) => page >= startPage && page <= mushafPageCount;

  int pagesRecordedOn(DateTime date) => dailyProgress[_dateKey(date)] ?? 0;

  int pagesRemainingToday(DateTime date) =>
      (pagesPlannedFor(date) - pagesRecordedOn(date)).clamp(0, remainingPages);

  /// Consecutive days with recorded reading inside this plan (alive if today
  /// or yesterday recorded >= 1 page).
  int currentStreakDays(DateTime today) {
    if (dailyProgress.isEmpty) return 0;
    var cursor = _dateOnly(today);
    if ((dailyProgress[_dateKey(cursor)] ?? 0) <= 0) {
      final yesterday = cursor.subtract(const Duration(days: 1));
      if ((dailyProgress[_dateKey(yesterday)] ?? 0) <= 0) {
        return 0;
      }
      cursor = yesterday;
    }
    var streak = 0;
    while ((dailyProgress[_dateKey(cursor)] ?? 0) > 0) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Difference between actual completed pages and cumulative scheduled pages
  /// since [createdAt] (positive = ahead, negative = behind, 0 = on pace).
  int paceDeltaPages(DateTime today) {
    if (isComplete || isPaused) return 0;
    final todayDate = _dateOnly(today);
    final elapsedDays = (todayDate.difference(_dateOnly(createdAt)).inDays + 1)
        .clamp(1, 3650);
    final expectedByNow = (elapsedDays * pagesPerDay).clamp(0, planTotalPages);
    return completedPages - expectedByNow;
  }

  /// Next major Quranic milestone remaining for this plan, or null when done.
  ({String title, int pagesLeft})? nextMilestone() {
    if (isComplete) return null;
    final reached = mushafCompletedPages;
    final ratio = reached / mushafPageCount;
    const milestones = <({double fraction, String title})>[
      (fraction: 0.25, title: 'ربع الختمة'),
      (fraction: 0.50, title: 'نصف الختمة'),
      (fraction: 0.75, title: 'ثلاثة أرباع الختمة'),
      (fraction: 1.00, title: 'إتمام الختمة'),
    ];
    for (final m in milestones) {
      if (ratio < m.fraction) {
        final targetCount = (mushafPageCount * m.fraction).ceil().clamp(
          1,
          mushafPageCount,
        );
        final left = (targetCount - reached).clamp(1, mushafPageCount);
        return (title: m.title, pagesLeft: left);
      }
    }
    return null;
  }

  DateTime? estimatedFinishDate(DateTime from) {
    if (isComplete) return completedAt;
    if (targetDate != null) return targetDate;
    final days = (remainingPages + pagesPerDay - 1) ~/ pagesPerDay;
    return _dateOnly(from).add(Duration(days: days - 1));
  }

  KhatmahPlan copyWith({
    String? title,
    int? startPage,
    int? pagesPerDay,
    int? currentPage,
    bool clearCurrentPage = false,
    Set<int>? completedPageNumbers,
    DateTime? targetDate,
    bool clearTargetDate = false,
    DateTime? pausedAt,
    bool clearPausedAt = false,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? isArchived,
    Map<String, int>? dailyProgress,
    int? pendingJumpPage,
    bool clearPendingJumpPage = false,
    List<KhatmahHistoryEntry>? history,
  }) {
    return KhatmahPlan(
      id: id,
      title: title ?? this.title,
      startPage: startPage ?? this.startPage,
      pagesPerDay: pagesPerDay ?? this.pagesPerDay,
      currentPage: clearCurrentPage ? null : currentPage ?? this.currentPage,
      completedPageNumbers: completedPageNumbers ?? this.completedPageNumbers,
      createdAt: createdAt,
      targetDate: clearTargetDate ? null : targetDate ?? this.targetDate,
      pausedAt: clearPausedAt ? null : pausedAt ?? this.pausedAt,
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
      isArchived: isArchived ?? this.isArchived,
      dailyProgress: dailyProgress ?? this.dailyProgress,
      pendingJumpPage: clearPendingJumpPage
          ? null
          : pendingJumpPage ?? this.pendingJumpPage,
      history: history ?? this.history,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'startPage': startPage,
    'pagesPerDay': pagesPerDay,
    'currentPage': currentPage,
    'completedPageNumbers': completedPageNumbers.toList()..sort(),
    'createdAt': _dateKey(createdAt),
    'targetDate': targetDate == null ? null : _dateKey(targetDate!),
    'pausedAt': pausedAt == null ? null : _dateKey(pausedAt!),
    'completedAt': completedAt == null ? null : _dateKey(completedAt!),
    'isArchived': isArchived,
    'dailyProgress': dailyProgress,
    if (pendingJumpPage != null) 'pendingJumpPage': pendingJumpPage,
    if (history.isNotEmpty)
      'history': history.map((entry) => entry.toJson()).toList(),
  };

  factory KhatmahPlan.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final startPage = json['startPage'];
    final pagesPerDay = json['pagesPerDay'];
    final legacyCompletedPages = json['completedPages'];
    final createdAt = _parseDate(json['createdAt'], 'createdAt');

    if (id is! String || id.isEmpty || title is! String) {
      throw const FormatException('Invalid Khatmah identity');
    }
    if (startPage is! int ||
        startPage < 1 ||
        startPage > mushafPageCount ||
        pagesPerDay is! int ||
        pagesPerDay < 1 ||
        pagesPerDay > mushafPageCount ||
        (legacyCompletedPages != null && legacyCompletedPages is! int)) {
      throw const FormatException('Invalid Khatmah page progress');
    }

    final planTotalPages = mushafPageCount - startPage + 1;
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 60) {
      throw const FormatException('Invalid Khatmah title');
    }

    final rawCompletedPages = json['completedPageNumbers'];
    final completedPageNumbers = <int>{};
    if (rawCompletedPages is List) {
      for (final rawPage in rawCompletedPages) {
        if (rawPage is! int ||
            rawPage < startPage ||
            rawPage > mushafPageCount) {
          throw const FormatException('Invalid completed Quran page');
        }
        completedPageNumbers.add(rawPage);
      }
    } else if (rawCompletedPages == null) {
      // Migrate the earlier count-only schema without losing saved progress.
      final count = legacyCompletedPages as int? ?? 0;
      if (count < 0 || count > planTotalPages) {
        throw const FormatException('Invalid Khatmah page progress');
      }
      for (var offset = 0; offset < count; offset++) {
        completedPageNumbers.add(startPage + offset);
      }
    } else {
      throw const FormatException('Invalid completed Quran pages');
    }

    final rawProgress = json['dailyProgress'];
    final dailyProgress = <String, int>{};
    if (rawProgress is Map) {
      for (final entry in rawProgress.entries) {
        final key = entry.key;
        final value = entry.value;
        final parsedDate = DateTime.tryParse(key.toString());
        if (parsedDate != null && value is int && value > 0) {
          dailyProgress[_dateKey(parsedDate)] = value;
        }
      }
    }

    final targetDate = _parseOptionalDate(json['targetDate'], 'targetDate');
    if (targetDate != null && targetDate.isBefore(createdAt)) {
      throw const FormatException('Target date precedes plan creation');
    }

    final rawArchived = json['isArchived'];
    if (rawArchived != null && rawArchived is! bool) {
      throw const FormatException('Invalid Khatmah archive state');
    }

    final rawCurrentPage = json['currentPage'];
    if (rawCurrentPage != null &&
        (rawCurrentPage is! int ||
            rawCurrentPage < 1 ||
            rawCurrentPage > mushafPageCount)) {
      throw const FormatException('Invalid Khatmah current page');
    }

    final rawPendingJump = json['pendingJumpPage'];
    final pendingJumpPage =
        rawPendingJump is int &&
            rawPendingJump >= 1 &&
            rawPendingJump <= mushafPageCount
        ? rawPendingJump
        : null;

    final rawHistory = json['history'];
    final history = <KhatmahHistoryEntry>[];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        final parsed = KhatmahHistoryEntry.tryFromJson(item);
        if (parsed != null) history.add(parsed);
      }
    }

    return KhatmahPlan(
      id: id,
      title: cleanTitle,
      startPage: startPage,
      pagesPerDay: pagesPerDay,
      currentPage: rawCurrentPage as int?,
      completedPageNumbers: completedPageNumbers,
      createdAt: createdAt,
      targetDate: targetDate,
      pausedAt: _parseOptionalDate(json['pausedAt'], 'pausedAt'),
      completedAt: _parseOptionalDate(json['completedAt'], 'completedAt'),
      isArchived: rawArchived as bool? ?? false,
      dailyProgress: dailyProgress,
      pendingJumpPage: pendingJumpPage,
      history: history,
    );
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

DateTime _parseDate(Object? raw, String field) {
  if (raw is! String) throw FormatException('Missing Khatmah $field');
  final date = DateTime.tryParse(raw);
  if (date == null) throw FormatException('Invalid Khatmah $field');
  return _dateOnly(date);
}

DateTime? _parseOptionalDate(Object? raw, String field) {
  if (raw == null) return null;
  return _parseDate(raw, field);
}
