import 'dart:async';

import '../../../../app/theme/app_policy.dart';
import 'khatmah_plan_service.dart';
import 'reading_stats_service.dart';

/// Tracks active foreground Quran reading duration and syncs the exact Mushaf
/// stopping page + per-page Khatmah dwell while pausing when backgrounded.
class MushafSessionTracker {
  final ReadingStatsService _statsService;
  final DateTime Function() _clock;
  final String? _khatmahPlanId;

  final List<int> _visitedPages;
  int _trackedPage;
  Duration _trackedPageForegroundTime = Duration.zero;
  DateTime? _pageForegroundStartedAt;
  bool _trackedPageRecorded = false;

  Duration _activeSessionForegroundTime = Duration.zero;
  DateTime? _sessionForegroundStartedAt;

  bool _isAppResumed;
  bool _isPageCovered = false;

  MushafSessionTracker({
    required int initialPage,
    required bool isAppResumed,
    String? khatmahPlanId,
    ReadingStatsService? statsService,
    DateTime Function()? clock,
  }) : _trackedPage = initialPage,
       _visitedPages = [initialPage],
       _isAppResumed = isAppResumed,
       _khatmahPlanId = khatmahPlanId,
       _statsService = statsService ?? ReadingStatsService(),
       _clock = clock ?? DateTime.now {
    if (_isAppResumed) {
      final now = _clock();
      _pageForegroundStartedAt = now;
      _sessionForegroundStartedAt = now;
    }
  }

  /// Accumulates elapsed dwell for the current page, records visited progression,
  /// and syncs Khatmah stopping position immediately on page change.
  void onPageChanged(int newPage) {
    if (newPage == _trackedPage) return;
    _accumulatePageTime(stop: true);
    _recordTrackedPageIfReadEnough();
    _trackedPage = newPage;
    if (_visitedPages.isEmpty || _visitedPages.last != newPage) {
      _visitedPages.add(newPage);
    }
    _trackedPageForegroundTime = Duration.zero;
    _trackedPageRecorded = false;
    if (_isAppResumed && !_isPageCovered) {
      _pageForegroundStartedAt = _clock();
    }
    unawaited(syncKhatmahPosition());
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

  /// Pauses/resumes both page dwell and active Quran reading timer based on
  /// app foreground lifecycle state. Returns elapsed active session seconds
  /// flushed when leaving foreground.
  Future<int> onLifecycleChanged({
    required bool isResumed,
    required int currentSurah,
  }) async {
    if (isResumed == _isAppResumed) return 0;
    if (isResumed) {
      _isAppResumed = true;
      final now = _clock();
      if (!_isPageCovered) {
        _pageForegroundStartedAt = now;
      }
      _sessionForegroundStartedAt = now;
      return 0;
    }

    _accumulatePageTime(stop: true);
    _recordTrackedPageIfReadEnough();
    _isAppResumed = false;
    await syncKhatmahPosition();
    return flushActiveReadingSession(currentSurah: currentSurah);
  }

  /// Pauses page-dwell counting when a modal covers the page (keeps session
  /// study timer active while inspecting Tafsir or word meanings in-app).
  void pausePageCover() {
    _isPageCovered = true;
    _accumulatePageTime(stop: true);
    _recordTrackedPageIfReadEnough();
  }

  /// Resumes page-dwell counting once covering modal closes.
  void resumePageCover() {
    _isPageCovered = false;
    if (_isAppResumed) {
      _pageForegroundStartedAt = _clock();
    }
  }

  /// Flushes accumulated active foreground reading seconds to [ReadingStatsService]
  /// and syncs current stopping page when leaving the Mushaf viewer.
  Future<int> dispose({required int currentSurah}) async {
    _accumulatePageTime(stop: true);
    _recordTrackedPageIfReadEnough();
    await syncKhatmahPosition();
    return flushActiveReadingSession(currentSurah: currentSurah);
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

  void _accumulatePageTime({required bool stop}) {
    final startedAt = _pageForegroundStartedAt;
    if (startedAt != null) {
      _trackedPageForegroundTime += _clock().difference(startedAt);
    }
    _pageForegroundStartedAt = stop || !_isAppResumed ? null : _clock();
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
