import 'package:flutter/material.dart';

import '../../../app/constants/app_strings.dart';
import '../../../app/theme/app_palette.dart';
import '../../../core/services/adhkar_session_service.dart';
import '../../../shared/animations/fade_scale_animation.dart';
import '../../../shared/animations/staggered_entrance.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_states.dart';
import '../../quran/data/services/reading_stats_service.dart';
import '../data/adhkar_models.dart';
import '../data/adhkar_service.dart';
import 'adhkar_category_registry.dart';
import 'widgets/adhkar_category_tile.dart';
import 'widgets/adhkar_contextual_hero.dart';
import 'widgets/adhkar_header.dart';
import 'widgets/adhkar_notification_sheet.dart';
import 'widgets/adhkar_search_results_list.dart';

class AdhkarPage extends StatefulWidget {
  final bool showBack;
  const AdhkarPage({super.key, this.showBack = false});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  final AthkarService _service = AthkarService();
  final AdhkarSessionService _sessionService = AdhkarSessionService();
  final AdhkarSearchIndex _searchIndex = AdhkarSearchIndex();

  late Future<AthkarCatalog> _future;
  String _selectedCategory = 'all';
  String _searchQuery = '';
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _future = _service.loadCatalog();
    _loadStats();
    ReadingStatsService.statsUpdateNotifier.addListener(_loadStats);
  }

  @override
  void dispose() {
    ReadingStatsService.statsUpdateNotifier.removeListener(_loadStats);
    super.dispose();
  }

  Future<void> _loadStats() async {
    final streak = await ReadingStatsService().getStreak();
    if (mounted) {
      setState(() {
        _streak = streak;
      });
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    _reload();
  }

  Future<void> _reload() async {
    _searchIndex.reset();
    _service.resetCache();
    setState(() {
      _future = _service.loadCatalog();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.bg,
      body: Column(
        children: [
          AdhkarHeader(
            streak: _streak,
            showBack: widget.showBack,
            selectedCategory: _selectedCategory,
            onSelectCategory: (cat) => setState(() => _selectedCategory = cat),
            onSearch: (q) => setState(() => _searchQuery = q.trim()),
            onNotifications: () => AdhkarNotificationSheet.show(context),
          ),
          Expanded(
            child: FutureBuilder<AthkarCatalog>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const AppLoadingIndicator();
                }

                if (snapshot.hasError) {
                  return AppEmptyState(
                    icon: Icons.error_outline,
                    title: AppStrings.adhkarLoadErrorTitle,
                    subtitle: AppStrings.adhkarLoadErrorMessage,
                    action: AppButton(
                      label: AppStrings.actionRetry,
                      onPressed: _reload,
                    ),
                  );
                }

                final catalog = snapshot.data;
                if (catalog == null || catalog.categories.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.menu_book_outlined,
                    title: AppStrings.adhkarEmptyTitle,
                    subtitle: AppStrings.adhkarEmptyMessage,
                    action: AppButton(
                      label: AppStrings.actionRetry,
                      onPressed: _reload,
                    ),
                  );
                }

                if (_searchQuery.isNotEmpty) {
                  final searchResults =
                      _searchIndex.search(catalog, _searchQuery);
                  return AdhkarSearchResultsList(
                    query: _searchQuery,
                    results: searchResults,
                    onOpenCategory: AdhkarCategoryRegistry.openCategory,
                  );
                }

                final allItems = _dashboardItems(context, catalog);
                final items = _filteredItems(allItems);

                return AppSectionSwitcher(
                  sectionKey: ValueKey('adhkar_cat_$_selectedCategory'),
                  child: RefreshIndicator(
                    onRefresh: _reload,
                    child: CustomScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: [
                        if (_selectedCategory == 'all')
                          SliverToBoxAdapter(
                            child: StaggeredEntrance(
                              index: 0,
                              child: AdhkarContextualHero(
                                catalog: catalog,
                                onOpenCategory:
                                    AdhkarCategoryRegistry.openCategory,
                              ),
                            ),
                          ),
                        SliverPadding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            AppSpace.lg,
                            AppSpace.sm,
                            AppSpace.lg,
                            AppSize.navClearance(context),
                          ),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: AppSpace.md,
                              mainAxisSpacing: AppSpace.md,
                              childAspectRatio: 0.86,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final rowIndex = (index ~/ 2) +
                                    (_selectedCategory == 'all' ? 1 : 0);
                                return StaggeredEntrance(
                                  key: ValueKey('adhkar_tile_${items[index].id}'),
                                  index: rowIndex,
                                  child: CategoryTile(
                                    data: items[index],
                                    progressLoader: items[index].showProgress
                                        ? () => _progressFor(items[index])
                                        : null,
                                  ),
                                );
                              },
                              childCount: items.length,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<CategoryCardData> _filteredItems(List<CategoryCardData> all) {
    if (_selectedCategory == 'all') return all;
    if (_selectedCategory == 'morning') {
      return all.where((i) => i.id == 'morning').toList();
    }
    if (_selectedCategory == 'evening') {
      return all.where((i) => i.id == 'evening').toList();
    }
    if (_selectedCategory == 'after_prayer') {
      return all
          .where((i) => ['after_prayer', 'prayer_sunan'].contains(i.id))
          .toList();
    }
    if (_selectedCategory == 'prayer_sunan') {
      return all
          .where((i) => [
                'prayer_sunan',
                'prayer_opening',
                'prayer_rukuh_sujud',
                'tashahhud_salat',
                'prayer_before_salam',
                'witr_istikharah',
                'after_prayer',
              ].contains(i.id))
          .toList();
    }
    if (_selectedCategory == 'daily') {
      return all
          .where((i) => [
                'waking',
                'sleeping',
                'home',
                'mosque_adhan',
                'adhan_iqamah',
                'mosque_etiquette',
                'wudu_taharah',
                'food_drink',
                'travel',
                'nature_weather',
                'social_manners',
              ].contains(i.id))
          .toList();
    }
    if (_selectedCategory == 'distress') {
      return all
          .where((i) => [
                'distress',
                'distress_relief',
                'protection_ruqyah',
                'sickness_ruqyah',
                'funerals_graves',
                'sickness_funerals',
              ].contains(i.id))
          .toList();
    }
    if (_selectedCategory == 'tasbeeh') {
      return all.where((i) => ['tasbeeh', 'istighfar'].contains(i.id)).toList();
    }
    if (_selectedCategory == 'duas') {
      return all
          .where((i) => [
                'duas',
                'quranic_duas',
                'prophetic_duas',
                'fasting_adhkar',
                'hajj_umrah',
                'fasting_hajj',
              ].contains(i.id))
          .toList();
    }
    return all.where((i) => i.id == _selectedCategory).toList();
  }

  List<CategoryCardData> _dashboardItems(
    BuildContext context,
    AthkarCatalog catalog,
  ) {
    return catalog.categories.map((cat) {
      final isMorning = cat.id == 'morning';
      final isEvening = cat.id == 'evening';

      return CategoryCardData(
        id: cat.id,
        title: cat.title,
        subtitle: cat.subtitle.trim().isNotEmpty
            ? cat.subtitle.trim()
            : AdhkarCategoryRegistry.fallbackSubtitle(cat.id),
        total: cat.items.length,
        icon: AdhkarCategoryRegistry.iconForCategory(cat.id),
        showProgress: isMorning || isEvening,
        onTap: () => AdhkarCategoryRegistry.openCategory(context, cat),
      );
    }).toList();
  }

  Future<CategoryProgress> _progressFor(CategoryCardData item) async {
    final category = adhkarCategoryFromId(item.id);
    if (category == null) return CategoryProgress(0, item.total);
    final counts = await _sessionService.loadCounts(category);
    final completed = counts.values.where((c) => c > 0).length;
    return CategoryProgress(completed, item.total);
  }
}
