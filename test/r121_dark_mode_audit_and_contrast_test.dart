import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talib_ilm/app/theme/app_palette.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/app/theme/reader_theme.dart';
import 'package:talib_ilm/features/quran/data/services/tajweed_service.dart';

double _channelLuminance(double c) {
  return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final r = _channelLuminance(color.r);
  final g = _channelLuminance(color.g);
  final b = _channelLuminance(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color a, Color b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('R121 Dark Mode Surface, Text & Contrast Audit', () {
    const dark = AppPalette.dark;

    test('Dark palette maintains distinct surface hierarchy and border separation', () {
      expect(_contrastRatio(dark.surface, dark.bg), greaterThanOrEqualTo(1.12));
      expect(_contrastRatio(dark.surfaceMuted, dark.bg), greaterThanOrEqualTo(1.22));
      expect(_contrastRatio(dark.surfaceRaised, dark.surface), greaterThanOrEqualTo(1.18));
      expect(_contrastRatio(dark.border, dark.bg), greaterThanOrEqualTo(1.75));
      expect(_contrastRatio(dark.border, dark.surface), greaterThanOrEqualTo(1.55));
      expect(_contrastRatio(dark.border, dark.surfaceMuted), greaterThanOrEqualTo(1.40));
      expect(_contrastRatio(dark.border, dark.surfaceRaised), greaterThanOrEqualTo(1.30));
    });

    test('Dark typography and accent tokens meet WCAG AA thresholds on all dark surfaces', () {
      for (final surface in [dark.bg, dark.surface, dark.surfaceMuted, dark.surfaceRaised]) {
        expect(_contrastRatio(dark.text, surface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(dark.textMuted, surface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(dark.textSubtle, surface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(dark.primary, surface), greaterThanOrEqualTo(3.0));
        expect(_contrastRatio(dark.gold, surface), greaterThanOrEqualTo(3.0));
        expect(_contrastRatio(dark.success, surface), greaterThanOrEqualTo(3.0));
        expect(_contrastRatio(dark.error, surface), greaterThanOrEqualTo(3.0));
      }

      expect(_contrastRatio(dark.textSubtle, dark.primarySoft), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.onPrimarySoft, dark.primarySoft), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.onPrimary, dark.primary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.error, dark.errorSoft), greaterThanOrEqualTo(4.5));
      expect(
        _contrastRatio(dark.progressTrackBorder, dark.progressTrack),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('All dark fanColor, mutunLevel, adhkarCategory, category, and prayer schemes pass contrast', () {
      const fanIds = [
        'aqidah',
        'fiqh',
        'usul',
        'hadith',
        'quran',
        'tajweed',
        'seerah',
        'sahaba',
        'prophets',
        'adab',
        'arabic',
        'other',
      ];
      for (final id in fanIds) {
        final c = dark.fanColor(id);
        expect(_contrastRatio(c.primary, c.softBg), greaterThanOrEqualTo(4.5), reason: 'fanColor($id) fg/softBg');
        expect(_contrastRatio(c.border, c.softBg), greaterThanOrEqualTo(3.0), reason: 'fanColor($id) border/softBg');
        expect(_contrastRatio(c.primary, dark.surface), greaterThanOrEqualTo(4.5), reason: 'fanColor($id) fg/surface');
      }

      const levels = ['level 0', 'level 1', 'level 2', 'level 3', 'level 4', 'level 5', 'other'];
      for (final level in levels) {
        final l = dark.mutunLevel(level);
        expect(_contrastRatio(l.fg, l.bg), greaterThanOrEqualTo(4.5), reason: 'mutunLevel($level) fg/bg');
        expect(_contrastRatio(l.border, l.bg), greaterThanOrEqualTo(3.0), reason: 'mutunLevel($level) border/bg');
      }

      const categories = ['عقيدة', 'قرآن', 'حديث', 'فقه', 'سيرة', 'آداب', 'لغة', 'أخرى'];
      for (final cat in categories) {
        final c = dark.category(cat);
        expect(_contrastRatio(c.fg, c.bg), greaterThanOrEqualTo(4.5), reason: 'category($cat) fg/bg');
        expect(_contrastRatio(c.fg, dark.surface), greaterThanOrEqualTo(4.5), reason: 'category($cat) fg/surface');
      }

      const adhkarIds = [
        'morning',
        'evening',
        'after_prayer',
        'waking',
        'sleeping',
        'distress',
        'mosque_adhan',
        'home',
        'wudu_food',
        'travel',
        'duas',
        'tasbeeh',
        'istighfar',
        'fasting_hajj',
        'other',
      ];
      for (final id in adhkarIds) {
        final c = dark.adhkarCategory(id);
        expect(_contrastRatio(c.fg, c.bg), greaterThanOrEqualTo(4.5), reason: 'adhkarCategory($id) fg/bg');
        expect(_contrastRatio(c.fg, dark.surface), greaterThanOrEqualTo(4.5), reason: 'adhkarCategory($id) fg/surface');
      }

      const prayers = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha', 'dhuha', 'midnight', 'qiyam'];
      for (final p in prayers) {
        final c = dark.prayer(p);
        expect(_contrastRatio(c, dark.surface), greaterThanOrEqualTo(4.5), reason: 'prayer($p) vs surface');
      }
    });

    test('Dark Tajweed palette and Mushaf/Reader dark themes meet contrast requirements', () {
      final darkTajweed = [
        TajweedPalette.ghunnahFor(true),
        TajweedPalette.qalqalahFor(true),
        TajweedPalette.ikhfaaFor(true),
        TajweedPalette.idghamFor(true),
        TajweedPalette.iqlabFor(true),
        TajweedPalette.maddFor(true),
        TajweedPalette.maddShortFor(true),
        TajweedPalette.silentFor(true),
      ];
      for (final color in darkTajweed) {
        expect(_contrastRatio(color, MushafColors.darkBg), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(color, dark.surfaceMuted), greaterThanOrEqualTo(4.5));
      }

      final spans = TajweedService.buildVerseSpans(
        plainUthmani: 'الضالين',
        quranComMarkup: '<tajweed class=idgham>مِن</tajweed> <tajweed class=madd_6>الضَّآلِّينَ</tajweed>',
        baseStyle: const TextStyle(fontSize: 22),
        isTajweedEnabled: true,
        isDark: true,
      );
      final colors = spans.map((s) => s.style?.color).whereType<Color>().toList();
      expect(colors, containsAll([TajweedPalette.idghamDark, TajweedPalette.maddDark]));

      final nightSurface = ReaderSurfaceColors.getTokens(ShamelaReaderSurface.night, isDark: true);
      expect(_contrastRatio(nightSurface.border, nightSurface.bg), greaterThanOrEqualTo(1.5));
      expect(_contrastRatio(nightSurface.textMuted, nightSurface.surfaceRaised), greaterThanOrEqualTo(4.5));
    });

    test('AppTheme.darkTheme configures dark system overlays, switches, and sliders cleanly', () {
      final theme = AppTheme.darkTheme;
      expect(theme.brightness, Brightness.dark);
      expect(theme.appBarTheme.systemOverlayStyle?.statusBarIconBrightness, Brightness.light);
      expect(theme.appBarTheme.systemOverlayStyle?.systemNavigationBarColor, AppPalette.dark.bg);
      expect(theme.sliderTheme.inactiveTrackColor, AppPalette.dark.progressTrack);
      expect(theme.sliderTheme.activeTrackColor, AppPalette.dark.primary);
      expect(theme.switchTheme.trackOutlineColor?.resolve({WidgetState.selected}), Colors.transparent);
      expect(theme.switchTheme.trackOutlineColor?.resolve({}), AppPalette.dark.border);
    });
  });
}
