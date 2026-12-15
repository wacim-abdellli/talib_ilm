import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../data/services/quran_audio_service.dart';

/// Opens a compact 1-tap playback speed sheet for the active Quran player.
Future<void> showMushafPlayerSpeedSheet({
  required BuildContext context,
  required QuranAudioService audioService,
  required double currentSpeed,
}) {
  const speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
  return AppSheet.show<void>(
    context: context,
    builder: (ctx) {
      final palette = ctx.palette;
      final textTheme = ctx.text;
      return Container(
        padding: const EdgeInsetsDirectional.all(AppSpace.lg),
        decoration: BoxDecoration(
          color: palette.surfaceRaised,
          borderRadius: AppRadius.sheetTopRadius,
          border: Border.all(color: palette.border),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'سرعة التلاوة',
                textAlign: TextAlign.center,
                style: textTheme.titleSmall.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: speeds.map((speed) {
                  final selected = (currentSpeed - speed).abs() < 0.01;
                  return ChoiceChip(
                    label: Text(
                      '${speed == 1.0 ? "1.0" : speed}×',
                      style: textTheme.label.copyWith(
                        color: selected ? palette.onPrimary : palette.text,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    selected: selected,
                    selectedColor: palette.primary,
                    backgroundColor: palette.surfaceMuted,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.pillRadius,
                      side: BorderSide(
                        color: selected ? palette.primary : palette.border,
                      ),
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      audioService.setPlaybackSpeed(speed);
                      Navigator.of(ctx).pop();
                    },
                  );
                }).toList(),
              ),
            ],
            ),
          ),
        ),
      );
    },
  );
}

/// Opens a sleep-timer sheet for pausing playback after a duration or surah end.
Future<void> showMushafPlayerSleepTimerSheet({
  required BuildContext context,
  required QuranAudioService audioService,
}) {
  const presets = [15, 30, 45, 60];
  return AppSheet.show<void>(
    context: context,
    builder: (ctx) {
      final palette = ctx.palette;
      final textTheme = ctx.text;
      final activeMinutes = audioService.sleepTimerMinutesNotifier.value;
      final stopAtEnd = audioService.stopAtEndOfSurahNotifier.value;
      final hasTimer = activeMinutes != null || stopAtEnd;
      return Container(
        padding: const EdgeInsetsDirectional.all(AppSpace.lg),
        decoration: BoxDecoration(
          color: palette.surfaceRaised,
          borderRadius: AppRadius.sheetTopRadius,
          border: Border.all(color: palette.border),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'مؤقت إيقاف التلاوة',
                textAlign: TextAlign.center,
                style: textTheme.titleSmall.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: [
                  ...presets.map((mins) {
                    final selected = !stopAtEnd && activeMinutes == mins;
                    return ChoiceChip(
                      label: Text(
                        '$mins دقيقة',
                        style: textTheme.label.copyWith(
                          color: selected ? palette.onPrimary : palette.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      selected: selected,
                      selectedColor: palette.primary,
                      backgroundColor: palette.surfaceMuted,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        audioService.setSleepTimer(mins);
                        Navigator.of(ctx).pop();
                      },
                    );
                  }),
                  ChoiceChip(
                    label: Text(
                      'نهاية السورة',
                      style: textTheme.label.copyWith(
                        color: stopAtEnd ? palette.onPrimary : palette.text,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    selected: stopAtEnd,
                    selectedColor: palette.gold,
                    backgroundColor: palette.surfaceMuted,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      audioService.setSleepTimer(null, atEndOfSurah: true);
                      Navigator.of(ctx).pop();
                    },
                  ),
                ],
              ),
              if (hasTimer) ...[
                const SizedBox(height: AppSpace.md),
                AppButton.tonal(
                  label: 'إلغاء المؤقت',
                  icon: Icons.timer_off_rounded,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    audioService.setSleepTimer(null);
                    Navigator.of(ctx).pop();
                  },
                ),
              ],
            ],
            ),
          ),
        ),
      );
    },
  );
}

/// Live progress slider and tabular timestamps for the Mushaf mini-player.
class MushafAudioProgressStrip extends StatelessWidget {
  final QuranAudioService audioService;
  final Color accentColor;
  final Color trackColor;
  final Color mutedColor;

  const MushafAudioProgressStrip({
    super.key,
    required this.audioService,
    required this.accentColor,
    required this.trackColor,
    required this.mutedColor,
  });

  static String formatDuration(Duration d) {
    final totalSec = d.inSeconds < 0 ? 0 : d.inSeconds;
    final hours = totalSec ~/ 3600;
    final minutes = (totalSec % 3600) ~/ 60;
    final seconds = totalSec % 60;
    final mStr = minutes.toString().padLeft(2, '0');
    final sStr = seconds.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$mStr:$sStr';
    return '$mStr:$sStr';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.text;
    return StreamBuilder<Duration?>(
      stream: audioService.durationStream,
      initialData: audioService.duration,
      builder: (context, durSnap) {
        final duration = durSnap.data ?? Duration.zero;
        final totalMs = duration.inMilliseconds;
        return StreamBuilder<Duration>(
          stream: audioService.positionStream,
          initialData: audioService.position,
          builder: (context, posSnap) {
            final position = posSnap.data ?? Duration.zero;
            final posMs = totalMs > 0
                ? position.inMilliseconds.clamp(0, totalMs)
                : 0;
            return Row(
              children: [
                Text(
                  formatDuration(position),
                  style: textTheme.caption.copyWith(color: mutedColor),
                ),
                Expanded(
                  child: SizedBox(
                    height: AppSize.buttonSmallMinHeight,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 12,
                        ),
                      ),
                      child: Slider(
                        value: posMs.toDouble(),
                        min: 0.0,
                        max: totalMs > 0 ? totalMs.toDouble() : 1.0,
                        activeColor: accentColor,
                        inactiveColor: trackColor,
                        onChanged: totalMs > 0
                            ? (val) => audioService.seekMilliseconds(val.round())
                            : null,
                      ),
                    ),
                  ),
                ),
                Text(
                  formatDuration(duration),
                  style: textTheme.caption.copyWith(color: mutedColor),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Primary elevated play/pause button with loading spinner inside Mushaf player.
class MushafPlayPauseButton extends StatelessWidget {
  final bool isLoading;
  final bool isPlaying;
  final AppPalette palette;
  final VoidCallback onTap;

  const MushafPlayPauseButton({
    super.key,
    required this.isLoading,
    required this.isPlaying,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isLoading
          ? 'جارٍ تحميل التلاوة'
          : isPlaying
              ? 'إيقاف التلاوة مؤقتًا'
              : 'استئناف التلاوة',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          borderRadius: AppRadius.pillRadius,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: AppSize.tap,
              minHeight: AppSize.tap,
            ),
            decoration: BoxDecoration(
              color: palette.primary,
              shape: BoxShape.circle,
              boxShadow: palette.shadow,
            ),
            alignment: Alignment.center,
            child: isLoading
                ? SizedBox(
                    width: AppIcon.sm,
                    height: AppIcon.sm,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.onPrimary,
                    ),
                  )
                : Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: palette.onPrimary,
                    size: AppIcon.md,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Accessible pill action button with minimum 48dp touch area.
class MushafPlayerUtilityPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final bool isActive;
  final Color foregroundColor;
  final Color borderColor;
  final Color backgroundColor;
  final VoidCallback? onTap;

  const MushafPlayerUtilityPill({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.isActive,
    required this.foregroundColor,
    required this.borderColor,
    required this.backgroundColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = context.text;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSize.tap,
                minWidth: AppSize.tap,
              ),
              child: Center(
                widthFactor: 1.0,
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: AppSpace.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: AppIcon.xs, color: foregroundColor),
                      const SizedBox(width: AppSpace.xxs),
                      Text(
                        label,
                        style: textTheme.caption.copyWith(
                          color: foregroundColor,
                          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
