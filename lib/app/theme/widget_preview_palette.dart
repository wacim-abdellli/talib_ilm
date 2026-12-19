import 'package:flutter/material.dart';

import '../../core/services/home_widget_snapshot.dart';
import 'app_palette.dart';

/// Resolves the preview [AppPalette] for the home-screen prayer widget card
/// without exposing brightness checks outside `lib/app/theme/`.
AppPalette resolveWidgetPreviewPalette(
  BuildContext context,
  WidgetThemeMode mode,
) {
  switch (mode) {
    case WidgetThemeMode.light:
      return AppPalette.light;
    case WidgetThemeMode.dark:
      return AppPalette.dark;
    case WidgetThemeMode.auto:
      return context.palette;
  }
}

/// Human-readable status line explaining which appearance the widget will use.
String widgetThemeModeSummary(BuildContext context, WidgetThemeMode mode) {
  switch (mode) {
    case WidgetThemeMode.light:
      return 'ثابت على المظهر الفاتح مهما تغيّر وضع الهاتف';
    case WidgetThemeMode.dark:
      return 'ثابت على المظهر الداكن مهما تغيّر وضع الهاتف';
    case WidgetThemeMode.auto:
      final currentDark = Theme.of(context).brightness == Brightness.dark;
      return currentDark
          ? 'يتبع وضع هاتفك تلقائياً (داكن حالياً)'
          : 'يتبع وضع هاتفك تلقائياً (فاتح حالياً)';
  }
}
