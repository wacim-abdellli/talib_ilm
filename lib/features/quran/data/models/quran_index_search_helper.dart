import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../core/utils/arabic_search_utils.dart';
import '../services/bookmark_service.dart';
import 'hizb_catalog.dart';

/// Pure search and resume-position helpers extracted from [QuranPage].
class QuranIndexSearchHelper {
  QuranIndexSearchHelper._();

  /// Resolves the initial `(page, surah, ayah)` when opening [MushafPageViewer]
  /// so multi-surah pages (like page 604) preserve the requested [initialSurah].
  static ({int page, int surah, int ayah}) resolveViewerEntryCoordinates({
    int? initialPage,
    int? initialSurah,
    int? initialAyah,
  }) {
    if (initialPage != null) {
      final startPage = initialPage.clamp(1, 604);
      final pageData = quran.getPageData(startPage);
      if (pageData.isEmpty) {
        return (
          page: startPage,
          surah: initialSurah?.clamp(1, 114) ?? 1,
          ayah: initialAyah ?? 1,
        );
      }
      final targetSurah = initialSurah?.clamp(1, 114);
      Map? matchingEntry;
      if (targetSurah != null) {
        for (final entry in pageData) {
          if (entry['surah'] == targetSurah) {
            matchingEntry = entry;
            break;
          }
        }
      }
      final surah = targetSurah ?? (pageData.first['surah'] as int);
      final ayah =
          initialAyah ??
          (matchingEntry != null
              ? (matchingEntry['start'] as int)
              : (initialSurah != null
                    ? 1
                    : (pageData.first['start'] as int)));
      return (page: startPage, surah: surah, ayah: ayah);
    }

    if (initialSurah != null) {
      final surah = initialSurah.clamp(1, 114);
      final ayah = initialAyah ?? 1;
      final page = quran.getPageNumber(surah, ayah).clamp(1, 604);
      return (page: page, surah: surah, ayah: ayah);
    }

    return (page: 1, surah: 1, ayah: 1);
  }

  static final Map<int, String> surahSearchIndex = {
    for (int i = 1; i <= 114; i++)
      i: ArabicSearchUtils.normalize(
        '${quran.getSurahNameArabic(i)} ${quran.getSurahName(i)} $i',
      ),
  };

  static final Map<int, String> juzSearchIndex = {
    for (int i = 1; i <= 30; i++)
      i: () {
        final map = quran.getSurahAndVersesFromJuz(i);
        final firstSurah = map.keys.first;
        final firstVerse = map[firstSurah]!.first;
        final surahName = quran.getSurahNameArabic(firstSurah);
        final snippet = quran.getVerse(
          firstSurah,
          firstVerse,
          verseEndSymbol: false,
        );
        return ArabicSearchUtils.normalize('الجزء $i $surahName $snippet $i');
      }(),
  };

  static final Map<int, String> hizbSearchIndex = {
    for (int i = 1; i <= 60; i++)
      i: () {
        final hizb = HizbCatalog.getHizb(i);
        return ArabicSearchUtils.normalize(
          '${hizb.nameArabic} ${hizb.surahNameArabic} ${hizb.firstVerseSnippet} $i',
        );
      }(),
  };

  /// Runs offline full-text Ayah search inside a compute isolate.
  static List<Map<String, dynamic>> performAyahSearch(String query) {
    final searchResult = searchWords(query, limit: 100);
    final rawList = searchResult['result'] as List? ?? const [];
    final results = <Map<String, dynamic>>[];
    for (final raw in rawList) {
      if (raw is Map) {
        results.add({
          'sora': (raw['sora'] as num).toInt(),
          'aya_no': (raw['aya_no'] as num).toInt(),
          'text': raw['text']?.toString(),
        });
      }
    }
    return results;
  }

  /// Resolves the canonical general resume position from the confirmed latest
  /// reading coordinates, legacy [lastPage], or explicit fasila anchor.
  static LastRead? resolveResumePosition({
    LastRead? generalLastRead,
    required int? lastPage,
    LastRead? savedPosition,
  }) {
    if (generalLastRead != null) {
      if (savedPosition != null &&
          savedPosition.page == generalLastRead.page &&
          savedPosition.timestamp.isAfter(generalLastRead.timestamp)) {
        return savedPosition;
      }
      return generalLastRead;
    }

    final page = lastPage ?? savedPosition?.page;
    if (page == null) return savedPosition;

    if (savedPosition?.page == page) return savedPosition;

    final pageData = quran.getPageData(page);
    if (pageData.isEmpty) return savedPosition;
    final firstVerse = pageData.first;
    final surah = firstVerse['surah'] as int?;
    final ayah = firstVerse['start'] as int?;
    if (surah == null || ayah == null) return savedPosition;

    return LastRead(
      surah: surah,
      ayah: ayah,
      page: page,
      timestamp: DateTime.now(),
    );
  }
}
