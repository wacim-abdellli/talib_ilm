import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';

/// Top-level pillars in the redesigned Ilm (Knowledge) tab.
enum IlmPillar {
  mutun,
  library,
  quizzes,
}

/// Unified 3-pillar segmented control for the Ilm screen:
/// [المتون] (structured Mutun syllabus), [المكتبة] (257-book Heritage Library),
/// and [الاختبارات] (interactive science quizzes & challenges).
class IlmPillarBar extends StatelessWidget {
  final IlmPillar selectedPillar;
  final ValueChanged<IlmPillar> onPillarChanged;

  const IlmPillarBar({
    super.key,
    required this.selectedPillar,
    required this.onPillarChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      margin: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.lg),
      padding: const EdgeInsetsDirectional.all(AppSpace.xxs),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSegment(
              context: context,
              pillar: IlmPillar.mutun,
              title: 'المتون',
              icon: Icons.menu_book_rounded,
              palette: palette,
            ),
          ),
          const SizedBox(width: AppSpace.xxs),
          Expanded(
            child: _buildSegment(
              context: context,
              pillar: IlmPillar.library,
              title: 'المكتبة',
              icon: Icons.auto_stories_rounded,
              palette: palette,
            ),
          ),
          const SizedBox(width: AppSpace.xxs),
          Expanded(
            child: _buildSegment(
              context: context,
              pillar: IlmPillar.quizzes,
              title: 'الاختبارات',
              icon: Icons.quiz_rounded,
              palette: palette,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegment({
    required BuildContext context,
    required IlmPillar pillar,
    required String title,
    required IconData icon,
    required AppPalette palette,
  }) {
    final isSelected = selectedPillar == pillar;

    return Semantics(
      button: true,
      selected: isSelected,
      label: title,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: () {
            HapticFeedback.selectionClick();
            onPillarChanged(pillar);
          },
          child: AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.xs,
              vertical: AppSpace.xs,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? palette.surfaceRaised : Colors.transparent,
              borderRadius: AppRadius.pillRadius,
              boxShadow: isSelected ? palette.shadow : const [],
              border: isSelected ? Border.all(color: palette.border) : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: AppIcon.sm,
                    color: isSelected ? palette.primary : palette.textMuted,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Text(
                    title,
                    style: (isSelected
                            ? context.text.labelBold
                            : context.text.label)
                        .copyWith(
                      color: isSelected ? palette.text : palette.textMuted,
                    ),
                    maxLines: 1,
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
