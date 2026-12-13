import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/animations/staggered_entrance.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../data/models/book_progress_model.dart';
import '../../data/models/mutun_models.dart';
import 'ilm_mutn_card.dart';
import 'mutun_rosette_icon.dart';
import 'study_resume_pill.dart';

/// Structured Mutun Taleb Al-Ilm syllabus pillar with level filter chips
/// and grouped curriculum cards.
class IlmMutunPillarView extends StatelessWidget {
  final List<IlmBook> allBooks;
  final List<IlmLevel> sortedLevels;
  final Map<String, BookProgress> progressById;
  final Set<String> favoriteBookIds;
  final Map<String, IlmBook> bookCatalog;
  final BookProgress? continueReadingBook;
  final IlmBook? recommendedFirstBook;
  final int dailyGoal;
  final int pagesReadToday;
  final int currentStreak;
  final String? selectedMutunLevel;
  final ValueChanged<String?> onSelectLevel;
  final ValueChanged<IlmBook> onNavigateToBook;
  final ValueChanged<String> onOpenBookId;
  final ValueChanged<String> onToggleFavorite;
  final VoidCallback onOpenQuizzes;

  const IlmMutunPillarView({
    super.key,
    required this.allBooks,
    required this.sortedLevels,
    required this.progressById,
    required this.favoriteBookIds,
    required this.bookCatalog,
    required this.continueReadingBook,
    required this.recommendedFirstBook,
    required this.dailyGoal,
    required this.pagesReadToday,
    required this.currentStreak,
    required this.selectedMutunLevel,
    required this.onSelectLevel,
    required this.onNavigateToBook,
    required this.onOpenBookId,
    required this.onToggleFavorite,
    required this.onOpenQuizzes,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final filteredLevels = selectedMutunLevel == null
        ? sortedLevels.where((l) => l.books.isNotEmpty).toList()
        : sortedLevels
            .where((l) => l.title == selectedMutunLevel && l.books.isNotEmpty)
            .toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        if (continueReadingBook != null || recommendedFirstBook != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpace.lg,
                end: AppSpace.lg,
                bottom: AppSpace.md,
              ),
              child: StudyResumePill(
                continueReadingBook: continueReadingBook,
                recommendedFirstBook: recommendedFirstBook,
                bookCatalog: bookCatalog,
                dailyGoal: dailyGoal,
                pagesReadToday: pagesReadToday,
                currentStreak: currentStreak,
                onNavigateToBook: onNavigateToBook,
                onOpenBookId: onOpenBookId,
              ),
            ),
          ),

        // Curriculum Header + Level Filter Strip
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.lg,
                ),
                child: Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MutunRosetteIcon(
                          size: AppIcon.md,
                          color: palette.primary,
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Flexible(
                          child: Text(
                            'منهاج متون طالب العلم',
                            style: context.text.titleSmall.copyWith(
                              color: palette.text,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: palette.primarySoft,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: Text(
                        '${sortedLevels.length} مستويات • ${allBooks.length} متناً',
                        style: context.text.captionBold.copyWith(
                          color: palette.onPrimarySoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.lg,
                ),
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildLevelChip(
                      context: context,
                      palette: palette,
                      label: 'الكل (${allBooks.length})',
                      isSelected: selectedMutunLevel == null,
                      onTap: () => onSelectLevel(null),
                    ),
                    for (final lvl in sortedLevels)
                      _buildLevelChip(
                        context: context,
                        palette: palette,
                        label:
                            '${lvl.label.isNotEmpty ? lvl.label : lvl.title} (${lvl.books.length})',
                        isSelected: selectedMutunLevel == lvl.title,
                        levelKey: lvl.title,
                        onTap: () => onSelectLevel(lvl.title),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
            ],
          ),
        ),

        // Grouped Mutun List
        if (filteredLevels.isNotEmpty)
          for (final lvl in filteredLevels) ...[
            SliverToBoxAdapter(
              child: _buildLevelHeader(context, palette, lvl),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.lg,
              ),
              sliver: SliverList.separated(
                itemCount: lvl.books.length,
                separatorBuilder: (_, index) =>
                    const SizedBox(height: AppSpace.md),
                itemBuilder: (context, index) {
                  final book = lvl.books[index];
                  return StaggeredEntrance(
                    key: ValueKey('mutun_pillar_${book.id}'),
                    index: index,
                    child: IlmMutnCard(
                      book: book,
                      progress: progressById[book.id],
                      isFavoriteOverride: favoriteBookIds.contains(book.id),
                      onOpenReader: () => onNavigateToBook(book),
                      onToggleFavorite: () => onToggleFavorite(book.id),
                    ),
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpace.lg)),
          ]
        else
          SliverPadding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
            ),
            sliver: SliverList.separated(
              itemCount: allBooks.length,
              separatorBuilder: (_, index) =>
                  const SizedBox(height: AppSpace.md),
              itemBuilder: (context, index) {
                final book = allBooks[index];
                return IlmMutnCard(
                  book: book,
                  progress: progressById[book.id],
                  isFavoriteOverride: favoriteBookIds.contains(book.id),
                  onOpenReader: () => onNavigateToBook(book),
                  onToggleFavorite: () => onToggleFavorite(book.id),
                );
              },
            ),
          ),

        // Bottom Quiz Invitation Card
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
            ),
            child: AppCard(
              onTap: onOpenQuizzes,
              border: Border.all(color: palette.gold.withValues(alpha: 0.45)),
              child: Row(
                children: [
                  Container(
                    width: AppSize.tap,
                    height: AppSize.tap,
                    decoration: BoxDecoration(
                      color: palette.goldSoft,
                      borderRadius: AppRadius.mdRadius,
                    ),
                    child: Icon(
                      Icons.quiz_rounded,
                      color: palette.gold,
                      size: AppIcon.md,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'اختبر حفظك وفهمك في المتون',
                          style: context.text.titleSmall.copyWith(
                            color: palette.text,
                          ),
                        ),
                        const SizedBox(height: AppSpace.xxs),
                        Text(
                          'انتقل إلى قسم الاختبارات لقياس إتقانك في كل فن',
                          style: context.text.caption.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: palette.gold,
                    size: AppIcon.sm,
                  ),
                ],
              ),
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: SizedBox(height: AppSize.navClearance(context) + AppSpace.xl),
        ),
      ],
    );
  }

  Widget _buildLevelHeader(
    BuildContext context,
    AppPalette palette,
    IlmLevel lvl,
  ) {
    final levelColors = palette.mutunLevel(lvl.title);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpace.lg,
        end: AppSpace.lg,
        bottom: AppSpace.sm,
      ),
      child: Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.xxs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.sm,
              vertical: AppSpace.xxs,
            ),
            decoration: BoxDecoration(
              color: levelColors.bg,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: levelColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MutunRosetteIcon(
                  size: AppIcon.xs,
                  color: levelColors.fg,
                ),
                const SizedBox(width: AppSpace.xs),
                Text(
                  lvl.title,
                  style: context.text.captionBold.copyWith(
                    color: levelColors.fg,
                  ),
                ),
              ],
            ),
          ),
          if (lvl.description.isNotEmpty)
            Text(
              lvl.description,
              style: context.text.caption.copyWith(color: palette.textMuted),
            ),
        ],
      ),
    );
  }

  Widget _buildLevelChip({
    required BuildContext context,
    required AppPalette palette,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    String? levelKey,
  }) {
    final levelColors = levelKey != null ? palette.mutunLevel(levelKey) : null;
    final bgColor = isSelected
        ? (levelColors?.bg ?? palette.primarySoft)
        : palette.surfaceRaised;
    final fgColor = isSelected
        ? (levelColors?.fg ?? palette.onPrimarySoft)
        : palette.textMuted;
    final borderColor = isSelected
        ? (levelColors?.border ?? palette.primary)
        : palette.border;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpace.xs),
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: Material(
          color: bgColor,
          borderRadius: AppRadius.pillRadius,
          child: InkWell(
            borderRadius: AppRadius.pillRadius,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSize.tap),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.xs,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.pillRadius,
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (levelColors != null && !isSelected) ...[
                    Container(
                      width: AppSpace.sm,
                      height: AppSpace.sm,
                      decoration: BoxDecoration(
                        color: levelColors.fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpace.xs),
                  ],
                  Text(
                    label,
                    style: (isSelected
                            ? context.text.captionHeavy
                            : context.text.captionBold)
                        .copyWith(color: fgColor),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
