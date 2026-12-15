import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import 'custom_quiz_builder_sheet.dart';

/// Measures single-line RTL text width for responsive layout decisions.
double _measureRtlTextWidth(
  String text, {
  required TextStyle style,
  required TextScaler textScaler,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.rtl,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Responsive full-width action row for custom quiz creation and mistake review.
///
/// Renders both actions side-by-side with equal flex width whenever both labels
/// fit on a single line, and stacks them cleanly at full width on narrow screens
/// or large accessibility text scales.
class QuizHubActionsBar extends StatelessWidget {
  final VoidCallback onOpenCustomBuilder;
  final int mistakesCount;
  final VoidCallback onOpenMistakesReview;

  const QuizHubActionsBar({
    super.key,
    required this.onOpenCustomBuilder,
    required this.mistakesCount,
    required this.onOpenMistakesReview,
  });

  static const String _customQuizLabel = 'اختبار حر مخصص';

  String get _mistakesLabel => 'مراجعة أخطائي ($mistakesCount)';

  Widget _buildCustomPill(AppPalette palette) {
    return QuizCompactActionPill(
      label: _customQuizLabel,
      icon: Icons.tune_rounded,
      bgColor: palette.primarySoft,
      fgColor: palette.onPrimarySoft,
      borderColor: palette.primary.withValues(alpha: 0.3),
      onTap: onOpenCustomBuilder,
      expand: true,
    );
  }

  Widget _buildMistakesPill(AppPalette palette) {
    return QuizCompactActionPill(
      label: _mistakesLabel,
      icon: Icons.history_edu_rounded,
      bgColor: palette.goldSoft,
      fgColor: palette.gold,
      borderColor: palette.gold.withValues(alpha: 0.35),
      onTap: onOpenMistakesReview,
      expand: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (mistakesCount <= 0) {
      return _buildCustomPill(palette);
    }

    final labelStyle = context.text.captionBold;
    final textScaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Account for pill horizontal padding, icon, gap, and 1px borders.
        const horizontalChrome =
            (AppSpace.md * 2) + AppIcon.sm + AppSpace.xs + AppSpace.xs + 2;
        final halfWidth = (constraints.maxWidth - AppSpace.sm) / 2;
        final textBudget = halfWidth - horizontalChrome;
        final customWidth = _measureRtlTextWidth(
          _customQuizLabel,
          style: labelStyle,
          textScaler: textScaler,
        );
        final mistakesWidth = _measureRtlTextWidth(
          _mistakesLabel,
          style: labelStyle,
          textScaler: textScaler,
        );
        final canSitSideBySide =
            textBudget > 0 &&
            customWidth <= textBudget &&
            mistakesWidth <= textBudget;

        if (canSitSideBySide) {
          return Row(
            children: [
              Expanded(child: _buildCustomPill(palette)),
              const SizedBox(width: AppSpace.sm),
              Expanded(child: _buildMistakesPill(palette)),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCustomPill(palette),
            const SizedBox(height: AppSpace.xxs),
            _buildMistakesPill(palette),
          ],
        );
      },
    );
  }
}

/// Full-width curriculum section header that aligns the title and fan/level
/// summary on a single row when they fit, or stacks them start-aligned below.
class QuizCurriculumHeader extends StatelessWidget {
  final int fanCount;
  final int totalLevelsCount;

  const QuizCurriculumHeader({
    super.key,
    required this.fanCount,
    required this.totalLevelsCount,
  });

  static const String _title = 'فنون العلم الشرعي المنهجية';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final titleText = Text(
      _title,
      style: textTheme.titleSmall.copyWith(color: palette.text),
    );
    final countLabel = '$fanCount فنون · $totalLevelsCount مستويات';
    final countStyle = textTheme.caption.copyWith(color: palette.textMuted);
    final countText = Text(countLabel, style: countStyle);
    final textScaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final needed =
            _measureRtlTextWidth(
              _title,
              style: textTheme.titleSmall,
              textScaler: textScaler,
            ) +
            AppSpace.sm +
            _measureRtlTextWidth(
              countLabel,
              style: countStyle,
              textScaler: textScaler,
            );

        if (needed <= constraints.maxWidth) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [titleText, countText],
          );
        }

        return SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleText,
              const SizedBox(height: AppSpace.xxs),
              countText,
            ],
          ),
        );
      },
    );
  }
}
