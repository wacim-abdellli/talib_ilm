import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/navigation/post_route_transition_runner.dart';
import '../../../../shared/widgets/app_snackbar.dart';
import '../../data/models/quran_index_search_helper.dart';
import '../../data/models/quran_reader_index.dart';
import '../../data/services/bookmark_service.dart';
import '../../data/services/mushaf_session_tracker.dart';
import '../../data/services/quran_audio_service.dart';
import '../../data/services/quran_reader_preferences.dart';
import '../../data/services/quran_tafsir_service.dart';
import 'ayah_action_menu_sheet.dart';
import 'mushaf_reader_overlays.dart';

/// Authentic King Fahd Complex 604-Page Medina Mushaf Reader
///
/// Features:
/// - 604 authentic Medina Mushaf pages with Uthmani Tajweed rendering ([MushafSinglePage])
/// - Floating / Docked Mini Audio Player with Surah & Ayah controls
/// - Hold/Long-press interactive Quick Action Menu (Tafsir, Meanings, Repeat, Bookmark, etc.)
/// - Auto-saved last read position (debounced)
/// - Keep screen awake via WakelockPlus
class MushafPageViewer extends StatefulWidget {
  final int? initialPage;
  final int? initialSurah;
  final int? initialAyah;
  final String? khatmahPlanId;
  final DateTime Function()? clock;

  const MushafPageViewer({
    super.key,
    this.initialPage,
    this.initialSurah,
    this.initialAyah,
    this.khatmahPlanId,
    this.clock,
  });

  @override
  State<MushafPageViewer> createState() => _MushafPageViewerState();
}

class _MushafPageViewerState extends State<MushafPageViewer>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late final PageController _pageController;
  final QuranAudioService _audioService = QuranAudioService();
  int _currentPage = 1;
  int _currentSurah = 1;
  int _currentAyah = 1;
  late final MushafSessionTracker _sessionTracker;

  int? _selectedSurah;
  int? _selectedAyah;
  int? _lastReadSurah;
  int? _lastReadAyah;
  int? _lastReadPage;

  double _lastReadOpacity = 0.0;
  double _targetedAyahOpacity = 0.0;
  Timer? _lastReadFadeTimer;
  Timer? _targetedAyahTimer;
  late final AnimationController _lastReadFadeController;
  late final AnimationController _targetedAyahFadeController;
  Set<String> _bookmarkedAyahs = {};

  late final ValueNotifier<QuranPosition> _positionNotifier;
  Timer? _preloadDebounceTimer;

  MushafThemeMode _themeMode = MushafThemeMode.sepia;
  bool _isTajweedEnabled = true;
  bool _keepScreenAwake = true;
  bool _showOverlays = true;
  TafsirScholar _defaultTafsir = TafsirScholar.muyassar;
  final _transitionRunner = PostRouteTransitionRunner();
  bool _postTransitionReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _lastReadFadeController = AnimationController(
      vsync: this,
      duration: AppMotion.slow,
    )..addListener(() {
        if (mounted) {
          setState(() {
            _lastReadOpacity = _lastReadFadeController.value;
          });
        }
      });

    _targetedAyahFadeController = AnimationController(
      vsync: this,
      duration: AppMotion.slow,
    )..addListener(() {
        if (mounted) {
          setState(() {
            _targetedAyahOpacity = _targetedAyahFadeController.value;
            if (_targetedAyahOpacity <= 0.01) {
              _selectedSurah = null;
              _selectedAyah = null;
            }
          });
        }
      });

    final entry = QuranIndexSearchHelper.resolveViewerEntryCoordinates(
      initialPage: widget.initialPage,
      initialSurah: widget.initialSurah,
      initialAyah: widget.initialAyah,
    );
    _currentPage = entry.page;
    _currentSurah = entry.surah;
    _currentAyah = entry.ayah;

    if (widget.initialAyah != null && widget.initialSurah != null) {
      _selectedSurah = widget.initialSurah;
      _selectedAyah = widget.initialAyah;
      _triggerTargetedAyahHighlight();
    }

    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    final isAppResumed =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    _sessionTracker = MushafSessionTracker(
      initialPage: _currentPage,
      initialSurah: _currentSurah,
      initialAyah: _currentAyah,
      isAppResumed: isAppResumed,
      khatmahPlanId: widget.khatmahPlanId,
      clock: widget.clock,
    );
    _pageController = PageController(initialPage: _currentPage - 1);
    _positionNotifier = ValueNotifier(
      QuranPosition(
        surah: _currentSurah,
        ayah: _currentAyah,
        page: _currentPage,
        juz: quran.getJuzNumber(_currentSurah, _currentAyah),
      ),
    );

    _loadSavedSettings();
    _reloadLastReadAndBookmarks();
    _audioService.errorNotifier.addListener(_onAudioError);
    _audioService.activeAyahNotifier.addListener(_onAudioAyahChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _transitionRunner.attach(context, _activatePostTransition);
  }

  void _activatePostTransition() {
    if (!mounted || _postTransitionReady) return;
    setState(() => _postTransitionReady = true);
    _applyWakelock(_keepScreenAwake);
    QcfFontLoader.preloadPages(
      _currentPage,
      radius: 2,
      isTajweed: _isTajweedEnabled,
      isDark: _themeMode == MushafThemeMode.dark,
    );
  }

  void _syncPosition({bool updateTracker = true}) {
    _positionNotifier.value = QuranPosition(
      surah: _currentSurah,
      ayah: _currentAyah,
      page: _currentPage,
      juz: quran.getJuzNumber(_currentSurah, _currentAyah),
    );
    if (updateTracker) {
      _sessionTracker.updateActivePosition(
        surah: _currentSurah,
        ayah: _currentAyah,
        page: _currentPage,
      );
    }
  }

  void _onAudioAyahChanged() {
    if (_audioService.isFullSurahModeNotifier.value ||
        _audioService.isDownloadedQueueOnly) {
      return;
    }
    final surah = _audioService.activeSurahNotifier.value;
    final ayah = _audioService.activeAyahNotifier.value;
    if (surah == null || ayah == null || !mounted) return;

    final targetPage = quran.getPageNumber(surah, ayah);
    if (targetPage != _currentPage) {
      _jumpToPage(targetPage);
    }
    _currentSurah = surah;
    _currentAyah = ayah;
    _syncPosition();
  }

  void _onAudioError() {
    final err = _audioService.errorNotifier.value;
    if (err != null && mounted) {
      AppSnackbar.error(context, err.message);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lastReadFadeTimer?.cancel();
    _targetedAyahTimer?.cancel();
    _lastReadFadeController.dispose();
    _targetedAyahFadeController.dispose();
    unawaited(
      _sessionTracker.dispose(
        currentSurah: _currentSurah,
        currentAyah: _currentAyah,
      ),
    );
    _audioService.activeAyahNotifier.removeListener(_onAudioAyahChanged);
    _audioService.errorNotifier.removeListener(_onAudioError);
    _transitionRunner.dispose();
    _preloadDebounceTimer?.cancel();
    QcfFontLoader.cancelPreload();

    _positionNotifier.dispose();
    _pageController.dispose();
    if (_keepScreenAwake) {
      WakelockPlus.disable();
    }
    super.dispose();
  }

  void _triggerLastReadHighlight() {
    _lastReadFadeTimer?.cancel();
    _lastReadFadeController.stop();
    _lastReadFadeController.value = 1.0;
    if (mounted) {
      setState(() {
        _lastReadOpacity = 1.0;
      });
    }
    _lastReadFadeTimer = Timer(AppMotion.oneSecond, () {
      if (mounted) {
        _lastReadFadeController.reverse(from: 1.0);
      }
    });
  }

  void _triggerTargetedAyahHighlight() {
    _targetedAyahTimer?.cancel();
    _targetedAyahFadeController.stop();
    _targetedAyahFadeController.value = 1.0;
    if (mounted) {
      setState(() {
        _targetedAyahOpacity = 1.0;
      });
    }
    _targetedAyahTimer = Timer(AppMotion.oneSecond, () {
      if (mounted) {
        _targetedAyahFadeController.reverse(from: 1.0);
      }
    });
  }

  Future<void> _loadSavedSettings() async {
    final snapshot = await QuranReaderPreferences.load();

    if (!mounted) return;
    final settingsChanged =
        _isTajweedEnabled != snapshot.isTajweedEnabled ||
        _themeMode != snapshot.themeMode ||
        _keepScreenAwake != snapshot.keepScreenAwake ||
        _defaultTafsir != snapshot.defaultTafsir;
    if (settingsChanged) {
      setState(() {
        _isTajweedEnabled = snapshot.isTajweedEnabled;
        _themeMode = snapshot.themeMode;
        _keepScreenAwake = snapshot.keepScreenAwake;
        _defaultTafsir = snapshot.defaultTafsir;
      });
    }

    if (!_audioService.isPlayingNotifier.value &&
        _audioService.activeSurahNotifier.value == null) {
      _audioService.setSelectedReciter(snapshot.reciter);
    }
    if (_postTransitionReady) _applyWakelock(snapshot.keepScreenAwake);
  }

  Future<void> _reloadLastReadAndBookmarks() async {
    // hasSavedLastRead and getBookmarks are independent — fire both at once.
    final hasSavedFuture = BookmarkService.hasSavedLastRead();
    final bookmarksFuture = BookmarkService.getBookmarks();
    final hasSaved = await hasSavedFuture;
    final lastRead = hasSaved ? await BookmarkService.getLastRead() : null;
    final bookmarks = await bookmarksFuture;
    if (!mounted) return;
    final adoptFasila =
        widget.initialSurah == null &&
        widget.initialAyah == null &&
        lastRead?.page == _currentPage &&
        lastRead?.ayah != null;
    setState(() {
      _lastReadSurah = lastRead?.surah;
      _lastReadAyah = lastRead?.ayah;
      _lastReadPage = lastRead?.page;
      _bookmarkedAyahs = bookmarks.map((b) => '${b.surah}:${b.ayah}').toSet();
      if (adoptFasila) {
        _currentSurah = _lastReadSurah!;
        _currentAyah = _lastReadAyah!;
      }
    });
    if (adoptFasila) {
      _syncPosition();
    }

    if (_lastReadPage == _currentPage &&
        _lastReadAyah != null &&
        widget.initialAyah == null) {
      _triggerLastReadHighlight();
    }
  }

  Future<void> _applyWakelock(bool enable) async {
    try {
      if (enable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  Future<void> _saveSettings() async {
    await Future.wait([
      QuranReaderPreferences.saveTajweedEnabled(_isTajweedEnabled),
      QuranReaderPreferences.saveThemeMode(_themeMode),
      QuranReaderPreferences.saveKeepScreenAwake(_keepScreenAwake),
    ]);
  }

  void _onPageChanged(int page) {
    _lastReadFadeTimer?.cancel();
    _lastReadFadeController.stop();
    _lastReadOpacity = 0.0;

    _targetedAyahTimer?.cancel();
    _targetedAyahFadeController.stop();
    _targetedAyahOpacity = 0.0;
    _selectedSurah = null;
    _selectedAyah = null;

    _currentPage = page;
    final pageData = quran.getPageData(page);
    if (pageData.isNotEmpty) {
      if (_lastReadPage == page &&
          _lastReadAyah != null &&
          _lastReadSurah != null) {
        _currentSurah = _lastReadSurah!;
        _currentAyah = _lastReadAyah!;
        _triggerLastReadHighlight();
      } else {
        _currentSurah = pageData.first['surah'] as int;
        _currentAyah = pageData.first['start'] as int;
      }
    }
    _sessionTracker.onPageChanged(
      page,
      surah: _currentSurah,
      ayah: _currentAyah,
    );
    _syncPosition(updateTracker: false);
    _preloadDebounceTimer?.cancel();
    _preloadDebounceTimer = Timer(AppMotion.searchDebounce, () {
      QcfFontLoader.preloadPages(
        page,
        radius: 2,
        isTajweed: _isTajweedEnabled,
        isDark: _themeMode == MushafThemeMode.dark,
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    unawaited(
      _sessionTracker.onLifecycleChanged(
        isResumed: resumed,
        currentSurah: _currentSurah,
        currentAyah: _currentAyah,
      ),
    );
  }

  void _pausePageTracking() => _sessionTracker.pausePageCover();

  void _resumePageTracking() => _sessionTracker.resumePageCover();

  void _jumpToPage(int page) {
    QcfFontLoader.ensureVariantLoaded(page, isTajweed: _isTajweedEnabled, isDark: _themeMode == MushafThemeMode.dark);
    _onPageChanged(page);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(page - 1);
    }
  }

  void _jumpToAyah(int surah, int ayah) {
    final targetPage = quran.getPageNumber(surah, ayah);
    _jumpToPage(targetPage);
    setState(() {
      _currentSurah = surah;
      _currentAyah = ayah;
      _selectedSurah = surah;
      _selectedAyah = ayah;
    });
    _syncPosition();
    _triggerTargetedAyahHighlight();
  }

  void _toggleOverlays() {
    setState(() => _showOverlays = !_showOverlays);
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = switch (_themeMode) {
        MushafThemeMode.dark => MushafThemeMode.sepia,
        MushafThemeMode.sepia => MushafThemeMode.dark,
        MushafThemeMode.white => MushafThemeMode.dark,
      };
    });
    _saveSettings();
  }

  Future<void> _openSettings() async {
    HapticFeedback.lightImpact();
    _pausePageTracking();
    try {
      await openMushafViewerSettingsSheet(
        context: context,
        currentTheme: _themeMode,
        isTajweedEnabled: _isTajweedEnabled,
        keepScreenAwake: _keepScreenAwake,
        audioService: _audioService,
        selectedTafsir: _defaultTafsir,
        onThemeChanged: (mode) {
          setState(() => _themeMode = mode);
          _saveSettings();
        },
        onTajweedChanged: (val) {
          setState(() => _isTajweedEnabled = val);
          _saveSettings();
        },
        onKeepScreenAwakeChanged: (val) {
          setState(() => _keepScreenAwake = val);
          _applyWakelock(val);
          _saveSettings();
        },
        onTafsirChanged: (scholar) {
          setState(() => _defaultTafsir = scholar);
          QuranReaderPreferences.saveTafsirScholar(scholar);
        },
      );
    } finally {
      _resumePageTracking();
    }
  }

  Future<void> _handleAyahLongPress(int surah, int ayah) async {
    HapticFeedback.mediumImpact();
    setState(() {
      _currentSurah = surah;
      _currentAyah = ayah;
      _selectedSurah = surah;
      _selectedAyah = ayah;
    });
    _syncPosition();

    _pausePageTracking();
    try {
      await AyahActionMenuSheet.show(
        context,
        surahNumber: surah,
        ayahNumber: ayah,
        audioService: _audioService,
        defaultTafsir: _defaultTafsir,
        onBookmarkChanged: _reloadLastReadAndBookmarks,
        onNavigateToVerse: _jumpToAyah,
      );
    } finally {
      _resumePageTracking();
      if (mounted) {
        setState(() {
          _selectedSurah = null;
          _selectedAyah = null;
        });
      }
    }
  }

  Future<void> _handleWordTap(
    int surah,
    int ayah,
    int wordIndex,
    String word,
  ) async {
    // When overlays are hidden (pure reading immersion), single tap toggles
    // overlays on seamlessly without popping up modal sheets.
    if (!_showOverlays) {
      _toggleOverlays();
      return;
    }

    HapticFeedback.selectionClick();
    _pausePageTracking();
    try {
      await openMushafWordAnalysisSheet(
        context: context,
        surahNumber: surah,
        ayahNumber: ayah,
        wordIndex: wordIndex,
        word: word,
        isMounted: () => mounted,
      );
    } finally {
      _resumePageTracking();
    }
  }

  Color _getBackgroundColor() => MushafColors.bgFor(_themeMode);

  @override
  Widget build(BuildContext context) {
    final bgColor = _getBackgroundColor();

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          unawaited(
            _sessionTracker.commitOnExit(
              currentSurah: _currentSurah,
              currentAyah: _currentAyah,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: MushafViewerOverlayStack(
            showOverlays: _showOverlays,
            positionNotifier: _positionNotifier,
            themeMode: _themeMode,
            audioService: _audioService,
            onJumpToPage: _jumpToPage,
            onOpenSettings: _openSettings,
            onToggleTheme: _toggleTheme,
            onToggleOverlays: _toggleOverlays,
            child: MushafPageScrollView(
              controller: _pageController,
              audioService: _audioService,
              themeMode: _themeMode,
              isTajweedEnabled: _isTajweedEnabled,
              selectedSurah: _selectedSurah,
              selectedAyah: _selectedAyah,
              targetedAyahOpacity: _targetedAyahOpacity,
              lastReadSurah: _lastReadSurah,
              lastReadAyah: _lastReadAyah,
              lastReadOpacity: _lastReadOpacity,
              bookmarkedAyahs: _bookmarkedAyahs,
              allowImplicitScrolling: _postTransitionReady,
              onPageChanged: _onPageChanged,
              onToggleOverlays: _toggleOverlays,
              onWordTap: _handleWordTap,
              onAyahLongPress: _handleAyahLongPress,
            ),
          ),
        ),
      ),
    );
  }
}
