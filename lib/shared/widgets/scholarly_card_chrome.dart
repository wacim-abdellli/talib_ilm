import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';

/// Calm-Scholar card container shared across Hadith and Salaf Gems surfaces on
/// both Home and full Explorer pages.
class ScholarlyCardShell extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  const ScholarlyCardShell({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final effectivePadding =
        padding ?? const EdgeInsetsDirectional.all(AppSpace.lg);

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: palette.border),
        boxShadow: palette.shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: onTap != null
            ? InkWell(
                borderRadius: AppRadius.lgRadius,
                onTap: onTap,
                child: Padding(
                  padding: effectivePadding,
                  child: child,
                ),
              )
            : Padding(
                padding: effectivePadding,
                child: child,
              ),
      ),
    );
  }
}

/// Top card header featuring a squircle icon badge, section title, optional
/// contextual pill tag, and optional refresh button or trailing badge.
class ScholarlyCardHeader extends StatelessWidget {
  final IconData icon;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String? pillLabel;
  final Color? pillBg;
  final Color? pillFg;
  final Color? pillBorder;
  final Widget? trailing;
  final VoidCallback? onRefresh;
  final String refreshTooltip;
  final bool isRefreshing;

  const ScholarlyCardHeader({
    super.key,
    required this.icon,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    this.pillLabel,
    this.pillBg,
    this.pillFg,
    this.pillBorder,
    this.trailing,
    this.onRefresh,
    this.refreshTooltip = 'تحديث',
    this.isRefreshing = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: AppSize.headerPill,
          height: AppSize.headerPill,
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: AppRadius.mdRadius,
          ),
          alignment: AlignmentDirectional.center,
          child: Icon(
            icon,
            size: AppIcon.md,
            color: badgeFg,
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              Text(
                title,
                style: textTheme.titleSmall.copyWith(color: palette.text),
              ),
              if (pillLabel != null && pillLabel!.isNotEmpty)
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: AppSpace.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: pillBg ?? palette.surfaceMuted,
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(
                      color: pillBorder ?? palette.border,
                    ),
                  ),
                  child: Text(
                    pillLabel!,
                    style: textTheme.captionBold.copyWith(
                      color: pillFg ?? palette.primary,
                    ),
                  ),
                ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
        if (onRefresh != null)
          IconButton(
            onPressed: isRefreshing ? null : onRefresh,
            tooltip: refreshTooltip,
            icon: AnimatedRotation(
              turns: isRefreshing ? 0.5 : 0.0,
              duration: AppMotion.base,
              child: Icon(
                Icons.refresh_rounded,
                size: AppIcon.md,
                color: isRefreshing ? palette.gold : palette.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}

/// Vertical pillar + primary title/author + subtitle attribution strip.
class ScholarlyIdentityPillar extends StatelessWidget {
  final Color accentColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final int? titleMaxLines;

  const ScholarlyIdentityPillar({
    super.key,
    required this.accentColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.titleMaxLines,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final identityBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: textTheme.bodyBold.copyWith(color: palette.text),
          maxLines: titleMaxLines,
          overflow:
              titleMaxLines == null ? TextOverflow.visible : TextOverflow.ellipsis,
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty)
          Text(
            subtitle!,
            style: textTheme.caption.copyWith(color: palette.textMuted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: AppSpace.xs,
          height: AppSpace.xl,
          decoration: BoxDecoration(
            color: accentColor,
            borderRadius: AppRadius.pillRadius,
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: trailing == null
              ? identityBlock
              : SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xs,
                    children: [
                      identityBlock,
                      trailing!,
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// Warm inset sanctuary container for Prophetic matn & Salaf quotes.
class ScholarlyQuoteWell extends StatelessWidget {
  final String quoteText;
  final Key? quoteKey;
  final double fontScale;

  const ScholarlyQuoteWell({
    super.key,
    required this.quoteText,
    this.quoteKey,
    this.fontScale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final body = Text(
      quoteText,
      key: quoteKey,
      style: textTheme.sacredSmall.copyWith(
        color: palette.text,
        height: 1.9,
      ),
      textScaler:
          fontScale == 1.0 ? null : TextScaler.linear(fontScale),
      textAlign: TextAlign.start,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(
          color: palette.border.withValues(alpha: 0.65),
        ),
      ),
      child: quoteKey == null
          ? body
          : AnimatedSwitcher(
              duration: AppMotion.base,
              switchInCurve: AppMotion.easeOut,
              switchOutCurve: AppMotion.easeIn,
              child: body,
            ),
    );
  }
}

/// Dignified source / تخريج citation strip using balanced AppIcon.sm sizing.
class ScholarlyCitationLine extends StatelessWidget {
  final String text;
  final bool framed;

  const ScholarlyCitationLine({
    super.key,
    required this.text,
    this.framed = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final row = Row(
      children: [
        Icon(
          Icons.menu_book_rounded,
          size: AppIcon.sm,
          color: palette.gold,
        ),
        const SizedBox(width: AppSpace.xs),
        Expanded(
          child: Text(
            text,
            style: textTheme.caption.copyWith(color: palette.textSubtle),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    if (!framed) return row;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.smRadius,
        border: Border.all(color: palette.border),
      ),
      child: row,
    );
  }
}

/// Unified tonal explorer CTA capsule shared on Home Hadith & Salaf cards.
class ScholarlyExplorePillButton extends StatelessWidget {
  final String label;
  final IconData? leadingIcon;
  final bool showTrailingArrow;
  final VoidCallback onTap;

  const ScholarlyExplorePillButton({
    super.key,
    required this.label,
    this.leadingIcon,
    this.showTrailingArrow = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.xs,
              ),
              decoration: BoxDecoration(
                color: palette.primarySoft,
                borderRadius: AppRadius.pillRadius,
                border: Border.all(
                  color: palette.primary.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(
                      leadingIcon,
                      size: AppIcon.sm,
                      color: palette.primary,
                    ),
                    const SizedBox(width: AppSpace.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: textTheme.labelBold.copyWith(
                        color: palette.primary,
                      ),
                    ),
                  ),
                  if (showTrailingArrow) ...[
                    const SizedBox(width: AppSpace.xs),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: AppIcon.xs + AppSpace.xxs,
                      color: palette.primary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hairline separator + responsive footer with optional start widget and
/// copy / share / favorite actions.
class ScholarlyActionFooter extends StatelessWidget {
  final Widget? leading;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onToggleFavorite;
  final bool isFavorite;
  final String copyTooltip;
  final String shareTooltip;
  final String favoriteTooltip;
  final String unfavoriteTooltip;

  const ScholarlyActionFooter({
    super.key,
    this.leading,
    required this.onCopy,
    required this.onShare,
    required this.onToggleFavorite,
    required this.isFavorite,
    this.copyTooltip = 'نسخ',
    this.shareTooltip = 'مشاركة',
    this.favoriteTooltip = 'حفظ في المفضلة',
    this.unfavoriteTooltip = 'إزالة من المفضلة',
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Divider(height: 1, color: palette.border),
        const SizedBox(height: AppSpace.xs),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              leading ?? const SizedBox.shrink(),
              Wrap(
                spacing: 0,
                runSpacing: 0,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    onPressed: onCopy,
                    tooltip: copyTooltip,
                    icon: Icon(
                      Icons.copy_rounded,
                      size: AppIcon.md,
                      color: palette.textMuted,
                    ),
                  ),
                  IconButton(
                    onPressed: onShare,
                    tooltip: shareTooltip,
                    icon: Icon(
                      Icons.share_rounded,
                      size: AppIcon.md,
                      color: palette.textMuted,
                    ),
                  ),
                  IconButton(
                    onPressed: onToggleFavorite,
                    tooltip: isFavorite ? unfavoriteTooltip : favoriteTooltip,
                    icon: Icon(
                      isFavorite
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: AppIcon.md,
                      color: isFavorite ? palette.gold : palette.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
