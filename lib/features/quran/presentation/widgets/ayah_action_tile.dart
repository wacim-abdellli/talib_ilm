import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';

/// Descriptor for a quick-action button in [AyahQuickDock] or secondary tools.
class AyahMenuActionItem {
  final IconData icon;
  final String label;
  final String semanticLabel;
  final Color color;
  final bool isHighlighted;
  final VoidCallback onTap;

  const AyahMenuActionItem({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.color,
    this.isHighlighted = false,
    required this.onTap,
  });
}

/// Prominent primary hero card for the top Ayah action (Scholarly Tafsir).
class AyahPrimaryHeroCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const AyahPrimaryHeroCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Semantics(
      button: true,
      label: '$title: $subtitle',
      child: Material(
        color: palette.primarySoft,
        borderRadius: AppRadius.lgRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgRadius,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgRadius,
              border: Border.all(
                color: palette.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: AppSize.headerBadge,
                  height: AppSize.headerBadge,
                  decoration: BoxDecoration(
                    color: palette.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: AppIcon.md, color: palette.onPrimary),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: textTheme.body.copyWith(
                          color: palette.onPrimarySoft,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: textTheme.caption.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: AppIcon.md,
                  color: palette.onPrimarySoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal 3-pill strip (adapting at narrow widths / large text scales)
/// for immediate Quran recitation playback options.
class AyahListenPriorityStrip extends StatelessWidget {
  final List<AyahMenuActionItem> items;

  const AyahListenPriorityStrip({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final scale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compactGrid = constraints.maxWidth < 310 || scale > 1.35;
        if (compactGrid) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                _ListenPill(
                  item: items[i],
                  palette: palette,
                  textTheme: textTheme,
                  horizontal: true,
                ),
                if (i < items.length - 1) const SizedBox(height: AppSpace.xs),
              ],
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              Expanded(
                child: _ListenPill(
                  item: items[i],
                  palette: palette,
                  textTheme: textTheme,
                  horizontal: false,
                ),
              ),
              if (i < items.length - 1) const SizedBox(width: AppSpace.xs),
            ],
          ],
        );
      },
    );
  }
}

class _ListenPill extends StatelessWidget {
  final AyahMenuActionItem item;
  final AppPalette palette;
  final AppTextTheme textTheme;
  final bool horizontal;

  const _ListenPill({
    required this.item,
    required this.palette,
    required this.textTheme,
    required this.horizontal,
  });

  @override
  Widget build(BuildContext context) {
    final bg = item.isHighlighted
        ? item.color.withValues(alpha: 0.14)
        : palette.surfaceMuted;
    final borderColor = item.isHighlighted
        ? item.color.withValues(alpha: 0.35)
        : palette.border;

    return Semantics(
      button: true,
      label: item.semanticLabel,
      child: Material(
        color: bg,
        borderRadius: AppRadius.mdRadius,
        child: InkWell(
          onTap: item.onTap,
          borderRadius: AppRadius.mdRadius,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.sm,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: borderColor),
            ),
            child: horizontal
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(item.icon, size: AppIcon.md, color: item.color),
                      const SizedBox(width: AppSpace.xs),
                      Flexible(
                        child: Text(
                          item.label,
                          style: textTheme.captionBold.copyWith(
                            color: palette.text,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(item.icon, size: AppIcon.md, color: item.color),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        item.label,
                        textAlign: TextAlign.center,
                        style: textTheme.captionBold.copyWith(
                          color: palette.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Four-button everyday utility dock (last-read marker, bookmark, copy, share).
class AyahQuickDock extends StatelessWidget {
  final List<AyahMenuActionItem> items;

  const AyahQuickDock({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final scale = MediaQuery.textScalerOf(context).scale(1);

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.xs),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: palette.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final twoByTwo = constraints.maxWidth < 310 || scale > 1.35;
          if (twoByTwo) {
            return Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                for (final item in items)
                  SizedBox(
                    width: (constraints.maxWidth - AppSpace.xs) / 2,
                    child: _QuickDockButton(
                      item: item,
                      palette: palette,
                      textTheme: textTheme,
                    ),
                  ),
              ],
            );
          }

          return Row(
            children: [
              for (final item in items)
                Expanded(
                  child: _QuickDockButton(
                    item: item,
                    palette: palette,
                    textTheme: textTheme,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _QuickDockButton extends StatelessWidget {
  final AyahMenuActionItem item;
  final AppPalette palette;
  final AppTextTheme textTheme;

  const _QuickDockButton({
    required this.item,
    required this.palette,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBg = item.isHighlighted
        ? item.color.withValues(alpha: 0.16)
        : palette.surfaceRaised;

    return Semantics(
      button: true,
      label: item.semanticLabel,
      child: Tooltip(
        message: item.semanticLabel,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: item.onTap,
            borderRadius: AppRadius.mdRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.tap),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.xs,
                  vertical: AppSpace.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: AppSize.headerPill,
                      height: AppSize.headerPill,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: item.isHighlighted
                              ? item.color.withValues(alpha: 0.4)
                              : palette.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(item.icon, size: AppIcon.sm, color: item.color),
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      item.label,
                      textAlign: TextAlign.center,
                      style: textTheme.caption.copyWith(
                        color: item.isHighlighted ? item.color : palette.text,
                        fontWeight: item.isHighlighted
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact secondary tool row inside the collapsible study tray.
class AyahActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const AyahActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Semantics(
      button: true,
      label: '$title: $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSize.headerPill,
                    height: AppSize.headerPill,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: AppIcon.sm, color: color),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.bodySmall.copyWith(
                            color: palette.text,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: textTheme.caption.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppIcon.sm,
                    color: palette.textSubtle,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
