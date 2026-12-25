import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'theme/app_theme.dart';
import 'constants/app_strings.dart';
import 'theme/app_palette.dart';
import '../features/splash/presentation/splash_page.dart';
import '../shared/animations/theme_switcher.dart';
import '../shared/widgets/app_scroll_behavior.dart';
import '../core/services/theme_service.dart';
import '../core/services/ilm_visibility_service.dart';
import '../core/services/dhikr_moment_service.dart';
import '../core/services/home_widget_service.dart';
import '../core/services/location_service.dart';
import '../core/services/prayer_schedule_service.dart';
import '../core/services/prayer_time_service.dart';

/// Global theme service instance
final themeService = ThemeService();

/// Global service controlling discreet hiding of the library/Ilm surface
final ilmVisibilityService = IlmVisibilityService();

/// Global root navigator key for deep links, notification taps, and top-level navigation
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class TalibIlmApp extends StatefulWidget {
  const TalibIlmApp({super.key});

  /// Locks the app's UI chrome typography to [AppSize.fixedAppTextScale] so labels
  /// never expand or truncate with ellipsis when the phone's OS font size is
  /// set to Medium, Large, or Extra Large.
  @visibleForTesting
  static TextScaler resolveAppTextScaler(MediaQueryData mediaQuery) =>
      const TextScaler.linear(AppSize.fixedAppTextScale);

  /// Dismisses the software keyboard when tapping outside an active text field
  /// without disturbing text selection scopes ([SelectionArea], [SelectableText])
  /// or in-flight selection handles / floating Copy-Paste menus.
  @visibleForTesting
  static void handleGlobalPointerDown(PointerDownEvent event) {
    final currentFocus = FocusManager.instance.primaryFocus;
    if (currentFocus == null || !currentFocus.hasFocus) {
      return;
    }
    final focusContext = currentFocus.context;
    if (focusContext == null) return;
    final EditableTextState? editable =
        focusContext is StatefulElement &&
                focusContext.state is EditableTextState
            ? focusContext.state as EditableTextState
            : focusContext.findAncestorStateOfType<EditableTextState>();
    if (editable == null || editable.widget.readOnly) {
      return;
    }
    if (!editable.textEditingValue.selection.isCollapsed) {
      return;
    }
    final ro = focusContext.findRenderObject();
    if (ro is RenderBox && ro.hasSize) {
      final bounds = ro.localToGlobal(Offset.zero) & ro.size;
      if (bounds.contains(event.position)) {
        return;
      }
    }
    // Never unfocus when the user taps directly into another text field; doing
    // so on pointer-down makes the software keyboard hide and immediately reopen.
    for (final node in FocusManager.instance.rootScope.descendants) {
      if (node == currentFocus) continue;
      final nodeCtx = node.context;
      if (nodeCtx == null) continue;
      final textFieldState = nodeCtx.findAncestorStateOfType<State<TextField>>();
      if (textFieldState == null) continue;
      final fieldRo = textFieldState.context.findRenderObject();
      if (fieldRo is RenderBox && fieldRo.hasSize) {
        final fieldBounds = fieldRo.localToGlobal(Offset.zero) & fieldRo.size;
        if (fieldBounds.contains(event.position)) {
          return;
        }
      }
    }
    currentFocus.unfocus();
  }

  @override
  State<TalibIlmApp> createState() => _TalibIlmAppState();
}

class _TalibIlmAppState extends State<TalibIlmApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      unawaited(_checkTravelLocationUpdate());
    });
    if (!themeService.hasLoaded) {
      themeService.loadTheme();
    }
    ilmVisibilityService.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      unawaited(_checkTravelLocationUpdate());
    }
  }

  Future<void> _checkTravelLocationUpdate() async {
    try {
      final moved = await LocationService().refreshIfMoved();
      if (!moved) return;
      PrayerTimeService.clearCache();
      await Future.wait([
        PrayerScheduleService().refreshSchedulesIfNeeded(force: true),
        HomeWidgetService.updateAllWidgets(force: true),
      ]);
    } catch (_) {}
  }

  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    if (themeService.themeMode == ThemeMode.system && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeService,
      builder: (context, _) {
        final currentTheme = AppTheme.resolveTheme(themeService.themeMode);
        return ThemeProvider(
          initTheme: currentTheme,
          builder: (context, activeTheme) {
            return MaterialApp(
              navigatorKey: rootNavigatorKey,
              debugShowCheckedModeBanner: false,
              title: AppStrings.appName,
              theme: activeTheme,
              darkTheme: activeTheme,
              themeMode: ThemeMode.light,
              themeAnimationDuration: AppMotion.zero,
              scrollBehavior: const AppScrollBehavior(),
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar'), Locale('en')],

              localizationsDelegates: [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],

              builder: (context, child) {
                final mediaQuery = MediaQuery.of(context);
                final scaled = TalibIlmApp.resolveAppTextScaler(mediaQuery);

                return MediaQuery(
                  data: mediaQuery.copyWith(textScaler: scaled),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: TalibIlmApp.handleGlobalPointerDown,
                      child: ThemeSwitchingArea(
                        child: DhikrMomentOverlay(child: child!),
                      ),
                    ),
                  ),
                );
              },
              home: const SplashPage(),
            );
          },
        );
      },
    );
  }
}
