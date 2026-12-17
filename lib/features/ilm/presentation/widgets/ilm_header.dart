import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Clean, open Calm Scholar header for the 'Ilm library matching sibling tab
/// headers in alignment, typography, offline access, and tonal count chip.
class IlmHeader extends StatelessWidget {
  final String dailyMicrocopy;
  final int totalBooksCount;
  final int completedBooksCount;
  final VoidCallback? onStatsTap;
  final VoidCallback? onDownloadsTap;

  const IlmHeader({
    super.key,
    required this.dailyMicrocopy,
    this.totalBooksCount = 0,
    this.completedBooksCount = 0,
    this.onStatsTap,
    this.onDownloadsTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final statsLabel = completedBooksCount > 0
        ? '$completedBooksCount/$totalBooksCount'
        : '$totalBooksCount';

    return AppHeaderContainer(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AppHeaderBadge(icon: Icons.auto_stories_rounded),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: AppHeaderTitleBlock(
              title: 'المكتبة العلمية',
              subtitle: dailyMicrocopy,
              subtitleMaxLines: 2,
            ),
          ),
          if (onDownloadsTap != null)
            AppHeaderIconAction(
              icon: Icons.download_for_offline_outlined,
              tooltip: 'الكتب والمتون المحفوظة بدون إنترنت',
              iconColor: palette.primary,
              onPressed: () {
                HapticFeedback.lightImpact();
                onDownloadsTap?.call();
              },
            ),
          if (totalBooksCount > 0) ...[
            if (onDownloadsTap == null) const SizedBox(width: AppSpace.xs),
            AppHeaderPillChip(
              icon: Icons.collections_bookmark_rounded,
              label: statsLabel,
              tooltip:
                  'الكتب المنجزة: $completedBooksCount من إجمالي $totalBooksCount',
              bgColor: palette.surfaceMuted,
              fgColor: palette.primary,
              iconColor: palette.primary,
              onTap: onStatsTap == null
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      onStatsTap?.call();
                    },
            ),
          ],
        ],
      ),
    );
  }
}
