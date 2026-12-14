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
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          color: palette.primary,
                          size: AppIcon.sm,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Flexible(
                          child: Text(
                            '${ShamelaBookCard.levelLabel(book.level)} · ${book.category}',
                            style: textTheme.captionBold.copyWith(
                              color: palette.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasAudio || isDownloaded) ...[
                    const SizedBox(width: AppSpace.xs),
                    Wrap(
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (hasAudio)
                          Builder(
                            builder: (_) {
                              final entry = MutunAudioCatalog.getShamelaEntry(
                                book.id,
                              );
                              final voiceCount = entry?.sources.length ?? 1;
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
                            icon: Icons.offline_pin_rounded,
                            bgColor: palette.primarySoft,
                            fgColor: palette.onPrimarySoft,
                          ),
                      ],
                    ),
                  ],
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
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
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
                      size: AppButtonSize.sm,
                      fullWidth: false,
                      label: 'قراءة',
                      icon: Icons.menu_book_rounded,
                      onPressed: widget.onOpen,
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
                    else if (!isDownloaded)
                      _CompactActionChip(
                        label: 'تحميل',
                        tooltip: 'تحميل للقراءة بدون إنترنت',
                        icon: Icons.cloud_download_outlined,
                        bgColor: palette.surfaceMuted,
                        fgColor: palette.primary,
                        borderColor: palette.border,
                        onTap: widget.onDownload,
                      ),
                    if (shuruh.isNotEmpty)
                      _CompactActionChip(
                        label: 'الشروح (${shuruh.length})',
                        icon: Icons.layers_outlined,
                        bgColor: palette.goldSoft,
                        fgColor: palette.onPrimarySoft,
                        borderColor: palette.gold.withValues(alpha: 0.35),
                        onTap: () => widget.onOpenShuruh(book, shuruh),
                      ),
                  ],
                ),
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

  const _CompactTag({
    required this.text,
    this.icon,
    required this.bgColor,
    required this.fgColor,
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
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.mdRadius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppSize.buttonSmallMinHeight,
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.xs,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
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
                        style: context.text.captionBold.copyWith(
                          color: fgColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return content;
    return Tooltip(message: tooltip!, child: content);
  }
}
