import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/dhikr_overlay_palettes.dart';

enum DhikrOverlayFontSize { small, medium, large, xlarge }

enum DhikrOverlayFontFamily { cairo, amiri, scheherazade, system }

enum DhikrOverlayCardWidth { compact, normal, wide }

enum DhikrOverlayPosition { top, center, bottom }

/// User customization options for the floating "لحظة ذكر" pop-up card.
///
/// Stored as flat `flutter.dhikr_moment_*` keys in `SharedPreferences` so the
/// native Android overlay service reads them directly with zero lag.
class DhikrMomentStyle {
  final String colorThemeKey;
  final DhikrOverlayFontSize fontSize;
  final DhikrOverlayFontFamily fontFamily;
  final DhikrOverlayCardWidth cardWidth;
  final double opacity;
  final DhikrOverlayPosition position;
  final int durationSeconds;
  final bool showCategory;
  final bool showMeaning;
  final bool centerText;
  final bool showProgressBar;

  const DhikrMomentStyle({
    this.colorThemeKey = 'gold',
    this.fontSize = DhikrOverlayFontSize.medium,
    this.fontFamily = DhikrOverlayFontFamily.amiri,
    this.cardWidth = DhikrOverlayCardWidth.normal,
    this.opacity = 1.0,
    this.position = DhikrOverlayPosition.top,
    this.durationSeconds = 6,
    this.showCategory = true,
    this.showMeaning = true,
    this.centerText = false,
    this.showProgressBar = true,
  });

  static const colorThemePrefKey = 'dhikr_moment_color_theme';
  static const fontSizePrefKey = 'dhikr_moment_font_size';
  static const fontFamilyPrefKey = 'dhikr_moment_font_family';
  static const cardWidthPrefKey = 'dhikr_moment_card_width';
  static const opacityPrefKey = 'dhikr_moment_opacity_pct';
  static const positionPrefKey = 'dhikr_moment_position';
  static const durationPrefKey = 'dhikr_moment_duration_sec';
  static const showCategoryPrefKey = 'dhikr_moment_show_category';
  static const showMeaningPrefKey = 'dhikr_moment_show_meaning';
  static const centerTextPrefKey = 'dhikr_moment_center_text';
  static const showProgressPrefKey = 'dhikr_moment_show_progress';

  static const List<int> durationPresets = [4, 6, 9, 12];
  static const List<int> opacityPresetsPct = [80, 90, 100];

  DhikrOverlayPalette get palette => DhikrOverlayPalette.byKey(colorThemeKey);

  double get bodyFontSp => switch (fontSize) {
    DhikrOverlayFontSize.small => 14.0,
    DhikrOverlayFontSize.medium => 17.0,
    DhikrOverlayFontSize.large => 20.0,
    DhikrOverlayFontSize.xlarge => 23.0,
  };

  double get meaningFontSp => switch (fontSize) {
    DhikrOverlayFontSize.small => 11.0,
    DhikrOverlayFontSize.medium => 12.5,
    DhikrOverlayFontSize.large => 14.0,
    DhikrOverlayFontSize.xlarge => 15.5,
  };

  double get labelFontSp => switch (fontSize) {
    DhikrOverlayFontSize.small => 10.0,
    DhikrOverlayFontSize.medium => 11.0,
    DhikrOverlayFontSize.large => 12.0,
    DhikrOverlayFontSize.xlarge => 13.0,
  };

  String? get flutterFontFamilyName => switch (fontFamily) {
    DhikrOverlayFontFamily.cairo => 'Cairo',
    DhikrOverlayFontFamily.amiri => 'Amiri',
    DhikrOverlayFontFamily.scheherazade => 'Scheherazade New',
    DhikrOverlayFontFamily.system => null,
  };

  double get widthFraction => switch (cardWidth) {
    DhikrOverlayCardWidth.compact => 0.78,
    DhikrOverlayCardWidth.normal => 0.88,
    DhikrOverlayCardWidth.wide => 0.94,
  };

  DhikrMomentStyle copyWith({
    String? colorThemeKey,
    DhikrOverlayFontSize? fontSize,
    DhikrOverlayFontFamily? fontFamily,
    DhikrOverlayCardWidth? cardWidth,
    double? opacity,
    DhikrOverlayPosition? position,
    int? durationSeconds,
    bool? showCategory,
    bool? showMeaning,
    bool? centerText,
    bool? showProgressBar,
  }) => DhikrMomentStyle(
    colorThemeKey: colorThemeKey ?? this.colorThemeKey,
    fontSize: fontSize ?? this.fontSize,
    fontFamily: fontFamily ?? this.fontFamily,
    cardWidth: cardWidth ?? this.cardWidth,
    opacity: (opacity ?? this.opacity).clamp(0.75, 1.0),
    position: position ?? this.position,
    durationSeconds: (durationSeconds ?? this.durationSeconds).clamp(3, 20),
    showCategory: showCategory ?? this.showCategory,
    showMeaning: showMeaning ?? this.showMeaning,
    centerText: centerText ?? this.centerText,
    showProgressBar: showProgressBar ?? this.showProgressBar,
  );

  Map<String, dynamic> toChannelArgs() => {
    'colorTheme': colorThemeKey,
    'fontSize': fontSize.name,
    'fontFamily': fontFamily.name,
    'cardWidth': cardWidth.name,
    'opacityPct': (opacity * 100).round().clamp(75, 100),
    'position': position.name,
    'durationSec': durationSeconds,
    'showCategory': showCategory,
    'showMeaning': showMeaning,
    'centerText': centerText,
    'showProgress': showProgressBar,
  };

  Future<void> saveToPrefs(SharedPreferences prefs) async {
    await prefs.setString(colorThemePrefKey, colorThemeKey);
    await prefs.setString(fontSizePrefKey, fontSize.name);
    await prefs.setString(fontFamilyPrefKey, fontFamily.name);
    await prefs.setString(cardWidthPrefKey, cardWidth.name);
    await prefs.setInt(opacityPrefKey, (opacity * 100).round().clamp(75, 100));
    await prefs.setString(positionPrefKey, position.name);
    await prefs.setInt(durationPrefKey, durationSeconds.clamp(3, 20));
    await prefs.setBool(showCategoryPrefKey, showCategory);
    await prefs.setBool(showMeaningPrefKey, showMeaning);
    await prefs.setBool(centerTextPrefKey, centerText);
    await prefs.setBool(showProgressPrefKey, showProgressBar);
  }

  static DhikrMomentStyle loadFromPrefs(SharedPreferences prefs) {
    final colorKey = prefs.getString(colorThemePrefKey) ?? 'gold';
    final fontSize = _enumByName(
      DhikrOverlayFontSize.values,
      prefs.getString(fontSizePrefKey),
      DhikrOverlayFontSize.medium,
    );
    final fontFamily = _enumByName(
      DhikrOverlayFontFamily.values,
      prefs.getString(fontFamilyPrefKey),
      DhikrOverlayFontFamily.amiri,
    );
    final cardWidth = _enumByName(
      DhikrOverlayCardWidth.values,
      prefs.getString(cardWidthPrefKey),
      DhikrOverlayCardWidth.normal,
    );
    final rawOpacityPct = prefs.getInt(opacityPrefKey) ?? 100;
    final position = _enumByName(
      DhikrOverlayPosition.values,
      prefs.getString(positionPrefKey),
      DhikrOverlayPosition.top,
    );
    final rawDuration = prefs.getInt(durationPrefKey) ?? 6;
    return DhikrMomentStyle(
      colorThemeKey: DhikrOverlayPalette.byKey(colorKey).key,
      fontSize: fontSize,
      fontFamily: fontFamily,
      cardWidth: cardWidth,
      opacity: (rawOpacityPct.clamp(75, 100)) / 100.0,
      position: position,
      durationSeconds: rawDuration.clamp(3, 20),
      showCategory: prefs.getBool(showCategoryPrefKey) ?? true,
      showMeaning: prefs.getBool(showMeaningPrefKey) ?? true,
      centerText: prefs.getBool(centerTextPrefKey) ?? false,
      showProgressBar: prefs.getBool(showProgressPrefKey) ?? true,
    );
  }

  static T _enumByName<T extends Enum>(
    List<T> values,
    String? name,
    T fallback,
  ) {
    if (name == null) return fallback;
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
