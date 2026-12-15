import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/section_header.dart';
import 'quick_action_button.dart';

class HomeQuickActions extends StatelessWidget {
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenIlm;
  final VoidCallback? onOpenQuizzes;
  final VoidCallback onOpenAdhkar;
  final VoidCallback onOpenQibla;
  final bool showIlmActions;

  const HomeQuickActions({
    super.key,
    required this.onOpenQuran,
    required this.onOpenIlm,
    this.onOpenQuizzes,
    required this.onOpenAdhkar,
    required this.onOpenQibla,
    this.showIlmActions = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final tiles = [
      QuickActionButton(
        icon: Icons.menu_book_rounded,
        label: 'القرآن',
        accentColor: palette.gold,
        onTap: onOpenQuran,
      ),
      if (showIlmActions) ...[
        QuickActionButton(
          icon: Icons.auto_stories_rounded,
          label: 'العلم',
          accentColor: palette.primary,
          onTap: onOpenIlm,
        ),
        QuickActionButton(
          icon: Icons.quiz_rounded,
          label: 'الاختبارات',
          accentColor: palette.category('حديث').fg,
          onTap: onOpenQuizzes ?? () {},
        ),
      ],
      QuickActionButton(
        icon: Icons.spa_rounded,
        label: 'الأذكار',
        accentColor: palette.success,
        onTap: onOpenAdhkar,
      ),
      QuickActionButton(
        icon: Icons.explore_rounded,
        label: 'القبلة',
        accentColor: palette.category('لغة').fg,
        onTap: onOpenQibla,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'أبواب الخير',
          padding: EdgeInsetsDirectional.only(bottom: AppSpace.md),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final useTwoRows =
                MediaQuery.textScalerOf(context).scale(1.0) >= 1.35 ||
                constraints.maxWidth < 310;

            if (!useTwoRows) {
              return Row(
                children: [
                  for (int i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpace.xs),
                    Expanded(child: tiles[i]),
                  ],
                ],
              );
            }

            final firstRow = tiles.take(3).toList();
            final secondRow = tiles.skip(3).toList();
            return Column(
              children: [
                Row(
                  children: [
                    for (int i = 0; i < firstRow.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpace.sm),
                      Expanded(child: firstRow[i]),
                    ],
                  ],
                ),
                if (secondRow.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.sm),
                  Row(
                    children: [
                      for (int i = 0; i < secondRow.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpace.sm),
                        Expanded(child: secondRow[i]),
                      ],
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
