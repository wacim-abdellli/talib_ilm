import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/services/offline_connectivity_service.dart';
import '../catalogs/shamela_curated_fihris_catalog.dart';
import '../catalogs/turath_catalog.dart';
import '../models/shamela_models.dart';
import 'shamela_download_manager.dart';
import 'shamela_html_parser.dart';
import 'shamela_remote_fetcher.dart';

export 'shamela_download_manager.dart'
    show ShamelaDownloadException, ShamelaDownloadManager;
export 'shamela_remote_fetcher.dart' show ShamelaRemoteFetcher;

class ShamelaService {
  static Database? _db;
  static const String _tableNamePages = 'shamela_pages';
  static const String _tableNameFihris = 'shamela_fihris';
  static const String _lastReadPrefix = 'shamela_last_read_';
  static const String _bookmarksKey = 'shamela_bookmarks';
  static const String _totalPagesPrefix = 'shamela_total_pages_';

  static const String tableNamePages = _tableNamePages;
  static bool isBundled(int bookId) => _bundledBookAssets.containsKey(bookId);
  static Iterable<int> get bundledBookIds => _bundledBookAssets.keys;
  static Future<Database> getDatabase() => _getDatabase();

  @visibleForTesting
  static void setMockDatabase(Database? db) => _db = db;

  static const Map<int, String> _bundledBookAssets = {
    50001: 'assets/data/minhaj_al_muslim.json',
  };
  static final Map<int, Map<String, dynamic>> _loadedBundledBooks = {};

  static final Map<int, int> _knownTotalPages = {};

  @visibleForTesting
  static http.Client get httpClient => ShamelaRemoteFetcher.httpClient;

  @visibleForTesting
  static void setHttpClient(http.Client? client) =>
      ShamelaRemoteFetcher.setHttpClient(client);

  @visibleForTesting
  static void resetHttpClient() => ShamelaRemoteFetcher.resetHttpClient();

  static Future<Map<String, dynamic>?> _getBundledBookData(int bookId) async {
    if (_loadedBundledBooks.containsKey(bookId)) {
      return _loadedBundledBooks[bookId];
    }
    final assetPath = _bundledBookAssets[bookId];
    if (assetPath == null) return null;
    try {
      final jsonStr = await rootBundle.loadString(assetPath);
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      _loadedBundledBooks[bookId] = data;
      return data;
    } catch (_) {
      return null;
    }
  }

  /// Curated Top Disciplines in the Heritage Library
  static List<ShamelaCategory> get categories => TurathCatalog.disciplines;

  /// Curated Classics Library across all disciplines
  static List<ShamelaBook> get curatedClassics => TurathCatalog.books;

  /// Get in-memory or fallback total pages for a book synchronously
  static int getEffectiveTotalPages(int bookId, int fallbackPages) {
    final cached = _knownTotalPages[bookId];
    if (cached != null && cached > 0) return cached;
    return fallbackPages;
  }

  /// Get discovered total pages from memory or SharedPreferences asynchronously
  static Future<int?> getDiscoveredTotalPages(int bookId) async {
    if (_knownTotalPages.containsKey(bookId) && _knownTotalPages[bookId]! > 0) {
      return _knownTotalPages[bookId];
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt('$_totalPagesPrefix$bookId');
      if (saved != null && saved > 0) {
        _knownTotalPages[bookId] = saved;
        return saved;
      }
    } catch (_) {}
    return null;
  }

  /// Save discovered total pages to memory and SharedPreferences
  static Future<void> saveDiscoveredTotalPages(int bookId, int totalPages) async {
    if (totalPages <= 0) return;
    _knownTotalPages[bookId] = totalPages;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('$_totalPagesPrefix$bookId', totalPages);
    } catch (_) {}
  }

  static const List<int> _staleBookIdsToPurgeV3 = [
    50001,
    618, 620, 622, 625, 1724, 1725, 1728, 1732, 1733, 1734, 1735, 1736,
    2270, 2273, 2623, 6419, 6428, 6432, 6441, 7035, 7369, 11130,
    23603, 23606, 23625, 23626, 23627, 23628, 23630,
    26001, 26002, 26003, 26004, 26005, 26006, 26007, 26008, 26009, 26010,
    26011, 26012, 26013, 26014, 26015, 26016, 26017, 26018, 26019, 26020,
    26021, 26022, 26023, 26024, 26025, 26026, 26027, 26028, 26029, 26030,
    26031, 26032, 26033, 26034, 26035, 26036, 26037, 26038, 26039, 26040,
  ];
  static const List<int> _staleBookIdsToPurgeV4 = [
    50001,
    735, 1089, 1394, 1726, 1768, 9568, 10495, 11100, 11230, 11318, 11366,
    11381, 11820, 17757, 22666, 22835, 23629, 23631, 30850, 30855, 147927,
  ];
  static bool _cacheMigratedV4 = false;

  static Future<void> _ensureCatalogCacheMigratedV4() async {
    if (_cacheMigratedV4) return;
    _cacheMigratedV4 = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('shamela_catalog_repaired_v4') == true) return;
      for (final id in _staleBookIdsToPurgeV3) {
        await prefs.remove('$_totalPagesPrefix$id');
        await prefs.remove('shamela_downloaded_$id');
      }
      for (final id in _staleBookIdsToPurgeV4) {
        _knownTotalPages.remove(id);
        await prefs.remove('$_totalPagesPrefix$id');
        await prefs.remove('shamela_downloaded_$id');
      }
      for (final b in curatedClassics) {
        _knownTotalPages.remove(b.id);
        await prefs.remove('$_totalPagesPrefix${b.id}');
      }
      await prefs.setBool('shamela_catalog_repaired_v4', true);
    } catch (_) {}
  }

  /// Initialize local database for caching pages and table of contents
  static Future<Database> _getDatabase() async {
    if (_db != null) return _db!;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'shamela_library_v2.db');

    _db = await openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableNamePages (
            book_id INTEGER,
            page_num INTEGER,
            part_num INTEGER,
            chapter_title TEXT,
            content TEXT,
            hamesh TEXT,
            cached_at INTEGER,
            detected_total_pages INTEGER,
            PRIMARY KEY (book_id, page_num)
          )
        ''');

        await db.execute('''
          CREATE TABLE $_tableNameFihris (
            book_id INTEGER,
            page_num INTEGER,
            title TEXT,
            PRIMARY KEY (book_id, page_num)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try {
            await db.execute(
              'ALTER TABLE $_tableNamePages ADD COLUMN detected_total_pages INTEGER',
            );
          } catch (_) {}
        }
        if (oldVersion < 3) {
          final placeholders =
              List.filled(_staleBookIdsToPurgeV3.length, '?').join(',');
          try {
            await db.delete(
              _tableNamePages,
              where: 'book_id IN ($placeholders)',
              whereArgs: _staleBookIdsToPurgeV3,
            );
            await db.delete(
              _tableNameFihris,
              where: 'book_id IN ($placeholders)',
              whereArgs: _staleBookIdsToPurgeV3,
            );
          } catch (_) {}
        }
        if (oldVersion < 4) {
          final placeholders =
              List.filled(_staleBookIdsToPurgeV4.length, '?').join(',');
          try {
            await db.delete(
              _tableNamePages,
              where: 'book_id IN ($placeholders)',
              whereArgs: _staleBookIdsToPurgeV4,
            );
            await db.delete(
              _tableNameFihris,
              where: 'book_id IN ($placeholders)',
              whereArgs: _staleBookIdsToPurgeV4,
            );
          } catch (_) {}
        }
        if (oldVersion < 5) {
          try {
            await db.delete(
              _tableNamePages,
              where: 'book_id = ?',
              whereArgs: const [50001],
            );
            await db.delete(
              _tableNameFihris,
              where: 'book_id = ?',
              whereArgs: const [50001],
            );
          } catch (_) {}
        }
      },
    );

    return _db!;
  }

  /// Search books across curated collection with level & rootOnly filtering
  static List<ShamelaBook> searchCatalog({
    String query = '',
    int categoryId = 0,
    int level = 0,
    bool rootOnly = false,
  }) =>
      TurathCatalog.search(
        query: query,
        categoryId: categoryId,
        level: level,
        rootOnly: rootOnly,
      );

  /// Get verified commentaries (شروح وحواشي) for a mother book
  static List<ShamelaBook> getShuruh(int parentId) =>
      TurathCatalog.getShuruh(parentId);

  /// Get parent mother book for a commentary
  static ShamelaBook? getParentBook(int parentId) =>
      TurathCatalog.getParentBook(parentId);

  /// Returns true when a Shamela page is empty (after stripping symbols/dot-fillers)
  /// or holds only a 1-2 line short chapter/bab header (< 140 chars).
  static bool isMicroHeaderPage(String content) {
    final trimmed = content.trim();
    if (trimmed.length >= 140) return false;
    if (trimmed.isEmpty) return true;
    final lines = trimmed
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .length;
    return lines <= 2;
  }

  static int? _catalogTotalPages(int bookId) {
    for (final book in curatedClassics) {
      if (book.id == bookId) return book.totalPages;
    }
    return null;
  }

  /// Fetch single page content (optionally merging trailing micro-header pages
  /// from Shamela so readers never land on bare 1-line chapter divider screens).
  static Future<ShamelaPage> fetchPage({
    required int bookId,
    required int pageNumber,
    bool expandMicroPage = true,
  }) async {
    final first = await _fetchSinglePage(
      bookId: bookId,
      pageNumber: pageNumber,
    );
    if (!expandMicroPage ||
        _bundledBookAssets.containsKey(bookId) ||
        !isMicroHeaderPage(first.content)) {
      return first;
    }

    int maxPage = first.detectedTotalPages ??
        _knownTotalPages[bookId] ??
        _catalogTotalPages(bookId) ??
        pageNumber;
    if (maxPage <= pageNumber) return first;

    final buffer = StringBuffer(first.content.trim());
    final hameshParts = <String>[
      if (first.hamesh != null && first.hamesh!.trim().isNotEmpty)
        first.hamesh!.trim(),
    ];
    String? chapterTitle = first.chapterTitle;
    int? detectedTotal = first.detectedTotalPages;
    int lastMerged = pageNumber;
    int mergedCount = 0;
    int nonEmptyMerged = first.content.trim().isEmpty ? 0 : 1;

    for (var next = pageNumber + 1;
        next <= maxPage &&
            mergedCount < 5 &&
            (buffer.isEmpty || (nonEmptyMerged < 4 && buffer.length < 180));
        next++) {
      try {
        final extra = await _fetchSinglePage(bookId: bookId, pageNumber: next);
        final extraContent = extra.content.trim();
        if (extraContent.isNotEmpty && extraContent != buffer.toString()) {
          if (buffer.isNotEmpty) buffer.write('\n\n');
          buffer.write(extraContent);
          nonEmptyMerged++;
        }
        if (extra.hamesh != null && extra.hamesh!.trim().isNotEmpty) {
          hameshParts.add(extra.hamesh!.trim());
        }
        chapterTitle ??= extra.chapterTitle;
        if (extra.detectedTotalPages != null && extra.detectedTotalPages! > 0) {
          detectedTotal = extra.detectedTotalPages;
          maxPage = extra.detectedTotalPages!;
        }
        lastMerged = next;
        mergedCount++;
      } catch (_) {
        break;
      }
    }

    if (lastMerged <= pageNumber) return first;

    return ShamelaPage(
      bookId: first.bookId,
      pageNumber: first.pageNumber,
      partNumber: first.partNumber,
      chapterTitle: chapterTitle,
      content: buffer.toString(),
      hamesh: hameshParts.isNotEmpty ? hameshParts.join('\n') : null,
      detectedTotalPages: detectedTotal,
      mergedUntilPage: lastMerged,
    );
  }

  static Future<ShamelaPage> _fetchSinglePage({
    required int bookId,
    required int pageNumber,
  }) async {
    await _ensureCatalogCacheMigratedV4();
    final db = await _getDatabase();

    // 1. Check local cache (bypass stale empty, Hindi-digit bundled, or corrupted OCR rows)
    final localRows = await db.query(
      _tableNamePages,
      where: 'book_id = ? AND page_num = ?',
      whereArgs: [bookId, pageNumber],
      limit: 1,
    );

    if (localRows.isNotEmpty) {
      final row = localRows.first;
      final rawContent = row['content'] as String;
      final hasHindiInBundled = _bundledBookAssets.containsKey(bookId) &&
          RegExp(r'[\u0660-\u0669\u06F0-\u06F9]').hasMatch(rawContent);
      final isStaleBundled = _bundledBookAssets.containsKey(bookId) &&
          (rawContent.trim().isEmpty ||
              ShamelaHtmlParser.isCorruptedOcrText(rawContent) ||
              rawContent.contains('ممم') ||
              rawContent.contains('لم أحول هذه الصفحة') ||
              hasHindiInBundled);
      if (!isStaleBundled) {
        final rawHamesh = row['hamesh'] as String?;
        final rawChapter = row['chapter_title'] as String?;
        final detected = row['detected_total_pages'] as int?;
        if (detected != null && detected > 0) {
          _knownTotalPages[bookId] = detected;
        }
        final sanitizedChapter =
            rawChapter != null ? sanitizeBookText(rawChapter) : null;
        final sanitizedHamesh =
            rawHamesh != null ? sanitizeBookText(rawHamesh) : null;
        return ShamelaPage(
          bookId: bookId,
          pageNumber: pageNumber,
          partNumber: row['part_num'] as int?,
          chapterTitle: (sanitizedChapter != null && sanitizedChapter.isNotEmpty)
              ? sanitizedChapter
              : null,
          content: sanitizeBookText(rawContent),
          hamesh: (sanitizedHamesh != null && sanitizedHamesh.isNotEmpty)
              ? sanitizedHamesh
              : null,
          detectedTotalPages: detected ?? _knownTotalPages[bookId],
        );
      }
    }

    // 2. Check bundled assets for offline/local books
    if (_bundledBookAssets.containsKey(bookId)) {
      final bundled = await _getBundledBookData(bookId);
      if (bundled != null) {
        final pagesList = bundled['pages'] as List<dynamic>? ?? [];
        final totalP = bundled['totalPages'] as int? ?? pagesList.length;
        _knownTotalPages[bookId] = totalP;

        final pageMap = pagesList.cast<Map<String, dynamic>?>().firstWhere(
          (p) => p?['pageNumber'] == pageNumber,
          orElse: () => null,
        );

        if (pageMap != null) {
          final rawChapter = pageMap['chapterTitle'] as String?;
          final sanitizedChapter =
              rawChapter != null ? sanitizeBookText(rawChapter) : null;
          final rawHamesh = pageMap['hamesh'] as String?;
          final sanitizedHamesh =
              rawHamesh != null ? sanitizeBookText(rawHamesh) : null;
          final parsed = ShamelaPage(
            bookId: bookId,
            pageNumber: pageNumber,
            partNumber: null,
            chapterTitle:
                (sanitizedChapter != null && sanitizedChapter.isNotEmpty)
                    ? sanitizedChapter
                    : null,
            content: sanitizeBookText(pageMap['content'] as String? ?? ''),
            hamesh: (sanitizedHamesh != null && sanitizedHamesh.isNotEmpty)
                ? sanitizedHamesh
                : null,
            detectedTotalPages: totalP,
          );

          await db.insert(
            _tableNamePages,
            {
              'book_id': bookId,
              'page_num': pageNumber,
              'part_num': parsed.partNumber,
              'chapter_title': parsed.chapterTitle,
              'content': parsed.content,
              'hamesh': parsed.hamesh,
              'cached_at': DateTime.now().millisecondsSinceEpoch,
              'detected_total_pages': totalP,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          return parsed;
        }
      }
      throw Exception('صفحة غير متوفرة في الكتاب');
    }

    // 3. Fetch over network
    final rawParsed = await ShamelaRemoteFetcher.fetchRemotePage(
      bookId: bookId,
      pageNumber: pageNumber,
    );
    OfflineConnectivityService().reportOnline();

    final sanitizedChapter = rawParsed.chapterTitle != null
        ? sanitizeBookText(rawParsed.chapterTitle!)
        : null;
    final sanitizedHamesh =
        rawParsed.hamesh != null ? sanitizeBookText(rawParsed.hamesh!) : null;
    final parsed = ShamelaPage(
      bookId: rawParsed.bookId,
      pageNumber: rawParsed.pageNumber,
      partNumber: rawParsed.partNumber,
      chapterTitle: (sanitizedChapter != null && sanitizedChapter.isNotEmpty)
          ? sanitizedChapter
          : null,
      content: sanitizeBookText(rawParsed.content),
      hamesh: (sanitizedHamesh != null && sanitizedHamesh.isNotEmpty)
          ? sanitizedHamesh
          : null,
      detectedTotalPages: rawParsed.detectedTotalPages,
    );

    // Save discovered total pages if parsed from page navigation
    if (parsed.detectedTotalPages != null && parsed.detectedTotalPages! > 0) {
      unawaited(saveDiscoveredTotalPages(bookId, parsed.detectedTotalPages!));
    }

    // Save to local cache
    await db.insert(
      _tableNamePages,
      {
        'book_id': bookId,
        'page_num': pageNumber,
        'part_num': parsed.partNumber,
        'chapter_title': parsed.chapterTitle,
        'content': parsed.content,
        'hamesh': parsed.hamesh,
        'cached_at': DateTime.now().millisecondsSinceEpoch,
        'detected_total_pages': parsed.detectedTotalPages,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return parsed;
  }

  /// Extract total pages dynamically from Maktaba Shamela page navigation HTML
  static int? extractTotalPagesFromHtml(int bookId, String html) =>
      ShamelaHtmlParser.extractTotalPagesFromHtml(bookId, html);

  /// Sanitize book content and footnotes by stripping email protection artifacts
  /// (e.g. Cloudflare [email&#160;protected], [email protected], etc.)
  static String sanitizeBookText(String text) =>
      ShamelaHtmlParser.sanitizeBookText(text);



  /// Fetch or load Table of Contents (الفهرس)
  static Future<List<ShamelaChapter>> fetchTableOfContents(
    int bookId, {
    bool forceRefresh = false,
  }) async {
    await _ensureCatalogCacheMigratedV4();

    // 0. Curated catalog check (highest authority for verified syllabus mutun)
    if (ShamelaCuratedFihrisCatalog.hasCuratedFihris(bookId)) {
      final curated = ShamelaCuratedFihrisCatalog.getCuratedFihris(bookId);
      if (curated.isNotEmpty) {
        return curated;
      }
    }

    final db = await _getDatabase();

    // 1. Check local cache (ignore trivial <= 1 entry fihris that Shamela sometimes serves)
    if (!forceRefresh) {
      final localRows = await db.query(
        _tableNameFihris,
        where: 'book_id = ?',
        whereArgs: [bookId],
        orderBy: 'page_num ASC',
      );

      if (localRows.length > 1) {
        return localRows
            .map((r) => ShamelaChapter(
                  title: r['title'] as String,
                  pageNumber: r['page_num'] as int,
                ))
            .toList();
      }
    }

    // 2. Check bundled asset
    if (_bundledBookAssets.containsKey(bookId)) {
      final bundled = await _getBundledBookData(bookId);
      if (bundled != null) {
        final rawChapters = bundled['chapters'] as List<dynamic>? ?? [];
        final chapters = rawChapters.map((c) {
          final map = c as Map<String, dynamic>;
          return ShamelaChapter(
            title: map['title'] as String? ?? '',
            pageNumber: map['pageNumber'] as int? ?? 1,
          );
        }).toList();

        final totalP = bundled['totalPages'] as int? ??
            (chapters.isNotEmpty ? chapters.last.pageNumber : 0);
        if (totalP > 0) {
          _knownTotalPages[bookId] = totalP;
          unawaited(saveDiscoveredTotalPages(bookId, totalP));
        }

        if (chapters.isNotEmpty) {
          await db.delete(
            _tableNameFihris,
            where: 'book_id = ?',
            whereArgs: [bookId],
          );
          final batch = db.batch();
          for (final c in chapters) {
            batch.insert(
              _tableNameFihris,
              {
                'book_id': bookId,
                'page_num': c.pageNumber,
                'title': c.title,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
          await batch.commit(noResult: true);
        }
        return chapters;
      }
    }

    // 3. Fetch from shamela.ws
    return await ShamelaRemoteFetcher.fetchRemoteTableOfContents(
      bookId: bookId,
      onDiscoveredTotalPages: (maxChapterPage) {
        final current = _knownTotalPages[bookId] ?? 0;
        if (maxChapterPage > current) {
          unawaited(saveDiscoveredTotalPages(bookId, maxChapterPage));
        }
      },
      onCommitValidFihris: (chapters) async {
        await db.delete(
          _tableNameFihris,
          where: 'book_id = ?',
          whereArgs: [bookId],
        );
        final batch = db.batch();
        for (final c in chapters) {
          batch.insert(
            _tableNameFihris,
            {
              'book_id': bookId,
              'page_num': c.pageNumber,
              'title': c.title,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      },
    );
  }

  /// Download entire book for full offline access with truthful completeness verification
  static Future<void> downloadBook(
    ShamelaBook book, {
    Function(int current, int total)? onProgress,
  }) =>
      ShamelaDownloadManager.downloadBook(book, onProgress: onProgress);

  /// Delete all downloaded and cached pages for [bookId]
  static Future<void> deleteBook(int bookId) =>
      ShamelaDownloadManager.deleteBook(bookId);

  /// Check if book is fully downloaded and verified offline
  static Future<bool> isBookDownloaded(int bookId, {int? totalPages}) =>
      ShamelaDownloadManager.isBookDownloaded(bookId, totalPages: totalPages);

  /// Returns a map of bookId -> isDownloaded for fast batch checking
  static Future<Map<int, bool>> getDownloadedBooksMap() =>
      ShamelaDownloadManager.getDownloadedBooksMap();

  /// Signal cancellation of download for [bookId]
  static void cancelDownload(int bookId) =>
      ShamelaDownloadManager.cancelDownload(bookId);

  /// Check if a download is currently active for [bookId]
  static bool isDownloading(int bookId) =>
      ShamelaDownloadManager.isDownloading(bookId);

  /// Get set of cached valid page numbers for [bookId]
  static Future<Set<int>> getCachedPageNumbers(int bookId) =>
      ShamelaDownloadManager.getCachedPageNumbers(bookId);

  /// Get list of missing page numbers in range 1..totalPages
  static Future<List<int>> getMissingPages(int bookId, int totalPages) =>
      ShamelaDownloadManager.getMissingPages(bookId, totalPages);

  /// Save last read position
  static Future<void> saveLastReadPage(int bookId, int page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_lastReadPrefix$bookId', page);
  }

  /// Get last read position
  static Future<int> getLastReadPage(int bookId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_lastReadPrefix$bookId') ?? 1;
  }

  /// Check if page is bookmarked
  static Future<bool> isPageBookmarked(int bookId, int page) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_bookmarksKey) ?? [];
    return list.contains('${bookId}_$page');
  }

  /// Toggle bookmark for a page
  static Future<bool> toggleBookmark(int bookId, int page) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_bookmarksKey) ?? [];
    final key = '${bookId}_$page';
    final exists = list.contains(key);

    if (exists) {
      list.remove(key);
      await prefs.setStringList(_bookmarksKey, list);
      return false;
    } else {
      list.add(key);
      await prefs.setStringList(_bookmarksKey, list);
      return true;
    }
  }

  /// Get all bookmarked page numbers for a book
  static Future<List<int>> getBookmarkedPages(int bookId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_bookmarksKey) ?? [];
    final prefix = '${bookId}_';
    final pages = <int>[];
    for (final item in list) {
      if (item.startsWith(prefix)) {
        final p = int.tryParse(item.substring(prefix.length));
        if (p != null) pages.add(p);
      }
    }
    pages.sort();
    return pages;
  }
}
