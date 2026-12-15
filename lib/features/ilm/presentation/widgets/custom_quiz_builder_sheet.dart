import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../data/catalogs/islamic_quiz_catalog.dart';
import '../../data/models/islamic_quiz_models.dart';
import '../../data/services/quiz_progress_service.dart';
import '../pages/quiz_session_page.dart';

/// Modal bottom sheet allowing the student to launch a flexible custom quiz:
/// choose discipline (or all sciences), question count (5/10/20), and random
/// practice vs. saved Mistakes Bank review.
class CustomQuizBuilderSheet extends StatefulWidget {
  final QuizProgressService? progressService;

  const CustomQuizBuilderSheet({
    super.key,
    this.progressService,
  });

  static Future<void> show(
    BuildContext context, {
    QuizProgressService? progressService,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: CustomQuizBuilderSheet(progressService: progressService),
      ),
    );
  }

  @override
  State<CustomQuizBuilderSheet> createState() => _CustomQuizBuilderSheetState();
}

class _CustomQuizBuilderSheetState extends State<CustomQuizBuilderSheet> {
  String _selectedFanId = 'all';
  String _selectedDifficulty = 'all';
  int _selectedCount = 10;
  bool _mistakesOnly = false;

  static const List<int> _counts = [5, 10, 20];
  static const List<(String, String)> _difficultyOptions = [
    ('all', 'جميع المستويات'),
    ('foundation', 'تأسيسي'),
    ('intermediate', 'متوسط'),
    ('mastery', 'متقدم وإتقان'),
  ];

  bool _matchesDifficulty(QuizQuestion q) {
    final d = q.effectiveDifficulty;
    return switch (_selectedDifficulty) {
      'foundation' => d <= 2,
      'intermediate' => d == 3,
      'mastery' => d >= 4,
      _ => true,
    };
  }

  List<QuizQuestion> _resolvePool() {
    final List<QuizQuestion> raw;
    if (_mistakesOnly && widget.progressService != null) {
      raw = widget.progressService!.getWrongQuestions(
        fanId: _selectedFanId == 'all' ? null : _selectedFanId,
      );
    } else if (_selectedFanId == 'all') {
      raw = [
        for (final fan in IslamicQuizCatalog.founoun)
          for (final lvl in fan.levels) ...lvl.questions,
      ];
    } else {
      final fan = IslamicQuizCatalog.getFan(_selectedFanId);
      raw = fan == null
          ? const []
          : [for (final lvl in fan.levels) ...lvl.questions];
    }
    return raw.where(_matchesDifficulty).toList(growable: false);
  }

  void _launchQuiz() {
    final pool = _resolvePool();
    if (pool.isEmpty) return;

    final copy = List<QuizQuestion>.from(pool)..shuffle(Random());
    final selected = copy.take(_selectedCount).toList(growable: false);

    final fanTitle = _selectedFanId == 'all'
        ? 'اختبار حر شامل'
        : (IslamicQuizCatalog.getFan(_selectedFanId)?.title ?? 'اختبار حر');
    final diffSuffix = _selectedDifficulty == 'all'
        ? ''
        : ' · ${_difficultyOptions.firstWhere((e) => e.$1 == _selectedDifficulty).$2}';
    final subtitle = _mistakesOnly
        ? 'مراجعة أخطائي (${selected.length} أسئلة)$diffSuffix'
        : 'جولة مخصصة (${selected.length} أسئلة)$diffSuffix';

    final nav = Navigator.of(context);
    nav.pop();
    nav.push(
      buildFadeRoute(
        page: QuizSessionPage(
          title: fanTitle,
          subtitle: subtitle,
          questions: selected,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final founoun = IslamicQuizCatalog.founoun;
    final mistakesCount = widget.progressService
            ?.getWrongQuestionIds(
              fanId: _selectedFanId == 'all' ? null : _selectedFanId,
            )
            .length ??
        0;
    final poolSize = _resolvePool().length;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: AppRadius.sheetTopRadius,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(AppSpace.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: AppSpace.xxxl,
                      height: AppSpace.xs,
                      decoration: BoxDecoration(
                        color: palette.border,
                        borderRadius: AppRadius.pillRadius,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(
                    'بناء اختبار حر مخصص',
                    style: textTheme.titleSmall.copyWith(color: palette.text),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    'اختر الفن وعدد الأسئلة أو راجع أخطاءك السابقة في أي وقت',
                    style: textTheme.caption.copyWith(color: palette.textMuted),
                  ),
                  const SizedBox(height: AppSpace.lg),

                  Text(
                    'المجال العلمي',
                    style: textTheme.labelBold.copyWith(color: palette.text),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xxs,
                    children: [
                      _buildPill(
                        context: context,
                        palette: palette,
                        label: 'جميع الفنون',
                        isSelected: _selectedFanId == 'all',
                        onTap: () => setState(() {
                          _selectedFanId = 'all';
                          if (_mistakesOnly &&
                              (widget.progressService
                                      ?.getWrongQuestionIds()
                                      .isEmpty ??
                                  true)) {
                            _mistakesOnly = false;
                          }
                        }),
                      ),
                      for (final fan in founoun)
                        _buildPill(
                          context: context,
                          palette: palette,
                          label: fan.title,
                          isSelected: _selectedFanId == fan.id,
                          onTap: () => setState(() {
                            _selectedFanId = fan.id;
                            if (_mistakesOnly &&
                                (widget.progressService
                                        ?.getWrongQuestionIds(fanId: fan.id)
                                        .isEmpty ??
                                    true)) {
                              _mistakesOnly = false;
                            }
                          }),
                        ),
                    ],
                  ),

                  const SizedBox(height: AppSpace.lg),
                  Text(
                    'مستوى الصعوبة',
                    style: textTheme.labelBold.copyWith(color: palette.text),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xxs,
                    children: [
                      for (final opt in _difficultyOptions)
                        _buildPill(
                          context: context,
                          palette: palette,
                          label: opt.$2,
                          isSelected: _selectedDifficulty == opt.$1,
                          onTap: () =>
                              setState(() => _selectedDifficulty = opt.$1),
                        ),
                    ],
                  ),

                  const SizedBox(height: AppSpace.lg),
                  Text(
                    'عدد الأسئلة',
                    style: textTheme.labelBold.copyWith(color: palette.text),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xxs,
                    children: [
                      for (final c in _counts)
                        _buildPill(
                          context: context,
                          palette: palette,
                          label: '$c أسئلة',
                          isSelected: _selectedCount == c,
                          onTap: () => setState(() => _selectedCount = c),
                        ),
                    ],
                  ),

                  if (mistakesCount > 0) ...[
                    const SizedBox(height: AppSpace.lg),
                    Text(
                      'نمط الأسئلة',
                      style: textTheme.labelBold.copyWith(color: palette.text),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Wrap(
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xxs,
                      children: [
                        _buildPill(
                          context: context,
                          palette: palette,
                          label: 'عشوائي شامل',
                          isSelected: !_mistakesOnly,
                          onTap: () => setState(() => _mistakesOnly = false),
                        ),
                        _buildPill(
                          context: context,
                          palette: palette,
                          label: 'مراجعة أخطائي ($mistakesCount)',
                          isSelected: _mistakesOnly,
                          onTap: () => setState(() => _mistakesOnly = true),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsetsDirectional.all(AppSpace.lg),
            decoration: BoxDecoration(
              color: palette.surfaceRaised,
              border: Border(top: BorderSide(color: palette.border)),
            ),
            child: SafeArea(
              top: false,
              child: AppButton(
                label: poolSize > 0
                    ? 'ابدأ الاختبار الآن (${min(_selectedCount, poolSize)} أسئلة)'
                    : 'لا توجد أسئلة مطابقة',
                icon: Icons.play_arrow_rounded,
                onPressed: poolSize > 0 ? _launchQuiz : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPill({
    required BuildContext context,
    required AppPalette palette,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Center(
              widthFactor: 1.0,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppSize.headerPill,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.xs,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? palette.primarySoft
                      : palette.surfaceMuted,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(
                    color: isSelected ? palette.primary : palette.border,
                  ),
                ),
                child: Text(
                  label,
                  style: (isSelected
                          ? context.text.captionBold
                          : context.text.caption)
                      .copyWith(
                    color:
                        isSelected ? palette.onPrimarySoft : palette.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact scale-safe action pill used in the quiz hub actions bar.
class QuizCompactActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final Color borderColor;
  final VoidCallback onTap;
  final bool expand;

  const QuizCompactActionPill({
    super.key,
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.borderColor,
    required this.onTap,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = context.text;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Center(
              widthFactor: expand ? null : 1.0,
              child: Container(
                width: expand ? double.infinity : null,
                constraints: const BoxConstraints(
                  minHeight: AppSize.headerPill,
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.xs,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: AppIcon.sm, color: fgColor),
                    const SizedBox(width: AppSpace.xs),
                    Flexible(
                      child: Text(
                        label,
                        style: textTheme.captionBold.copyWith(color: fgColor),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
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
