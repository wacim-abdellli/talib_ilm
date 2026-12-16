import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';

/// Capsule search bar and results summary toolbar extracted for SalafGemsExplorerPage
/// to comply with the 600-line file limit and design-system token rules.
class SalafExplorerSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const SalafExplorerSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Container(
      color: palette.surface,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.md,
        AppSpace.xs,
        AppSpace.md,
        AppSpace.xs,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: palette.surfaceRaised,
          borderRadius: AppRadius.pillRadius,
          border: Border.all(color: palette.border),
        ),
        padding:
            const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.sm),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              size: AppIcon.md,
              color: palette.primary,
            ),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              child: TextField(
                controller: controller,
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                onChanged: onChanged,
                style: textTheme.body.copyWith(color: palette.text),
                decoration: InputDecoration(
                  hintText: 'ابحث في أقوال الصحابة والسلف',
                  hintStyle:
                      textTheme.body.copyWith(color: palette.textSubtle),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    vertical: AppSpace.sm,
                  ),
                ),
              ),
            ),
            if (controller.text.isNotEmpty)
              IconButton(
                icon: Icon(
                  Icons.clear_rounded,
                  size: AppIcon.md,
                  color: palette.textMuted,
                ),
                tooltip: 'مسح البحث',
                onPressed: onClear,
              ),
          ],
        ),
      ),
    );
  }
}

/// Results count + quick-jump / random-jump / filter reset bar for SalafGemsExplorerPage.
class SalafResultsSummaryBar extends StatelessWidget {
  final int count;
  final bool hasActiveFilters;
  final VoidCallback onQuickJump;
  final VoidCallback onRandomJump;
  final VoidCallback onResetFilters;

  const SalafResultsSummaryBar({
    super.key,
    required this.count,
    required this.hasActiveFilters,
    required this.onQuickJump,
    required this.onRandomJump,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Container(
      color: palette.surfaceMuted,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      child: Row(
        children: [
          Flexible(
            child: Text(
              'عُثِرَ عَلَى $count دُرَّةٍ وَأَثَر',
              style: textTheme.caption.copyWith(color: palette.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Spacer(),
          if (count > 15) ...[
            InkWell(
              onTap: onQuickJump,
              borderRadius: AppRadius.pillRadius,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.xs,
                  vertical: AppSpace.xxs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.directions_run_rounded,
                      size: AppIcon.sm,
                      color: palette.gold,
                    ),
                    const SizedBox(width: AppSpace.xxs),
                    Text(
                      'انتقال سريع',
                      style: textTheme.captionBold.copyWith(color: palette.gold),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            InkWell(
              onTap: onRandomJump,
              borderRadius: AppRadius.pillRadius,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.xs,
                  vertical: AppSpace.xxs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.casino_outlined,
                      size: AppIcon.sm,
                      color: palette.primary,
                    ),
                    const SizedBox(width: AppSpace.xxs),
                    Text(
                      'عشوائي',
                      style:
                          textTheme.captionBold.copyWith(color: palette.primary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpace.xs),
          ],
          if (hasActiveFilters)
            InkWell(
              onTap: onResetFilters,
              borderRadius: AppRadius.pillRadius,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.xs,
                  vertical: AppSpace.xxs,
                ),
                child: Text(
                  'إعادة ضبط',
                  style: textTheme.captionBold.copyWith(color: palette.primary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
