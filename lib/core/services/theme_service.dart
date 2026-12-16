import 'dart:async' show unawaited;
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_theme.dart';
import 'home_widget_service.dart';

/// Service to manage theme mode preference
class ThemeService extends ChangeNotifier {
  static const MethodChannel _appThemeChannel = MethodChannel(
    'com.talibilm.app/app_theme',
  );
  static const String _themeKey = 'theme_mode';

  static const String _defaultMigratedKey = 'theme_default_light_v1';

  ThemeMode _themeMode = ThemeMode.light;
  bool _hasLoaded = false;

  ThemeMode get themeMode => _themeMode;
  bool get hasLoaded => _hasLoaded;

  bool get isDark => _themeMode == ThemeMode.dark;
  bool get isLight => _themeMode == ThemeMode.light;
  bool get isSystem => _themeMode == ThemeMode.system;

  /// Primes the initial theme synchronously in 0ms before `runApp`
  /// without touching SharedPreferences on the critical startup path.
  void primeInitialThemeSync() {
    if (_hasLoaded) return;
    _themeMode = AppTheme.resolveInitialThemeMode();
  }

  /// Load theme preference from storage
  Future<void> loadTheme() async {
    final previousMode = _themeMode;
    final prefs = await SharedPreferences.getInstance();
    _hasLoaded = true;

    final isMigrated = prefs.getBool(_defaultMigratedKey) ?? false;
    if (!isMigrated) {
      await prefs.setBool(_defaultMigratedKey, true);
      final existingTheme = prefs.getString(_themeKey);
      // Migrate legacy default ('system') or unset to Light mode
      if (existingTheme == null || existingTheme == 'system') {
        _themeMode = ThemeMode.light;
        await prefs.setString(_themeKey, 'light');
        if (_themeMode != previousMode) {
          notifyListeners();
        }
        unawaited(_syncNativeNightMode(_themeMode, force: false));
        return;
      }
    }

    final themeName = prefs.getString(_themeKey);

    if (themeName == 'dark') {
      _themeMode = ThemeMode.dark;
    } else if (themeName == 'system') {
      _themeMode = ThemeMode.system;
    } else {
      _themeMode = ThemeMode.light;
    }
    if (_themeMode != previousMode) {
      notifyListeners();
    }
    unawaited(_syncNativeNightMode(_themeMode, force: false));
  }

  Future<void> _syncNativeNightMode(
    ThemeMode mode, {
    required bool force,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _appThemeChannel.invokeMethod<void>('setApplicationNightMode', {
        'mode': _themeModeName(mode),
        'force': force,
      });
    } catch (_) {
      // Widget tests or non-Activity contexts may not register the channel.
    }
  }

  String _themeModeName(ThemeMode mode) => switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };

  /// Set theme mode and save to storage
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    String themeName;
    switch (mode) {
      case ThemeMode.dark:
        themeName = 'dark';
        break;
      case ThemeMode.light:
        themeName = 'light';
        break;
      case ThemeMode.system:
        themeName = 'system';
        break;
    }
    await prefs.setString(_themeKey, themeName);
    await prefs.setBool('theme_user_selected', true);
    await _syncNativeNightMode(mode, force: true);
    final widgetModeName = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'auto',
    };
    await prefs.setString(HomeWidgetSnapshot.themeModeKey, widgetModeName);
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await HomeWidgetSnapshot.writeWidgetValue<bool>(
          'theme_user_selected',
          true,
        );
        await HomeWidgetSnapshot.writeWidgetValue<String>(
          HomeWidgetSnapshot.themeModeKey,
          widgetModeName,
        );
        HomeWidgetService.invalidateCache();
        unawaited(HomeWidgetService.updateAllWidgets(force: true));
      } catch (_) {}
    }
  }

  /// Toggle between light and dark (ignores system)
  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.dark) {
      await setThemeMode(ThemeMode.light);
    } else {
      await setThemeMode(ThemeMode.dark);
    }
  }

  /// Cycle through: System -> Light -> Dark -> System
  Future<void> cycleTheme() async {
    switch (_themeMode) {
      case ThemeMode.system:
        await setThemeMode(ThemeMode.light);
        break;
      case ThemeMode.light:
        await setThemeMode(ThemeMode.dark);
        break;
      case ThemeMode.dark:
        await setThemeMode(ThemeMode.system);
        break;
    }
  }

  /// Get display name for current theme
  String get themeDisplayName {
    switch (_themeMode) {
      case ThemeMode.system:
        return 'تلقائي';
      case ThemeMode.light:
        return 'فاتح';
      case ThemeMode.dark:
        return 'داكن';
    }
  }

  /// Get icon for current theme
  IconData get themeIcon {
    switch (_themeMode) {
      case ThemeMode.system:
        return Icons.brightness_auto;
      case ThemeMode.light:
        return Icons.light_mode;
      case ThemeMode.dark:
        return Icons.dark_mode;
    }
  }
}
