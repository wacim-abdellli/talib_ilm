import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/constants/app_strings.dart';
import '../../../app/theme/app_palette.dart';
import '../../../core/services/adhkar_session_service.dart';
import '../../../shared/animations/fade_scale_animation.dart';
import '../../../shared/animations/staggered_entrance.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/section_header.dart';
import '../../quran/data/services/reading_stats_service.dart';
import '../data/adhkar_models.dart';
import '../data/adhkar_service.dart';
import 'adhkar_category_registry.dart';
import 'widgets/adhkar_category_tile.dart';
import 'widgets/adhkar_compact_category_tile.dart';
import 'widgets/adhkar_contextual_hero.dart';
import 'widgets/adhkar_header.dart';
import 'widgets/adhkar_notification_sheet.dart';
import 'widgets/adhkar_quick_discovery_bar.dart';
import 'widgets/adhkar_search_results_list.dart';

class AdhkarPage extends StatefulWidget {
  final bool showBack;
  const AdhkarPage({super.key, this.showBack = false});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  static const String _recentCategoriesKey = 'adhkar_recent_category_ids';

  final AthkarService _service = AthkarService();
  final AdhkarSessionService _sessionService = AdhkarSessionService();
  final AdhkarSearchIndex _searchIndex = AdhkarSearchIndex();
  final TextEditingController _inlineSearchController = TextEditingController();

  late Future<AthkarCatalog> _future;
  String _selectedCategory = 'all';
  String _searchQuery = '';
  int _streak = 0;
  List<String> _recentCategoryIds = const [];

  @override
  void initState() {
    super.initState();
    _future = _service.loadCatalog();
    _loadStats();
    _loadRecentCategories();
    ReadingStatsService.statsUpdateNotifier.addListener(_loadStats);
  }

  @override
  void dispose() {
    ReadingStatsService.statsUpdateNotifier.removeListener(_loadStats);
    _inlineSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final streak = await ReadingStatsService().getStreak();
    if (mounted) {
      setState(() => _streak = streak);
    }
  }

  Future<void> _loadRecentCategories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_recentCategoriesKey) ?? const [];
      if (mounted) {
        setState(() => _recentCategoryIds = saved.take(3).toList());
      }
    } catch (_) {}
  }

  Future<void> _recordRecentCategory(String categoryId) async {
    final normalized = AdhkarCategoryRegistry.normalizeId(categoryId);
    final updated = <String>[
      normalized,
      ..._recentCategoryIds.where((id) => id != normalized),
    ].take(3).toList();
    if (mounted) {
      setState(() => _recentCategoryIds = updated);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentCategoriesKey, updated);
    } catch (_) {}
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

  void _updateSearchQuery(String query, {bool syncInlineField = false}) {
    final trimmed = query.trim();
    if (syncInlineField && _inlineSearchController.text != query) {
      _inlineSearchController.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    if (_searchQuery != trimmed) {
      setState(() => _searchQuery = trimmed);
    }
  }

  void _clearSearch() {
    _inlineSearchController.clear();
    if (_searchQuery.isNotEmpty) {
      setState(() => _searchQuery = '');
    }
  }

  void _openCategoryWithHistory(
    BuildContext context,
    AthkarCategoryData? category,
  ) {
    AdhkarCategoryRegistry.openCategory(
      context,
      category,
      onOpened: _recordRecentCategory,
    );
  }

  void _openCategoryById(BuildContext context, AthkarCatalog catalog, String id) {
    final target = catalog.byId(id);
    if (target != null) {
      _openCategoryWithHistory(context, target);
    }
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
            onSearch: (q) => _updateSearchQuery(q, syncInlineField: true),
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

                return Column(
                  children: [
                    AdhkarQuickDiscoveryBar(
                      controller: _inlineSearchController,
                      searchQuery: _searchQuery,
                      onSearchChanged: _updateSearchQuery,
                      onClearSearch: _clearSearch,
                      showSituations:
                          _searchQuery.isEmpty && _selectedCategory == 'all',
                      onOpenSituation: (id) =>
                          _openCategoryById(context, catalog, id),
                    ),
                    Expanded(
                      child: _searchQuery.isNotEmpty
                          ? AdhkarSearchResultsList(
                              query: _searchQuery,
                              results:
                                  _searchIndex.search(catalog, _searchQuery),
                              onOpenCategory: _openCategoryWithHistory,
                            )
                          : _selectedCategory == 'all'
                              ? _buildPriorityCatalogView(context, catalog)
                              : _buildFilteredCategoryView(context, catalog),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityCatalogView(
    BuildContext context,
    AthkarCatalog catalog,
  ) {
    final sections = AdhkarCategoryRegistry.partitionByTier(catalog);
    final recentCats = _recentCategoryIds
        .map(catalog.byId)
        .whereType<AthkarCategoryData>()
        .toList();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final gridAspectRatio = textScale > 1.3 ? 0.74 : 0.86;

    return AppSectionSwitcher(
      sectionKey: const ValueKey('adhkar_cat_all_tiered'),
      child: RefreshIndicator(
        onRefresh: _reload,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: StaggeredEntrance(
                index: 0,
                child: AdhkarContextualHero(
                  catalog: catalog,
                  onOpenCategory: _openCategoryWithHistory,
                ),
              ),
            ),
            if (recentCats.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'الأخيرة',
                  padding: EdgeInsetsDirectional.only(
                    top: AppSpace.lg,
                    bottom: AppSpace.sm,
                    start: AppSpace.lg,
                    end: AppSpace.lg,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.lg,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < recentCats.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpace.sm),
                        AdhkarRecentCategoryChip(
                          categoryId: recentCats[i].id,
                          title: recentCats[i].title,
                          onTap: () => _openCategoryWithHistory(
                            context,
                            recentCats[i],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            for (final group in sections) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: group.spec.title,
                  padding: const EdgeInsetsDirectional.only(
                    top: AppSpace.lg,
                    bottom: AppSpace.sm,
                    start: AppSpace.lg,
                    end: AppSpace.lg,
                  ),
                ),
              ),
              if (group.spec.isPrimaryGrid)
                SliverPadding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.lg,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: AppSpace.md,
                      mainAxisSpacing: AppSpace.md,
                      childAspectRatio: gridAspectRatio,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final cardData = _toCardData(
                          context,
                          group.categories[index],
                        );
                        return StaggeredEntrance(
                          key: ValueKey('adhkar_tile_${cardData.id}'),
                          index: (index ~/ 2) + 1,
                          child: CategoryTile(
                            data: cardData,
                            progressLoader: cardData.showProgress
                                ? () => _progressFor(cardData)
                                : null,
                          ),
                        );
                      },
                      childCount: group.categories.length,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.lg,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final cat = group.categories[index];
                        return Padding(
                          key: ValueKey('adhkar_compact_${cat.id}'),
                          padding: const EdgeInsetsDirectional.only(
                            bottom: AppSpace.sm,
                          ),
                          child: AdhkarCompactCategoryTile(
                            category: cat,
                            onTap: () =>
                                _openCategoryWithHistory(context, cat),
                          ),
                        );
                      },
                      childCount: group.categories.length,
                    ),
                  ),
                ),
            ],
            SliverPadding(
              padding: EdgeInsetsDirectional.only(
                bottom: AppSize.navClearance(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilteredCategoryView(
    BuildContext context,
    AthkarCatalog catalog,
  ) {
    final allItems = _dashboardItems(context, catalog);
    final items = _filteredItems(allItems)
      ..sort(
        (a, b) => AdhkarCategoryRegistry.priorityRank(a.id)
            .compareTo(AdhkarCategoryRegistry.priorityRank(b.id)),
      );
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final gridAspectRatio = textScale > 1.3 ? 0.74 : 0.86;

    return AppSectionSwitcher(
      sectionKey: ValueKey('adhkar_cat_$_selectedCategory'),
      child: RefreshIndicator(
        onRefresh: _reload,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpace.lg,
                AppSpace.sm,
                AppSpace.lg,
                AppSize.navClearance(context),
              ),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSpace.md,
                  mainAxisSpacing: AppSpace.md,
                  childAspectRatio: gridAspectRatio,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    return StaggeredEntrance(
                      key: ValueKey('adhkar_tile_${items[index].id}'),
                      index: index ~/ 2,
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
    return catalog.categories
        .map((cat) => _toCardData(context, cat))
        .toList();
  }

  CategoryCardData _toCardData(
    BuildContext context,
    AthkarCategoryData cat,
  ) {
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
      onTap: () => _openCategoryWithHistory(context, cat),
    );
  }

  Future<CategoryProgress> _progressFor(CategoryCardData item) async {
    final category = adhkarCategoryFromId(item.id);
    if (category == null) return CategoryProgress(0, item.total);
    final counts = await _sessionService.loadCounts(category);
    final completed = counts.values.where((c) => c > 0).length;
    return CategoryProgress(completed, item.total);
  }
}
