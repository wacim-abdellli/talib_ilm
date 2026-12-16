import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../data/services/quran_audio_service.dart';
import 'mushaf_mini_player.dart';
import 'tajweed_guide_sheet.dart';

class MushafReaderBottomBar extends StatelessWidget {
  final int currentPage;
  final int pageCount;
  final ValueChanged<int> onPageChanged;
  final QuranAudioService audioService;
  final MushafThemeMode themeMode;
  final bool allowAudioControls;
  final bool showTajweedLegend;

  const MushafReaderBottomBar({
    super.key,
    required this.currentPage,
    required this.onPageChanged,
    required this.audioService,
    this.themeMode = MushafThemeMode.white,
    this.pageCount = 604,
    this.allowAudioControls = true,
    this.showTajweedLegend = true,
  }) : assert(pageCount > 0);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final barBg = MushafColors.overlayBgFor(themeMode, palette);
    final barBorder = MushafColors.overlayBorderFor(themeMode, palette);
    final textColor = MushafColors.overlayTextFor(themeMode, palette);
    final textMutedColor = MushafColors.overlayTextMutedFor(themeMode, palette);
    final pillBg = MushafColors.overlayPillFor(themeMode, palette);

    return AnimatedBuilder(
      animation: Listenable.merge([
        audioService.isPlayingNotifier,
        audioService.isLoadingNotifier,
        audioService.activeAyahNotifier,
        audioService.activeSurahNotifier,
        audioService.selectedReciterNotifier,
        audioService.isFullSurahModeNotifier,
        audioService.isSingleVerseNotifier,
        audioService.isContinuousNotifier,
        audioService.hifdhRangeNotifier,
        audioService.verseRepeatTargetNotifier,
        audioService.repeatModeNotifier,
        audioService.sleepTimerMinutesNotifier,
        audioService.stopAtEndOfSurahNotifier,
      ]),
      builder: (context, _) {
        final isPlaying = audioService.isPlayingNotifier.value;
        final activeAyah = audioService.activeAyahNotifier.value;
        final activeSurah = audioService.activeSurahNotifier.value;
        final hasActiveAudio =
            allowAudioControls && activeAyah != null && activeSurah != null;

        return Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: barBg,
            border: Border(top: BorderSide(color: barBorder)),
            boxShadow: palette.shadow,
          ),
          child: hasActiveAudio
              ? MushafMiniPlayer(
                  audioService: audioService,
                  themeMode: themeMode,
                  onPageChanged: onPageChanged,
                  isPlaying: isPlaying,
                  surah: activeSurah,
                  ayah: activeAyah,
                  textColor: textColor,
                  textMutedColor: textMutedColor,
                  pillBg: pillBg,
                  barBorder: barBorder,
                )
              : _buildPageScrubber(
                  context: context,
                  palette: palette,
                  textTheme: textTheme,
                  textColor: textColor,
                  textMutedColor: textMutedColor,
                  barBorder: barBorder,
                  pillBg: pillBg,
                  pageCount: pageCount,
                  showTajweedLegend: showTajweedLegend,
                ),
        );
      },
    );
  }

  Widget _buildPageScrubber({
    required BuildContext context,
    required AppPalette palette,
    required AppTextTheme textTheme,
    required Color textColor,
    required Color textMutedColor,
    required Color barBorder,
    required Color pillBg,
    required int pageCount,
    required bool showTajweedLegend,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── 1. Authentic Medina Mushaf Tajweed Color Legend Strip ───────
        if (showTajweedLegend) ...[
          _buildTajweedLegend(
            context: context,
            palette: palette,
            textTheme: textTheme,
            barBorder: barBorder,
            pillBg: pillBg,
            textColor: textColor,
            textMutedColor: textMutedColor,
          ),
          const SizedBox(height: AppSpace.xxs),
        ],
        // ── 2. Mushaf Page Navigation Range Scrubber ─────────────────────
        Row(
          children: [
            Text(
              'صفحة $currentPage',
              style: textTheme.caption.copyWith(
                color: palette.gold,
                fontWeight: FontWeight.bold,
              ),
            ),
            Expanded(
              child: Slider.adaptive(
                value: currentPage.toDouble(),
                min: 1.0,
                max: pageCount.toDouble(),
                activeColor: palette.gold,
                inactiveColor: barBorder,
                onChanged: (val) {
                  onPageChanged(val.round());
                },
              ),
            ),
            Text(
              '$pageCount',
              style: textTheme.caption.copyWith(color: textMutedColor),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTajweedLegend({
    required BuildContext context,
    required AppPalette palette,
    required AppTextTheme textTheme,
    required Color barBorder,
    required Color pillBg,
    required Color textColor,
    required Color textMutedColor,
  }) {
    final isDarkLegendBg = themeMode == MushafThemeMode.dark ||
        (themeMode == MushafThemeMode.white && palette.isDark);
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        TajweedGuideSheet.show(context);
      },
      borderRadius: AppRadius.pillRadius,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.sm,
          vertical: AppSpace.xxs,
        ),
        decoration: BoxDecoration(
          color: pillBg,
          borderRadius: AppRadius.pillRadius,
          border: Border.all(color: barBorder, width: 0.8),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xxs,
          children: [
            _buildTajweedItem(
              color: TajweedPalette.maddFor(isDarkLegendBg),
              label: 'مدود (4-6)',
              textTheme: textTheme,
              textColor: textColor,
            ),
            _buildTajweedItem(
              color: TajweedPalette.maddShortFor(isDarkLegendBg),
              label: 'حركتان',
              textTheme: textTheme,
              textColor: textColor,
            ),
            _buildTajweedItem(
              color: TajweedPalette.ikhfaaFor(isDarkLegendBg),
              label: 'غنة وإخفاء',
              textTheme: textTheme,
              textColor: textColor,
            ),
            _buildTajweedItem(
              color: TajweedPalette.qalqalahFor(isDarkLegendBg),
              label: 'قلقلة',
              textTheme: textTheme,
              textColor: textColor,
            ),
            _buildTajweedItem(
              color: TajweedPalette.silentFor(isDarkLegendBg),
              label: 'لا يُلفظ',
              textTheme: textTheme,
              textColor: textColor,
            ),
            Icon(
              Icons.info_outline_rounded,
              size: AppIcon.xs,
              color: textMutedColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTajweedItem({
    required Color color,
    required String label,
    required AppTextTheme textTheme,
    required Color textColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpace.xxs),
        Text(label, style: textTheme.captionBold.copyWith(color: textColor)),
      ],
    );
  }
}
