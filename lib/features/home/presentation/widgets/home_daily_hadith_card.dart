import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/constants/app_strings.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../../hadith/data/models/hadith_models.dart';
import '../../../hadith/data/services/hadith_service.dart';
import '../../../hadith/presentation/pages/hadith_explorer_page.dart';
import '../../../hadith/presentation/widgets/hadith_card.dart';

/// Flagship Home Hadith Card rendered with unified Calm-Scholar card chrome
/// on Frame 0 (zero blocking spinner) to harmonize seamlessly with HomeSalafGemCard.
class HomeDailyHadithCard extends StatefulWidget {
  const HomeDailyHadithCard({super.key});

  @override
  State<HomeDailyHadithCard> createState() => _HomeDailyHadithCardState();
}

class _HomeDailyHadithCardState extends State<HomeDailyHadithCard> {
  final HadithService _service = HadithService();
  late GradedHadith _hadith;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _hadith = _service.getCachedDailyHadithSync() ?? HadithService.fallbackHadith;
    _loadDailyHadith();
  }

  Future<void> _loadDailyHadith() async {
    final h = await _service.getDailyHadith();
    if (!mounted || h == null || h.id == _hadith.id) return;
    setState(() {
      _hadith = h;
    });
  }

  Future<void> _cycleHadith() async {
    if (_isRefreshing) return;
    HapticFeedback.lightImpact();
    setState(() {
      _isRefreshing = true;
    });
    final h = await _service.getRandomHadith(excludeId: _hadith.id);
    if (!mounted) return;
    setState(() {
      if (h != null) _hadith = h;
      _isRefreshing = false;
    });
  }

  void _openExplorer(BuildContext context) {
    Navigator.push(
      context,
      buildFadeRoute(page: const HadithExplorerPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HadithCard(
      hadith: _hadith,
      initiallyExpanded: false,
      homeHeaderTitle: AppStrings.homeHadithTitle,
      onRefreshHadith: _cycleHadith,
      isRefreshing: _isRefreshing,
      onOpenExplorer: () => _openExplorer(context),
      exploreButtonLabel: 'المزيد',
    );
  }
}
