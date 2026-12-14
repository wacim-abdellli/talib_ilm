import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/animations/staggered_entrance.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../data/catalogs/islamic_quiz_catalog.dart';
import '../../data/catalogs/mutun_audio_catalog.dart';
import '../../data/models/islamic_quiz_models.dart';
import '../../data/models/shamela_models.dart';
import '../../data/services/shamela_service.dart';
import 'ilm_library_disciplines.dart';
import 'ilm_library_filter_sheet.dart';
import 'shamela_book_card.dart';

/// Unified Heritage Library pillar merging all 257 Shamela masterworks
/// with calm 8-discipline filters, contextual sub-filters, Sullam levels,
/// audio/downloaded toggles, and uniform cards.
class IlmLibraryPillarView extends StatefulWidget {
  final Map<int, bool> downloadedMap;
  final Map<int, double> downloadProgress;
  final ValueChanged<ShamelaBook> onOpenBook;
  final ValueChanged<ShamelaBook> onDownloadBook;
  final void Function(ShamelaBook, List<ShamelaBook>) onOpenShuruh;
  final ValueChanged<FanQuiz> onOpenQuiz;

  const IlmLibraryPillarView({
    super.key,
    required this.downloadedMap,
    required this.downloadProgress,
    required this.onOpenBook,
    required this.onDownloadBook,
    required this.onOpenShuruh,
    required this.onOpenQuiz,
  });

  @override
  State<IlmLibraryPillarView> createState() => _IlmLibraryPillarViewState();
}

class _IlmLibraryPillarViewState extends State<IlmLibraryPillarView> {
  String _selectedDisciplineKey = 'all';
  int _selectedSubCategoryId = 0;
  int _selectedLevel = 0;
  bool _audioOnly = false;
  bool _downloadedOnly = false;
  bool _includeShuruh = false;

  static const _disciplines = kIlmLibraryDisciplines;
  static const _levels = kIlmLibraryLevels;

  IlmLibraryDiscipline get _activeDiscipline => _disciplines.firstWhere(
        (d) => d.key == _selectedDisciplineKey,
        orElse: () => _disciplines.first,
      );

  bool get _hasActiveFilters =>
      _selectedDisciplineKey != 'all' ||
      _selectedSubCategoryId != 0 ||
      _selectedLevel != 0 ||
      _audioOnly ||
      _downloadedOnly ||
      _includeShuruh;

  List<ShamelaBook> get _filteredBooks => _filterBooksFor(
        _selectedLevel,
        _audioOnly,
        _downloadedOnly,
        _includeShuruh,
      );

  List<ShamelaBook> _filterBooksBeforeParentSplit(
    int level,
    bool audioOnly,
    bool downloadedOnly,
  ) {
    var list = ShamelaService.curatedClassics.toList();
    final active = _activeDiscipline;

    if (downloadedOnly) {
      list = list.where((b) => widget.downloadedMap[b.id] == true).toList();
    }
    if (_selectedSubCategoryId > 0) {
      list = list.where((b) => b.categoryId == _selectedSubCategoryId).toList();
    } else if (active.categoryIds.isNotEmpty) {
      list = list
          .where((b) => active.categoryIds.contains(b.categoryId))
          .toList();
    }
    if (level > 0) {
      list = list.where((b) => b.level == level).toList();
    }
    if (audioOnly) {
      list = list.where((b) => MutunAudioCatalog.hasShamelaAudio(b.id)).toList();
    }
    return list;
  }

  List<ShamelaBook> _filterBooksFor(
    int level,
    bool audioOnly,
    bool downloadedOnly,
    bool includeShuruh,
  ) {
    var list = _filterBooksBeforeParentSplit(level, audioOnly, downloadedOnly);
    if (!includeShuruh && !audioOnly && !downloadedOnly) {
      list = list.where((b) => b.parentBookId == null).toList();
    }
    return list;
  }

  int get _secondaryFilterCount =>
      (_selectedLevel > 0 ? 1 : 0) +
      (_audioOnly ? 1 : 0) +
      (_downloadedOnly ? 1 : 0) +
      (_includeShuruh ? 1 : 0);

  void _resetFilters() {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDisciplineKey = 'all';
      _selectedSubCategoryId = 0;
      _selectedLevel = 0;
      _audioOnly = false;
      _downloadedOnly = false;
      _includeShuruh = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final active = _activeDiscipline;
    final books = _filteredBooks;
    final fan =
        active.fanId != null ? IslamicQuizCatalog.getFan(active.fanId!) : null;

    final audioCount = ShamelaService.curatedClassics
        .where((b) => MutunAudioCatalog.hasShamelaAudio(b.id))
        .length;
    final downloadedCount = ShamelaService.curatedClassics
        .where((b) => widget.downloadedMap[b.id] == true)
        .length;
    final shuruhCount = ShamelaService.curatedClassics
        .where((b) => b.parentBookId != null)
        .length;
    final nestedShuruhCount = (!_includeShuruh &&
            !_audioOnly &&
            !_downloadedOnly)
        ? _filterBooksBeforeParentSplit(
            _selectedLevel,
            _audioOnly,
            _downloadedOnly,
          ).where((b) => b.parentBookId != null).length
        : 0;
    final countSummary = nestedShuruhCount > 0
        ? '${active.label} · ${books.length} كتاباً (+$nestedShuruhCount شرحاً)'
        : '${active.label} · ${books.length} كتاباً';

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Row 1: 8 Clean Disciplines
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.lg,
                ),
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    for (final d in _disciplines)
                      _buildChip(
                        context: context,
                        palette: palette,
                        label: d.label,
                        isSelected: _selectedDisciplineKey == d.key,
                        onTap: () => setState(() {
                          _selectedDisciplineKey = d.key;
                          _selectedSubCategoryId = 0;
                        }),
                      ),
                  ],
                ),
              ),

              // Contextual Sub-Discipline Row (Hadith / Fiqh schools)
              if (active.subFilters.isNotEmpty) ...[
                const SizedBox(height: AppSpace.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.lg,
                  ),
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      for (final sub in active.subFilters)
                        _buildChip(
                          context: context,
                          palette: palette,
                          label: sub.label,
                          isSelected: _selectedSubCategoryId == sub.id,
                          tonal: true,
                          onTap: () =>
                              setState(() => _selectedSubCategoryId = sub.id),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpace.xs),

              // Row 2: Calm Context Strip (Count + Quick Audio/Filter Sheet + Quiz)
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.lg,
                ),
                child: Wrap(
                  spacing: AppSpace.xs,
                  runSpacing: AppSpace.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      countSummary,
                      style: context.text.captionBold.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                    Wrap(
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildActionPill(
                          context: context,
                          palette: palette,
                          icon: Icons.graphic_eq_rounded,
                          label: 'صوتي ($audioCount)',
                          fgColor: _audioOnly
                              ? palette.onPrimarySoft
                              : palette.textMuted,
                          bgColor: _audioOnly
                              ? palette.primarySoft
                              : palette.surfaceMuted,
                          borderColor: _audioOnly
                              ? palette.primary
                              : palette.border.withValues(alpha: 0.45),
                          onTap: () => setState(() {
                            _audioOnly = !_audioOnly;
                            if (_audioOnly &&
                                _filteredBooks.isEmpty &&
                                audioCount > 0) {
                              _selectedDisciplineKey = 'all';
                              _selectedSubCategoryId = 0;
                              _selectedLevel = 0;
                            }
                          }),
                        ),
                        _buildActionPill(
                          context: context,
                          palette: palette,
                          icon: Icons.tune_rounded,
                          label: _secondaryFilterCount > 0
                              ? 'تصفية ($_secondaryFilterCount)'
                              : 'تصفية',
                          fgColor:
                              (_selectedLevel > 0 ||
                                      _downloadedOnly ||
                                      _includeShuruh)
                                  ? palette.onPrimarySoft
                                  : palette.textMuted,
                          bgColor:
                              (_selectedLevel > 0 ||
                                      _downloadedOnly ||
                                      _includeShuruh)
                                  ? palette.primarySoft
                                  : palette.surfaceMuted,
                          borderColor:
                              (_selectedLevel > 0 ||
                                      _downloadedOnly ||
                                      _includeShuruh)
                                  ? palette.primary
                                  : palette.border.withValues(alpha: 0.45),
                          onTap: () => _openFilterSheet(
                            context,
                            audioCount: audioCount,
                            downloadedCount: downloadedCount,
                            shuruhCount: shuruhCount,
                          ),
                        ),
                        if (_hasActiveFilters)
                          _buildActionPill(
                            context: context,
                            palette: palette,
                            icon: Icons.refresh_rounded,
                            label: 'إعادة ضبط',
                            fgColor: palette.primary,
                            bgColor: palette.surfaceRaised,
                            borderColor: palette.border,
                            onTap: _resetFilters,
                          ),
                        if (fan != null)
                          _buildActionPill(
                            context: context,
                            palette: palette,
                            icon: Icons.emoji_events_rounded,
                            label: 'اختبار الفن',
                            fgColor: palette.gold,
                            bgColor: palette.goldSoft,
                            borderColor: palette.gold.withValues(alpha: 0.45),
                            onTap: () => widget.onOpenQuiz(fan),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpace.sm),
            ],
          ),
        ),

        if (books.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpace.xl),
              child: EmptyState(
                icon: _downloadedOnly
                    ? Icons.offline_pin_rounded
                    : Icons.menu_book_outlined,
                title: _downloadedOnly
                    ? 'لا توجد كتب محمّلة مطابقة'
                    : 'لا توجد كتب مطابقة لهذه التصفية',
                subtitle: _downloadedOnly
                    ? 'يمكنك تنزيل أي كتاب للقراءة بدون إنترنت من بطاقة الكتاب.'
                    : 'جرّب تغيير الفن أو المستوى أو إظهار جميع الكتب.',
                actionLabel: 'إعادة ضبط الفلاتر',
                onAction: _resetFilters,
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
            ),
            sliver: SliverList.separated(
              itemCount: books.length,
              separatorBuilder: (_, index) =>
                  const SizedBox(height: AppSpace.sm),
              itemBuilder: (context, index) {
                final book = books[index];
                return StaggeredEntrance(
                  key: ValueKey('library_book_${book.id}'),
                  index: index,
                  child: ShamelaBookCard(
                    book: book,
                    isDownloaded: widget.downloadedMap[book.id] ?? false,
                    downloadProgress: widget.downloadProgress[book.id],
                    onOpen: () => widget.onOpenBook(book),
                    onDownload: () => widget.onDownloadBook(book),
                    onOpenShuruh: widget.onOpenShuruh,
                  ),
                );
              },
            ),
          ),

        SliverToBoxAdapter(
          child: SizedBox(height: AppSize.navClearance(context) + AppSpace.xl),
        ),
      ],
    );
  }

  Future<void> _openFilterSheet(
    BuildContext context, {
    required int audioCount,
    required int downloadedCount,
    required int shuruhCount,
  }) {
    return IlmLibraryFilterSheet.show(
      context,
      initialLevel: _selectedLevel,
      initialAudioOnly: _audioOnly,
      initialDownloadedOnly: _downloadedOnly,
      initialIncludeShuruh: _includeShuruh,
      levels: _levels,
      audioCount: audioCount,
      downloadedCount: downloadedCount,
      shuruhCount: shuruhCount,
      countMatcher: (level, audioOnly, downloadedOnly, includeShuruh) =>
          _filterBooksFor(level, audioOnly, downloadedOnly, includeShuruh)
              .length,
      onApply: (level, audioOnly, downloadedOnly, includeShuruh) {
        setState(() {
          _selectedLevel = level;
          _audioOnly = audioOnly;
          _downloadedOnly = downloadedOnly;
          _includeShuruh = includeShuruh;
        });
      },
      onReset: _resetFilters,
    );
  }

  Widget _buildChip({
    required BuildContext context,
    required AppPalette palette,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    bool tonal = false,
  }) {
    final bgColor = isSelected
        ? (tonal ? palette.primarySoft : palette.primary)
        : palette.surfaceMuted;
    final fgColor = isSelected
        ? (tonal ? palette.onPrimarySoft : palette.onPrimary)
        : palette.textMuted;
    final borderColor = isSelected
        ? palette.primary
        : palette.border.withValues(alpha: 0.45);

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpace.xs),
      child: _buildPillCore(
        context: context,
        label: label,
        isSelected: isSelected,
        fgColor: fgColor,
        bgColor: bgColor,
        borderColor: borderColor,
        onTap: onTap,
      ),
    );
  }

  Widget _buildActionPill({
    required BuildContext context,
    required AppPalette palette,
    required IconData icon,
    required String label,
    required Color fgColor,
    required Color bgColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) =>
      _buildPillCore(
        context: context,
        icon: icon,
        label: label,
        isSelected: false,
        fgColor: fgColor,
        bgColor: bgColor,
        borderColor: borderColor,
        boldText: true,
        onTap: onTap,
      );

  Widget _buildPillCore({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required Color fgColor,
    required Color bgColor,
    required Color borderColor,
    required VoidCallback onTap,
    IconData? icon,
    bool boldText = false,
  }) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.sm,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: AppIcon.sm, color: fgColor),
                      const SizedBox(width: AppSpace.xs),
                    ],
                    Text(
                      label,
                      style: (isSelected || boldText
                              ? context.text.captionBold
                              : context.text.caption)
                          .copyWith(color: fgColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
