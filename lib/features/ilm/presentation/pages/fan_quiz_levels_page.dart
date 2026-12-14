import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_progress.dart';
import '../../data/catalogs/islamic_quiz_catalog.dart';
import '../../data/catalogs/quiz_manhaj_syllabus.dart';
import '../../data/models/islamic_quiz_models.dart';
import '../../data/services/quiz_dump_service.dart';
import '../../data/services/quiz_progress_service.dart';
import '../widgets/fan_quiz_level_card.dart';
import 'quiz_session_page.dart';

/// Open-access curriculum levels screen for an Islamic science with quick
/// mixed-fan tests, mistakes review, and interactive stage filters.
class FanQuizLevelsPage extends StatefulWidget {
  final FanQuiz fan;

  const FanQuizLevelsPage({
    super.key,
    required this.fan,
  });

  @override
  State<FanQuizLevelsPage> createState() => _FanQuizLevelsPageState();
}

class _FanQuizLevelsPageState extends State<FanQuizLevelsPage> {
  QuizProgressService? _progressService;
  bool _isLoading = true;
  Map<String, QuizLevelProgress> _progressMap = {};
  List<QuizQuestion> _wrongQuestions = const [];
  String _selectedStage = 'all';

  FanQuiz get _currentFan =>
      IslamicQuizCatalog.getFan(widget.fan.id) ?? widget.fan;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    await QuizDumpService.instance.loadDump();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _progressService = QuizProgressService(prefs);

    final map = <String, QuizLevelProgress>{};
    String? prevId;
    for (final level in _currentFan.levels) {
      final p = _progressService!.getLevelProgress(
        level.id,
        level.levelNumber,
        prevId,
        level.totalQuestions,
      );
      map[level.id] = p;
      prevId = level.id;
    }

    final mistakes = _progressService!.getWrongQuestions(
      fanId: _currentFan.id,
    );

    setState(() {
      _progressMap = map;
      _wrongQuestions = mistakes;
      _isLoading = false;
    });
  }

  void _startLevel(QuizLevel level) async {
    final freshLevel = IslamicQuizCatalog.getLevel(level.id) ?? level;

    HapticFeedback.selectionClick();
    await Navigator.of(context).push(
      buildFadeRoute(
        page: QuizSessionPage(
          title: _currentFan.title,
          subtitle: freshLevel.title,
          levelId: freshLevel.id,
          questions: freshLevel.questions,
        ),
      ),
    );

    await _loadProgress();
  }

  Future<void> _startQuickRandomQuiz() async {
    final allPool = <QuizQuestion>[
      for (final level in _currentFan.levels) ...level.questions,
    ];
    if (allPool.isEmpty) return;

    final copy = List<QuizQuestion>.from(allPool)..shuffle(Random());
    final selected = copy.take(10).toList(growable: false);

    HapticFeedback.selectionClick();
    await Navigator.of(context).push(
      buildFadeRoute(
        page: QuizSessionPage(
          title: _currentFan.title,
          subtitle: 'اختبار سريع منوع (${selected.length} أسئلة)',
          questions: selected,
        ),
      ),
    );
    await _loadProgress();
  }

  Future<void> _startMistakesReview() async {
    if (_wrongQuestions.isEmpty) return;
    HapticFeedback.selectionClick();
    await Navigator.of(context).push(
      buildFadeRoute(
        page: QuizSessionPage(
          title: _currentFan.title,
          subtitle: 'مراجعة أخطائي (${_wrongQuestions.length})',
          questions: _wrongQuestions,
        ),
      ),
    );
    await _loadProgress();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    int totalEarnedStars = 0;
    int completedLevelsCount = 0;
    String? recommendedLevelId;
    for (final level in _currentFan.levels) {
      final p = _progressMap[level.id];
      if (p != null) {
        totalEarnedStars += p.stars;
        if (p.isCompleted) {
          completedLevelsCount++;
        } else {
          recommendedLevelId ??= level.id;
        }
      } else {
        recommendedLevelId ??= level.id;
      }
    }
    recommendedLevelId ??=
        _currentFan.levels.isNotEmpty ? _currentFan.levels.first.id : null;

    final maxStars = _currentFan.levels.length * 3;
    final disciplineProgress = maxStars > 0
        ? (totalEarnedStars / maxStars).clamp(0.0, 1.0)
        : 0.0;

    final descriptors =
        QuizManhajSyllabus.descriptors[_currentFan.id] ?? const [];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: palette.bg,
        appBar: AppBar(
          backgroundColor: palette.surface,
          elevation: 0,
          leading: const AppBackButton(),
          centerTitle: true,
          title: Text(_currentFan.title, style: textTheme.titleSmall),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: palette.border),
          ),
        ),
        body: _isLoading
            ? Center(child: CircularProgressIndicator(color: palette.primary))
            : ListView(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.lg,
                  vertical: AppSpace.md,
                ),
                children: [
                  _buildHeroCard(
                    palette: palette,
                    textTheme: textTheme,
                    disciplineProgress: disciplineProgress,
                    totalEarnedStars: totalEarnedStars,
                    maxStars: maxStars,
                    completedLevelsCount: completedLevelsCount,
                  ),
                  const SizedBox(height: AppSpace.md),

                  _buildFlexibleQuickActions(palette: palette),
                  const SizedBox(height: AppSpace.lg),

                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.xs,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'جميع المستويات متاحة بحرية',
                        style: textTheme.titleSmall,
                      ),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.sm,
                          vertical: AppSpace.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceMuted,
                          borderRadius: AppRadius.pillRadius,
                        ),
                        child: Text(
                          '${_currentFan.levels.length} مستويات',
                          style: textTheme.caption.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),

                  _buildStageFilterRow(
                    palette: palette,
                    textTheme: textTheme,
                    descriptors: descriptors,
                  ),
                  const SizedBox(height: AppSpace.sm),

                  ..._buildLevelsTree(
                    palette: palette,
                    textTheme: textTheme,
                    descriptors: descriptors,
                    recommendedLevelId: recommendedLevelId,
                  ),

                  SizedBox(height: AppSize.navClearance(context)),
                ],
              ),
      ),
    );
  }

  Widget _buildFlexibleQuickActions({required AppPalette palette}) {
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        AppButton.tonal(
          label: 'اختبار سريع (10 أسئلة)',
          size: AppButtonSize.sm,
          icon: Icons.bolt_rounded,
          onPressed: _startQuickRandomQuiz,
        ),
        if (_wrongQuestions.isNotEmpty)
          AppButton.outline(
            label: 'مراجعة الأخطاء (${_wrongQuestions.length})',
            size: AppButtonSize.sm,
            icon: Icons.history_edu_rounded,
            onPressed: _startMistakesReview,
          ),
      ],
    );
  }

  Widget _buildHeroCard({
    required AppPalette palette,
    required dynamic textTheme,
    required double disciplineProgress,
    required int totalEarnedStars,
    required int maxStars,
    required int completedLevelsCount,
  }) {
    final fanTheme = palette.fanColor(_currentFan.id);

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: palette.border),
        boxShadow: palette.shadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: AppSize.tap,
                height: AppSize.tap,
                decoration: BoxDecoration(
                  color: fanTheme.softBg,
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(color: fanTheme.border),
                ),
                child: Icon(
                  _currentFan.icon,
                  color: fanTheme.primary,
                  size: AppIcon.md,
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_currentFan.title, style: textTheme.titleSmall),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      _currentFan.subtitle,
                      style: textTheme.caption.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          AppProgress(progress: disciplineProgress, color: fanTheme.primary),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.md,
            runSpacing: AppSpace.xs,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, color: palette.gold, size: AppIcon.sm),
                  const SizedBox(width: AppSpace.xxs),
                  Flexible(
                    child: Text(
                      '$totalEarnedStars من $maxStars نجوم الإتقان',
                      style: textTheme.captionBold.copyWith(color: palette.gold),
                    ),
                  ),
                ],
              ),
              Text(
                '$completedLevelsCount من ${_currentFan.levels.length} مستويات منجزة',
                style: textTheme.caption.copyWith(color: palette.textSubtle),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStageFilterRow({
    required AppPalette palette,
    required dynamic textTheme,
    required List<ManhajLevelDescriptor> descriptors,
  }) {
    final stages = <String>{
      for (final d in descriptors) d.stage,
    }.toList();
    if (stages.isEmpty) return const SizedBox.shrink();

    final options = [('all', 'الكل'), for (final s in stages) (s, s)];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          for (int i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.xs),
            Builder(
              builder: (_) {
                final id = options[i].$1;
                final label = options[i].$2;
                final selected = _selectedStage == id;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: label,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: AppRadius.pillRadius,
                    child: InkWell(
                      borderRadius: AppRadius.pillRadius,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedStage = id);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: AppSize.tap),
                        child: Center(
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
                              color: selected
                                  ? palette.primary
                                  : palette.surfaceRaised,
                              borderRadius: AppRadius.pillRadius,
                              border: Border.all(
                                color: selected
                                    ? palette.primary
                                    : palette.border,
                              ),
                            ),
                            child: Text(
                              label,
                              style: (selected
                                      ? textTheme.captionBold
                                      : textTheme.caption)
                                  .copyWith(
                                color: selected
                                    ? palette.onPrimary
                                    : palette.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildLevelsTree({
    required AppPalette palette,
    required dynamic textTheme,
    required List<ManhajLevelDescriptor> descriptors,
    required String? recommendedLevelId,
  }) {
    final widgets = <Widget>[];
    String? currentStage;

    for (int i = 0; i < _currentFan.levels.length; i++) {
      final level = _currentFan.levels[i];
      final descriptor = i < descriptors.length ? descriptors[i] : null;
      final stage = descriptor?.stage ?? 'المستوى المنهجي';

      if (_selectedStage != 'all' && stage != _selectedStage) {
        continue;
      }

      if (stage != currentStage) {
        currentStage = stage;
        widgets.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AppSpace.md,
              bottom: AppSpace.sm,
            ),
            child: _buildStageHeader(stage, palette, textTheme),
          ),
        );
      }

      final progress = _progressMap[level.id];
      final isCompleted = progress?.isCompleted ?? false;
      final stars = progress?.stars ?? 0;
      final highScore = progress?.highScore ?? 0;

      final activeSession = _progressService?.getActiveSession(level.id);
      final bool hasActiveSession = activeSession != null &&
          activeSession.currentIndex > 0 &&
          activeSession.currentIndex < level.totalQuestions;

      widgets.add(
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: AppSpace.md),
          child: FanQuizLevelCard(
            level: level,
            isUnlocked: true,
            isCompleted: isCompleted,
            hasActiveSession: hasActiveSession,
            isRecommended: level.id == recommendedLevelId,
            activeSession: activeSession,
            stars: stars,
            highScore: highScore,
            onTap: () => _startLevel(level),
          ),
        ),
      );
    }

    return widgets;
  }

  Widget _buildStageHeader(String stage, AppPalette palette, dynamic textTheme) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: palette.goldSoft,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: palette.gold.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.account_tree_rounded,
            color: palette.gold,
            size: AppIcon.sm,
          ),
          const SizedBox(width: AppSpace.xs),
          Flexible(
            child: Text(
              stage,
              style: textTheme.captionBold.copyWith(color: palette.gold),
            ),
          ),
        ],
      ),
    );
  }
}
