import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_states.dart';
import '../../data/adhkar_models.dart';

class DhikrSearchResult {
  final AthkarItem item;
  final AthkarCategoryData category;

  const DhikrSearchResult({
    required this.item,
    required this.category,
  });
}

class CachedSearchEntry {
  final AthkarItem item;
  final AthkarCategoryData category;
  final String normalizedText;

  const CachedSearchEntry({
    required this.item,
    required this.category,
    required this.normalizedText,
  });
}

/// Caches normalized Adhkar search entries for snappy live filtering.
class AdhkarSearchIndex {
  static final RegExp _tashkeelRegex = RegExp(r'[\u064B-\u0652\u0670\u0640]');

  List<CachedSearchEntry>? _entries;
  AthkarCatalog? _lastCatalog;

  void reset() {
    _entries = null;
    _lastCatalog = null;
  }

  void _ensureBuilt(AthkarCatalog catalog) {
    if (identical(_lastCatalog, catalog) && _entries != null) {
      return;
    }
    _lastCatalog = catalog;
    final entries = <CachedSearchEntry>[];
    for (final cat in catalog.categories) {
      final cleanCat = cat.title.toLowerCase().replaceAll(_tashkeelRegex, '');
      for (final item in cat.items) {
        final cleanArabic =
            item.arabic.toLowerCase().replaceAll(_tashkeelRegex, '');
        final cleanFadl =
            item.fadl.toLowerCase().replaceAll(_tashkeelRegex, '');
        entries.add(
          CachedSearchEntry(
            item: item,
            category: cat,
            normalizedText: '$cleanArabic $cleanFadl $cleanCat',
          ),
        );
      }
    }
    _entries = entries;
  }

  List<DhikrSearchResult> search(AthkarCatalog catalog, String query) {
    final cleanQuery =
        query.toLowerCase().replaceAll(_tashkeelRegex, '').trim();
    if (cleanQuery.isEmpty) return const [];

    _ensureBuilt(catalog);
    final results = <DhikrSearchResult>[];
    for (final entry in _entries!) {
      if (entry.normalizedText.contains(cleanQuery)) {
        results.add(
          DhikrSearchResult(item: entry.item, category: entry.category),
        );
      }
    }
    return results;
  }
}

/// Displays matching Adhkar items for an active search query.
class AdhkarSearchResultsList extends StatelessWidget {
  final String query;
  final List<DhikrSearchResult> results;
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

    return ListView.builder(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSize.navClearance(context),
      ),
      physics: const BouncingScrollPhysics(),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final res = results[index];
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: AppSpace.md),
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
    );
  }
}
