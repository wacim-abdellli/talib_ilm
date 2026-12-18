import 'package:quran/quran.dart' as quran;

import '../../data/models/khatmah_plan.dart';

/// User intent returned from `KhatmahRecordPagesSheet`.
sealed class KhatmahRecordAction {
  const KhatmahRecordAction();
}

/// Adds [pages] unread pages forward in reading order.
final class KhatmahAddPages extends KhatmahRecordAction {
  final int pages;
  const KhatmahAddPages(this.pages);
}

/// Sets exact Mushaf progress so pages `1..targetPage` are completed,
/// updating the progress bar forward or backward (with Undo snapshot).
final class KhatmahSetProgressPage extends KhatmahRecordAction {
  final int targetPage;
  const KhatmahSetProgressPage(this.targetPage);
}

/// Moves only the "continue reading" pointer to [targetPage] without
/// altering completed pages or the progress bar.
final class KhatmahMovePointerPage extends KhatmahRecordAction {
  final int targetPage;
  const KhatmahMovePointerPage(this.targetPage);
}

/// Resets progress back to [startPage] (with Undo snapshot).
final class KhatmahResetPlan extends KhatmahRecordAction {
  final int startPage;
  const KhatmahResetPlan({this.startPage = 1});
}

/// Cached helpers for Medina Mushaf page, Surah, Juz, and Arabic counts.
class KhatmahPageMetadata {
  KhatmahPageMetadata._();

  static final Map<int, ({String surahName, int juz})> _pageInfoCache = {};
  static List<int>? _juzStartPages;

  static ({String surahName, int juz}) infoForPage(int page) {
    final safe = page.clamp(1, KhatmahPlan.mushafPageCount);
    final cached = _pageInfoCache[safe];
    if (cached != null) return cached;
    final data = quran.getPageData(safe);
    if (data.isEmpty) {
      const fallback = (surahName: '', juz: 1);
      _pageInfoCache[safe] = fallback;
      return fallback;
    }
    final surah = (data.first['surah'] as int?) ?? 1;
    final ayah = (data.first['start'] as int?) ?? 1;
    final info = (
      surahName: quran.getSurahNameArabic(surah),
      juz: quran.getJuzNumber(surah, ayah),
    );
    _pageInfoCache[safe] = info;
    return info;
  }

  static String surahNameForPage(int page) => infoForPage(page).surahName;

  static String labelForPage(int page) {
    final info = infoForPage(page);
    if (info.surahName.isEmpty) return 'صفحة $page';
    return 'سورة ${info.surahName} • ص $page';
  }

  /// Derives the starting page of each Juz (1..30) straight from `quran` data.
  static List<int> juzStartPages() {
    final cached = _juzStartPages;
    if (cached != null) return cached;
    final starts = List<int>.filled(30, 1);
    final seen = <int>{};
    for (var page = 1; page <= KhatmahPlan.mushafPageCount; page++) {
      final data = quran.getPageData(page);
      for (final entry in data) {
        final surah = entry['surah'] as int?;
        final startAyah = entry['start'] as int?;
        if (surah == null || startAyah == null) continue;
        final juz = quran.getJuzNumber(surah, startAyah);
        if (juz >= 1 && juz <= 30 && seen.add(juz)) {
          starts[juz - 1] = page;
        }
        final endAyah = entry['end'] as int?;
        if (endAyah != null && endAyah > startAyah) {
          final endJuz = quran.getJuzNumber(surah, endAyah);
          if (endJuz >= 1 && endJuz <= 30 && seen.add(endJuz)) {
            starts[endJuz - 1] = page;
          }
        }
      }
      if (seen.length == 30) break;
    }
    _juzStartPages = starts;
    return starts;
  }

  static String formatPagesCount(int count) {
    final abs = count.abs();
    if (abs == 1) return 'صفحة واحدة';
    if (abs == 2) return 'صفحتين';
    if (abs >= 3 && abs <= 10) return '$abs صفحات';
    return '$abs صفحة';
  }

  static String formatArabicClock(DateTime time) {
    final hour24 = time.hour;
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour24 < 12 ? 'ص' : 'م';
    return '$hour12:$minute $period';
  }
}
