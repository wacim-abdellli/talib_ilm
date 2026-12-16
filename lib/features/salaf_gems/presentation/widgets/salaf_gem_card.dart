import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/scholarly_card_chrome.dart';
import '../../data/models/salaf_gem.dart';

class SalafGemCard extends StatelessWidget {
  final SalafGem gem;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final double fontScale;

  const SalafGemCard({
    super.key,
    required this.gem,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onCopy,
    required this.onShare,
    this.fontScale = 1.0,
  });

  static String formatCategory(String cat) {
    if (cat.contains('الصحابة')) return 'مِنْ أَقْوَالِ الصَّحَابَةِ';
    if (cat.contains('النبوي') || cat.contains('نبوية')) {
      return 'وَصَايَا نَبَوِيَّةٌ شَرِيفَة';
    }
    if (cat.contains('العلم')) return 'فِي طَلَبِ العِلْمِ وَآدَابِهِ';
    if (cat.contains('زهد') || cat.contains('رقائق')) {
      return 'رَقَائِقُ القُلُوبِ وَالزُّهْد';
    }
    if (cat.contains('عقدية')) return 'فَوَائِدُ عَقْدِيَّةٌ سَلَفِيَّة';
    return 'مِنْ دُرَرِ السَّلَفِ الصَّالِحِ';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final categoryLabel = formatCategory(gem.category);

    final categoryBadge = Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: palette.border),
      ),
      child: Text(
        categoryLabel,
        style: textTheme.captionBold.copyWith(color: palette.primary),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    final Widget? topicBadge = gem.topic.isNotEmpty
        ? Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.sm,
              vertical: AppSpace.xxs,
            ),
            decoration: BoxDecoration(
              color: palette.goldSoft,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: palette.gold.withValues(alpha: 0.35)),
            ),
            child: Text(
              '#${gem.topic}',
              style: textTheme.captionBold.copyWith(color: palette.gold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          )
        : null;

    return ScholarlyCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              categoryBadge,
            ],
          ),
          const SizedBox(height: AppSpace.sm),

          ScholarlyIdentityPillar(
            accentColor: palette.gold,
            title: gem.author,
            subtitle: gem.role,
          ),
          const SizedBox(height: AppSpace.md),

          ScholarlyQuoteWell(
            quoteText: '«${gem.cleanText}»',
            fontScale: fontScale,
          ),
          const SizedBox(height: AppSpace.sm),

          if (gem.sourceRef.isNotEmpty) ...[
            ScholarlyCitationLine(
              text: 'العَزْوُ وَالتَّخْرِيجُ: ${gem.sourceRef}',
              framed: true,
            ),
            const SizedBox(height: AppSpace.sm),
          ],

          ScholarlyActionFooter(
            leading: topicBadge,
            onCopy: onCopy,
            onShare: onShare,
            onToggleFavorite: onToggleFavorite,
            isFavorite: isFavorite,
            copyTooltip: 'نسخ الأثر والتخريج',
            shareTooltip: 'مشاركة البطاقة الدعوية',
            favoriteTooltip: 'حفظ في المفضلة',
            unfavoriteTooltip: 'إزالة من المفضلة',
          ),
        ],
      ),
    );
  }
}
