import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../../../shared/widgets/app_snackbar.dart';
import '../../../../shared/widgets/scholarly_card_chrome.dart';
import '../../../../shared/widgets/shimmer_loading.dart';
import '../../data/models/salaf_gem.dart';
import '../../data/repositories/salaf_gems_repository.dart';
import '../salaf_gems_explorer_page.dart';
import 'salaf_gem_share_sheet.dart';

/// Flagship Home Salaf Quotes Card matching [HomeDailyHadithCard] in
/// elevation, spacing, typography, inset quote sanctuary, and footer CTAs.
class HomeSalafGemCard extends StatefulWidget {
  const HomeSalafGemCard({super.key});

  @override
  State<HomeSalafGemCard> createState() => _HomeSalafGemCardState();
}

class _HomeSalafGemCardState extends State<HomeSalafGemCard> {
  final SalafGemsRepository _repository = SalafGemsRepository.instance;
  SalafGem? _currentGem;
  bool _isFavorite = false;
  bool _isLoading = false;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _currentGem = _repository.getFallbackGem();
    _loadDailyGem();
  }

  Future<void> _loadDailyGem() async {
    final gem = await _repository.getDailyGem();
    final isFav = await _repository.isFavorite(gem.id);
    if (!mounted) return;
    setState(() {
      _currentGem = gem;
      _isFavorite = isFav;
      _isLoading = false;
    });
  }

  Future<void> _loadRandomGem() async {
    if (_isRefreshing) return;
    HapticFeedback.lightImpact();
    setState(() => _isRefreshing = true);
    final next = await _repository.getRandomGem(excludingId: _currentGem?.id);
    final isFav = await _repository.isFavorite(next.id);
    if (!mounted) return;
    setState(() {
      _currentGem = next;
      _isFavorite = isFav;
      _isRefreshing = false;
    });
  }

  Future<void> _toggleFavorite() async {
    if (_currentGem == null) return;
    HapticFeedback.lightImpact();
    final isFav = await _repository.toggleFavorite(_currentGem!.id);
    if (!mounted) return;
    setState(() {
      _isFavorite = isFav;
    });
    AppSnackbar.success(
      context,
      isFav ? 'تم حفظ الأثر في المفضلة بنجاح' : 'تمت إزالة الأثر من المفضلة',
    );
  }

  void _copyGem() {
    if (_currentGem == null) return;
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: _currentGem!.shareableText));
    AppSnackbar.success(context, 'تم نسخ الأثر والمصدر إلى الحافظة بنجاح');
  }

  void _openExplorer(BuildContext context) {
    Navigator.of(context).push(
      buildFadeRoute(page: const SalafGemsExplorerPage()),
    );
  }

  String _formatCategory(String cat) {
    if (cat.contains('الصحابة')) return 'مِنْ أَقْوَالِ الصَّحَابَةِ';
    if (cat.contains('النبوي') || cat.contains('نبوية')) {
      return 'وَصَايَا نَبَوِيَّةٌ شَرِيفَة';
    }
    if (cat.contains('العلم')) return 'فِي طَلَبِ العِلْمِ';
    if (cat.contains('زهد') || cat.contains('رقائق')) {
      return 'رَقَائِقُ القُلُوبِ';
    }
    return 'دُرَرُ السَّلَفِ';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const ShimmerScholarlyCard();
    }

    final palette = context.palette;
    final textTheme = context.text;
    final gem = _currentGem ?? _repository.getFallbackGem();
    final categoryLabel = _formatCategory(gem.category);

    final Widget? topicBadge = gem.topic.isNotEmpty
        ? Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.sm,
              vertical: AppSpace.xxs,
            ),
            decoration: BoxDecoration(
              color: palette.goldSoft,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(
                color: palette.gold.withValues(alpha: 0.35),
              ),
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
      onTap: () => _openExplorer(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScholarlyCardHeader(
            icon: Icons.format_quote_rounded,
            badgeBg: palette.goldSoft,
            badgeFg: palette.gold,
            title: 'قَبَسٌ مِنَ السَّلَفِ',
            pillLabel: categoryLabel,
            pillBg: palette.surfaceMuted,
            pillFg: palette.primary,
            pillBorder: palette.border,
            onRefresh: _loadRandomGem,
            refreshTooltip: 'قبس آخر',
            isRefreshing: _isRefreshing,
          ),
          const SizedBox(height: AppSpace.md),

          ScholarlyIdentityPillar(
            accentColor: palette.gold,
            title: gem.author,
            subtitle: gem.role,
            trailing: topicBadge,
          ),
          const SizedBox(height: AppSpace.sm),

          ScholarlyQuoteWell(
            quoteKey: ValueKey<String>(gem.id),
            quoteText: '«${gem.cleanText}»',
          ),
          const SizedBox(height: AppSpace.sm),

          if (gem.sourceRef.isNotEmpty) ...[
            ScholarlyCitationLine(
              text: 'العَزْوُ وَالتَّخْرِيجُ: ${gem.sourceRef}',
            ),
            const SizedBox(height: AppSpace.sm),
          ],

          ScholarlyActionFooter(
            leading: ScholarlyExplorePillButton(
              label: 'تصفح الموسوعة ←',
              leadingIcon: Icons.auto_stories_rounded,
              onTap: () => _openExplorer(context),
            ),
            onCopy: _copyGem,
            onShare: () => SalafGemShareSheet.show(context, gem),
            onToggleFavorite: _toggleFavorite,
            isFavorite: _isFavorite,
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
