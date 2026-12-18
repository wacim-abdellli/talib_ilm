import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../core/utils/arabic_digits.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../data/models/quran_reader_index.dart';
import '../../data/services/quran_audio_service.dart';
import '../../data/services/quran_tafsir_service.dart';
import 'ayah_details_sheet.dart';
import 'mushaf_reader_bottom_bar.dart';
import 'mushaf_settings_sheet.dart';
import 'mushaf_single_page.dart';
import 'quick_jump_sheet.dart';
import 'quran_word_details_sheet.dart';
import 'surah_objectives_sheet.dart';

export 'mushaf_reader_bottom_bar.dart';

class MushafReaderTopBar extends StatelessWidget {
  final int currentSurah;
  final int currentPage;
  final int currentAyah;
  final MushafThemeMode themeMode;
  final String? currentSurahTitle;
  final int? currentJuzNumber;
  final ValueChanged<int> onJumpToPage;
  final VoidCallback onOpenSettings;
  final VoidCallback? onToggleTheme;
  final VoidCallback? onToggleOverlays;

  const MushafReaderTopBar({
    super.key,
    required this.currentSurah,
    required this.currentPage,
    required this.currentAyah,
    this.themeMode = MushafThemeMode.white,
    this.currentSurahTitle,
    this.currentJuzNumber,
    required this.onJumpToPage,
    required this.onOpenSettings,
    this.onToggleTheme,
    this.onToggleOverlays,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final surahTitle =
        currentSurahTitle ??
        getVocalizedSurahName(
          currentSurah,
          fallback: quran.getSurahNameArabic(currentSurah),
        );
    final juzNum =
        currentJuzNumber ?? quran.getJuzNumber(currentSurah, currentAyah);

    final barBg = MushafColors.overlayBgFor(themeMode, palette);
    final barBorder = MushafColors.overlayBorderFor(themeMode, palette);
    final textColor = MushafColors.overlayTextFor(themeMode, palette);
    final textMutedColor = MushafColors.overlayTextMutedFor(themeMode, palette);

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: barBg,
        border: Border(bottom: BorderSide(color: barBorder)),
        boxShadow: palette.shadow,
      ),
      child: Row(
        children: [
          // Back button
          AppIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'رجوع',
            color: textColor,
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: AppSpace.xs),

          // Surah & Page Title (Tap to Jump)
          Expanded(
            child: Tooltip(
              message: 'انتقال سريع وفهرس السور',
              child: InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  QuickJumpSheet.show(context, onJumpToPage: onJumpToPage);
                },
                borderRadius: AppRadius.smRadius,
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.xs,
                    vertical: AppSpace.xxs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                surahTitle,
                                style: textTheme.titleSmall.copyWith(
                                  color: textColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: palette.gold,
                            size: AppIcon.sm,
                          ),
                        ],
                      ),
                      Text(
                        '${getArabicJuzName(juzNum)} • الصفحة $currentPage',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.caption.copyWith(color: textMutedColor),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Hide Top/Bottom Menus (Distraction-free Fullscreen Reading)
          if (onToggleOverlays != null)
            AppIconButton(
              icon: Icons.fullscreen_rounded,
              tooltip: 'إخفاء القوائم للقراءة',
              color: textColor,
              onPressed: () {
                HapticFeedback.lightImpact();
                onToggleOverlays!();
              },
            ),

          // Surah Objectives Info Button
          AppIconButton(
            icon: Icons.info_outline_rounded,
            tooltip: 'بطاقة السورة ومقاصدها',
            color: palette.gold,
            onPressed: () {
              HapticFeedback.lightImpact();
              SurahObjectivesSheet.show(
                context,
                surahNumber: currentSurah,
                onNavigateToVerse: (s, a) {
                  final p = quran.getPageNumber(s, a);
                  onJumpToPage(p);
                },
              );
            },
          ),

          // 1-Tap Theme Toggle Button (Day / Night)
          if (onToggleTheme != null)
            AppIconButton(
              icon: themeMode == MushafThemeMode.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              tooltip: themeMode == MushafThemeMode.dark
                  ? 'الوضع الورقي'
                  : 'الوضع الليلي الداكن',
              color: palette.gold,
              onPressed: () {
                HapticFeedback.lightImpact();
                onToggleTheme!();
              },
            ),

          // Settings Button
          AppIconButton(
            icon: Icons.tune_rounded,
            tooltip: 'الإعدادات',
            color: textColor,
            onPressed: onOpenSettings,
          ),
        ],
      ),
    );
  }
}

/// Hosts the animated top/bottom Mushaf reader chrome around the page viewport.
class MushafViewerOverlayStack extends StatelessWidget {
  final Widget child;
  final bool showOverlays;
  final ValueNotifier<QuranPosition> positionNotifier;
  final MushafThemeMode themeMode;
  final QuranAudioService audioService;
  final ValueChanged<int> onJumpToPage;
  final VoidCallback onOpenSettings;
  final VoidCallback onToggleTheme;
  final VoidCallback? onToggleOverlays;

  const MushafViewerOverlayStack({
    super.key,
    required this.child,
    required this.showOverlays,
    required this.positionNotifier,
    required this.themeMode,
    required this.audioService,
    required this.onJumpToPage,
    required this.onOpenSettings,
    required this.onToggleTheme,
    this.onToggleOverlays,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(child: child),
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: IgnorePointer(
              ignoring: !showOverlays,
              child: AnimatedOpacity(
                opacity: showOverlays ? 1.0 : 0.0,
                duration: AppMotion.fast,
                child: AnimatedSlide(
                  duration: AppMotion.slow,
                  curve: AppMotion.easeOut,
                  offset: showOverlays ? Offset.zero : const Offset(0, -1.3),
                  child: ValueListenableBuilder<QuranPosition>(
                    valueListenable: positionNotifier,
                    builder: (context, pos, _) {
                      return MushafReaderTopBar(
                        currentSurah: pos.surah,
                        currentPage: pos.page,
                        currentAyah: pos.ayah,
                        themeMode: themeMode,
                        onJumpToPage: onJumpToPage,
                        onOpenSettings: onOpenSettings,
                        onToggleTheme: onToggleTheme,
                        onToggleOverlays: onToggleOverlays,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: 0,
            start: 0,
            end: 0,
            child: IgnorePointer(
              ignoring: !showOverlays,
              child: AnimatedOpacity(
                opacity: showOverlays ? 1.0 : 0.0,
                duration: AppMotion.fast,
                child: AnimatedSlide(
                  duration: AppMotion.slow,
                  curve: AppMotion.easeOut,
                  offset: showOverlays ? Offset.zero : const Offset(0, 1.3),
                  child: ValueListenableBuilder<QuranPosition>(
                    valueListenable: positionNotifier,
                    builder: (context, pos, _) {
                      return MushafReaderBottomBar(
                        currentPage: pos.page,
                        themeMode: themeMode,
                        onPageChanged: onJumpToPage,
                        audioService: audioService,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontally paged 604-page Medina Mushaf scroll viewport.
class MushafPageScrollView extends StatelessWidget {
  final PageController controller;
  final QuranAudioService audioService;
  final MushafThemeMode themeMode;
  final bool isTajweedEnabled;
  final int? selectedSurah;
  final int? selectedAyah;
  final double targetedAyahOpacity;
  final int? lastReadSurah;
  final int? lastReadAyah;
  final double lastReadOpacity;
  final Set<String> bookmarkedAyahs;
  final bool allowImplicitScrolling;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onToggleOverlays;
  final void Function(int surah, int ayah, int wordIndex, String word)
  onWordTap;
  final void Function(int surah, int ayah) onAyahLongPress;

  const MushafPageScrollView({
    super.key,
    required this.controller,
    required this.audioService,
    required this.themeMode,
    required this.isTajweedEnabled,
    required this.selectedSurah,
    required this.selectedAyah,
    required this.targetedAyahOpacity,
    required this.lastReadSurah,
    required this.lastReadAyah,
    required this.lastReadOpacity,
    required this.bookmarkedAyahs,
    this.allowImplicitScrolling = true,
    required this.onPageChanged,
    required this.onToggleOverlays,
    required this.onWordTap,
    required this.onAyahLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: audioService.activeAyahNotifier,
      builder: (context, activeAyah, _) {
        final activeSurah = audioService.activeSurahNotifier.value;
        final isAudioActive = activeAyah != null;
        final effectiveSurah = isAudioActive ? activeSurah : selectedSurah;
        final effectiveAyah = isAudioActive ? activeAyah : selectedAyah;
        final effectiveActiveOpacity = isAudioActive
            ? 1.0
            : targetedAyahOpacity;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: PageView.builder(
            controller: controller,
            allowImplicitScrolling: allowImplicitScrolling,
            physics: const ClampingScrollPhysics(parent: PageScrollPhysics()),
            itemCount: 604,
            onPageChanged: (index) => onPageChanged(index + 1),
            itemBuilder: (context, index) {
              final pageNumber = index + 1;
              return RepaintBoundary(
                child: MushafSinglePage(
                  key: ValueKey('mushaf_page_$pageNumber'),
                  pageNumber: pageNumber,
                  themeMode: themeMode,
                  isTajweedEnabled: isTajweedEnabled,
                  activeSurah: effectiveSurah,
                  activeAyah: effectiveAyah,
                  activeAyahOpacity: effectiveActiveOpacity,
                  lastReadSurah: lastReadSurah,
                  lastReadAyah: lastReadAyah,
                  lastReadOpacity: lastReadOpacity,
                  bookmarkedAyahs: bookmarkedAyahs,
                  onAyahTap: (surah, ayah) => onToggleOverlays(),
                  onWordTap: onWordTap,
                  onAyahLongPress: onAyahLongPress,
                  onToggleOverlays: onToggleOverlays,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Opens [MushafSettingsSheet] wired to viewer callbacks and preferences.
Future<void> openMushafViewerSettingsSheet({
  required BuildContext context,
  required MushafThemeMode currentTheme,
  required bool isTajweedEnabled,
  required bool keepScreenAwake,
  required QuranAudioService audioService,
  required TafsirScholar selectedTafsir,
  required ValueChanged<MushafThemeMode> onThemeChanged,
  required ValueChanged<bool> onTajweedChanged,
  required ValueChanged<bool> onKeepScreenAwakeChanged,
  required ValueChanged<TafsirScholar> onTafsirChanged,
}) {
  return MushafSettingsSheet.show(
    context,
    currentTheme: currentTheme,
    isTajweedEnabled: isTajweedEnabled,
    keepScreenAwake: keepScreenAwake,
    selectedTafsir: selectedTafsir,
    onThemeChanged: onThemeChanged,
    onTajweedChanged: onTajweedChanged,
    onKeepScreenAwakeChanged: onKeepScreenAwakeChanged,
    onTafsirChanged: onTafsirChanged,
  );
}

/// Opens word-analysis bottom sheet with optional navigation to full verse study.
Future<void> openMushafWordAnalysisSheet({
  required BuildContext context,
  required int surahNumber,
  required int ayahNumber,
  required int wordIndex,
  required String word,
  required bool Function() isMounted,
}) {
  return QuranWordDetailsSheet.show(
    context,
    surahNumber: surahNumber,
    ayahNumber: ayahNumber,
    wordIndex: wordIndex,
    tappedWord: word,
    onOpenVerseStudy: () async {
      if (!isMounted()) return;
      await AyahDetailsSheet.show(
        context,
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
        initialTabIndex: 1,
      );
    },
  );
}
