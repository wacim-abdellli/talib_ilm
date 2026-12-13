import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  void _updateSearchQuery(String query) {
    final trimmed = query.trim();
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
            showSearchButton: false,
            filterTabs: AdhkarCategoryRegistry.filterTabs,
            onSelectCategory: (cat) => setState(
              () => _selectedCategory =
                  _selectedCategory == cat && cat != 'all' ? 'all' : cat,
            ),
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
        .where((id) => !AdhkarCategoryRegistry.isDailyCore(id))
        .map(catalog.byId)
        .whereType<AthkarCategoryData>()
        .toList();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final gridAspectRatio = textScale > 1.3 ? 0.70 : 0.86;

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
              SliverToBoxAdapter(
                child: _buildTierHeader(
                  context,
                  title: 'الأخيرة',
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
                child: _buildTierHeader(
                  context,
                  title: group.spec.title,
                  subtitle: group.spec.subtitle,
                  count: group.categories.length,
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
    final spec = AdhkarCategoryRegistry.tierForFilter(_selectedCategory);
    final filteredCats = AdhkarCategoryRegistry.categoriesForFilter(
      catalog,
      _selectedCategory,
    );
    final isDailyCoreGrid = _selectedCategory == 'daily_core';
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final gridAspectRatio = textScale > 1.3 ? 0.70 : 0.86;

    return AppSectionSwitcher(
      sectionKey: ValueKey('adhkar_cat_$_selectedCategory'),
      child: RefreshIndicator(
        onRefresh: _reload,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            if (spec != null)
              SliverToBoxAdapter(
                child: _buildTierHeader(
                  context,
                  title: spec.title,
                  subtitle: spec.subtitle,
                  count: filteredCats.length,
                ),
              ),
            if (isDailyCoreGrid)
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  AppSpace.xs,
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
                      final cardData = _toCardData(
                        context,
                        filteredCats[index],
                      );
                      return StaggeredEntrance(
                        key: ValueKey('adhkar_tile_${cardData.id}'),
                        index: index ~/ 2,
                        child: CategoryTile(
                          data: cardData,
                          progressLoader: cardData.showProgress
                              ? () => _progressFor(cardData)
                              : null,
                        ),
                      );
                    },
                    childCount: filteredCats.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  AppSpace.xs,
                  AppSpace.lg,
                  AppSize.navClearance(context),
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final cat = filteredCats[index];
                      return Padding(
                        key: ValueKey('adhkar_filtered_${cat.id}'),
                        padding: const EdgeInsetsDirectional.only(
                          bottom: AppSpace.sm,
                        ),
                        child: AdhkarCompactCategoryTile(
                          category: cat,
                          onTap: () => _openCategoryWithHistory(context, cat),
                        ),
                      );
                    },
                    childCount: filteredCats.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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

  Widget _buildTierHeader(
    BuildContext context, {
    required String title,
    String? subtitle,
    int? count,
  }) {
    final palette = context.palette;
    final textTheme = context.text;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AppSpace.lg,
        bottom: AppSpace.sm,
        start: AppSpace.lg,
        end: AppSpace.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleSmall.copyWith(color: palette.text),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: AppSpace.sm),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: AppSpace.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceMuted,
                    borderRadius: AppRadius.pillRadius,
                  ),
                  child: Text(
                    '$count أبواب',
                    style: textTheme.captionBold.copyWith(
                      color: palette.textSubtle,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (subtitle != null && subtitle.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(
              subtitle,
              style: textTheme.caption.copyWith(color: palette.textMuted),
            ),
          ],
        ],
      ),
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
