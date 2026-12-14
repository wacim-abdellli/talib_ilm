import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../data/catalogs/mutun_audio_catalog.dart';
import '../../data/catalogs/mutun_digital_catalog.dart';
import '../../data/models/book_progress_model.dart';
import '../../data/models/mutun_models.dart';
import '../../data/services/mutun_audio_service.dart';
import 'mutun_rosette_icon.dart';

/// Compact, calm scholarly card for syllabus mutun with reading and recitation actions.
class IlmMutnCard extends StatelessWidget {
  final IlmBook book;
  final BookProgress? progress;
  final VoidCallback onOpenReader;
  final VoidCallback onToggleFavorite;
  final bool? isFavoriteOverride;
  final bool showLevelBadge;

  const IlmMutnCard({
    super.key,
    required this.book,
    required this.progress,
    required this.onOpenReader,
    required this.onToggleFavorite,
    this.isFavoriteOverride,
    this.showLevelBadge = true,
  });

  Future<void> _startAudioStream(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final audioService = MutunAudioService();
    await audioService.syncReciterForBook(book.id);
    final reciter = audioService.effectiveReciterForBook(book.id);
    final audioUrl =
        MutunAudioCatalog.getAudioUrl(book.id, reciterId: reciter.id) ?? '';
    final totalParas =
        MutunAudioCatalog.getTotalParagraphs(book.id, reciterId: reciter.id);

    audioService.setSelectedReciter(reciter, forBookId: book.id);
    audioService.playMatnAudio(
      bookId: book.id,
      audioUrl: audioUrl,
      paragraphIndex: 1,
      totalParagraphs: totalParas,
    );
    onOpenReader();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final digitalEntry = MutunDigitalCatalog.getEntry(book.id);
    final totalPages = digitalEntry != null && digitalEntry.totalPages > 0
        ? digitalEntry.totalPages
        : (book.totalPages > 0 ? book.totalPages : 1);
    final currentPage = progress?.currentPage ?? 0;
    final isCompleted = progress?.isCompleted ?? false;
    final isStarted = !isCompleted && currentPage > 1;
    final progressPercent = (progress?.progressPercentage ?? 0).round();
    final hasAudio = MutunAudioCatalog.hasAudio(book.id);
    final reciters = hasAudio
        ? MutunAudioCatalog.getRecitersForBook(book.id)
        : const <MutunReciter>[];
    final isFavorite = isFavoriteOverride ?? (progress?.isFavorite ?? false);
    final levelColors = palette.mutunLevel(book.level);

    return AppCard(
      onTap: onOpenReader,
      padding: const EdgeInsetsDirectional.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (showLevelBadge)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: levelColors.bg,
                              borderRadius: AppRadius.pillRadius,
                              border: Border.all(
                                color:
                                    levelColors.border.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MutunRosetteIcon(
                                  size: AppIcon.sm,
                                  color: levelColors.fg,
                                ),
                                const SizedBox(width: AppSpace.xs),
                                Flexible(
                                  child: Text(
                                    book.level,
                                    style: textTheme.captionBold.copyWith(
                                      color: levelColors.fg,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.sm,
                            vertical: AppSpace.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surfaceMuted,
                            borderRadius: AppRadius.pillRadius,
                          ),
                          child: Text(
                            book.subject,
                            style: textTheme.captionBold.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                        if (isCompleted)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: palette.success.withValues(alpha: 0.12),
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Text(
                              'مُكتمل',
                              style: textTheme.captionBold.copyWith(
                                color: palette.success,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      book.title,
                      style: textTheme.bodyBold.copyWith(
                        color: palette.text,
                        fontWeight: FontWeight.bold,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: isFavorite ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
                child: SizedBox(
                  width: AppSize.tap,
                  height: AppSize.tap,
                  child: IconButton(
                    tooltip: isFavorite
                        ? 'إزالة من المفضلة'
                        : 'إضافة إلى المفضلة',
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFavorite ? palette.error : palette.textMuted,
                      size: AppIcon.md,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onToggleFavorite();
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text.rich(
            TextSpan(
              text: book.author,
              style: textTheme.captionBold.copyWith(color: palette.primary),
              children: [
                TextSpan(
                  text: ' · $totalPages صفحة',
                  style: textTheme.caption.copyWith(color: palette.textSubtle),
                ),
                if (isStarted)
                  TextSpan(
                    text: ' · $progressPercent% مكتمل',
                    style: textTheme.captionBold.copyWith(
                      color: palette.gold,
                    ),
                  ),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (book.description.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              book.description,
              style: textTheme.caption.copyWith(
                color: palette.textMuted,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (hasAudio && reciters.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xs),
            Row(
              children: [
                Icon(
                  Icons.graphic_eq_rounded,
                  size: AppIcon.sm,
                  color: palette.gold,
                ),
                const SizedBox(width: AppSpace.xs),
                Expanded(
                  child: Text(
                    reciters.first.name,
                    style: textTheme.captionBold.copyWith(
                      color: palette.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppButton(
                  label: 'قراءة المتن',
                  icon: Icons.menu_book_rounded,
                  variant: AppButtonVariant.primary,
                  size: AppButtonSize.sm,
                  fullWidth: false,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onOpenReader();
                  },
                ),
                if (hasAudio)
                  AppButton(
                    label: reciters.length > 1
                        ? 'استماع (${reciters.length})'
                        : 'استماع',
                    icon: Icons.play_arrow_rounded,
                    variant: AppButtonVariant.tonal,
                    size: AppButtonSize.sm,
                    fullWidth: false,
                    onPressed: () => _startAudioStream(context),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
