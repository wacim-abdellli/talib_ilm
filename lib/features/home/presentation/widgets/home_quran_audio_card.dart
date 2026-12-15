import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../quran/data/services/quran_audio_service.dart';

/// Home card surfacing on-demand Quran recitations (streaming & offline
/// downloads) right above the Live Quran Radio card.
class HomeQuranAudioCard extends StatelessWidget {
  final VoidCallback onTap;

  const HomeQuranAudioCard({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final audioService = QuranAudioService();

    return AnimatedBuilder(
      animation: Listenable.merge([
        audioService.activeSurahNotifier,
        audioService.isPlayingNotifier,
        audioService.selectedReciterNotifier,
      ]),
      builder: (context, _) {
        final activeSurah = audioService.activeSurahNotifier.value;
        final isPlaying =
            activeSurah != null && audioService.isPlayingNotifier.value;
        final reciterName = audioService.activeReciter.name;
        final surahName =
            activeSurah != null ? quran.getSurahNameArabic(activeSurah) : null;

        final badgeLabel = isPlaying ? 'جارٍ الاستماع' : 'استماع وتنزيل';
        final title = isPlaying && surahName != null
            ? 'سورة $surahName'
            : 'تلاوات القرآن الكريم';
        final subtitle = isPlaying
            ? '$reciterName • انقر لإدارة التلاوات'
            : 'استمع مباشرة لأشهر القراء أو نزّل السور دون إنترنت';

        return AppCard(
          color: palette.surfaceRaised,
          border: Border.all(
            color: isPlaying
                ? palette.gold.withValues(alpha: 0.45)
                : palette.border,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          onTap: onTap,
          child: Row(
            children: [
              Container(
                width: AppSize.buttonH,
                height: AppSize.buttonH,
                decoration: BoxDecoration(
                  color: isPlaying ? palette.primarySoft : palette.goldSoft,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: Center(
                  child: Icon(
                    isPlaying ? Icons.graphic_eq_rounded : Icons.headphones_rounded,
                    size: AppIcon.lg,
                    color: isPlaying ? palette.primary : palette.gold,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: AppIcon.xs,
                          height: AppIcon.xs,
                          decoration: BoxDecoration(
                            color: isPlaying ? palette.primary : palette.gold,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Flexible(
                          child: Text(
                            badgeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.captionBold.copyWith(
                              color: isPlaying ? palette.primary : palette.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall.copyWith(
                        color: palette.text,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.caption.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Icon(
                Icons.chevron_left_rounded,
                size: AppIcon.md,
                color: palette.textMuted,
              ),
            ],
          ),
        );
      },
    );
  }
}
