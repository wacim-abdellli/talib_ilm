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

/// Clean, balanced bottom audio player for the Medina Mushaf reader.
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

  void _cycleEasyRepeat(bool isFullSurah) {
    HapticFeedback.selectionClick();
    if (isFullSurah) {
      audioService.cycleRepeatMode();
      return;
    }
    final currentVerseRepeat = audioService.verseRepeatTargetNotifier.value;
    final repeatMode = audioService.repeatModeNotifier.value;
    if (repeatMode == AudioRepeatMode.infinite || currentVerseRepeat == 0) {
      audioService.setVerseRepeatCount(1);
    } else if (currentVerseRepeat <= 1) {
      audioService.setVerseRepeatCount(2);
    } else if (currentVerseRepeat == 2) {
      audioService.setVerseRepeatCount(0);
    } else {
      audioService.setVerseRepeatCount(1);
    }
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

    final bool repeatActive;
    final IconData repeatIcon;
    final String repeatTooltip;
    final String? repeatBadgeText;
    if (isFullSurah) {
      repeatActive = repeatMode != AudioRepeatMode.none;
      repeatIcon = switch (repeatMode) {
        AudioRepeatMode.none => Icons.repeat_rounded,
        AudioRepeatMode.repeatOnce => Icons.repeat_one_rounded,
        AudioRepeatMode.infinite => Icons.all_inclusive_rounded,
      };
      repeatTooltip = switch (repeatMode) {
        AudioRepeatMode.none => 'تكرار السورة: معطل',
        AudioRepeatMode.repeatOnce => 'تكرار السورة: مرة واحدة',
        AudioRepeatMode.infinite => 'تكرار السورة: مستمر (∞)',
      };
      repeatBadgeText = switch (repeatMode) {
        AudioRepeatMode.none => null,
        AudioRepeatMode.repeatOnce => 'تكرار السورة مرة',
        AudioRepeatMode.infinite => 'تكرار مستمر ∞',
      };
    } else {
      final isInfinite =
          repeatMode == AudioRepeatMode.infinite || verseRepeat == 0;
      repeatActive = isInfinite || verseRepeat > 1;
      repeatIcon = isInfinite
          ? Icons.all_inclusive_rounded
          : verseRepeat > 1
              ? Icons.repeat_one_rounded
              : Icons.repeat_rounded;
      repeatTooltip = isInfinite
          ? 'تكرار الآية: مستمر (∞) • اضغط للإيقاف'
          : verseRepeat == 2
              ? 'تكرار الآية: مرة واحدة • اضغط للتكرار المستمر'
              : verseRepeat > 2
                  ? 'تكرار الآية $verseRepeat× • اضغط للإيقاف'
                  : 'تكرار الآية: معطل • اضغط للتكرار مرة واحدة';
      repeatBadgeText = isInfinite
          ? 'تكرار ∞'
          : verseRepeat == 2
              ? 'تكرار مرة واحدة'
              : verseRepeat > 2
                  ? 'تكرار $verseRepeat×'
                  : null;
    }

    final hifdhActive = hifdhRange != null;
    final hifdhLabel = hifdhActive
        ? 'حفظ ${hifdhRange.startAyah}–${hifdhRange.endAyah}'
        : 'الحفظ';

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.sm,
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
          // ── 1. Clean Header: Avatar + Surah/Ayah + Qari Picker + Close ───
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
                              if (repeatBadgeText != null && !hifdhActive)
                                Container(
                                  padding:
                                      const EdgeInsetsDirectional.symmetric(
                                    horizontal: AppSpace.xs,
                                    vertical: AppSpace.xxs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.goldSoft,
                                    borderRadius: AppRadius.pillRadius,
                                  ),
                                  child: Text(
                                    repeatBadgeText,
                                    style: textTheme.caption.copyWith(
                                      color: palette.gold,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              if (hifdhActive)
                                Container(
                                  padding:
                                      const EdgeInsetsDirectional.symmetric(
                                    horizontal: AppSpace.xs,
                                    vertical: AppSpace.xxs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.goldSoft,
                                    borderRadius: AppRadius.pillRadius,
                                  ),
                                  child: Text(
                                    'حفظ ${hifdhRange.startAyah}–${hifdhRange.endAyah}',
                                    style: textTheme.caption.copyWith(
                                      color: palette.gold,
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
                      backgroundColor: textColor.withValues(alpha: 0.06),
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

          // ── 3. Main Transport Bar (Repeat | Prev | Play/Pause | Next | Speed)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppIconButton(
                icon: repeatIcon,
                tooltip: repeatTooltip,
                color: repeatActive ? palette.gold : textMutedColor,
                onPressed: isLoading ? null : () => _cycleEasyRepeat(isFullSurah),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIconButton(
                        icon: Icons.skip_next_rounded,
                        tooltip: isFullSurah ? 'السورة السابقة' : 'الآية السابقة',
                        color: textColor,
                        onPressed: isLoading
                            ? null
                            : isFullSurah ||
                                    audioService.activeReciter.isSurahBased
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
                      const SizedBox(width: AppSpace.xs),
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
                      const SizedBox(width: AppSpace.xs),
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
                            : isFullSurah ||
                                    audioService.activeReciter.isSurahBased
                                ? audioService.nextSurah
                                : audioService.nextAyah,
                      ),
                    ],
                  ),
                ),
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
            ],
          ),

          const SizedBox(height: AppSpace.xxs),
          Divider(height: 1, color: barBorder.withValues(alpha: 0.5)),
          const SizedBox(height: AppSpace.xxs),

          // ── 4. Calm Secondary Actions (Continue/Single · Hifdh · Timer) ─
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xxs,
            children: [
              if (!isFullSurah && !hifdhActive)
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
                icon: Icons.auto_stories_outlined,
                label: hifdhLabel,
                tooltip: 'خطة الحفظ وتكرار مقطع',
                isActive: hifdhActive,
                foregroundColor: hifdhActive ? palette.gold : textColor,
                borderColor: hifdhActive ? palette.gold : barBorder,
                backgroundColor: hifdhActive
                    ? palette.goldSoft
                    : textColor.withValues(alpha: 0.06),
                onTap: isLoading
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        HifdhRepeatOptionsSheet.show(
                          context,
                          audioService: audioService,
                          surahNumber: surah,
                          currentAyah: ayah,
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
