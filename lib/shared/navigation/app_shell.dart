import 'dart:async';
import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/constants/app_strings.dart';
import '../../app/theme/app_palette.dart';
import '../../core/services/fasting_reminder_service.dart';
import '../../core/services/flip_to_stop_service.dart';
import '../../core/services/foreground_prayer_service.dart';
import '../../core/services/home_widget_service.dart';
import '../../core/services/notification_router.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/prayer_schedule_service.dart';
import '../../features/adhkar/presentation/after_prayer_athkar_page.dart';
import '../../features/ilm/data/services/quiz_dump_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/icon_badge.dart';
import '../../shared/widgets/nav_bar.dart';
import '../../shared/widgets/notification_onboarding_dialog.dart';


import '../../features/home/presentation/home_page.dart';
import '../../features/prayer/presentation/prayer_page.dart';
import '../../features/adhkar/presentation/adhkar_page.dart';
import '../../features/ilm/presentation/ilm_page.dart';
import '../../features/ilm/presentation/widgets/book_audio_mini_player.dart';
import '../../features/more/presentation/more_page.dart';
import 'fade_page_route.dart';
import 'post_route_transition_runner.dart';

enum AppShellTab {
  home,
  prayer,
  ilm,
  adhkar,
  more,
}

class AppShell extends StatefulWidget {
  final int initialIndex;

  const AppShell({
    super.key,
    this.initialIndex = 0,
  });

  static _AppShellState? _activeState;

  /// Checks if AppShell is mounted and ready to receive navigation actions
  static bool get isAppShellReady =>
      _activeState != null && _activeState!.mounted;

  /// Returns the currently active tab index, or null if AppShell is not mounted.
  static int? get currentTabIndex => _activeState?._currentIndex;

  /// Allows switching tab using strongly-typed [AppShellTab] destination
  static bool switchTo(BuildContext? context, AppShellTab tab) =>
      switchToTab(context, tab.index);

  /// Allows any descendant page or external service to cleanly switch bottom navigation tab
  static bool switchToTab(BuildContext? context, int index) {
    if (context != null) {
      final state = context.findAncestorStateOfType<_AppShellState>();
      if (state != null) {
        state.selectTab(index);
        return true;
      }
    }
    if (_activeState != null && _activeState!.mounted) {
      _activeState!.selectTab(index);
      return true;
    }
    return false;
  }

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  late int _currentIndex;
  final Set<int> _loadedTabs = <int>{};
  Timer? _prewarmDelayTimer;
  Timer? _prewarmTimer;
  Timer? _startupDeferTimer;
  final PostRouteTransitionRunner _transitionRunner =
      PostRouteTransitionRunner();

  @override
  void initState() {
    super.initState();
    AppShell._activeState = this;
    WidgetsBinding.instance.addObserver(this);
    themeService.addListener(_onThemeChanged);
    ilmVisibilityService.addListener(_onIlmVisibilityChanged);
    _currentIndex = widget.initialIndex.clamp(0, 4);
    if (ilmVisibilityService.isIlmHidden &&
        _currentIndex == AppShellTab.ilm.index) {
      _currentIndex = AppShellTab.home.index;
    }
    _loadedTabs.add(_currentIndex);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _transitionRunner.attach(context, _activatePostTransitionStartup);
  }

  void _activatePostTransitionStartup() {
    if (!mounted) return;
    unawaited(_initPrayerNotifications());
    NotificationOnboardingDialog.checkAndShow(context);
    NotificationRouter.consumePendingPayload(context);
    _scheduleIdleTabPrewarm();
  }

  /// Waits for the first 2 seconds of interactive Home scrolling before
  /// gently inflating inactive tabs one at a time in the background.
  void _scheduleIdleTabPrewarm() {
    _prewarmDelayTimer?.cancel();
    _prewarmTimer?.cancel();
    _prewarmDelayTimer = Timer(AppMotion.twoSeconds, () {
      if (!mounted) return;
      _prewarmTimer = Timer.periodic(AppMotion.debounce, (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        for (int i = 0; i < 5; i++) {
          if (i == AppShellTab.ilm.index && ilmVisibilityService.isIlmHidden) {
            continue;
          }
          if (!_loadedTabs.contains(i)) {
            setState(() {
              _loadedTabs.add(i);
            });
            return;
          }
        }
        timer.cancel();
      });
    });
  }

  void _onThemeChanged() {
    HomeWidgetService.invalidateCache();
    unawaited(HomeWidgetService.updateAllWidgets(force: true));
  }

  void _onIlmVisibilityChanged() {
    if (!mounted) return;
    setState(() {
      if (ilmVisibilityService.isIlmHidden) {
        _loadedTabs.remove(AppShellTab.ilm.index);
        if (_currentIndex == AppShellTab.ilm.index) {
          _currentIndex = AppShellTab.home.index;
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshPrayerScheduleBeforePolling());
      unawaited(HomeWidgetService.updateAllWidgets(force: true));
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.inactive) {
      ForegroundPrayerService().pausePolling();
      unawaited(HomeWidgetService.updateAllWidgets(force: true));
    }
  }

  Future<void> _initPrayerNotifications() async {
    try {
      final notif = NotificationService();
      await notif.init();
      await notif.requestPermissions();
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey('adhan_enabled')) {
        await prefs.setBool('adhan_enabled', true);
      }
      _startForegroundIfAppIsActive();
      // Defer heavy multi-day alarm scheduling, widget snapshotting, and quiz dump loading
      // past the first 2 seconds so app entry & immediate scrolling remain 100% smooth.
      _startupDeferTimer?.cancel();
      _startupDeferTimer = Timer(AppMotion.twoSeconds, () {
        if (!mounted) return;
        unawaited(_runDeferredStartupHousekeeping(notif));
      });
    } catch (e) {
      debugPrint('AppShell prayer notifications init error: $e');
      _startForegroundIfAppIsActive();
    }
  }

  Future<void> _runDeferredStartupHousekeeping(NotificationService notif) async {
    try {
      await PrayerScheduleService().refreshSchedulesIfNeeded();
      unawaited(HomeWidgetService.updateAllWidgets());
      unawaited(FastingReminderService(notificationService: notif).syncSchedules());
      if (!ilmVisibilityService.isIlmHidden) {
        unawaited(QuizDumpService.instance.loadDump());
      }
      await FlipToStopService().init();
    } catch (e) {
      debugPrint('AppShell deferred startup housekeeping notice: $e');
    }
  }

  Future<void> _refreshPrayerScheduleBeforePolling() async {
    try {
      await PrayerScheduleService().refreshSchedulesIfNeeded();
      unawaited(FastingReminderService().syncSchedules());
    } catch (e) {
      debugPrint('Prayer schedule refresh on resume failed: $e');
    } finally {
      _startForegroundIfAppIsActive();
    }
  }

  void _startForegroundIfAppIsActive() {
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (mounted &&
        (lifecycleState == null ||
            lifecycleState == AppLifecycleState.resumed)) {
      ForegroundPrayerService().start();
    }
  }

  @override
  void dispose() {
    _transitionRunner.dispose();
    _prewarmDelayTimer?.cancel();
    _prewarmTimer?.cancel();
    _startupDeferTimer?.cancel();
    if (AppShell._activeState == this) {
      AppShell._activeState = null;
    }
    themeService.removeListener(_onThemeChanged);
    ilmVisibilityService.removeListener(_onIlmVisibilityChanged);
    WidgetsBinding.instance.removeObserver(this);
    ForegroundPrayerService().stop();
    FlipToStopService().dispose();
    super.dispose();
  }

  void selectTab(int index) {
    final clamped = index.clamp(0, 4);
    if (ilmVisibilityService.isIlmHidden && clamped == AppShellTab.ilm.index) {
      return;
    }
    if (_currentIndex != clamped && mounted) {
      setState(() {
        _currentIndex = clamped;
        _loadedTabs.add(clamped);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIlmHidden = ilmVisibilityService.isIlmHidden;
    final visibleTabs = [
      AppShellTab.home,
      AppShellTab.prayer,
      if (!isIlmHidden) AppShellTab.ilm,
      AppShellTab.adhkar,
      AppShellTab.more,
    ];
    final navItems = [
      for (final tab in visibleTabs)
        switch (tab) {
          AppShellTab.home => const NavBarItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: AppStrings.navHome,
            ),
          AppShellTab.prayer => const NavBarItem(
              icon: Icons.mosque_outlined,
              activeIcon: Icons.mosque_rounded,
              label: AppStrings.navPrayer,
            ),
          AppShellTab.ilm => const NavBarItem(
              icon: Icons.auto_stories_outlined,
              activeIcon: Icons.auto_stories_rounded,
              label: 'العلم',
            ),
          AppShellTab.adhkar => const NavBarItem(
              icon: Icons.spa_outlined,
              activeIcon: Icons.spa_rounded,
              label: 'الأذكار',
            ),
          AppShellTab.more => const NavBarItem(
              icon: Icons.grid_view_outlined,
              activeIcon: Icons.grid_view_rounded,
              label: 'المزيد',
            ),
        },
    ];
    final visualIndex = visibleTabs
        .indexOf(AppShellTab.values[_currentIndex])
        .clamp(0, visibleTabs.length - 1);

    final pages = [
      _loadedTabs.contains(0)
          ? TickerMode(
              enabled: _currentIndex == 0,
              child: HomePage(isActive: _currentIndex == 0),
            )
          : const SizedBox.shrink(),
      _loadedTabs.contains(1)
          ? TickerMode(
              enabled: _currentIndex == 1,
              child: const PrayerPage(),
            )
          : const SizedBox.shrink(),
      (!isIlmHidden && _loadedTabs.contains(2))
          ? TickerMode(
              enabled: _currentIndex == 2,
              child: const IlmPage(),
            )
          : const SizedBox.shrink(),
      _loadedTabs.contains(3)
          ? TickerMode(
              enabled: _currentIndex == 3,
              child: const AdhkarPage(),
            )
          : const SizedBox.shrink(),
      _loadedTabs.contains(4)
          ? TickerMode(
              enabled: _currentIndex == 4,
              child: const MorePage(),
            )
          : const SizedBox.shrink(),
    ];

    return AppNavBarScope(
      hasNavBar: true,
      child: Scaffold(
        extendBody: true,
        body: Stack(
          children: [
            AnimatedIndexedStack(
              index: _currentIndex,
              children: pages,
            ),
            SafeArea(
            child: ValueListenableBuilder<ActivePrayerAlert?>(
              valueListenable: ForegroundPrayerService().activeAlert,
              builder: (context, alert, _) {
                if (alert == null) return const SizedBox.shrink();
                return _buildPrayerAlertBanner(context, alert);
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isIlmHidden) const BookAudioMiniPlayer(),
              NavBar(
                currentIndex: visualIndex,
                onTap: (idx) => selectTab(visibleTabs[idx].index),
                items: navItems,
              ),
            ],
          ),
        ),
      );
    }

  Widget _buildPrayerAlertBanner(
    BuildContext context,
    ActivePrayerAlert alert,
  ) {
    final palette = context.palette;
    final textTheme = context.text;

    return Padding(
      padding: const EdgeInsetsDirectional.all(AppSpace.md),
      child: Material(
        color: palette.surfaceRaised,
        elevation: 8,
        borderRadius: AppRadius.lgRadius,
        child: Container(
          padding: const EdgeInsetsDirectional.all(AppSpace.md),
          decoration: BoxDecoration(
            color: palette.surfaceRaised,
            borderRadius: AppRadius.lgRadius,
            border: Border.all(
              color: palette.gold,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const IconBadge(icon: Icons.mosque_rounded),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'حان الآن وقت صلاة ${alert.prayerName}',
                          style: textTheme.titleSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: palette.text,
                          ),
                        ),
                        Text(
                          alert.prayerName.contains('فجر')
                              ? 'الصلاة خير من النوم.. حي على الصلاة'
                              : 'حي على الصلاة.. حي على الفلاح',
                          style: textTheme.caption.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'إغلاق التنبيه',
                    color: palette.textMuted,
                    onPressed: () => ForegroundPrayerService().dismissAlert(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton.outline(
                    label: 'إيقاف الأذان',
                    size: AppButtonSize.sm,
                    icon: Icons.volume_off_rounded,
                    onPressed: () => ForegroundPrayerService().dismissAlert(),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  AppButton(
                    label: 'أذكار الصلاة',
                    size: AppButtonSize.sm,
                    icon: Icons.menu_book_rounded,
                    onPressed: () {
                      ForegroundPrayerService().dismissAlert();
                      Navigator.push(
                        context,
                        buildFadeRoute(
                          page: AfterPrayerAthkarPage(
                            prayerName: alert.prayerName,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fast, smooth transitions between persistent stacked pages preserving state
class AnimatedIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final Duration duration;

  const AnimatedIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = AppMotion.sectionSwitch,
  });

  @override
  State<AnimatedIndexedStack> createState() => _AnimatedIndexedStackState();
}

class _AnimatedIndexedStackState extends State<AnimatedIndexedStack>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late int _currentIndex;
  double _slideDirection = 1.0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _buildAnimations();
    _controller.value = 1.0;
  }

  void _buildAnimations() {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.easeOut,
    );
    _fadeAnimation = Tween<double>(begin: 0.42, end: 1.0).animate(curved);
    // In Arabic RTL, higher tab indices sit to the physical left, so moving to a
    // higher index glides naturally from left (-dx) into center.
    _slideAnimation = Tween<Offset>(
      begin: Offset(-0.022 * _slideDirection, 0.0),
      end: Offset.zero,
    ).animate(curved);
    _scaleAnimation = Tween<double>(begin: 0.992, end: 1.0).animate(curved);
  }

  @override
  void didUpdateWidget(AnimatedIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _currentIndex) {
      _slideDirection = (widget.index > _currentIndex) ? 1.0 : -1.0;
      _currentIndex = widget.index;
      _buildAnimations();
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: IndexedStack(
              index: _currentIndex,
              children: widget.children,
            ),
          ),
        ),
      ),
    );
  }
}
