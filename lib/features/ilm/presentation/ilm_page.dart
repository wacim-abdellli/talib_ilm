import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/models/favorite_item.dart';
import '../../../core/services/asset_service.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/services/last_activity_service.dart';
import '../../../shared/animations/fade_scale_animation.dart';
import '../../../shared/navigation/fade_page_route.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../data/catalogs/mutun_digital_catalog.dart';
import '../data/catalogs/turath_catalog.dart';
import '../data/models/book_progress_model.dart';
import '../data/models/islamic_quiz_models.dart';
import '../data/models/mutun_models.dart';
import '../data/models/shamela_models.dart';
import '../data/services/book_progress_service.dart';
import '../data/services/daily_reading_service.dart';
import '../data/services/motivation_service.dart';
import '../data/services/quiz_dump_service.dart';
import '../data/services/shamela_service.dart';
import 'pages/book_view_page.dart';
import 'pages/fan_quiz_levels_page.dart';
import 'pages/islamic_quiz_hub_page.dart';
import 'pages/shamela_reader_page.dart';
import 'services/ilm_navigation_coordinator.dart';
import 'widgets/ilm_header.dart';
import 'widgets/ilm_library_pillar_view.dart';
import 'widgets/ilm_loading_view.dart';
import 'widgets/ilm_mutun_pillar_view.dart';
import 'widgets/ilm_pillar_bar.dart';
import 'widgets/ilm_search_bar.dart';
import 'widgets/ilm_search_results_view.dart';
import 'widgets/motivation_widgets.dart';
import 'widgets/offline_downloads_hub_sheet.dart';
import 'widgets/offline_status_banner.dart';
import 'widgets/shamela_shuruh_sheet.dart';

/// Unified Ilm screen structured into three clear Calm Scholar pillars:
/// [IlmPillar.mutun] (curriculum), [IlmPillar.library] (257-book archive),
/// and [IlmPillar.quizzes] (disciplines & daily challenges).
class IlmPage extends StatefulWidget {
  const IlmPage({super.key});

  @override
  State<IlmPage> createState() => _IlmPageState();
}

class _IlmPageState extends State<IlmPage> {
  final TextEditingController _searchController = TextEditingController();

  BookProgressService? _progressService;
  DailyReadingService? _dailyReadingService;
  MotivationService? _motivationService;

  bool _isLoading = true;
  IlmPillar _activePillar = IlmPillar.mutun;
  String? _selectedMutunLevel;
  String _searchQuery = '';

  List<IlmBook> _allBooks = [];
  Map<String, IlmBook> _bookCatalog = {};
  Map<String, BookProgress> _progressById = {};
  Set<String> _favoriteBookIds = {};
  final Map<int, bool> _downloadedMap = {};
  final Map<int, double> _downloadProgress = {};
  List<IlmLevel> _sortedLevels = [];
  BookProgress? _continueReadingBook;

  int _dailyGoal = 5;
  int _pagesReadToday = 0;
  int _currentStreak = 0;
  late String _dailyMicrocopy;

  static const List<String> _scholarlyQuotes = [
    'العلم يؤتى ولا يأتي',
    'من أدمن الطرق ولج',
    'قليل دائم خير من كثير منقطع',
    'العلم صيد والكتابة قيد',
    'زكاة العلم تعليمه',
    'إنما العلم بالتعلم',
    'بداية الغيث قطرة',
    'العلماء ورثة الأنبياء',
  ];

  int get _completedBooksCount =>
      _progressById.values.where((p) => p.isCompleted).length;

  int get _totalLibraryBooksCount =>
      _allBooks.length + TurathCatalog.books.length;

  IlmBook? get _recommendedFirstBook =>
      _allBooks.isEmpty ? null : _allBooks.first;

  @override
  void initState() {
    super.initState();
    _initDailyMicrocopy();
    _initializeService();
  }

  void _initDailyMicrocopy() {
    final dayOfYear = DateTime.now()
        .difference(DateTime(DateTime.now().year, 1, 1))
        .inDays;
    _dailyMicrocopy = _scholarlyQuotes[dayOfYear % _scholarlyQuotes.length];
  }

  Future<void> _initializeService() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _progressService = BookProgressService(prefs);
    _dailyReadingService = DailyReadingService(prefs);
    _motivationService = MotivationService(prefs);
    await _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final dumpFuture = QuizDumpService.instance.loadDump();
      final programFuture = AssetService.loadMutunProgram();
      final favoritesFuture =
          FavoritesService().getIdsByType(FavoriteType.book);
      final lastActivityFuture = LastActivityService().getLastActivity();
      final downloadedFuture = ShamelaService.getDownloadedBooksMap();

      await dumpFuture;
      final program = await programFuture;
      final levels = program.levels..sort((a, b) => a.order.compareTo(b.order));
      final visibleLevels = levels.where((level) => !level.hidden).toList();

      final catalog = <String, IlmBook>{};
      final allBooks = <IlmBook>[];
      for (final level in visibleLevels) {
        for (final book in level.books) {
          catalog[book.id] = book;
          allBooks.add(book);
        }
      }

      _bookCatalog = catalog;
      _allBooks = allBooks;
      _sortedLevels = visibleLevels;

      final catalogTotals = {
        for (final book in _allBooks)
          book.id: MutunDigitalCatalog.getEntry(book.id)?.totalPages ??
              (book.totalPages > 0 ? book.totalPages : 1),
      };
      await _progressService?.auditAndHealCatalogProgress(catalogTotals);

      final allProgress = await _progressService?.getAllProgress() ?? [];
      _progressById = {
        for (final progress in allProgress) progress.bookId: progress,
      };

      _favoriteBookIds = await favoritesFuture;

      await IlmNavigationCoordinator.reconcileFavorites(
        favoriteBookIds: _favoriteBookIds,
        progressById: _progressById,
        bookCatalog: _bookCatalog,
        setProgressFavorite: _progressService?.setFavorite,
      );

      final lastActivity = await lastActivityFuture;
      if (lastActivity != null &&
          _bookCatalog.containsKey(lastActivity.bookId)) {
        final existingProgress = _progressById[lastActivity.bookId];
        if (existingProgress != null) {
          _continueReadingBook = existingProgress;
        } else {
          final book = _bookCatalog[lastActivity.bookId]!;
          _continueReadingBook = BookProgress(
            bookId: book.id,
            bookTitle: book.title,
            level: book.level,
            totalPages:
                lastActivity.total ?? (book.totalPages > 0 ? book.totalPages : 1),
            currentPage: lastActivity.page ?? 1,
            lastReadDate: DateTime.now(),
            startedDate: DateTime.now(),
          );
        }
      } else {
        _continueReadingBook = await _progressService?.getLastReadBook();
      }

      if (_dailyReadingService != null) {
        _dailyGoal = _dailyReadingService!.getDailyGoal();
        _pagesReadToday = _dailyReadingService!.getPagesReadToday();
        _currentStreak = _dailyReadingService!.getCurrentStreak();
      }

      if (_motivationService != null) {
        final milestone = await _motivationService!.checkMilestone(
          booksCompleted: _completedBooksCount,
          currentStreak: _currentStreak,
          totalPagesRead: _pagesReadToday,
          justCompletedBook: false,
          justCompletedLevel: false,
          justAchievedDailyGoal: _pagesReadToday >= _dailyGoal,
        );

        if (milestone != null && mounted) {
          Future.delayed(AppMotion.base, () {
            if (mounted) {
              MilestoneCelebrationDialog.show(context, milestone);
            }
          });
        }
      }

      try {
        final downloaded = await downloadedFuture;
        _downloadedMap.addAll(downloaded);
      } catch (e) {
        debugPrint('Error loading downloaded books map: $e');
      }
    } catch (e) {
      debugPrint('Error loading mutun program: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onSearchChanged(String query) {
    setState(() => _searchQuery = query.trim());
  }

  void _onClearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  void _navigateToBook(IlmBook book) async {
    final wasCompleted = _progressById[book.id]?.isCompleted ?? false;
    final lastTab = await LastActivityService().getLastTab(book.id);
    if (!mounted) return;
    final initialTabIndex = switch (lastTab) {
      LastActivityService.tabSharh => 1,
      LastActivityService.tabLessons => 2,
      _ => 0,
    };

    await Navigator.push(
      context,
      buildFadeRoute(
        page: BookViewPage(
          book: book,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );

    await _loadData();

    if (mounted) {
      IlmNavigationCoordinator.checkAndCelebrateBookFinish(
        context: context,
        book: book,
        wasCompleted: wasCompleted,
        progressNow: _progressById[book.id],
      );
    }
  }

  void _openShamelaReader(ShamelaBook book) async {
    HapticFeedback.selectionClick();
    final lastPage = await ShamelaService.getLastReadPage(book.id);
    if (!mounted) return;
    await Navigator.of(context).push(
      buildFadeRoute(
        page: ShamelaReaderPage(book: book, initialPage: lastPage),
      ),
    );
    await _loadData();
  }

  void _openDisciplineQuiz(FanQuiz fan) async {
    HapticFeedback.selectionClick();
    await Navigator.push(
      context,
      buildFadeRoute(page: FanQuizLevelsPage(fan: fan)),
    );
    await _loadData();
  }

  void _downloadShamelaBook(ShamelaBook book) async {
    HapticFeedback.selectionClick();
    setState(() => _downloadProgress[book.id] = 0.0);

    try {
      await ShamelaService.downloadBook(
        book,
        onProgress: (current, total) {
          if (mounted) {
            setState(() {
              _downloadProgress[book.id] = total > 0 ? (current / total) : 0.0;
            });
          }
        },
      );
      if (mounted) {
        setState(() {
          _downloadProgress.remove(book.id);
          _downloadedMap[book.id] = true;
        });
        AppSnackbar.success(
          context,
          'تم تحميل كتاب "${book.title}" بنجاح للقراءة بدون إنترنت',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _downloadProgress.remove(book.id));
        AppSnackbar.error(context, 'تعذر إكمال تحميل الكتاب: $e');
      }
    }
  }

  void _openShuruhSheet(ShamelaBook parentBook, List<ShamelaBook> shuruh) {
    HapticFeedback.selectionClick();
    ShamelaShuruhSheet.show(
      context: context,
      parentBook: parentBook,
      shuruh: shuruh,
      downloadedMap: _downloadedMap,
      downloadProgress: _downloadProgress,
      onOpenSharh: _openShamelaReader,
      onDownloadSharh: _downloadShamelaBook,
    );
  }

  void _showReadingProgressSheet() {
    IlmNavigationCoordinator.showReadingProgressSheet(
      context: context,
      progressById: _progressById,
      totalLibraryBooks: _totalLibraryBooksCount,
      bookCatalog: _bookCatalog,
      onOpenBook: _openBookFromTracker,
    );
  }

  void _openBookFromTracker(String bookId) {
    IlmNavigationCoordinator.openBookFromTracker(
      context: context,
      bookId: bookId,
      bookCatalog: _bookCatalog,
      progressById: _progressById,
      onOpenShamelaReader: _openShamelaReader,
      onNavigateToBook: _navigateToBook,
    );
  }

  void _showOfflineDownloadsHub() {
    OfflineDownloadsHubSheet.show(
      context: context,
      onOpenShamelaBook: _openShamelaReader,
      onOpenMutunBook: _navigateToBook,
      onRefresh: _loadData,
    );
  }

  void _toggleFavorite(String bookId) async {
    final book = _bookCatalog[bookId];
    if (book == null) return;

    final favItem = FavoriteItem(
      id: book.id,
      title: book.title,
      type: FavoriteType.book,
      subtitle: book.author,
    );

    final isFavNow = await FavoritesService().toggle(favItem);
    await _progressService?.setFavorite(bookId, isFavNow);

    setState(() {
      if (isFavNow) {
        _favoriteBookIds.add(bookId);
      } else {
        _favoriteBookIds.remove(bookId);
      }
      if (_progressById.containsKey(bookId)) {
        _progressById[bookId] = _progressById[bookId]!.copyWith(
          isFavorite: isFavNow,
        );
      }
    });

    if (mounted) {
      if (isFavNow) {
        AppSnackbar.success(
          context,
          'تمت إضافة "${book.title}" إلى المفضلة (قائمة المحفوظات)',
        );
      } else {
        AppSnackbar.info(context, 'تمت إزالة "${book.title}" من المفضلة');
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (_isLoading) return const IlmLoadingView();

    final showSearch = _activePillar != IlmPillar.quizzes;
    final isSearching = showSearch && _searchQuery.isNotEmpty;

    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            IlmHeader(
              dailyMicrocopy: _dailyMicrocopy,
              totalBooksCount: _totalLibraryBooksCount,
              completedBooksCount: _completedBooksCount,
              onStatsTap: _showReadingProgressSheet,
              onDownloadsTap: _showOfflineDownloadsHub,
            ),
            OfflineStatusBanner(
              onOpenDownloadsHub: _showOfflineDownloadsHub,
            ),
            const SizedBox(height: AppSpace.sm),
            IlmPillarBar(
              selectedPillar: _activePillar,
              onPillarChanged: (pillar) {
                setState(() {
                  _activePillar = pillar;
                  if (pillar == IlmPillar.quizzes && _searchQuery.isNotEmpty) {
                    _searchController.clear();
                    _searchQuery = '';
                  }
                });
              },
            ),
            if (showSearch) ...[
              const SizedBox(height: AppSpace.sm),
              IlmSearchBar(
                controller: _searchController,
                onSearchChanged: _onSearchChanged,
                onClear: _onClearSearch,
              ),
            ],
            const SizedBox(height: AppSpace.sm),
            Expanded(
              child: AppSectionSwitcher(
                sectionKey: ValueKey(
                  'ilm_${_activePillar.name}_${_selectedMutunLevel}_$isSearching',
                ),
                child: isSearching
                    ? _buildSearchResultsView()
                    : _buildPillarBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillarBody() {
    return switch (_activePillar) {
      IlmPillar.mutun => IlmMutunPillarView(
        allBooks: _allBooks,
        sortedLevels: _sortedLevels,
        progressById: _progressById,
        favoriteBookIds: _favoriteBookIds,
        bookCatalog: _bookCatalog,
        continueReadingBook: _continueReadingBook,
        recommendedFirstBook: _recommendedFirstBook,
        dailyGoal: _dailyGoal,
        pagesReadToday: _pagesReadToday,
        currentStreak: _currentStreak,
        selectedMutunLevel: _selectedMutunLevel,
        onSelectLevel: (lvl) => setState(() => _selectedMutunLevel = lvl),
        onNavigateToBook: _navigateToBook,
        onOpenBookId: _openBookFromTracker,
        onToggleFavorite: _toggleFavorite,
        onOpenQuizzes: () => setState(() => _activePillar = IlmPillar.quizzes),
      ),
      IlmPillar.library => IlmLibraryPillarView(
        downloadedMap: _downloadedMap,
        downloadProgress: _downloadProgress,
        onOpenBook: _openShamelaReader,
        onDownloadBook: _downloadShamelaBook,
        onOpenShuruh: _openShuruhSheet,
        onOpenQuiz: _openDisciplineQuiz,
      ),
      IlmPillar.quizzes => const IslamicQuizHubPage(
        key: ValueKey('ilm_quizzes_pillar'),
        showAppBar: false,
      ),
    };
  }

  Widget _buildSearchResultsView() {
    return IlmSearchResultsView(
      searchQuery: _searchQuery,
      allBooks: _allBooks,
      progressById: _progressById,
      favoriteBookIds: _favoriteBookIds,
      downloadedMap: _downloadedMap,
      downloadProgress: _downloadProgress,
      onClearSearch: _onClearSearch,
      onNavigateToBook: _navigateToBook,
      onToggleFavorite: _toggleFavorite,
      onOpenShamelaReader: _openShamelaReader,
      onOpenShuruhSheet: _openShuruhSheet,
      onDownloadBook: _downloadShamelaBook,
    );
  }
}
