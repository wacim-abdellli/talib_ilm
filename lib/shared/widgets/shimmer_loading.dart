import 'package:flutter/material.dart';
import '../../app/theme/app_palette.dart';
import 'app_card.dart';
import 'app_skeleton.dart';

class ShimmerBookCard extends StatelessWidget {
  const ShimmerBookCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeleton(
      child: AppCard(
        child: SizedBox(
          height: 120,
          child: Row(
            children: [
              Container(
                width: AppSpace.sm,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: context.palette.shimmerBase,
                  borderRadius: AppRadius.smRadius,
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppSkeleton.line(height: AppSpace.lg, width: double.infinity),
                    const SizedBox(height: AppSpace.sm),
                    AppSkeleton.line(height: AppSpace.lg, width: AppSize.navH + AppSize.navH),
                    const SizedBox(height: AppSpace.lg),
                    AppSkeleton.line(height: AppSpace.xs, width: double.infinity),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShimmerPrayerTile extends StatelessWidget {
  const ShimmerPrayerTile({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeleton(
      child: AppCard(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md,
        ),
        child: SizedBox(
          height: AppSize.buttonH,
          child: Row(
            children: [
              const AppSkeleton.circle(diameter: AppSpace.xxxl),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppSkeleton.line(width: AppSize.navH, height: AppSpace.md),
                    const SizedBox(height: AppSpace.sm),
                    AppSkeleton.line(width: AppSize.navH + AppSpace.xxxl, height: AppSpace.sm),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.lg),
              AppSkeleton.line(width: AppSize.inputH, height: AppSpace.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class ShimmerPrayerList extends StatelessWidget {
  final int count;
  const ShimmerPrayerList({super.key, this.count = 5});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (index) => const Padding(
          padding: EdgeInsetsDirectional.only(bottom: AppSpace.md),
          child: ShimmerPrayerTile(),
        ),
      ),
    );
  }
}

/// Sculpted empty-box shimmer card mirroring the unified Hadith and Salaf Gems
/// sanctuary card layout, with only inner placeholder shapes gliding with "lamma".
class ShimmerScholarlyCard extends StatelessWidget {
  const ShimmerScholarlyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: palette.border),
        boxShadow: palette.shadow,
      ),
      padding: const EdgeInsetsDirectional.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top header placeholders
          AppSkeleton(
            child: Row(
              children: [
                Container(
                  width: AppSize.headerPill,
                  height: AppSize.headerPill,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    borderRadius: AppRadius.mdRadius,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: AppSize.navH + AppSpace.xxxl,
                        height: AppSpace.md,
                        decoration: BoxDecoration(
                          color: palette.shimmerBase,
                          borderRadius: AppRadius.smRadius,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Container(
                        width: AppSize.navH,
                        height: AppSpace.sm,
                        decoration: BoxDecoration(
                          color: palette.shimmerBase,
                          borderRadius: AppRadius.smRadius,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Container(
                  width: AppSize.navH + AppSpace.md,
                  height: AppSize.tagMinHeight,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.md),

          // Author / narrator accent pillar placeholder
          AppSkeleton(
            child: Row(
              children: [
                Container(
                  width: AppSpace.xs,
                  height: AppSpace.lg,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 0.55,
                    child: Container(
                      height: AppSpace.md,
                      decoration: BoxDecoration(
                        color: palette.shimmerBase,
                        borderRadius: AppRadius.smRadius,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.sm),

          // Inset sanctuary quote box with shimmering lines inside
          Container(
            padding: const EdgeInsetsDirectional.all(AppSpace.lg),
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(
                color: palette.border.withValues(alpha: 0.65),
              ),
            ),
            child: AppSkeleton(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: AppSpace.md,
                    decoration: BoxDecoration(
                      color: palette.shimmerBase,
                      borderRadius: AppRadius.smRadius,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 0.90,
                    child: Container(
                      height: AppSpace.md,
                      decoration: BoxDecoration(
                        color: palette.shimmerBase,
                        borderRadius: AppRadius.smRadius,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 0.62,
                    child: Container(
                      height: AppSpace.md,
                      decoration: BoxDecoration(
                        color: palette.shimmerBase,
                        borderRadius: AppRadius.smRadius,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),

          // Citation strip placeholder
          AppSkeleton(
            child: Row(
              children: [
                Container(
                  width: AppIcon.sm,
                  height: AppIcon.sm,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    borderRadius: AppRadius.smRadius,
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
                Expanded(
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 0.48,
                    child: Container(
                      height: AppSpace.sm,
                      decoration: BoxDecoration(
                        color: palette.shimmerBase,
                        borderRadius: AppRadius.smRadius,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Divider(height: 1, color: palette.border),
          const SizedBox(height: AppSpace.sm),

          // Action footer placeholders
          AppSkeleton(
            child: Row(
              children: [
                Container(
                  width: AppSize.navH + AppSpace.xxxl,
                  height: AppSize.buttonSmallMinHeight,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
                const Spacer(),
                Container(
                  width: AppSize.headerPill,
                  height: AppSize.headerPill,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
                Container(
                  width: AppSize.headerPill,
                  height: AppSize.headerPill,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
                Container(
                  width: AppSize.headerPill,
                  height: AppSize.headerPill,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-page shimmer skeleton explorer shown while Hadith or Salaf quote JSON
/// decodes off the main thread ("empty boxes with lamma").
class ShimmerScholarlyExplorer extends StatelessWidget {
  final int cardCount;

  const ShimmerScholarlyExplorer({
    super.key,
    this.cardCount = 4,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      children: [
        // Search bar capsule skeleton
        Container(
          color: palette.surface,
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.md,
            AppSpace.xs,
            AppSpace.md,
            AppSpace.xs,
          ),
          child: Container(
            height: AppSize.tap,
            decoration: BoxDecoration(
              color: palette.surfaceRaised,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: palette.border),
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
            ),
            child: AppSkeleton(
              child: Row(
                children: [
                  Container(
                    width: AppIcon.md,
                    height: AppIcon.md,
                    decoration: BoxDecoration(
                      color: palette.shimmerBase,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: 0.52,
                      child: Container(
                        height: AppSpace.md,
                        decoration: BoxDecoration(
                          color: palette.shimmerBase,
                          borderRadius: AppRadius.smRadius,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Horizontal filter capsules skeleton
        Container(
          color: palette.surface,
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.md,
            AppSpace.xxs,
            AppSpace.md,
            AppSpace.sm,
          ),
          height: AppSize.tap,
          child: AppSkeleton(
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                AppSkeleton.pill(width: AppSize.navH + AppSpace.xxxl),
                const SizedBox(width: AppSpace.xs),
                AppSkeleton.pill(width: AppSize.navH + AppSpace.xl),
                const SizedBox(width: AppSpace.xs),
                AppSkeleton.pill(width: AppSize.navH),
                const SizedBox(width: AppSpace.xs),
                AppSkeleton.pill(width: AppSize.navH + AppSpace.xxl),
                const SizedBox(width: AppSpace.xs),
                AppSkeleton.pill(width: AppSize.navH + AppSpace.lg),
              ],
            ),
          ),
        ),

        // Results summary bar skeleton
        Container(
          color: palette.surfaceMuted,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.sm,
          ),
          child: AppSkeleton(
            child: Row(
              children: [
                Container(
                  width: AppSize.navH + AppSize.navH,
                  height: AppSpace.sm,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    borderRadius: AppRadius.smRadius,
                  ),
                ),
                const Spacer(),
                Container(
                  width: AppSize.navH,
                  height: AppSpace.sm,
                  decoration: BoxDecoration(
                    color: palette.shimmerBase,
                    borderRadius: AppRadius.smRadius,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Shimmer card list
        Expanded(
          child: ListView.separated(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpace.md,
              AppSpace.md,
              AppSpace.md,
              AppSpace.md + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: cardCount,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
            itemBuilder: (_, _) => const ShimmerScholarlyCard(),
          ),
        ),
      ],
    );
  }
}

class ShimmerHadithCard extends StatelessWidget {
  const ShimmerHadithCard({super.key});

  @override
  Widget build(BuildContext context) => const ShimmerScholarlyCard();
}

class ShimmerHeroCard extends StatelessWidget {
  const ShimmerHeroCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeleton(
      child: AppCard(
        borderRadius: AppRadius.xlRadius,
        padding: const EdgeInsetsDirectional.all(AppSpace.xxl),
        child: Column(
          children: [
            const AppSkeleton.circle(diameter: AppSize.navH),
            const SizedBox(height: AppSpace.lg),
            AppSkeleton.line(width: AppSize.navH + AppSpace.xxxl, height: AppSpace.xl),
            const SizedBox(height: AppSpace.sm),
            AppSkeleton.line(width: AppSize.navH + AppSize.navH, height: AppSize.tap),
            const SizedBox(height: AppSpace.lg),
            AppSkeleton.line(width: AppSize.navH + AppSpace.xxxl, height: AppSpace.xxxl),
          ],
        ),
      ),
    );
  }
}
