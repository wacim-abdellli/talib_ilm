import 'package:flutter/material.dart';

/// Visual palette tokens for the floating "لحظة ذكر" overlay card.
///
/// Kept in `lib/app/theme/` so both the Flutter live preview and native Android
/// `DhikrOverlayStyleResolver.kt` stay synchronized with exact RGB values and
/// strong WCAG contrast across light and dark screens.
class DhikrOverlayPalette {
  final String key;
  final String label;
  final Color bgStart;
  final Color bgEnd;
  final Color border;
  final Color text;
  final Color meaning;
  final Color accent;
  final Color closeBg;

  const DhikrOverlayPalette({
    required this.key,
    required this.label,
    required this.bgStart,
    required this.bgEnd,
    required this.border,
    required this.text,
    required this.meaning,
    required this.accent,
    required this.closeBg,
  });

  static const DhikrOverlayPalette gold = DhikrOverlayPalette(
    key: 'gold',
    label: 'ذهبي',
    bgStart: Color(0xFF5C3A0E),
    bgEnd: Color(0xFF845412),
    border: Color(0xFFDAAE5C),
    text: Color(0xFFFFFFFF),
    meaning: Color(0xFFFDECC8),
    accent: Color(0xFFFFD789),
    closeBg: Color(0x33FFFFFF),
  );

  static const DhikrOverlayPalette emerald = DhikrOverlayPalette(
    key: 'emerald',
    label: 'زمردي',
    bgStart: Color(0xFF0C3327),
    bgEnd: Color(0xFF17523F),
    border: Color(0xFF34D399),
    text: Color(0xFFFFFFFF),
    meaning: Color(0xFFD9F3E7),
    accent: Color(0xFFA7F3D0),
    closeBg: Color(0x33FFFFFF),
  );

  static const DhikrOverlayPalette obsidian = DhikrOverlayPalette(
    key: 'obsidian',
    label: 'ليلي',
    bgStart: Color(0xFF0D0C0A),
    bgEnd: Color(0xFF1A1713),
    border: Color(0xFF6B5836),
    text: Color(0xFFFAF8F5),
    meaning: Color(0xFFCFC7BB),
    accent: Color(0xFFFBBF24),
    closeBg: Color(0x28FFFFFF),
  );

  static const DhikrOverlayPalette ivory = DhikrOverlayPalette(
    key: 'ivory',
    label: 'عاجي',
    bgStart: Color(0xFFFAF8F5),
    bgEnd: Color(0xFFEFE7D8),
    border: Color(0xFFC7B391),
    text: Color(0xFF1C1917),
    meaning: Color(0xFF4E463E),
    accent: Color(0xFF8C580B),
    closeBg: Color(0x181C1917),
  );

  static const DhikrOverlayPalette navy = DhikrOverlayPalette(
    key: 'navy',
    label: 'كحلي',
    bgStart: Color(0xFF0F243D),
    bgEnd: Color(0xFF1A3A60),
    border: Color(0xFF4B79A8),
    text: Color(0xFFFFFFFF),
    meaning: Color(0xFFD8E7F8),
    accent: Color(0xFFFDE68A),
    closeBg: Color(0x33FFFFFF),
  );

  static const DhikrOverlayPalette slate = DhikrOverlayPalette(
    key: 'slate',
    label: 'رمادي',
    bgStart: Color(0xFF1E2328),
    bgEnd: Color(0xFF2F363D),
    border: Color(0xFF5A6470),
    text: Color(0xFFFAF8F5),
    meaning: Color(0xFFCFD5DC),
    accent: Color(0xFFF5D08A),
    closeBg: Color(0x2EFFFFFF),
  );

  static const List<DhikrOverlayPalette> all = [
    gold,
    emerald,
    obsidian,
    ivory,
    navy,
    slate,
  ];

  static DhikrOverlayPalette byKey(String? key) {
    for (final p in all) {
      if (p.key == key) return p;
    }
    return gold;
  }

  /// Reusable gradient matching Android's `GradientDrawable` 1:1.
  LinearGradient buildGradient({double opacity = 1.0}) => LinearGradient(
    colors: [
      bgStart.withValues(alpha: opacity),
      bgEnd.withValues(alpha: opacity),
    ],
  );

  /// Centralized TextStyle builder kept inside `lib/app/theme/` for strict lint compliance.
  static TextStyle buildCardTextStyle({
    required Color color,
    required double fontSize,
    required String? fontFamily,
    FontWeight fontWeight = FontWeight.normal,
    double height = 1.45,
  }) => TextStyle(
    color: color,
    fontSize: fontSize,
    fontFamily: fontFamily,
    fontWeight: fontWeight,
    height: height,
  );

  static TextStyle buildFontChipStyle({
    required Color color,
    required String? fontFamily,
  }) => TextStyle(
    color: color,
    fontSize: 13.0,
    fontFamily: fontFamily,
    fontWeight: FontWeight.bold,
    height: 1.25,
  );
}
