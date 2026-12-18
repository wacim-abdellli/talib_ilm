import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/dhikr_overlay_palettes.dart';
import '../../../../core/services/dhikr_moment_service.dart';

/// Live WYSIWYG preview mimicking the Android floating "لحظة ذكر" pop-up card
/// using the exact colors, opacity, width ratio, font family, size, alignment,
/// category/meaning visibility, close button, and bottom progress accent bar.
class DhikrLivePreviewCard extends StatelessWidget {
  final DhikrMomentItem item;
  final DhikrMomentStyle style;
  final VoidCallback onTestOverlay;
  final VoidCallback onShuffleSample;

  const DhikrLivePreviewCard({
    super.key,
    required this.item,
    required this.style,
    required this.onTestOverlay,
    required this.onShuffleSample,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final cardPalette = style.palette;
    final align = style.centerText ? TextAlign.center : TextAlign.start;
    final crossAlign = style.centerText
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.md),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'معاينة مباشرة للبطاقة',
                  style: text.captionBold.copyWith(color: palette.textMuted),
                ),
              ),
              IconButton(
                tooltip: 'تبديل المثال',
                onPressed: onShuffleSample,
                icon: Icon(
                  Icons.refresh_rounded,
                  size: AppIcon.sm,
                  color: palette.textMuted,
                ),
              ),
              TextButton.icon(
                onPressed: onTestOverlay,
                style: TextButton.styleFrom(
                  foregroundColor: palette.primary,
                  minimumSize: const Size(AppSize.tap, AppSize.headerPill),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: AppSpace.xs,
                  ),
                ),
                icon: const Icon(
                  Icons.play_circle_outline_rounded,
                  size: AppIcon.sm,
                ),
                label: Text(
                  'تجربة الظهور',
                  style: text.captionBold.copyWith(color: palette.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Center(
            child: FractionallySizedBox(
              widthFactor: style.widthFraction,
              child: ClipRRect(
                borderRadius: AppRadius.lgRadius,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: cardPalette.buildGradient(opacity: style.opacity),
                    borderRadius: AppRadius.lgRadius,
                    border: Border.all(color: cardPalette.border, width: 1),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          AppSpace.lg,
                          AppSpace.sm,
                          AppSpace.lg,
                          style.showProgressBar ? AppSpace.sm : AppSpace.md,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: crossAlign,
                          children: [
                            Row(
                              children: [
                                if (style.showCategory)
                                  Expanded(
                                    child: Text(
                                      item.categoryLabel,
                                      textAlign: align,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          DhikrOverlayPalette.buildCardTextStyle(
                                            color: cardPalette.accent,
                                            fontSize: style.labelFontSp,
                                            fontFamily:
                                                style.flutterFontFamilyName,
                                            fontWeight: FontWeight.bold,
                                            height: 1.2,
                                          ),
                                    ),
                                  )
                                else
                                  const Spacer(),
                                Container(
                                  width: AppSize.tagMinHeight,
                                  height: AppSize.tagMinHeight,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: cardPalette.closeBg,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: AppIcon.sm,
                                    color: cardPalette.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpace.xs),
                            Text(
                              item.text,
                              textAlign: align,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: DhikrOverlayPalette.buildCardTextStyle(
                                color: cardPalette.text,
                                fontSize: style.bodyFontSp,
                                fontFamily: style.flutterFontFamilyName,
                                fontWeight: FontWeight.bold,
                                height: 1.45,
                              ),
                            ),
                            if (style.showMeaning &&
                                item.meaning.isNotEmpty) ...[
                              const SizedBox(height: AppSpace.xs),
                              Text(
                                item.meaning,
                                textAlign: align,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: DhikrOverlayPalette.buildCardTextStyle(
                                  color: cardPalette.meaning,
                                  fontSize: style.meaningFontSp,
                                  fontFamily: style.flutterFontFamilyName,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (style.showProgressBar)
                        Container(
                          height: AppSpace.xs,
                          color: cardPalette.closeBg,
                          alignment: AlignmentDirectional.centerStart,
                          child: FractionallySizedBox(
                            widthFactor: 0.65,
                            child: Container(color: cardPalette.accent),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
