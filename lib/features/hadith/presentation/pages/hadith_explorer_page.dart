import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/models/favorite_item.dart';
import '../../../../core/services/favorites_service.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/islamic_typography_sheet.dart';
import '../../../../shared/widgets/shimmer_loading.dart';
import '../../data/models/hadith_models.dart';
import '../../data/services/hadith_service.dart';
import '../widgets/hadith_card.dart';
import '../widgets/hadith_collection_picker_sheet.dart';

class HadithExplorerPage extends StatefulWidget {
  final String? initialCategory;
  final String? initialSearchQuery;

  @visibleForTesting
  final Future<List<GradedHadith>> Function()? hadithsLoader;

  const HadithExplorerPage({
    super.key,
    this.initialCategory,
    this.initialSearchQuery,
    this.hadithsLoader,
  });

  @override
  State<HadithExplorerPage> createState() => _HadithExplorerPageState();
}

class _HadithExplorerPageState extends State<HadithExplorerPage> {
  final HadithService _hadithService = HadithService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;

  List<GradedHadith> _allHadiths = [];
  List<GradedHadith> _filteredHadiths = [];
  List<String> _collections = ['الكل'];
  String _selectedCollection = 'الكل';
  List<String> _categories = ['الكل'];
  String _selectedCategory = 'الكل';
  bool _isLoading = true;
  bool _onlyFavorites = false;
  Set<String> _favoriteIds = const {};
  double _fontScale = 1.0;

  @override
  void initState() {
    super.initState();
    IslamicTypographySheet.loadSavedScale(IslamicTypographySheet.hadithPrefKey)
        .then((s) {
      if (mounted) setState(() => _fontScale = s);
    });
    if (widget.initialSearchQuery != null &&
        widget.initialSearchQuery!.isNotEmpty) {
      _searchController.text = widget.initialSearchQuery!;
    }
    _loadHadiths();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final favIds = await FavoritesService().getIdsByType(FavoriteType.hadith);
    final prefs = await SharedPreferences.getInstance();
    final legacySaved = prefs.getStringList('hadith_favorites') ?? <String>[];
    _favoriteIds = {...favIds, ...legacySaved};
  }

  Future<void> _loadHadiths() async {
    final hadiths = await (widget.hadithsLoader != null
        ? widget.hadithsLoader!()
        : _hadithService.getAllHadiths());
    final collections = await _hadithService.getCollections();
    final List<String> categories;
    if (widget.hadithsLoader != null) {
      categories = hadiths
          .map((h) => h.category)
          .where((c) => c.isNotEmpty)
          .toSet()
          .toList();
    } else {
      categories = await _hadithService.getCategories();
    }
    await _loadFavorites();

    if (!mounted) return;

    setState(() {
      _allHadiths = hadiths;
      _collections = collections;
      _categories = ['الكل', ...categories];
      if (widget.initialCategory != null &&
          _categories.contains(widget.initialCategory)) {
        _selectedCategory = widget.initialCategory!;
      }
      _isLoading = false;
    });
    _applyFilter();
  }

  Future<void> _onCollectionSelected(String col) async {
    _selectedCollection = col;
    final cats = await _hadithService.getCategories(col);
    if (!mounted) return;
    setState(() {
      _categories = ['الكل', ...cats];
      _selectedCategory = 'الكل';
    });
    _applyFilter();
  }

  void _applyFilter() {
    final query = _searchController.text.trim();
    List<GradedHadith> list = _allHadiths;

    if (_onlyFavorites) {
      list = list.where((h) {
        final hadithId = h.id.isNotEmpty ? h.id : h.matn.hashCode.toString();
        final legacyKey = '${h.matn}||${h.source}';
        return _favoriteIds.contains(hadithId) ||
            _favoriteIds.contains(legacyKey);
      }).toList();
    }

    if (_selectedCollection != 'الكل') {
      list = _hadithService.filterByCollection(list, _selectedCollection);
    }

    if (_selectedCategory != 'الكل') {
      list = list.where((h) => h.category == _selectedCategory).toList();
    }

    if (query.isNotEmpty) {
      final clean = HadithService.normalizeArabic(query);
      list = list.where((h) {
        if (h.searchIndex != null) {
          return h.searchIndex!.contains(clean);
        }
        return HadithService.normalizeArabic(h.title).contains(clean) ||
            HadithService.normalizeArabic(h.matn).contains(clean) ||
            HadithService.normalizeArabic(h.narrator).contains(clean) ||
            HadithService.normalizeArabic(h.benefits).contains(clean);
      }).toList();
    }

    setState(() {
      _filteredHadiths = list;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _openCollectionPicker() {
    HadithCollectionPickerSheet.show(
      context: context,
      collections: _collections,
      selectedCollection: _selectedCollection,
      onSelected: _onCollectionSelected,
    );
  }

  void _openTypographySheet() {
    IslamicTypographySheet.show(
      context: context,
      currentScale: _fontScale,
      prefKey: IslamicTypographySheet.hadithPrefKey,
      titleText: 'حجم خط الأحاديث النبوية',
      onFontScaleChanged: (scale) => setState(() => _fontScale = scale),
      onReset: () => setState(() => _fontScale = 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final hasCollectionFilter = _selectedCollection != 'الكل';

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الأحاديث النبوية الصحيحة',
              style: textTheme.title.copyWith(color: palette.text),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              _isLoading
                  ? 'جاري تجهيز الموسوعة المسندة...'
                  : '${_filteredHadiths.length} حديثاً صحيحاً ومسنداً',
              style: textTheme.caption.copyWith(color: palette.gold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        leading: const AppBackButton(),
        actions: [
          IconButton(
            tooltip: 'حجم الخط وتنسيق النص',
            icon: Icon(
              Icons.format_size_rounded,
              color: palette.gold,
              size: AppIcon.md,
            ),
            onPressed: _openTypographySheet,
          ),
          IconButton(
            tooltip: _onlyFavorites ? 'عرض الكل' : 'المفضلة فقط',
            icon: Icon(
              _onlyFavorites
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              size: AppIcon.md,
              color: _onlyFavorites ? palette.gold : palette.textMuted,
            ),
            onPressed: () async {
              await _loadFavorites();
              setState(() {
                _onlyFavorites = !_onlyFavorites;
              });
              _applyFilter();
            },
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: AppMotion.base,
        switchInCurve: AppMotion.easeOut,
        switchOutCurve: AppMotion.easeIn,
        child: _isLoading
            ? const ShimmerScholarlyExplorer(
                key: ValueKey<String>('hadith_shimmer_loading'),
              )
            : Column(
                key: const ValueKey<String>('hadith_explorer_loaded'),
                children: [
                  // Modern Capsule Search Bar
                  Container(
                    color: palette.surface,
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpace.md,
                      AppSpace.xs,
                      AppSpace.md,
                      AppSpace.xs,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.surfaceRaised,
                        borderRadius: AppRadius.pillRadius,
                        border: Border.all(color: palette.border),
                      ),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: AppIcon.md,
                            color: palette.primary,
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onTapOutside: (_) =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              onChanged: (_) {
                                _searchDebounce?.cancel();
                                _searchDebounce = Timer(
                                  AppMotion.searchDebounce,
                                  _applyFilter,
                                );
                              },
                              decoration: InputDecoration(
                                hintText: 'ابحث في الأحاديث والرواة',
                                hintStyle: textTheme.body
                                    .copyWith(color: palette.textSubtle),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                filled: false,
                                contentPadding:
                                    const EdgeInsetsDirectional.symmetric(
                                  vertical: AppSpace.sm,
                                ),
                              ),
                              style:
                                  textTheme.body.copyWith(color: palette.text),
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              icon: Icon(
                                Icons.clear_rounded,
                                size: AppIcon.md,
                                color: palette.textMuted,
                              ),
                              tooltip: 'مسح البحث',
                              onPressed: () {
                                _searchController.clear();
                                _applyFilter();
                              },
                            ),
                        ],
                      ),
                    ),
                  ),

                  // Unified Single-Line Filter Bar
                  Container(
                    color: palette.surface,
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      0,
                      AppSpace.xxs,
                      0,
                      AppSpace.sm,
                    ),
                    height: AppSize.tap,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.md,
                      ),
                      children: [
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: AppRadius.pillRadius,
                            onTap: _openCollectionPicker,
                            child: Container(
                              alignment: AlignmentDirectional.center,
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSpace.md,
                                vertical: AppSpace.xs,
                              ),
                              decoration: BoxDecoration(
                                color: hasCollectionFilter
                                    ? palette.primarySoft
                                    : palette.surfaceRaised,
                                borderRadius: AppRadius.pillRadius,
                                border: Border.all(
                                  color: hasCollectionFilter
                                      ? palette.primary
                                      : palette.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: AppIcon.sm,
                                    color: hasCollectionFilter
                                        ? palette.primary
                                        : palette.textMuted,
                                  ),
                                  const SizedBox(width: AppSpace.xs),
                                  Text(
                                    _selectedCollection == 'الكل'
                                        ? 'المصدر: الكل ▾'
                                        : '$_selectedCollection ▾',
                                    style: textTheme.labelBold.copyWith(
                                      color: hasCollectionFilter
                                          ? palette.primary
                                          : palette.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.xs),
                        ..._categories.map((cat) {
                          final isSelected = cat == _selectedCategory;
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: AppSpace.xs,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: AppRadius.pillRadius,
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  setState(() => _selectedCategory =
                                      isSelected && cat != 'الكل'
                                          ? 'الكل'
                                          : cat);
                                  _applyFilter();
                                },
                                child: Container(
                                  alignment: AlignmentDirectional.center,
                                  padding:
                                      const EdgeInsetsDirectional.symmetric(
                                    horizontal: AppSpace.md,
                                    vertical: AppSpace.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? palette.goldSoft
                                        : palette.surfaceRaised,
                                    borderRadius: AppRadius.pillRadius,
                                    border: Border.all(
                                      color: isSelected
                                          ? palette.gold
                                          : palette.border,
                                    ),
                                  ),
                                  child: Text(
                                    cat,
                                    style: (isSelected
                                            ? textTheme.labelBold
                                            : textTheme.label)
                                        .copyWith(
                                      color: isSelected
                                          ? palette.gold
                                          : palette.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                  // Results Count Bar
                  Container(
                    color: palette.surfaceMuted,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.xs,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'نتائج البحث: ${_filteredHadiths.length} حديثاً',
                          style: textTheme.caption.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                        if (_selectedCollection != 'الكل' ||
                            _selectedCategory != 'الكل' ||
                            _searchController.text.isNotEmpty)
                          InkWell(
                            onTap: () {
                              setState(() {
                                _selectedCollection = 'الكل';
                                _selectedCategory = 'الكل';
                                _searchController.clear();
                              });
                              _applyFilter();
                            },
                            child: Text(
                              'إعادة ضبط المرشحات',
                              style: textTheme.captionBold.copyWith(
                                color: palette.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Hadith List
                  Expanded(
                    child: _filteredHadiths.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSpace.xl,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.search_off_rounded,
                                    size: AppIcon.xl,
                                    color: palette.textSubtle,
                                  ),
                                  const SizedBox(height: AppSpace.sm),
                                  Text(
                                    'لم يتم العثور على أحاديث مطابقة في المجموعة المحلية',
                                    textAlign: TextAlign.center,
                                    style: textTheme.body.copyWith(
                                      color: palette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: _scrollController,
                            physics: const ClampingScrollPhysics(),
                            padding: EdgeInsetsDirectional.fromSTEB(
                              AppSpace.md,
                              AppSpace.md,
                              AppSpace.md,
                              AppSpace.md +
                                  MediaQuery.paddingOf(context).bottom,
                            ),
                            itemCount: _filteredHadiths.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: AppSpace.md),
                            itemBuilder: (context, index) {
                              return HadithCard(
                                hadith: _filteredHadiths[index],
                                initiallyExpanded: false,
                                fontScale: _fontScale,
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
