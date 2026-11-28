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
import '../core/services/dhikr_moment_service.dart';

/// Global theme service instance
final themeService = ThemeService();

/// Global root navigator key for deep links, notification taps, and top-level navigation
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class TalibIlmApp extends StatefulWidget {
  const TalibIlmApp({super.key});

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
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    // Load saved theme preference
    themeService.loadTheme();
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
                // Respect the user's OS accessibility font scale directly (from 0.85x to 2.0x)
                // without compounding it with arbitrary screen-width multipliers that cause
                // oversized text and truncated labels on modern high-res devices.
                final baseScale = mediaQuery.textScaler.scale(1.0);
                final scaled = TextScaler.linear(
                  baseScale.clamp(AppSize.textScaleMin, AppSize.textScaleMax),
                );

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
