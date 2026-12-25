import 'dart:async';

import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_policy.dart';
import 'khatmah_plan_service.dart';
import 'quran_reader_preferences.dart';
import 'reading_history_service.dart';
import 'reading_stats_service.dart';

typedef GeneralLastReadCommitter =
    FutureOr<void> Function(int surah, int ayah, int page, DateTime timestamp);

/// Tracks active foreground Quran reading duration, syncs the exact Mushaf
/// stopping page + per-page Khatmah dwell, and commits general (non-Khatma)
/// last-read updates only after staying at least 5 seconds on a Surah/page.
class MushafSessionTracker {
  final ReadingStatsService _statsService;
  final DateTime Function() _clock;
  final String? _khatmahPlanId;
  final GeneralLastReadCommitter? _onGeneralLastReadCommitted;

  final List<int> _visitedPages;
  int _trackedPage;
  int _trackedSurah;
  int _trackedAyah;

  Duration _trackedPageForegroundTime = Duration.zero;
  DateTime? _pageForegroundStartedAt;
  bool _trackedPageRecorded = false;

  Duration _lastReadAnchorForegroundTime = Duration.zero;
  DateTime? _lastReadAnchorStartedAt;
  String? _lastCommittedSignature;
  bool _hasReadInSession = false;

  Duration _activeSessionForegroundTime = Duration.zero;
  DateTime? _sessionForegroundStartedAt;

  bool _isAppResumed;
  bool _isPageCovered = false;
  bool _disposed = false;

  MushafSessionTracker({
    required int initialPage,
    required bool isAppResumed,
    int? initialSurah,
    int? initialAyah,
    String? khatmahPlanId,
    ReadingStatsService? statsService,
    DateTime Function()? clock,
    GeneralLastReadCommitter? onGeneralLastReadCommitted,
  }) : _trackedPage = initialPage,
       _trackedSurah =
           initialSurah ?? _resolvePageCoordinates(initialPage).surah,
       _trackedAyah =
           initialAyah ??
           _resolvePageCoordinates(initialPage, preferredSurah: initialSurah).ayah,
       _visitedPages = [initialPage],
       _isAppResumed = isAppResumed,
       _khatmahPlanId = khatmahPlanId,
       _statsService = statsService ?? ReadingStatsService(),
       _clock = clock ?? DateTime.now,
       _onGeneralLastReadCommitted = onGeneralLastReadCommitted {
    if (_isAppResumed) {
      final now = _clock();
      _pageForegroundStartedAt = now;
      _lastReadAnchorStartedAt = now;
      _sessionForegroundStartedAt = now;
    }
  }

  static ({int surah, int ayah}) _resolvePageCoordinates(
    int page, {
    int? preferredSurah,
  }) {
    final safePage = page.clamp(1, 604);
    final data = quran.getPageData(safePage);
    if (data.isEmpty) {
      return (surah: preferredSurah ?? 1, ayah: 1);
    }
    if (preferredSurah != null) {
      for (final entry in data) {
        if (entry['surah'] == preferredSurah) {
          return (
            surah: preferredSurah,
            ayah: (entry['start'] as int?) ?? 1,
          );
        }
      }
      return (surah: preferredSurah, ayah: 1);
    }
    final first = data.first;
    return (
      surah: (first['surah'] as int?) ?? 1,
      ayah: (first['start'] as int?) ?? 1,
    );
  }

  /// Accumulates elapsed dwell for the current page, commits prior Surah/page
  /// if read >= 5 seconds, records Khatmah progression, and switches tracking
  /// to [newPage] / [surah] / [ayah].
  void onPageChanged(int newPage, {int? surah, int? ayah}) {
    if (_disposed || newPage == _trackedPage) return;
    _accumulatePageTime(stop: true);
    _accumulateLastReadTime(stop: true);
    _recordTrackedPageIfReadEnough();
    _recordLastReadIfStayedEnough();

    final coords = _resolvePageCoordinates(newPage, preferredSurah: surah);
    _trackedPage = newPage;
    _trackedSurah = surah ?? coords.surah;
    _trackedAyah = ayah ?? coords.ayah;
    if (_visitedPages.isEmpty || _visitedPages.last != newPage) {
      _visitedPages.add(newPage);
    }
    _trackedPageForegroundTime = Duration.zero;
    _trackedPageRecorded = false;
    _lastReadAnchorForegroundTime = Duration.zero;
    if (_isAppResumed) {
      final now = _clock();
      if (!_isPageCovered) {
        _pageForegroundStartedAt = now;
      }
      _lastReadAnchorStartedAt = now;
    }
    unawaited(syncKhatmahPosition());
  }

  /// Updates the active Surah/Ayah while staying on or jumping to [page],
  /// preserving multi-surah page accuracy and resetting the 5s timer only when
  /// switching to a different Surah.
  void updateActivePosition({
    required int surah,
    required int ayah,
    int? page,
  }) {
    if (_disposed) return;
    final resolvedPage = page ?? _trackedPage;
    if (resolvedPage != _trackedPage) {
      onPageChanged(resolvedPage, surah: surah, ayah: ayah);
      return;
    }
    if (surah == _trackedSurah && ayah == _trackedAyah) return;

    _accumulateLastReadTime(stop: true);
    if (surah != _trackedSurah) {
      _recordLastReadIfStayedEnough();
      _trackedSurah = surah;
      _trackedAyah = ayah;
      _lastReadAnchorForegroundTime = Duration.zero;
    } else {
      _trackedAyah = ayah;
    }
    if (_isAppResumed) {
      _lastReadAnchorStartedAt = _clock();
    }
  }

  /// Persists the current Mushaf stopping page and forward-visited pages into
  /// matching active [KhatmahPlan]s.
  Future<void> syncKhatmahPosition() async {
    try {
      await KhatmahPlanService.syncSessionPosition(
        stoppedPage: _trackedPage,
        visitedPages: List<int>.of(_visitedPages),
        khatmahPlanId: _khatmahPlanId,
        date: _clock(),
      );
    } catch (_) {
      // Reading must remain uninterrupted if storage fails.
    }
  }

  /// Commits any eligible general Last Read (>= 5s, non-Khatma) and Khatmah
  /// stopping page immediately when route pop begins.
  Future<void> commitOnExit({int? currentSurah, int? currentAyah}) async {
    if (_disposed) return;
    if (currentSurah != null && currentAyah != null) {
      _syncCurrentSurahAyahBeforeFlush(
        currentSurah: currentSurah,
        currentAyah: currentAyah,
      );
    }
    _accumulatePageTime(stop: false);
    _accumulateLastReadTime(stop: false);
    _recordTrackedPageIfReadEnough();
    _recordLastReadIfStayedEnough(allowFinalPageTurn: true);
    await syncKhatmahPosition();
  }

  /// Pauses/resumes both page dwell and active Quran reading timer based on
  /// app foreground lifecycle state. Returns elapsed active session seconds
  /// flushed when leaving foreground.
  Future<int> onLifecycleChanged({
    required bool isResumed,
    required int currentSurah,
    int? currentAyah,
  }) async {
    if (_disposed || isResumed == _isAppResumed) return 0;
    if (isResumed) {
      _isAppResumed = true;
      final now = _clock();
      if (!_isPageCovered) {
        _pageForegroundStartedAt = now;
      }
      _lastReadAnchorStartedAt = now;
      _sessionForegroundStartedAt = now;
      return 0;
    }

    _syncCurrentSurahAyahBeforeFlush(
      currentSurah: currentSurah,
      currentAyah: currentAyah,
    );
    _accumulatePageTime(stop: true);
    _accumulateLastReadTime(stop: true);
    _recordTrackedPageIfReadEnough();
    _recordLastReadIfStayedEnough(allowFinalPageTurn: true);
    _isAppResumed = false;
    await syncKhatmahPosition();
    return flushActiveReadingSession(currentSurah: _trackedSurah);
  }

  /// Pauses Khatmah page-dwell counting when a modal covers the page (keeps
  /// active study/surah timer running while inspecting Tafsir or word meanings).
  void pausePageCover() {
    _isPageCovered = true;
    _accumulatePageTime(stop: true);
    _recordTrackedPageIfReadEnough();
  }

  /// Resumes Khatmah page-dwell counting once covering modal closes.
  void resumePageCover() {
    _isPageCovered = false;
    if (_isAppResumed && !_disposed) {
      _pageForegroundStartedAt = _clock();
    }
  }

  /// Flushes accumulated active foreground reading seconds to [ReadingStatsService],
  /// commits general Last Read if stayed >= 5s (non-Khatma), and syncs current
  /// stopping page when leaving the Mushaf viewer.
  Future<int> dispose({required int currentSurah, int? currentAyah}) async {
    if (_disposed) return 0;
    _syncCurrentSurahAyahBeforeFlush(
      currentSurah: currentSurah,
      currentAyah: currentAyah,
    );
    _accumulatePageTime(stop: true);
    _accumulateLastReadTime(stop: true);
    _recordTrackedPageIfReadEnough();
    _recordLastReadIfStayedEnough(allowFinalPageTurn: true);
    _disposed = true;
    await syncKhatmahPosition();
    return flushActiveReadingSession(currentSurah: _trackedSurah);
  }

  /// Commits accumulated foreground Quran reading time and resets accumulator.
  Future<int> flushActiveReadingSession({required int currentSurah}) async {
    _accumulateSessionTime(stop: true);
    final duration = _activeSessionForegroundTime.inSeconds;
    _activeSessionForegroundTime = Duration.zero;
    if (duration >= 5) {
      try {
        await _statsService.recordSession(
          durationSeconds: duration,
          versesRead: 0,
          surahNumber: currentSurah,
          category: ReadingStatsService.categoryQuran,
        );
      } catch (_) {}
    }
    return duration;
  }

  void _syncCurrentSurahAyahBeforeFlush({
    required int currentSurah,
    int? currentAyah,
  }) {
    if (currentSurah == _trackedSurah) {
      if (currentAyah != null) {
        _trackedAyah = currentAyah;
      }
      return;
    }
    _trackedSurah = currentSurah;
    if (currentAyah != null) {
      _trackedAyah = currentAyah;
    }
  }

  void _accumulatePageTime({required bool stop}) {
    final startedAt = _pageForegroundStartedAt;
    if (startedAt != null) {
      _trackedPageForegroundTime += _clock().difference(startedAt);
    }
    _pageForegroundStartedAt = stop || !_isAppResumed ? null : _clock();
  }

  void _accumulateLastReadTime({required bool stop}) {
    final startedAt = _lastReadAnchorStartedAt;
    if (startedAt != null) {
      _lastReadAnchorForegroundTime += _clock().difference(startedAt);
    }
    _lastReadAnchorStartedAt = stop || !_isAppResumed ? null : _clock();
  }

  void _accumulateSessionTime({required bool stop}) {
    final startedAt = _sessionForegroundStartedAt;
    if (startedAt != null) {
      _activeSessionForegroundTime += _clock().difference(startedAt);
    }
    _sessionForegroundStartedAt = stop || !_isAppResumed ? null : _clock();
  }

  void _recordTrackedPageIfReadEnough() {
    if (_trackedPageRecorded ||
        _trackedPageForegroundTime < AppPolicy.khatmahPageReadThreshold) {
      return;
    }
    _trackedPageRecorded = true;
    unawaited(_saveTrackedPage(_trackedPage));
  }

  void _recordLastReadIfStayedEnough({bool allowFinalPageTurn = false}) {
    // Strictly isolate Khatma reading sessions from general Last Read.
    if (_khatmahPlanId != null) return;
    final metThreshold =
        _lastReadAnchorForegroundTime >= AppPolicy.lastReadCommitThreshold;
    final sessionDuration =
        _activeSessionForegroundTime +
        (_sessionForegroundStartedAt != null
            ? _clock().difference(_sessionForegroundStartedAt!)
            : Duration.zero);
    final turningFinalPageAfterReading =
        allowFinalPageTurn &&
        (_hasReadInSession ||
            sessionDuration >= AppPolicy.lastReadCommitThreshold);
    if (!metThreshold && !turningFinalPageAfterReading) {
      return;
    }
    _hasReadInSession = true;
    final signature = '$_trackedPage:$_trackedSurah:$_trackedAyah';
    if (_lastCommittedSignature == signature) return;
    _lastCommittedSignature = signature;
    unawaited(
      _commitGeneralLastRead(
        surah: _trackedSurah,
        ayah: _trackedAyah,
        page: _trackedPage,
        timestamp: _clock(),
      ),
    );
  }

  Future<void> _commitGeneralLastRead({
    required int surah,
    required int ayah,
    required int page,
    required DateTime timestamp,
  }) async {
    try {
      if (_onGeneralLastReadCommitted != null) {
        await _onGeneralLastReadCommitted(surah, ayah, page, timestamp);
        return;
      }
      // Update in-memory notifier synchronously first so returning routes read
      // the exact committed Surah/Page on their very first frame.
      QuranReaderPreferences.updateMemoryLastRead(
        surah: surah,
        ayah: ayah,
        page: page,
        timestamp: timestamp,
      );
      await Future.wait([
        QuranReaderPreferences.saveLastReadPosition(
          surah: surah,
          ayah: ayah,
          page: page,
          timestamp: timestamp,
        ),
        ReadingHistoryService.recordReading(
          surah: surah,
          ayah: ayah,
          page: page,
        ),
      ]);
    } catch (_) {
      // Reading must remain uninterrupted if storage fails.
    }
  }

  Future<void> _saveTrackedPage(int page) async {
    try {
      await KhatmahPlanService.recordPageRead(
        page: page,
        khatmahPlanId: _khatmahPlanId,
      );
    } catch (_) {
      // Reading must remain available if local plan storage is unavailable.
    }
  }
}
