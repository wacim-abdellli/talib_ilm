import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/models/favorite_item.dart';
import '../../../../core/services/favorites_service.dart';
import '../../../../core/services/hadith_favorites_service.dart';
import '../../../../core/utils/app_share.dart';
import '../../../../shared/widgets/app_snackbar.dart';
import '../../../../shared/widgets/scholarly_card_chrome.dart';
import '../../data/models/hadith_models.dart';

class HadithCard extends StatefulWidget {
  final GradedHadith hadith;
  final bool initiallyExpanded;
  final double fontScale;
  final String? homeHeaderTitle;
  final VoidCallback? onRefreshHadith;
  final bool isRefreshing;
  final VoidCallback? onOpenExplorer;
  final String exploreButtonLabel;

  const HadithCard({
    super.key,
    required this.hadith,
    this.initiallyExpanded = false,
    this.fontScale = 1.0,
    this.homeHeaderTitle,
    this.onRefreshHadith,
    this.isRefreshing = false,
    this.onOpenExplorer,
    this.exploreButtonLabel = 'المزيد',
  });

  @override
  State<HadithCard> createState() => _HadithCardState();
}

class _HadithCardState extends State<HadithCard> {
  final HadithFavoritesService _favService = HadithFavoritesService();
  late bool _isExpanded;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    _checkFavorite();
  }

  @override
  void didUpdateWidget(covariant HadithCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hadith.id != widget.hadith.id) {
      _checkFavorite();
    }
  }

  Future<void> _checkFavorite() async {
    final legacySaved = await _favService.isSaved(
      widget.hadith.toLegacyHadith(),
    );
    final hadithId = widget.hadith.id.isNotEmpty
        ? widget.hadith.id
        : widget.hadith.matn.hashCode.toString();
    final generalSaved = await FavoritesService().isFavorite(
      FavoriteType.hadith,
      hadithId,
    );
    final fav = legacySaved || generalSaved;
    if (mounted) setState(() => _isFavorite = fav);
  }

  Future<void> _toggleFavorite() async {
    HapticFeedback.lightImpact();
    final next = await _favService.toggleSaved(widget.hadith.toLegacyHadith());
    final hadithId = widget.hadith.id.isNotEmpty
        ? widget.hadith.id
        : widget.hadith.matn.hashCode.toString();
    final favItem = FavoriteItem(
      type: FavoriteType.hadith,
      id: hadithId,
      title: widget.hadith.title.isNotEmpty
          ? widget.hadith.title
          : widget.hadith.matn,
      subtitle: widget.hadith.source.isNotEmpty
          ? '${widget.hadith.source} • ${widget.hadith.category}'
          : widget.hadith.category,
    );
    if (next) {
      await FavoritesService().add(favItem);
    } else {
      await FavoritesService().remove(FavoriteType.hadith, favItem.id);
    }
    if (!mounted) return;
    setState(() => _isFavorite = next);
    AppSnackbar.success(
      context,
      next ? 'تم حفظ الحديث في المفضلة بنجاح' : 'تمت إزالة الحديث من المفضلة',
    );
  }

  void _copyHadith() {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: widget.hadith.toShareText()));
    AppSnackbar.success(context, 'تم نسخ الحديث الشريف بنجاح');
  }

  void _shareHadith() {
    HapticFeedback.lightImpact();
    AppShare.share(context, widget.hadith.toShareText());
  }

  Widget _buildGradeBadge(AppPalette palette, AppTextTheme textTheme) {
    final isSahih = widget.hadith.isSahih;
    final accent = isSahih ? palette.gold : palette.primary;
    final bg = isSahih ? palette.goldSoft : palette.primarySoft;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: accent),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, size: AppIcon.sm, color: accent),
          const SizedBox(width: AppSpace.xxs),
          Flexible(
            child: Text(
              widget.hadith.grade,
              style: textTheme.captionBold.copyWith(color: accent),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberBadge(AppPalette palette, AppTextTheme textTheme) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: palette.primarySoft,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: palette.primary.withValues(alpha: 0.45)),
      ),
      child: Text(
        '#${widget.hadith.number}',
        style: textTheme.captionBold.copyWith(color: palette.primary),
      ),
    );
  }

  Widget _buildBenefitsToggle(AppPalette palette, AppTextTheme textTheme) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _isExpanded = !_isExpanded);
      },
      borderRadius: AppRadius.pillRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.tap),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isExpanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: AppIcon.md,
                color: palette.primary,
              ),
              const SizedBox(width: AppSpace.xs),
              Flexible(
                child: Text(
                  _isExpanded ? 'إخفاء الفوائد' : 'عرض الفوائد',
                  style: textTheme.labelBold.copyWith(color: palette.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitsDrawer(AppPalette palette, AppTextTheme textTheme) {
    return AnimatedSize(
      duration: AppMotion.base,
      curve: AppMotion.easeOut,
      alignment: AlignmentDirectional.topCenter,
      child: _isExpanded && widget.hadith.benefits.isNotEmpty
          ? Padding(
              padding: const EdgeInsetsDirectional.only(top: AppSpace.md),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsetsDirectional.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: AppIcon.sm,
                          color: palette.primary,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Expanded(
                          child: Text(
                            'الفوائد والدروس المستفادة',
                            style: textTheme.captionBold.copyWith(
                              color: palette.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      widget.hadith.benefits,
                      style: textTheme.bodySmall.copyWith(
                        color: palette.text,
                        height: 1.65,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final isHomeMode = widget.homeHeaderTitle != null;
    final hadith = widget.hadith;

    final Widget? footerLeading;
    if (isHomeMode && widget.onOpenExplorer != null) {
      footerLeading = ScholarlyExplorePillButton(
        label: widget.exploreButtonLabel,
        showTrailingArrow: true,
        onTap: widget.onOpenExplorer!,
      );
    } else if (hadith.benefits.isNotEmpty) {
      footerLeading = _buildBenefitsToggle(palette, textTheme);
    } else {
      footerLeading = null;
    }

    return ScholarlyCardShell(
      onTap: isHomeMode ? widget.onOpenExplorer : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isHomeMode) ...[
            ScholarlyCardHeader(
              icon: Icons.format_quote_rounded,
              badgeBg: palette.primarySoft,
              badgeFg: palette.primary,
              title: widget.homeHeaderTitle!,
              pillLabel: 'ﷺ',
              pillBg: palette.primarySoft,
              pillFg: palette.primary,
              pillBorder: palette.primary.withValues(alpha: 0.35),
              trailing: _buildGradeBadge(palette, textTheme),
              onRefresh: widget.onRefreshHadith,
              refreshTooltip: 'حديث آخر',
              isRefreshing: widget.isRefreshing,
            ),
            const SizedBox(height: AppSpace.md),
            ScholarlyIdentityPillar(
              accentColor: palette.primary,
              title: hadith.cleanTitle,
              subtitle: hadith.narrator.isNotEmpty ? hadith.narrator : null,
              trailing: _buildNumberBadge(palette, textTheme),
            ),
          ] else ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                _buildNumberBadge(palette, textTheme),
                if (hadith.category.isNotEmpty)
                  Text(
                    hadith.category,
                    style: textTheme.captionBold.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                _buildGradeBadge(palette, textTheme),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            ScholarlyIdentityPillar(
              accentColor: palette.primary,
              title: hadith.cleanTitle,
              subtitle: hadith.narrator.isNotEmpty ? hadith.narrator : null,
            ),
          ],
          const SizedBox(height: AppSpace.sm),

          // Main Prophetic Matn in warm parchment sanctuary well
          ScholarlyQuoteWell(
            quoteKey: isHomeMode ? ValueKey<String>(hadith.id) : null,
            quoteText: '«${hadith.matn}»',
            fontScale: widget.fontScale,
          ),

          // Expandable benefits section
          _buildBenefitsDrawer(palette, textTheme),

          const SizedBox(height: AppSpace.sm),

          // Source citation strip + optional benefits toggle in home mode
          if (isHomeMode && hadith.benefits.isNotEmpty) ...[
            ScholarlyCitationLine(text: hadith.source),
            const SizedBox(height: AppSpace.xxs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _buildBenefitsToggle(palette, textTheme),
            ),
          ] else
            ScholarlyCitationLine(text: hadith.source, framed: !isHomeMode),

          const SizedBox(height: AppSpace.sm),

          ScholarlyActionFooter(
            leading: footerLeading,
            onCopy: _copyHadith,
            onShare: _shareHadith,
            onToggleFavorite: _toggleFavorite,
            isFavorite: _isFavorite,
            copyTooltip: 'نسخ الحديث',
            shareTooltip: 'مشاركة الحديث',
            favoriteTooltip: 'حفظ في المفضلة',
            unfavoriteTooltip: 'محفوظ في المفضلة',
          ),
        ],
      ),
    );
  }
}
