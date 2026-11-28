import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/icon_badge.dart';
import '../../data/adhkar_models.dart';
import '../adhkar_category_registry.dart';

/// Compact, accessible RTL row card for secondary Adhkar tiers & matched categories.
/// Avoids square-tile crowding so long Arabic titles wrap naturally at all text scales.
class AdhkarCompactCategoryTile extends StatelessWidget {
  final AthkarCategoryData category;
  final VoidCallback onTap;

  const AdhkarCompactCategoryTile({
    super.key,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final catColors = palette.adhkarCategory(category.id);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final subtitle = category.subtitle.trim().isNotEmpty
        ? category.subtitle.trim()
        : AdhkarCategoryRegistry.fallbackSubtitle(category.id);
    final countText =
        AdhkarCategoryRegistry.countLabel(category.id, category.items.length);

    return Semantics(
      button: true,
      label: '${category.title}، $countText',
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.tap),
          child: Row(
            children: [
              IconBadge(
                icon: AdhkarCategoryRegistry.iconForCategory(category.id),
                bg: catColors.bg,
                fg: catColors.fg,
                size: AppIcon.hero,
                iconSize: AppIcon.sm,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      category.title,
                      style: context.text.bodyBold.copyWith(
                        color: palette.text,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        subtitle,
                        style: context.text.caption.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.sm,
                  vertical: AppSpace.xs,
                ),
                decoration: BoxDecoration(
                  color: catColors.bg,
                  borderRadius: AppRadius.smRadius,
                ),
                child: Text(
                  countText,
                  style: context.text.captionBold.copyWith(
                    color: catColors.fg,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Transform.flip(
                flipX: isRtl,
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: AppIcon.sm,
                  color: catColors.fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
