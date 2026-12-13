import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../data/catalogs/mutun_audio_catalog.dart';
import '../../data/models/shamela_models.dart';
import '../../data/services/shamela_service.dart';

/// Compact, scannable book card for Maktaba Shamela with concise level/category
/// badges, unified author-page metadata, and streamlined read/download/shuruh actions.
class ShamelaBookCard extends StatefulWidget {
  final ShamelaBook book;
  final bool isDownloaded;
  final double? downloadProgress;
  final VoidCallback onOpen;
  final VoidCallback onDownload;
  final void Function(ShamelaBook parent, List<ShamelaBook> shuruh)
      onOpenShuruh;

  const ShamelaBookCard({
    super.key,
    required this.book,
    required this.isDownloaded,
    required this.downloadProgress,
    required this.onOpen,
    required this.onDownload,
    required this.onOpenShuruh,
  });

  static String levelLabel(int level) {
    switch (level) {
      case 1:
        return 'تمهيدي';
      case 2:
        return 'تأصيلي';
      case 3:
        return 'مطولات';
      default:
        return 'عام';
    }
  }

  @override
  State<ShamelaBookCard> createState() => _ShamelaBookCardState();
}

class _ShamelaBookCardState extends State<ShamelaBookCard> {
  late Future<bool> _isDownloadedFuture;

  @override
  void initState() {
    super.initState();
    _isDownloadedFuture = ShamelaService.isBookDownloaded(widget.book.id);
  }

  @override
  void didUpdateWidget(covariant ShamelaBookCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.book.id != oldWidget.book.id ||
        widget.isDownloaded != oldWidget.isDownloaded) {
      _isDownloadedFuture = ShamelaService.isBookDownloaded(widget.book.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final book = widget.book;
    final shuruh = ShamelaService.getShuruh(book.id);
    final hasAudio = MutunAudioCatalog.hasShamelaAudio(book.id);
    final parentBook = book.parentBookId != null
        ? ShamelaService.getParentBook(book.parentBookId!)
        : null;
    final effectivePages =
        ShamelaService.getEffectiveTotalPages(book.id, book.totalPages);

    return FutureBuilder<bool>(
      future: _isDownloadedFuture,
      initialData: widget.isDownloaded,
      builder: (context, snapshot) {
        final isDownloaded = snapshot.data ?? widget.isDownloaded;

        return AppCard(
          onTap: widget.onOpen,
          padding: const EdgeInsetsDirectional.all(AppSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AppIcon.xl,
                    height: AppIcon.xl,
                    decoration: BoxDecoration(
                      color: palette.surfaceMuted,
                      borderRadius: AppRadius.smRadius,
                      border: Border.all(color: palette.border, width: 0.8),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.auto_stories_outlined,
                      color: palette.primary,
                      size: AppIcon.sm,
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpace.xs,
                          runSpacing: AppSpace.xxs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _CompactTag(
                              text: ShamelaBookCard.levelLabel(book.level),
                              bgColor: palette.surfaceRaised,
                              fgColor: palette.textMuted,
                              borderColor: palette.border,
                            ),
                            _CompactTag(
                              text: book.category,
                              bgColor: palette.surfaceMuted,
                              fgColor: palette.textMuted,
                            ),
                            if (hasAudio)
                              Builder(
                                builder: (_) {
                                  final entry =
                                      MutunAudioCatalog.getShamelaEntry(
                                    book.id,
                                  );
                                  final voiceCount =
                                      entry?.sources.length ?? 1;
                                  final badgeText = voiceCount > 1
                                      ? 'صوتي · $voiceCount'
                                      : 'صوتي';
                                  return _CompactTag(
                                    text: badgeText,
                                    icon: Icons.graphic_eq_rounded,
                                    bgColor: palette.goldSoft,
                                    fgColor: palette.onPrimarySoft,
                                  );
                                },
                              ),
                            if (isDownloaded)
                              _CompactTag(
                                text: 'محفوظ',
                                bgColor: palette.primarySoft,
                                fgColor: palette.onPrimarySoft,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.xxs),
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
                        const SizedBox(height: AppSpace.xxs),
                        Text.rich(
                          TextSpan(
                            text: book.author,
                            style: textTheme.captionBold.copyWith(
                              color: palette.primary,
                            ),
                            children: [
                              if (book.authorDeath != null)
                                TextSpan(
                                  text: ' (${book.authorDeath})',
                                  style: textTheme.caption.copyWith(
                                    color: palette.textMuted,
                                  ),
                                ),
                              TextSpan(
                                text: ' · $effectivePages صفحة',
                                style: textTheme.caption.copyWith(
                                  color: palette.textSubtle,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (parentBook != null) ...[
                const SizedBox(height: AppSpace.xs),
                Text(
                  'شرح لمتن: ${parentBook.title}',
                  style: textTheme.captionBold.copyWith(color: palette.primary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ] else if (book.description.isNotEmpty) ...[
                const SizedBox(height: AppSpace.xs),
                Text(
                  book.description,
                  style: textTheme.caption.copyWith(
                    color: palette.textMuted,
                    height: 1.35,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: AppSpace.sm),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpace.xs,
                runSpacing: AppSpace.xs,
                children: [
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (shuruh.isNotEmpty)
                        _CompactActionChip(
                          label: 'الشروح (${shuruh.length})',
                          icon: Icons.layers_outlined,
                          bgColor: palette.goldSoft,
                          fgColor: palette.gold,
                          borderColor: palette.gold.withValues(alpha: 0.4),
                          onTap: () => widget.onOpenShuruh(book, shuruh),
                        ),
                      if (widget.downloadProgress != null)
                        Container(
                          constraints:
                              const BoxConstraints(minHeight: AppSize.tap),
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.sm,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: AppIcon.sm,
                                height: AppIcon.sm,
                                child: CircularProgressIndicator(
                                  value: widget.downloadProgress,
                                  color: palette.primary,
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: AppSpace.xs),
                              Text(
                                '${(widget.downloadProgress! * 100).toInt()}%',
                                style: textTheme.captionBold.copyWith(
                                  color: palette.primary,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (isDownloaded)
                        _CompactTag(
                          text: 'دون إنترنت',
                          icon: Icons.offline_pin_rounded,
                          bgColor: palette.surfaceMuted,
                          fgColor: palette.success,
                        )
                      else
                        _CompactActionChip(
                          label: 'تحميل',
                          tooltip: 'تحميل للقراءة بدون إنترنت',
                          icon: Icons.cloud_download_outlined,
                          bgColor: palette.surfaceMuted,
                          fgColor: palette.primary,
                          borderColor: palette.border,
                          onTap: widget.onDownload,
                        ),
                    ],
                  ),
                  AppButton(
                    size: AppButtonSize.sm,
                    label: 'قراءة',
                    icon: Icons.menu_book_rounded,
                    onPressed: widget.onOpen,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CompactTag extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color bgColor;
  final Color fgColor;
  final Color? borderColor;

  const _CompactTag({
    required this.text,
    this.icon,
    required this.bgColor,
    required this.fgColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.pillRadius,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 0.7)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppIcon.sm, color: fgColor),
            const SizedBox(width: AppSpace.xxs),
          ],
          Flexible(
            child: Text(
              text,
              style: context.text.captionBold.copyWith(color: fgColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactActionChip extends StatelessWidget {
  final String label;
  final String? tooltip;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _CompactActionChip({
    required this.label,
    this.tooltip,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Semantics(
      button: true,
      label: tooltip ?? label,
      child: Material(
        color: bgColor,
        borderRadius: AppRadius.mdRadius,
        child: InkWell(
          borderRadius: AppRadius.mdRadius,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.sm,
              vertical: AppSpace.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: AppIcon.sm, color: fgColor),
                const SizedBox(width: AppSpace.xs),
                Flexible(
                  child: Text(
                    label,
                    style: context.text.captionBold.copyWith(color: fgColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return content;
    return Tooltip(message: tooltip!, child: content);
  }
}
