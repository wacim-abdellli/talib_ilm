import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../adhkar_category_registry.dart';

/// Persistent inline discovery bar below [AdhkarHeader] so search and common
/// daily scenarios stay reachable in one tap without opening header menus.
class AdhkarQuickDiscoveryBar extends StatelessWidget {
  final TextEditingController controller;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final bool showSituations;
  final void Function(String categoryId) onOpenSituation;

  const AdhkarQuickDiscoveryBar({
    super.key,
    required this.controller,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.showSituations,
    required this.onOpenSituation,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      color: palette.bg,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.inputH),
            child: TextField(
              key: const ValueKey('adhkar_inline_search_field'),
              controller: controller,
              textInputAction: TextInputAction.search,
              textDirection: TextDirection.rtl,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              onChanged: onSearchChanged,
              style: context.text.body.copyWith(color: palette.text),
              cursorColor: palette.primary,
              decoration: InputDecoration(
                hintText: 'ابحث عن ذكر، دعاء، أو باب (مثلاً: السفر، الكرب)...',
                hintStyle: context.text.bodySmall.copyWith(
                  color: palette.textMuted,
                ),
                filled: true,
                fillColor: palette.surface,
                isDense: true,
                contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.sm,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: AppIcon.md,
                  color: palette.primary,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'مسح البحث',
                        icon: Icon(
                          Icons.close_rounded,
                          size: AppIcon.sm,
                          color: palette.textMuted,
                        ),
                        onPressed: onClearSearch,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: AppRadius.mdRadius,
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadius.mdRadius,
                  borderSide: BorderSide(color: palette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadius.mdRadius,
                  borderSide: BorderSide(color: palette.primary),
                ),
              ),
            ),
          ),
          if (showSituations) ...[
            const SizedBox(height: AppSpace.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  for (var i = 0;
                      i < AdhkarCategoryRegistry.quickSituations.length;
                      i++) ...[
                    if (i > 0) const SizedBox(width: AppSpace.sm),
                    _SituationChip(
                      situation: AdhkarCategoryRegistry.quickSituations[i],
                      onTap: () => onOpenSituation(
                        AdhkarCategoryRegistry.quickSituations[i].categoryId,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SituationChip extends StatelessWidget {
  final AdhkarQuickSituation situation;
  final VoidCallback onTap;

  const _SituationChip({
    required this.situation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final catColors = palette.adhkarCategory(situation.categoryId);

    return Semantics(
      button: true,
      label: 'انتقال سريع: ${situation.label}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Center(
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.sm,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      situation.icon,
                      size: AppIcon.sm,
                      color: catColors.fg,
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Text(
                      situation.label,
                      style: context.text.captionBold.copyWith(
                        color: palette.text,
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
  }
}

/// Tactile shortcut chip for a recently opened Adhkar category.
class AdhkarRecentCategoryChip extends StatelessWidget {
  final String categoryId;
  final String title;
  final VoidCallback onTap;

  const AdhkarRecentCategoryChip({
    super.key,
    required this.categoryId,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final catColors = palette.adhkarCategory(categoryId);

    return Semantics(
      button: true,
      label: 'فتح $title',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.sm,
              ),
              decoration: BoxDecoration(
                color: palette.surfaceRaised,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(color: palette.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AdhkarCategoryRegistry.iconForCategory(categoryId),
                    size: AppIcon.sm,
                    color: catColors.fg,
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Text(
                    title,
                    style: context.text.captionBold.copyWith(
                      color: palette.text,
                    ),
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
