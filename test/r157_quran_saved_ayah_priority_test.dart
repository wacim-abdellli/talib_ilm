import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/features/quran/data/models/quran_index_search_helper.dart';
import 'package:talib_ilm/features/quran/data/services/bookmark_service.dart';
import 'package:talib_ilm/features/quran/data/services/mushaf_session_tracker.dart';
import 'package:talib_ilm/features/quran/data/services/quran_reader_preferences.dart';
import 'package:talib_ilm/features/quran/data/services/reading_history_service.dart';
import 'package:talib_ilm/features/quran/data/services/reading_stats_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    BookmarkService.resetCacheForTesting();
    QuranReaderPreferences.resetCacheForTesting();
    ReadingStatsService.resetCacheForTesting();
    await ReadingHistoryService.clearHistory();
  });

  group('R157 — Saved Ayah Priority & Final Page-Turn Resume', () {
    test(
      'explicit saved ayah (fasila) always takes Priority 1 over newer generalLastRead or lastPage',
      () {
        final older = DateTime(2026, 12, 20, 10, 0);
        final newer = DateTime(2026, 12, 25, 20, 0);

        final savedAyah = LastRead(
          surah: 2,
          ayah: 255,
          page: 42,
          timestamp: older,
        );
        final generalRead = LastRead(
          surah: 18,
          ayah: 1,
          page: 293,
          timestamp: newer,
        );

        final resolved = QuranIndexSearchHelper.resolveResumePosition(
          savedPosition: savedAyah,
          generalLastRead: generalRead,
          lastPage: 500,
        );

        expect(resolved, isNotNull);
        expect(resolved!.surah, 2);
        expect(resolved.ayah, 255);
        expect(resolved.page, 42);
      },
    );

    test(
      'when no saved ayah exists, falls back to generalLastRead or lastPage',
      () {
        final generalRead = LastRead(
          surah: 18,
          ayah: 10,
          page: 294,
          timestamp: DateTime(2026, 12, 25, 20, 0),
        );

        final fromGeneral = QuranIndexSearchHelper.resolveResumePosition(
          savedPosition: null,
          generalLastRead: generalRead,
          lastPage: 500,
        );
        expect(fromGeneral!.surah, 18);
        expect(fromGeneral.page, 294);

        final fromLegacyPage = QuranIndexSearchHelper.resolveResumePosition(
          savedPosition: null,
          generalLastRead: null,
          lastPage: 293,
        );
        expect(fromLegacyPage!.page, 293);
      },
    );

    test(
      'flipping to the next page after reading >= 5s saves the new page even if exited in < 5s',
      () async {
        var now = DateTime(2026, 12, 25, 20, 0, 0);
        final tracker = MushafSessionTracker(
          initialPage: 10,
          isAppResumed: true,
          clock: () => now,
        );

        // User reads page 10 for 12 seconds.
        now = now.add(const Duration(seconds: 12));
        // User turns to page 11 so they can continue there next time.
        tracker.onPageChanged(11);
        // User exits after only 1 second on page 11 (< 5s).
        now = now.add(const Duration(seconds: 1));
        await tracker.dispose(currentSurah: 2);

        final saved = await QuranReaderPreferences.getLastReadPosition();
        expect(saved, isNotNull);
        expect(saved!.page, 11);
      },
    );

    test(
      'briefly peeking at a surah for 2s without reading in session still does NOT overwrite previous page',
      () async {
        var now = DateTime(2026, 12, 25, 20, 0, 0);
        await QuranReaderPreferences.saveLastReadPosition(
          surah: 2,
          ayah: 1,
          page: 2,
          timestamp: now,
        );

        final peekTracker = MushafSessionTracker(
          initialPage: 604,
          initialSurah: 113,
          initialAyah: 1,
          isAppResumed: true,
          clock: () => now,
        );
        now = now.add(const Duration(seconds: 2));
        await peekTracker.dispose(currentSurah: 113, currentAyah: 1);

        final saved = await QuranReaderPreferences.getLastReadPosition();
        expect(saved!.surah, 2);
        expect(saved.page, 2);
      },
    );
  });
}
