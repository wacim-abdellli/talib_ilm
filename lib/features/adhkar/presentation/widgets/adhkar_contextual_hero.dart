import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/icon_badge.dart';
import '../../data/adhkar_models.dart';

class AdhkarContextualHero extends StatelessWidget {
  final AthkarCatalog catalog;
  final void Function(BuildContext context, AthkarCategoryData? category) onOpenCategory;
  final DateTime? currentTime;

  const AdhkarContextualHero({
    super.key,
    required this.catalog,
    required this.onOpenCategory,
    this.currentTime,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final now = currentTime ?? DateTime.now();
    final hour = now.hour;
    final String recId;
    final String recTitle;
    final String recSubtitle;
    final IconData recIcon;

    if (hour >= 4 && hour < 12) {
      recId = 'morning';
      recTitle = 'أذكار الصباح';
      recSubtitle = 'ابدأ يومك بنور الذكر وبركة الاستفتاح';
      recIcon = Icons.wb_sunny_rounded;
    } else if (hour >= 12 && hour < 20) {
      recId = 'evening';
      recTitle = 'أذكار المساء';
      recSubtitle = 'حصّن يومك ومساءك بذكر الرحمن';
      recIcon = Icons.nights_stay_rounded;
    } else {
      recId = 'sleeping';
      recTitle = 'أذكار النوم';
      recSubtitle = 'اختم يومك بالسكينة والاستغفار';
      recIcon = Icons.bedtime_rounded;
    }

    final cat = catalog.byId(recId) ?? catalog.byId('sleeping');
    final catColors = palette.adhkarCategory(recId);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final itemCount = cat?.items.length ?? 0;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.lg,
        AppSpace.xs,
      ),
      child: SizedBox(
        width: double.infinity,
        child: AppCard(
          onTap: () {
            HapticFeedback.lightImpact();
            onOpenCategory(context, cat);
          },
          padding: const EdgeInsetsDirectional.all(AppSpace.lg),
          child: Row(
            children: [
              IconBadge(
                icon: recIcon,
                bg: catColors.bg,
                fg: catColors.fg,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.sm,
                            vertical: AppSpace.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: catColors.bg,
                            borderRadius: AppRadius.smRadius,
                          ),
                          child: Text(
                            'أذكار الوقت الحالي',
                            style: context.text.captionHeavy.copyWith(
                              color: catColors.fg,
                            ),
                          ),
                        ),
                        if (itemCount > 0)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surfaceMuted,
                              borderRadius: AppRadius.smRadius,
                            ),
                            child: Text(
                              '$itemCount ذكراً',
                              style: context.text.captionBold.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      recTitle,
                      style: context.text.titleSmall.copyWith(
                        color: palette.text,
                        height: 1.25,
                      ),
                      maxLines: 2,
                    ),
                    Text(
                      recSubtitle,
                      style: context.text.caption.copyWith(
                        color: palette.textMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Transform.flip(
                flipX: isRtl,
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: AppIcon.md,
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
