import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/utils/arabic_search_utils.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_states.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../data/adhkar_models.dart';
import '../adhkar_category_registry.dart';
import 'adhkar_compact_category_tile.dart';

class DhikrSearchResult {
  final AthkarItem item;
  final AthkarCategoryData category;

  const DhikrSearchResult({
    required this.item,
    required this.category,
  });
}

class AdhkarSearchOutput {
  final List<AthkarCategoryData> matchingCategories;
  final List<DhikrSearchResult> matchingItems;

  const AdhkarSearchOutput({
    required this.matchingCategories,
    required this.matchingItems,
  });

  bool get isEmpty => matchingCategories.isEmpty && matchingItems.isEmpty;
}

class _CachedCategoryEntry {
  final AthkarCategoryData category;
  final int rank;
  final String normalizedMeta;

  const _CachedCategoryEntry({
    required this.category,
    required this.rank,
    required this.normalizedMeta,
  });
}

class _CachedItemEntry {
  final AthkarItem item;
  final AthkarCategoryData category;
  final int rank;
  final String normalizedText;

  const _CachedItemEntry({
    required this.item,
    required this.category,
    required this.rank,
    required this.normalizedText,
  });
}

/// Caches diacritic- and alef/taa-marbuta-normalized Adhkar search entries.
class AdhkarSearchIndex {
  List<_CachedCategoryEntry>? _categoryEntries;
  List<_CachedItemEntry>? _itemEntries;
  AthkarCatalog? _lastCatalog;

  void reset() {
    _categoryEntries = null;
    _itemEntries = null;
    _lastCatalog = null;
  }

  void _ensureBuilt(AthkarCatalog catalog) {
    if (identical(_lastCatalog, catalog) &&
        _categoryEntries != null &&
        _itemEntries != null) {
      return;
    }
    _lastCatalog = catalog;

    final catEntries = <_CachedCategoryEntry>[];
    final itemEntries = <_CachedItemEntry>[];

    for (final cat in catalog.categories) {
      final rank = AdhkarCategoryRegistry.priorityRank(cat.id);
      final fallback = AdhkarCategoryRegistry.fallbackSubtitle(cat.id);
      final normalizedMeta = ArabicSearchUtils.normalize(
        '${cat.title} ${cat.subtitle} $fallback',
      );
      catEntries.add(
        _CachedCategoryEntry(
          category: cat,
          rank: rank,
          normalizedMeta: normalizedMeta,
        ),
      );

      for (final item in cat.items) {
        final normalizedText = ArabicSearchUtils.normalize(
          '${item.arabic} ${item.fadl} ${item.countDescription} ${cat.title}',
        );
        itemEntries.add(
          _CachedItemEntry(
            item: item,
            category: cat,
            rank: rank,
            normalizedText: normalizedText,
          ),
        );
      }
    }

    catEntries.sort((a, b) => a.rank.compareTo(b.rank));
    itemEntries.sort((a, b) => a.rank.compareTo(b.rank));
    _categoryEntries = catEntries;
    _itemEntries = itemEntries;
  }

  AdhkarSearchOutput search(AthkarCatalog catalog, String query) {
    final normalizedQuery = ArabicSearchUtils.normalize(query);
    if (normalizedQuery.isEmpty) {
      return const AdhkarSearchOutput(
        matchingCategories: [],
        matchingItems: [],
      );
    }

    _ensureBuilt(catalog);
    final compactQuery = normalizedQuery.replaceAll(' ', '');

    final matchedCats = <AthkarCategoryData>[];
    for (final entry in _categoryEntries!) {
      if (entry.normalizedMeta.contains(normalizedQuery) ||
          entry.normalizedMeta.replaceAll(' ', '').contains(compactQuery)) {
        matchedCats.add(entry.category);
      }
    }

    final matchedItems = <DhikrSearchResult>[];
    for (final entry in _itemEntries!) {
      if (entry.normalizedText.contains(normalizedQuery) ||
          entry.normalizedText.replaceAll(' ', '').contains(compactQuery)) {
        matchedItems.add(
          DhikrSearchResult(item: entry.item, category: entry.category),
        );
      }
    }

    return AdhkarSearchOutput(
      matchingCategories: matchedCats,
      matchingItems: matchedItems,
    );
  }
}

/// Renders matched Adhkar categories first, followed by individual dhikr matches.
class AdhkarSearchResultsList extends StatelessWidget {
  final String query;
  final AdhkarSearchOutput results;
  final void Function(BuildContext, AthkarCategoryData) onOpenCategory;

  const AdhkarSearchResultsList({
    super.key,
    required this.query,
    required this.results,
    required this.onOpenCategory,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (results.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: 'لا توجد نتائج',
        subtitle: 'لم نجد أذكاراً تطابق "$query"',
      );
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        if (results.matchingCategories.isNotEmpty) ...[
          const SliverToBoxAdapter(
            child: SectionHeader(
              title: 'الأبواب المطابقة',
              padding: EdgeInsetsDirectional.only(
                top: AppSpace.md,
                bottom: AppSpace.sm,
                start: AppSpace.lg,
                end: AppSpace.lg,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final cat = results.matchingCategories[index];
                  return Padding(
                    padding:
                        const EdgeInsetsDirectional.only(bottom: AppSpace.sm),
                    child: AdhkarCompactCategoryTile(
                      category: cat,
                      onTap: () => onOpenCategory(context, cat),
                    ),
                  );
                },
                childCount: results.matchingCategories.length,
              ),
            ),
          ),
        ],
        if (results.matchingItems.isNotEmpty) ...[
          const SliverToBoxAdapter(
            child: SectionHeader(
              title: 'الأذكار المطابقة',
              padding: EdgeInsetsDirectional.only(
                top: AppSpace.lg,
                bottom: AppSpace.sm,
                start: AppSpace.lg,
                end: AppSpace.lg,
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsetsDirectional.only(
              start: AppSpace.lg,
              end: AppSpace.lg,
              bottom: AppSize.navClearance(context),
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final res = results.matchingItems[index];
                  return Padding(
                    padding:
                        const EdgeInsetsDirectional.only(bottom: AppSpace.md),
                    child: AppCard(
                      onTap: () => onOpenCategory(context, res.category),
                      padding: AppSpace.cardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: AppSpace.sm,
                                  vertical: AppSpace.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.primarySoft,
                                  borderRadius: AppRadius.pillRadius,
                                ),
                                child: Text(
                                  res.category.title,
                                  style: context.text.caption.copyWith(
                                    color: palette.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (res.item.countDescription.isNotEmpty)
                                Flexible(
                                  child: Text(
                                    res.item.countDescription,
                                    style: context.text.captionBold.copyWith(
                                      color: palette.textMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpace.sm),
                          Text(
                            res.item.arabic,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.sacred.copyWith(
                              color: palette.text,
                              fontWeight: FontWeight.bold,
                              height: 1.7,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: results.matchingItems.length,
              ),
            ),
          ),
        ] else
          SliverPadding(
            padding: EdgeInsetsDirectional.only(
              bottom: AppSize.navClearance(context),
            ),
          ),
      ],
    );
  }
}
