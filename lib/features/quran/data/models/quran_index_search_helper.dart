import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../core/utils/arabic_search_utils.dart';
import '../services/bookmark_service.dart';
import 'hizb_catalog.dart';

/// Pure search and resume-position helpers extracted from [QuranPage].
class QuranIndexSearchHelper {
  QuranIndexSearchHelper._();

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

  /// Resolves the canonical resume position from the latest saved Mushaf page
  /// or explicit fasila anchor.
  static LastRead? resolveResumePosition({
    required int? lastPage,
    LastRead? savedPosition,
  }) {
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
