import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_ui.dart';
import '../../../../core/utils/arabic_digits.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../data/services/quran_audio_service.dart';
import 'hifdh_repeat_options_sheet.dart';
import 'mushaf_mini_player_controls.dart';
import 'reciter_selection_sheet.dart';

/// Polished, multi-function bottom audio player for the Medina Mushaf reader.
class MushafMiniPlayer extends StatelessWidget {
  final QuranAudioService audioService;
  final MushafThemeMode themeMode;
  final ValueChanged<int> onPageChanged;
  final bool isPlaying;
  final int surah;
  final int ayah;
  final Color textColor;
  final Color textMutedColor;
  final Color pillBg;
  final Color barBorder;

  const MushafMiniPlayer({
    super.key,
    required this.audioService,
    required this.themeMode,
    required this.onPageChanged,
    required this.isPlaying,
    required this.surah,
    required this.ayah,
    required this.textColor,
    required this.textMutedColor,
    required this.pillBg,
    required this.barBorder,
  });

  static String _formatTimerSeconds(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final playingSurahName = quran.getSurahNameArabic(surah);
    final isLoading = audioService.isLoadingNotifier.value;
    final isFullSurah = audioService.isFullSurahModeNotifier.value;
    final hifdhRange = audioService.hifdhRangeNotifier.value;
    final verseRepeat = audioService.verseRepeatTargetNotifier.value;
    final repeatMode = audioService.repeatModeNotifier.value;
    final isSingleVerse = audioService.isSingleVerseNotifier.value;

    final String statusLabel;
    if (isLoading) {
      statusLabel = 'جارٍ التحميل...';
    } else if (hifdhRange != null) {
      final iterText = hifdhRange.isInfinite
          ? '∞'
          : '${hifdhRange.currentIteration + 1}/${hifdhRange.repeatCount}';
      statusLabel =
          'مقطع حفظ ${hifdhRange.startAyah}–${hifdhRange.endAyah} ($iterText)';
    } else if (isPlaying) {
      statusLabel = 'يُتلى الآن';
    } else {
      statusLabel = 'متوقف مؤقتاً';
    }

    final repeatActive = hifdhRange != null ||
        verseRepeat != 1 ||
        repeatMode != AudioRepeatMode.none;
    final repeatLabel = hifdhRange != null
        ? 'حفظ ${hifdhRange.startAyah}–${hifdhRange.endAyah}'
        : verseRepeat == 0 || repeatMode == AudioRepeatMode.infinite
            ? 'تكرار ∞'
            : verseRepeat > 1
                ? 'تكرار $verseRepeat×'
                : repeatMode == AudioRepeatMode.repeatOnce
                    ? 'تكرار ١×'
                    : 'التكرار';
    final repeatIcon = hifdhRange != null ||
            repeatMode == AudioRepeatMode.infinite ||
            verseRepeat == 0
        ? Icons.all_inclusive_rounded
        : verseRepeat > 1 || repeatMode == AudioRepeatMode.repeatOnce
            ? Icons.repeat_one_rounded
            : Icons.repeat_rounded;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: barBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── 1. Header: Status + Surah/Ayah Jump + Qari Switcher + Close ──
          Row(
            children: [
              Container(
                width: AppUi.iconBoxSize,
                height: AppUi.iconBoxSize,
                decoration: BoxDecoration(
                  color: palette.primarySoft.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: isLoading
                    ? SizedBox(
                        width: AppIcon.sm,
                        height: AppIcon.sm,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.primary,
                        ),
                      )
                    : Icon(
                        isPlaying
                            ? Icons.graphic_eq_rounded
                            : Icons.headphones_rounded,
                        color: palette.primary,
                        size: AppIcon.sm,
                      ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onPageChanged(quran.getPageNumber(surah, ayah));
                        },
                        borderRadius: AppRadius.smRadius,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            vertical: AppSpace.xxs,
                          ),
                          child: Wrap(
                            spacing: AppSpace.xs,
                            runSpacing: AppSpace.xxs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                isFullSurah
                                    ? 'سورة ${getVocalizedSurahName(surah, fallback: playingSurahName)} كاملة'
                                    : '${getVocalizedSurahName(surah, fallback: playingSurahName)} • الآية $ayah',
                                style: textTheme.bodySmall.copyWith(
                                  color: textColor,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Container(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: AppSpace.xs,
                                  vertical: AppSpace.xxs,
                                ),
                                decoration: BoxDecoration(
                                  color: hifdhRange != null
                                      ? palette.goldSoft
                                      : palette.primarySoft.withValues(
                                          alpha: 0.2,
                                        ),
                                  borderRadius: AppRadius.pillRadius,
                                ),
                                child: Text(
                                  statusLabel,
                                  style: textTheme.caption.copyWith(
                                    color: hifdhRange != null
                                        ? palette.gold
                                        : palette.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ReciterQuickSwitchPill(
                      reciterName: audioService.activeReciter.name,
                      foregroundColor: textColor,
                      mutedColor: textMutedColor,
                      borderColor: barBorder,
                      backgroundColor: textColor.withValues(alpha: 0.08),
                      onTap: () => ReciterSelectionSheet.showAndSwitch(
                        context: context,
                        audioService: audioService,
                      ),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: 'إغلاق المشغل',
                color: textMutedColor,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  audioService.stop();
                },
              ),
            ],
          ),

          // ── 2. Seekable Progress Strip ───────────────────────────────────
          MushafAudioProgressStrip(
            audioService: audioService,
            accentColor: palette.primary,
            trackColor: barBorder,
            mutedColor: textMutedColor,
          ),

          const SizedBox(height: AppSpace.xxs),

          // ── 3. Primary Transport Controls (RTL: Prev | Play/Pause | Next) ─
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIconButton(
                icon: Icons.skip_next_rounded,
                tooltip: isFullSurah ? 'السورة السابقة' : 'الآية السابقة',
                color: textColor,
                onPressed: isLoading
                    ? null
                    : isFullSurah || audioService.activeReciter.isSurahBased
                        ? audioService.previousSurah
                        : audioService.previousAyah,
              ),
              if (isFullSurah)
                AppIconButton(
                  icon: Icons.forward_10_rounded,
                  tooltip: 'تراجع 10 ثوانٍ',
                  color: textColor,
                  onPressed: isLoading
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          audioService.seekRelativeSeconds(-10);
                        },
                ),
              const SizedBox(width: AppSpace.sm),
              MushafPlayPauseButton(
                isLoading: isLoading,
                isPlaying: isPlaying,
                palette: palette,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  if (isPlaying) {
                    audioService.pause();
                  } else {
                    audioService.resume();
                  }
                },
              ),
              const SizedBox(width: AppSpace.sm),
              if (isFullSurah)
                AppIconButton(
                  icon: Icons.replay_10_rounded,
                  tooltip: 'تقديم 10 ثوانٍ',
                  color: textColor,
                  onPressed: isLoading
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          audioService.seekRelativeSeconds(10);
                        },
                ),
              AppIconButton(
                icon: Icons.skip_previous_rounded,
                tooltip: isFullSurah ? 'السورة التالية' : 'الآية التالية',
                color: textColor,
                onPressed: isLoading
                    ? null
                    : isFullSurah || audioService.activeReciter.isSurahBased
                        ? audioService.nextSurah
                        : audioService.nextAyah,
              ),
            ],
          ),

          const SizedBox(height: AppSpace.xxs),

          // ── 4. Multi-Function Utility Pills (Mode, Repeat/Hifdh, Speed, Timer)
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xxs,
            children: [
              if (!isFullSurah && hifdhRange == null)
                MushafPlayerUtilityPill(
                  icon: isSingleVerse
                      ? Icons.looks_one_rounded
                      : Icons.playlist_play_rounded,
                  label: isSingleVerse ? 'آية فقط' : 'متابعة',
                  tooltip: isSingleVerse
                      ? 'وضع آية فقط • اضغط للمتابعة التلقائية'
                      : 'التلاوة مستمرة • اضغط للتوقف بعد الآية',
                  isActive: !isSingleVerse,
                  foregroundColor: !isSingleVerse ? palette.primary : textColor,
                  borderColor: !isSingleVerse ? palette.primary : barBorder,
                  backgroundColor: !isSingleVerse
                      ? palette.primarySoft.withValues(alpha: 0.2)
                      : textColor.withValues(alpha: 0.06),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    audioService.setContinuousMode(isSingleVerse);
                  },
                ),
              MushafPlayerUtilityPill(
                icon: repeatIcon,
                label: repeatLabel,
                tooltip: 'خيارات التكرار والحفظ',
                isActive: repeatActive,
                foregroundColor: repeatActive ? palette.gold : textColor,
                borderColor: repeatActive ? palette.gold : barBorder,
                backgroundColor: repeatActive
                    ? palette.goldSoft
                    : textColor.withValues(alpha: 0.06),
                onTap: isLoading
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        if (isFullSurah) {
                          audioService.cycleRepeatMode();
                        } else {
                          HifdhRepeatOptionsSheet.show(
                            context,
                            audioService: audioService,
                            surahNumber: surah,
                            currentAyah: ayah,
                          );
                        }
                      },
              ),
              ValueListenableBuilder<double>(
                valueListenable: audioService.speedNotifier,
                builder: (context, speed, _) {
                  final speedActive = (speed - 1.0).abs() > 0.01;
                  return MushafPlayerUtilityPill(
                    icon: Icons.speed_rounded,
                    label: '${speed == 1.0 ? "1" : speed}×',
                    tooltip: 'سرعة التلاوة $speed×',
                    isActive: speedActive,
                    foregroundColor: speedActive ? palette.primary : textColor,
                    borderColor: speedActive ? palette.primary : barBorder,
                    backgroundColor: speedActive
                        ? palette.primarySoft.withValues(alpha: 0.2)
                        : textColor.withValues(alpha: 0.06),
                    onTap: isLoading
                        ? null
                        : () => showMushafPlayerSpeedSheet(
                              context: context,
                              audioService: audioService,
                              currentSpeed: speed,
                            ),
                  );
                },
              ),
              ValueListenableBuilder<int?>(
                valueListenable: audioService.sleepTimerRemainingSecondsNotifier,
                builder: (context, remainingSeconds, _) {
                  final stopAtEnd = audioService.stopAtEndOfSurahNotifier.value;
                  final timerActive = remainingSeconds != null || stopAtEnd;
                  final timerLabel = remainingSeconds != null
                      ? _formatTimerSeconds(remainingSeconds)
                      : stopAtEnd
                          ? 'نهاية السورة'
                          : 'المؤقت';
                  return MushafPlayerUtilityPill(
                    icon: timerActive
                        ? Icons.bedtime_rounded
                        : Icons.bedtime_outlined,
                    label: timerLabel,
                    tooltip: 'مؤقت إيقاف التلاوة',
                    isActive: timerActive,
                    foregroundColor: timerActive ? palette.gold : textColor,
                    borderColor: timerActive ? palette.gold : barBorder,
                    backgroundColor: timerActive
                        ? palette.goldSoft
                        : textColor.withValues(alpha: 0.06),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      showMushafPlayerSleepTimerSheet(
                        context: context,
                        audioService: audioService,
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
