import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import 'package:quran/quran.dart' as quran;

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_ui.dart';
import '../../../core/utils/arabic_search_utils.dart';
import '../../../shared/navigation/fade_page_route.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/primary_app_bar.dart';
import '../data/models/quran_index_search_helper.dart';
import '../data/services/bookmark_service.dart';
import '../data/services/quran_reader_preferences.dart';
import '../data/services/reading_stats_service.dart';
import 'bookmarks_page.dart';
import 'widgets/mushaf_page_viewer.dart';
import 'widgets/quick_jump_sheet.dart';
import 'widgets/quran_ayah_search_card.dart';
import 'widgets/quran_bookmarks_tab_view.dart';
import 'widgets/quran_index_slivers.dart';
import 'widgets/quran_search_results_view.dart';
import 'widgets/quran_sliver_header.dart';
import 'widgets/quran_stats_banner.dart';
import 'widgets/quran_khatmah_entry.dart';
import 'widgets/reading_history_sheet.dart';

class QuranPage extends StatefulWidget {
  final DateTime Function()? sessionClock;

  const QuranPage({super.key, this.sessionClock});

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ReadingStatsService _statsService = ReadingStatsService();

  List<int> _filteredSurahs = List.generate(114, (i) => i + 1);
  List<int> _filteredJuzs = List.generate(30, (i) => i + 1);
  List<int> _filteredHizbs = List.generate(60, (i) => i + 1);
  List<QuranAyahMatch> _filteredAyahs = const [];
  int _searchFilterIndex = 0; // 0: All, 1: Surahs, 2: Ayahs
  int _selectedTabIndex = 0; // 0: Surahs, 1: Juzs, 2: Hizbs, 3: Bookmarks
  bool _isLoading = true;

  // Stats
  int _minutesToday = 0;
  int _streak = 0;
  final int _dailyGoal = 20; // minutes

  LastRead? _lastRead;
  bool _hasSavedLastRead = false;
  List<Bookmark> _bookmarks = [];
  Timer? _searchDebounce;
  int _searchGeneration = 0;

  @override
  void initState() {
    super.initState();
    unawaited(QuranRepository.instance.ensureLoaded(604));
    _loadData(prewarmLastRead: true);
    ReadingStatsService.statsUpdateNotifier.addListener(_loadData);
    QuranReaderPreferences.lastReadNotifier.addListener(_onLastReadChanged);
    BookmarkService.lastReadNotifier.addListener(_onSavedLastReadChanged);
    _searchController.addListener(_onSearchChanged);
  }

  void _onLastReadChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onSavedLastReadChanged() {
    _loadData();
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(AppMotion.searchDebounce, _filterIndex);
  }

  @override
  void dispose() {
    ReadingStatsService.statsUpdateNotifier.removeListener(_loadData);
    QuranReaderPreferences.lastReadNotifier.removeListener(_onLastReadChanged);
    BookmarkService.lastReadNotifier.removeListener(_onSavedLastReadChanged);
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  LastRead? get _effectiveLastRead {
    // Priority 1: explicit saved ayah (fasila) always takes precedence over automatic last page.
    if (_hasSavedLastRead && BookmarkService.lastReadNotifier.value != null) {
      return BookmarkService.lastReadNotifier.value;
    }
    final liveLastRead = QuranReaderPreferences.lastReadNotifier.value;
    if (liveLastRead != null &&
        (_lastRead == null ||
            liveLastRead.timestamp.isAfter(_lastRead!.timestamp))) {
      return liveLastRead;
    }
    return _lastRead ?? liveLastRead;
  }

  bool _sameLastRead(LastRead? a, LastRead? b) =>
      identical(a, b) ||
      (a != null &&
          b != null &&
          a.surah == b.surah &&
          a.ayah == b.ayah &&
          a.page == b.page &&
          a.timestamp == b.timestamp);

  bool _sameBookmarks(List<Bookmark> a, List<Bookmark> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].surah != b[i].surah ||
          a[i].ayah != b[i].ayah ||
          a[i].page != b[i].page ||
          a[i].isSurah != b[i].isSurah) {
        return false;
      }
    }
    return true;
  }

  Future<void> _loadData({bool prewarmLastRead = false}) async {
    try {
      // Fire all independent I/O concurrently — total wait = slowest, not sum.
      final dailyFuture = _statsService.getDailyQuranStats();
      final streakFuture = _statsService.getQuranStreak();
      final generalLastReadFuture = QuranReaderPreferences.getLastReadPosition();
      final hasSavedPositionFuture = BookmarkService.hasSavedLastRead();
      final lastPageFuture = QuranReaderPreferences.getLastPage();
      final bookmarksFuture = BookmarkService.getBookmarks();
      final daily = await dailyFuture;
      final streak = await streakFuture;
      final generalLastRead = await generalLastReadFuture;
      final hasSavedPosition = await hasSavedPositionFuture;
      final savedPosition = hasSavedPosition
          ? await BookmarkService.getLastRead()
          : null;
      final lastPage = await lastPageFuture;
      final lastRead = _resumePosition(
        generalLastRead: generalLastRead,
        lastPage: lastPage,
        savedPosition: savedPosition,
      );
      final bookmarks = await bookmarksFuture;

      if (mounted) {
        final nextMinutes = daily['minutes'] ?? 0;
        final changed = _isLoading ||
            _minutesToday != nextMinutes ||
            _streak != streak ||
            _hasSavedLastRead != hasSavedPosition ||
            !_sameLastRead(_lastRead, lastRead) ||
            !_sameBookmarks(_bookmarks, bookmarks);
        if (changed) {
          setState(() {
            _minutesToday = nextMinutes;
            _streak = streak;
            _hasSavedLastRead = hasSavedPosition;
            _lastRead = lastRead;
            _bookmarks = bookmarks;
            _isLoading = false;
          });
        }
        if (prewarmLastRead && lastRead != null) {
          unawaited(QcfFontLoader.ensureFontLoaded(lastRead.page));
        }
      }
    } catch (_) {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  LastRead? _resumePosition({
    LastRead? generalLastRead,
    required int? lastPage,
    LastRead? savedPosition,
  }) => QuranIndexSearchHelper.resolveResumePosition(
    generalLastRead: generalLastRead,
    lastPage: lastPage,
    savedPosition: savedPosition,
  );

  Future<void> _continueReading(LastRead displayedPosition) async {
    final generalLastRead = await QuranReaderPreferences.getLastReadPosition();
    final lastPage = await QuranReaderPreferences.getLastPage();
    final hasSavedPosition = await BookmarkService.hasSavedLastRead();
    final savedPosition = hasSavedPosition
        ? await BookmarkService.getLastRead()
        : null;
    final resumePosition = _resumePosition(
      generalLastRead: generalLastRead,
      lastPage: lastPage ?? displayedPosition.page,
      savedPosition: savedPosition,
    );
    if (resumePosition == null || !mounted) return;
    await _openSurah(resumePosition.surah, ayah: resumePosition.ayah);
  }

  void _filterIndex() async {
    final query = _searchController.text.trim();
    final currentGen = ++_searchGeneration;

    if (query.isEmpty) {
      if (mounted) {
        setState(() {
          _filteredSurahs = List.generate(114, (i) => i + 1);
          _filteredJuzs = List.generate(30, (i) => i + 1);
          _filteredHizbs = List.generate(60, (i) => i + 1);
          _filteredAyahs = const [];
          _searchFilterIndex = 0;
        });
      }
      return;
    }

    final normalizedQuery = ArabicSearchUtils.normalize(query);
    final isNumeric = int.tryParse(query) != null;
    final queryNumber = int.tryParse(query);

    final matchingSurahs = List.generate(114, (i) => i + 1).where((i) {
      if (isNumeric && queryNumber == i) return true;
      return QuranIndexSearchHelper.surahSearchIndex[i]?.contains(
            normalizedQuery,
          ) ??
          false;
    }).toList();

    final matchingJuzs = List.generate(30, (i) => i + 1)
        .where(
          (i) =>
              QuranIndexSearchHelper.juzSearchIndex[i]?.contains(
                normalizedQuery,
              ) ??
              false,
        )
        .toList();

    final matchingHizbs = List.generate(60, (i) => i + 1)
        .where(
          (i) =>
              QuranIndexSearchHelper.hizbSearchIndex[i]?.contains(
                normalizedQuery,
              ) ??
              false,
        )
        .toList();

    if (mounted) {
      setState(() {
        _filteredSurahs = matchingSurahs;
        _filteredJuzs = matchingJuzs;
        _filteredHizbs = matchingHizbs;
      });
    }

    if (query.length >= 2) {
      final rawList = await compute(
        QuranIndexSearchHelper.performAyahSearch,
        query,
      );
      if (_searchGeneration != currentGen || !mounted) return;

      final matchingAyahs = <QuranAyahMatch>[];
      for (final raw in rawList) {
        final sora = raw['sora'] as int;
        final ayaNo = raw['aya_no'] as int;
        final page = raw['page'] as int? ?? quran.getPageNumber(sora, ayaNo);
        final juz = raw['juz'] as int? ?? quran.getJuzNumber(sora, ayaNo);
        final surahName =
            raw['surahName'] as String? ?? quran.getSurahNameArabic(sora);
        final verseText =
            raw['text'] ?? quran.getVerse(sora, ayaNo, verseEndSymbol: false);

        matchingAyahs.add(
          QuranAyahMatch(
            surahNumber: sora,
            ayahNumber: ayaNo,
            pageNumber: page,
            juzNumber: juz,
            surahName: surahName,
            verseText: verseText,
            query: query,
          ),
        );
      }

      if (mounted) {
        setState(() {
          _filteredAyahs = matchingAyahs;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _filteredAyahs = const [];
        });
      }
    }
  }

  Future<void> _toggleBookmark(int surahNum) async {
    HapticFeedback.selectionClick();
    await BookmarkService.toggleSurahBookmark(surahNum);
    _loadData();
  }

  Future<void> _pushReaderRoute({
    required int targetPage,
    int? surah,
    int? ayah,
    String? khatmahPlanId,
  }) async {
    final repoFuture = QuranRepository.instance.ensureLoaded(604);
    final fontFuture = QcfFontLoader.ensureFontLoaded(targetPage);
    final prefsFuture = QuranReaderPreferences.load();
    await Future.wait<void>([repoFuture, fontFuture]);
    final prefs = await prefsFuture;
    final isDark = prefs.themeMode == MushafThemeMode.dark;
    if (!prefs.isTajweedEnabled || isDark) {
      await QcfFontLoader.ensureVariantLoaded(
        targetPage,
        isTajweed: prefs.isTajweedEnabled,
        isDark: isDark,
      );
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      buildFadeRoute(
        page: MushafPageViewer(
          initialPage: targetPage,
          initialSurah: surah,
          initialAyah: ayah,
          khatmahPlanId: khatmahPlanId,
          clock: widget.sessionClock,
        ),
      ),
    );
    if (mounted) _loadData();
  }

  Future<void> _openSurah(int surahNum, {int? ayah}) {
    final targetPage = quran.getPageNumber(surahNum, ayah ?? 1);
    return _pushReaderRoute(
      targetPage: targetPage,
      surah: surahNum,
      ayah: ayah,
    );
  }

  Future<void> _openPage(int pageNumber, {String? khatmahPlanId}) =>
      _pushReaderRoute(targetPage: pageNumber, khatmahPlanId: khatmahPlanId);

  Future<void> _openJuz(int juzNumber) async {
    final location = quran.getSurahAndVersesFromJuz(juzNumber);
    final surah = location.keys.first;
    final ayah = location[surah]!.first;
    await _openPage(quran.getPageNumber(surah, ayah));
  }

  Future<void> _openAyahMatch(QuranAyahMatch match) {
    final targetPage = quran.getPageNumber(match.surahNumber, match.ayahNumber);
    return _pushReaderRoute(
      targetPage: targetPage,
      surah: match.surahNumber,
      ayah: match.ayahNumber,
    );
  }

  void _openQuickJump(BuildContext context) {
    HapticFeedback.lightImpact();
    QuickJumpSheet.show(context, onJumpToPage: _openPage);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isSearching = _searchController.text.trim().isNotEmpty;
    final effectiveLastRead = _effectiveLastRead;

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: PrimaryAppBar(
        title: 'القرآن الكريم',
        showBack: false,
        actions: [
          AppIconButton(
            icon: Icons.history_rounded,
            tooltip: 'سجل القراءة',
            color: palette.gold,
            onPressed: () => ReadingHistorySheet.show(
              context,
              onOpenPage: _openPage,
              onOpenPosition: (surah, ayah) => _openSurah(surah, ayah: ayah),
            ),
          ),
          AppIconButton(
            icon: Icons.explore_rounded,
            tooltip: 'الانتقال السريع',
            color: palette.gold,
            onPressed: () => _openQuickJump(context),
          ),
          AppIconButton(
            icon: Icons.bookmark_rounded,
            tooltip: 'المحفوظات',
            color: palette.gold,
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.push(
                context,
                buildFadeRoute(page: const BookmarksPage()),
              ).then((_) => _loadData());
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: palette.gold))
          : CustomScrollView(
              physics: const ClampingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  key: const ValueKey('quran_stats_banner'),
                  child: AnimatedSize(
                    duration: AppMotion.sectionSwitch,
                    curve: AppMotion.easeOut,
                    child: isSearching
                        ? const SizedBox.shrink()
                        : Column(
                            key: const ValueKey('quran_stats_content'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Stats row (أيام التتابع • قراءة اليوم • المحفوظات)
                              QuranDailyStatsRow(
                                streak: _streak,
                                minutesToday: _minutesToday,
                                dailyGoalMinutes: _dailyGoal,
                                bookmarksCount: _bookmarks.length,
                                onBookmarksTap: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.push(
                                    context,
                                    buildFadeRoute(
                                      page: const BookmarksPage(),
                                    ),
                                  ).then((_) => _loadData());
                                },
                              ),

                              // General free-reading last read banner (isolated from Khatma) + Khatmah entry
                              if (effectiveLastRead != null)
                                Padding(
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                    AppSpace.lg,
                                    AppSpace.xs,
                                    AppSpace.lg,
                                    AppSpace.xs,
                                  ),
                                  child: QuranLastReadBanner(
                                    lastRead: effectiveLastRead,
                                    onTap: () =>
                                        _continueReading(effectiveLastRead),
                                  ),
                                ),
                              QuranKhatmahEntry(
                                suggestedStartPage:
                                    effectiveLastRead?.page ?? 1,
                                onOpenPage: _openPage,
                                onOpenKhatmahPage: (page, planId) =>
                                    _openPage(page, khatmahPlanId: planId),
                              ),

                              const SizedBox(height: AppSpace.xs),
                            ],
                          ),
                  ),
                ),

                // Pinned Category Tabs & Search Bar
                SliverPersistentHeader(
                  key: const ValueKey('quran_pinned_header'),
                  pinned: true,
                  delegate: QuranPinnedHeaderDelegate(
                    selectedTabIndex: _selectedTabIndex,
                    bookmarksCount: _bookmarks.length,
                    onTabSelected: (index) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedTabIndex = index);
                    },
                    searchController: _searchController,
                    searchFocusNode: _searchFocusNode,
                    onSearchChanged: _filterIndex,
                    isSearching: isSearching,
                    searchFilterIndex: _searchFilterIndex,
                    onSearchFilterSelected: (index) {
                      HapticFeedback.selectionClick();
                      setState(() => _searchFilterIndex = index);
                    },
                    surahsCount: _filteredSurahs.length,
                    ayahsCount: _filteredAyahs.length,
                  ),
                ),

                if (isSearching)
                  ...buildQuranSearchResultsSlivers(
                    context: context,
                    query: _searchController.text.trim(),
                    searchFilterIndex: _searchFilterIndex,
                    filteredSurahs: _filteredSurahs,
                    filteredAyahs: _filteredAyahs,
                    activeLastReadSurah: effectiveLastRead?.surah,
                    bookmarkedSurahSet: _bookmarks
                        .where((b) => b.isSurah)
                        .map((b) => b.surah)
                        .toSet(),
                    onOpenSurah: _openSurah,
                    onOpenSurahWithAyah: _openSurah,
                    onToggleBookmark: _toggleBookmark,
                    onOpenAyah: _openAyahMatch,
                    onResetSearch: () {
                      _searchController.clear();
                      _searchFocusNode.requestFocus();
                    },
                    onFilterChanged: (index) =>
                        setState(() => _searchFilterIndex = index),
                  )
                else if (_selectedTabIndex == 0)
                  ...QuranIndexSlivers.buildSurahsSlivers(
                    context: context,
                    filteredSurahs: _filteredSurahs,
                    activeLastReadSurah: effectiveLastRead?.surah,
                    bookmarkedSurahSet: _bookmarks
                        .where((b) => b.isSurah)
                        .map((b) => b.surah)
                        .toSet(),
                    onOpenSurah: _openSurah,
                    onOpenSurahWithAyah: _openSurah,
                    onToggleBookmark: _toggleBookmark,
                    onResetSearch: () => _searchController.clear(),
                  )
                else if (_selectedTabIndex == 1)
                  ...QuranIndexSlivers.buildJuzsSlivers(
                    context: context,
                    filteredJuzs: _filteredJuzs,
                    onOpenJuz: _openJuz,
                    onResetSearch: () => _searchController.clear(),
                  )
                else if (_selectedTabIndex == 2)
                  ...QuranIndexSlivers.buildHizbsSlivers(
                    context: context,
                    filteredHizbs: _filteredHizbs,
                    onOpenPage: _openPage,
                    onResetSearch: () => _searchController.clear(),
                  )
                else ...[
                  SliverFillRemaining(
                    hasScrollBody: true,
                    child: QuranBookmarksTabView(
                      bookmarks: _bookmarks,
                      onEmptyAction: () =>
                          setState(() => _selectedTabIndex = 0),
                      onReload: _loadData,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
