import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../shared/widgets/location_pre_permission_sheet.dart';

import '../../../core/services/last_activity_service.dart';
import '../../../core/services/last_sharh_service.dart';
import '../../../core/services/progress_service.dart';
import '../../../core/services/prayer_time_service.dart';
import '../../../core/services/adhan_settings_service.dart';
import '../../../core/services/home_widget_service.dart';
import '../../../core/services/location_service.dart';
import '../../../shared/navigation/app_shell.dart';
import '../../../shared/navigation/fade_page_route.dart';

import '../data/home_continue_loader.dart';
import 'widgets/continue_learning_card.dart';
import 'widgets/home_header.dart';
import 'widgets/home_quick_actions.dart';
import 'widgets/home_quran_radio_card.dart';
import 'widgets/prayer_notification_banner.dart';

import '../../ilm/presentation/ilm_page.dart';
import '../../ilm/presentation/pages/book_view_page.dart';
import '../../ilm/presentation/pages/islamic_quiz_hub_page.dart';

import '../../prayer/data/models/prayer_models.dart';
import '../../prayer/presentation/qibla_page.dart';
import '../../prayer/presentation/prayer_page.dart';
import '../../prayer/presentation/location_settings_sheet.dart';
import '../../quran/presentation/quran_page.dart';
import '../../quran/presentation/quran_audio_downloads_page.dart';
import 'widgets/home_daily_ayah_dua_card.dart';
import 'widgets/home_daily_hadith_card.dart';
import 'widgets/home_hero_greeting_helper.dart';
import 'widgets/home_quran_audio_card.dart';
import '../../salaf_gems/presentation/widgets/home_salaf_gem_card.dart';
import '../../radio/presentation/widgets/quran_radio_sheet.dart';
import '../../../app/app.dart';
import '../../../app/theme/app_palette.dart';
import '../data/home_state_controller.dart';

class HomePage extends StatefulWidget {
  final bool isActive;
  final DateTime? currentTime;
  const HomePage({super.key, this.isActive = true, this.currentTime});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final LastActivityService _lastActivityService = LastActivityService();
  final LastSharhService _lastSharhService = LastSharhService();
  late final PrayerTimeService _prayerTimeService;

  final ProgressService _progressService = ProgressService();
  bool _isLoading = false;
  PrayerTimesDay? _prayerDay;
  Map<String, int> _iqamaOverrides = const {};
  bool _isNotificationDisabled = false;
  ContinueData? _continueData;

  // Emotional state controller
  late final HomeStateController _stateController;
  Timer? _stateRefreshTimer;
  Key _hadithKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LocationService.onLocationChanged.addListener(_onLocationChanged);
    ilmVisibilityService.addListener(_onIlmVisibilityChanged);
    _prayerTimeService = PrayerTimeService(
      now: widget.currentTime != null ? () => widget.currentTime! : null,
    );
    _stateController = HomeStateController(prayerService: _prayerTimeService);
    _prayerDay = _prayerTimeService.getCachedOrFallbackPrayerTimesDay();
    _loadAllData();

    // Refresh state and prayer times periodically in real runtime
    if (widget.currentTime == null) {
      _stateRefreshTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => _refreshPeriodicData(),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndPromptLocationIfNeeded();
    });
  }

  Future<void> _checkAndPromptLocationIfNeeded() async {
    if (!mounted || widget.currentTime != null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasPrompted = prefs.getBool('has_prompted_location_first_run') ?? false;
      final isManual = prefs.getBool('manual_location_enabled') ?? false;
      final isGpsVerified = prefs.getBool('last_is_verified_gps') ?? false;

      // If location is already configured, nothing to do
      if (isManual || isGpsVerified) return;

      // Check current OS permission
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
        if (isServiceEnabled) {
          await LocationService().refreshGpsLocation();
          if (mounted) _loadAllData(forceRefresh: true);
          return;
        }
      }

      // Only prompt once on initial app launch
      if (hasPrompted) return;
      await prefs.setBool('has_prompted_location_first_run', true);

      if (!mounted) return;

      final allow = await LocationPrePermissionSheet.show(
        context,
        onManualSelect: () {
          LocationSettingsSheet.show(
            context,
            onSaved: () {
              _loadAllData(forceRefresh: true);
            },
          );
        },
      );

      if (allow == true && mounted) {
        final req = await Geolocator.requestPermission();
        if (req == LocationPermission.whileInUse || req == LocationPermission.always) {
          await LocationService().refreshGpsLocation();
          if (mounted) _loadAllData(forceRefresh: true);
        } else if (mounted) {
          LocationSettingsSheet.show(
            context,
            onSaved: () {
              _loadAllData(forceRefresh: true);
            },
          );
        }
      }
    } catch (_) {
      // Defensive handling
    }
  }

  void _onLocationChanged() {
    if (!mounted) return;
    PrayerTimeService.clearCache();
    _loadAllData(forceRefresh: true);
  }

  void _onIlmVisibilityChanged() {
    if (!mounted) return;
    if (!ilmVisibilityService.isIlmHidden && _continueData == null) {
      _refreshStats();
    } else {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final palette = context.palette;
    precacheImage(AssetImage(palette.logoSymbol), context);
    precacheImage(AssetImage(palette.logoLockup), context);
  }

  Future<void> _loadAllData({bool forceRefresh = false}) async {
    try {
      final prayerFuture = _prayerTimeService
          .getPrayerTimesDay(forceRefresh: forceRefresh)
          .catchError((_) => _prayerTimeService.getCachedOrFallbackPrayerTimesDay());
      final continueFuture = ilmVisibilityService.isIlmHidden
          ? Future<ContinueData?>.value(null)
          : _loadContinueData().catchError((_) => null);
      final settingsFuture = AdhanSettingsService().getSettings();

      final prayerDay = await prayerFuture;
      final stateFuture = _stateController
          .initialize(preloadedPrayerDay: prayerDay)
          .catchError((_) {});

      final results = await Future.wait([
        continueFuture,
        settingsFuture,
        stateFuture,
      ]);

      final continueData = results[0] as ContinueData?;
      final settings = results[1] as AdhanSettings;

      if (!mounted) return;
      setState(() {
        _prayerDay = prayerDay;
        _continueData = continueData;
        _iqamaOverrides = settings.iqamaMinutesAfterAdhan;
        _isNotificationDisabled = !settings.enabled;
        _isLoading = false;
      });

      if (forceRefresh) {
        HomeWidgetService.invalidateCache();
        unawaited(
          HomeWidgetService.updateAllWidgets(prayerDay: prayerDay, force: true),
        );
      }
    } catch (_) {
      if (mounted && _isLoading) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshPeriodicData() async {
    _stateController.refresh();
    try {
      final dayFuture = _prayerTimeService.getPrayerTimesDay();
      final settingsFuture = AdhanSettingsService().getSettings();
      final day = await dayFuture;
      final settings = await settingsFuture;
      if (mounted) {
        setState(() {
          _prayerDay = day;
          _iqamaOverrides = settings.iqamaMinutesAfterAdhan;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadNotificationAndIqamaSettings() async {
    final settings = await AdhanSettingsService().getSettings();
    if (!mounted) return;
    setState(() {
      _iqamaOverrides = settings.iqamaMinutesAfterAdhan;
      _isNotificationDisabled = !settings.enabled;
    });
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _refreshStats();
      _refreshPeriodicData();
      _loadNotificationAndIqamaSettings();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPeriodicData();
      _loadNotificationAndIqamaSettings();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    LocationService.onLocationChanged.removeListener(_onLocationChanged);
    ilmVisibilityService.removeListener(_onIlmVisibilityChanged);
    _stateRefreshTimer?.cancel();
    super.dispose();
  }

  Future<ContinueData?> _loadContinueData() {
    return HomeContinueLoader.load(
      lastActivityService: _lastActivityService,
      lastSharhService: _lastSharhService,
      progressService: _progressService,
    );
  }

  Future<void> _continueLearning(
    BuildContext context,
    ContinueData data,
  ) async {
    final tabIndex = switch (data.tab) {
      LastActivityService.tabSharh => 1,
      LastActivityService.tabLessons => 2,
      _ => 0,
    };

    await _lastActivityService.setLastBook(data.book.id);
    await _lastActivityService.setLastTab(data.book.id, data.tab);

    if (!context.mounted) return;

    await Navigator.push(
      context,
      buildFadeRoute(
        page: BookViewPage(
          book: data.book,
          initialTabIndex: tabIndex,
          autoOpenSharhFile: data.tab == LastActivityService.tabSharh
              ? data.sharhFile
              : null,
          openLessonsOnStart: data.tab == LastActivityService.tabLessons,
        ),
      ),
    );
    if (!mounted) return;
    _refreshStats();
  }

  void _refreshStats() async {
    final data = await _loadContinueData();
    if (mounted) {
      setState(() {
        _continueData = data;
      });
    }
  }

  Future<void> _handlePullRefresh() async {
    setState(() {
      _hadithKey = UniqueKey();
    });
    await _loadAllData();
  }

  @override
  Widget build(BuildContext context) {
    final ilmHidden = ilmVisibilityService.isIlmHidden;
    return Scaffold(
      backgroundColor: context.palette.bg,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _handlePullRefresh,
          child: CustomScrollView(
            physics: const ClampingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
                  // App bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpace.xl,
                        AppSpace.sm,
                        AppSpace.xl,
                        AppSpace.xs,
                      ),
                      child: HomeHeader(
                        city: _prayerDay?.city ?? 'مكة المكرمة',
                        greeting: HomeHeroGreetingHelper.getGreeting(_effectiveNow),
                        greetingSubtitle: HomeHeroGreetingHelper.getGreetingSubtitle(_effectiveNow),
                        currentDate: widget.currentTime,
                        onLocationTap: () => _openLocationSettings(context),
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpace.sm),
                  ),

                  // Hero card (Prayer Time) — Module 1
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.xl,
                      ),
                      child: _buildHeroGreetingCard(),
                    ),
                  ),

                  if (_isNotificationDisabled) ...[
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppSpace.md),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.xl,
                        ),
                        child: PrayerNotificationBanner(
                          onEnabled: () {
                            _loadNotificationAndIqamaSettings();
                          },
                        ),
                      ),
                    ),
                  ],

                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpace.lg),
                  ),

                  if (!ilmHidden)
                    ...HomeHeroGreetingHelper.buildLearningSlivers(
                      context: context,
                      presenceListenable: _stateController,
                      presenceBuilder: _buildPresenceMessage,
                      isLoading: _isLoading,
                      data: _continueData,
                      onOpenIlm: () => _openIlm(context),
                      onContinue: (d) => _continueLearning(context, d),
                    ),

                  // Quick actions (أبواب الخير) — Module 4
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.xl,
                      ),
                      child: HomeQuickActions(
                        onOpenQuran: () => _openQuran(context),
                        onOpenIlm: () => _openIlm(context),
                        onOpenQuizzes: () => _openQuizzes(context),
                        onOpenAdhkar: () => _openAdhkar(context),
                        onOpenQibla: () => _openQibla(context),
                        showIlmActions: !ilmHidden,
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpace.xl),
                  ),

                  // Below-the-fold: Daily Graded Hadith & Prophetic Remembrances
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.xl,
                      ),
                      child: HomeDailyHadithCard(key: _hadithKey),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpace.xl),
                  ),

                  if (!ilmHidden) ...[
                    // Durar Al-Salaf (درر السلف والآثار)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.xl,
                        ),
                        child: HomeSalafGemCard(),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppSpace.xl),
                    ),
                  ],

                  // Below-the-fold: Daily Ayah / Short Du'a (Compact)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.xl,
                      ),
                      child: HomeDailyAyahDuaCard(),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpace.xl),
                  ),

                  // Quran Recitations & Offline Downloads (تلاوات القرآن الكريم)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.xl),
                      child: HomeQuranAudioCard(
                        onTap: () => Navigator.push(context, buildFadeRoute(page: const QuranAudioDownloadsPage())),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: AppSpace.md)),

                  // Live Quran Radio Card (إذاعة القرآن الكريم)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.xl),
                      child: HomeQuranRadioCard(onTap: () => QuranRadioSheet.show(context)),
                    ),
                  ),

                  // Bottom clearance ensuring the radio card scrolls cleanly above the floating nav bar
                  SliverToBoxAdapter(
                    child: SizedBox(height: AppSize.navClearance(context)),
                  ),
                ],
              ),
            ),
          ),
        );
      }

  void _openIlm(BuildContext context) {
    if (ilmVisibilityService.isIlmHidden) return;
    _stateController.recordLearningContinued();
    final handled = AppShell.switchToTab(context, 2);
    if (!handled) {
      Navigator.push(context, buildFadeRoute(page: const IlmPage()));
    }
  }

  void _openQuizzes(BuildContext context) {
    if (ilmVisibilityService.isIlmHidden) return;
    Navigator.push(
      context,
      buildFadeRoute(page: const IslamicQuizHubPage(showAppBar: true)),
    );
  }

  void _openQuran(BuildContext context) {
    _stateController.recordQuranOpened();
    Navigator.push(context, buildFadeRoute(page: const QuranPage()));
  }


  void _openQibla(BuildContext context) {
    Navigator.push(context, buildFadeRoute(page: const QiblaPage()));
  }

  void _openAdhkar(BuildContext context) {
    AppShell.switchToTab(context, 3);
  }

  void _openLocationSettings(BuildContext context) {
    LocationSettingsSheet.show(
      context,
      onSaved: () {
        LocationService.clearCache();
        PrayerTimeService.clearCache();
        _loadAllData(forceRefresh: true);
      },
    );
  }

  void _openPrayerDetails(BuildContext context) {
    final handled = AppShell.switchToTab(context, 1);
    if (!handled) {
      Navigator.push(context, buildFadeRoute(page: const PrayerPage()));
    }
  }

  DateTime get _effectiveNow => widget.currentTime ?? DateTime.now();

  Widget _buildHeroGreetingCard() {
    return HomeHeroGreetingHelper.buildHeroGreetingCard(
      context: context,
      effectiveNow: _effectiveNow,
      prayerDay: _prayerDay,
      iqamaOverrides: _iqamaOverrides,
      onTap: () => _openPrayerDetails(context),
      currentTime: widget.currentTime,
    );
  }

  /// Personal presence acknowledgment using emotional state
  Widget _buildPresenceMessage(BuildContext context) {
    final message = _stateController.getPresenceMessage();

    // Silent presence for userAbsent state (no guilt)
    if (message == null) {
      return const SizedBox.shrink();
    }

    return Text(
      message,
      style: context.text.caption.copyWith(
        color: context.palette.textSubtle,
      ),
    );
  }


}
