import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../data/catalogs/islamic_quiz_catalog.dart';
import '../../data/models/islamic_quiz_models.dart';
import '../../data/services/quiz_dump_service.dart';
import '../../data/services/quiz_progress_service.dart';
import '../widgets/custom_quiz_builder_sheet.dart';
import '../widgets/quiz_fan_card.dart';
import '../widgets/quiz_hero_stats_banner.dart';
import 'fan_quiz_levels_page.dart';
import 'quiz_session_page.dart';

class _QuizFilterGroup {
  final String id;
  final String label;
  final List<String> fanIds;

  const _QuizFilterGroup({
    required this.id,
    required this.label,
    required this.fanIds,
  });
}

/// Central hub for Islamic quizzes, daily challenge, active session resume,
/// and grouped knowledge assessments.
class IslamicQuizHubPage extends StatefulWidget {
  final bool showAppBar;

  const IslamicQuizHubPage({
    super.key,
    this.showAppBar = true,
  });

  @override
  State<IslamicQuizHubPage> createState() => _IslamicQuizHubPageState();
}

class _IslamicQuizHubPageState extends State<IslamicQuizHubPage> {
  QuizProgressService? _progressService;
  UserQuizStats? _userStats;
  bool _isLoading = true;
  String _selectedGroup = 'all';

  static const List<_QuizFilterGroup> _groups = [
    _QuizFilterGroup(id: 'all', label: 'الكل', fanIds: []),
    _QuizFilterGroup(
      id: 'quran_group',
      label: 'القرآن والتجويد',
      fanIds: ['quran', 'tajweed'],
    ),
    _QuizFilterGroup(
      id: 'aqidah_hadith',
      label: 'العقيدة والحديث',
      fanIds: ['aqidah', 'hadith'],
    ),
    _QuizFilterGroup(
      id: 'fiqh_usul',
      label: 'الفقه وأصوله',
      fanIds: ['fiqh', 'usul'],
    ),
    _QuizFilterGroup(
      id: 'seerah_adab',
      label: 'السيرة والآداب واللغة',
      fanIds: ['seerah', 'sahaba', 'prophets_names', 'adab', 'arabic'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    await QuizDumpService.instance.loadDump();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _progressService = QuizProgressService(prefs);

    setState(() {
      _userStats = _progressService!.getUserStats();
      _isLoading = false;
    });
  }

  void _openDailyChallenge() async {
    final isDone = _progressService?.isDailyChallengeCompletedToday() ?? false;
    final questions = IslamicQuizCatalog.getDailyChallengeQuestions();
    if (questions.isEmpty) return;

    HapticFeedback.selectionClick();
    await Navigator.of(context).push(
      buildFadeRoute(
        page: QuizSessionPage(
          title: 'التحدي اليومي السريع',
          subtitle: isDone
              ? 'مراجعة وتكرار لتثبيت المحفوظ'
              : '10 أسئلة منوعة من سائر فنون الشريعة',
          questions: questions,
          isDailyChallenge: true,
        ),
      ),
    );

    await _loadStats();
  }

  void _openFanLevels(FanQuiz fan) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push(
      buildFadeRoute(page: FanQuizLevelsPage(fan: fan)),
    );

    await _loadStats();
  }

  Future<void> _openCustomBuilder() async {
    HapticFeedback.selectionClick();
    await CustomQuizBuilderSheet.show(
      context,
      progressService: _progressService,
    );
    await _loadStats();
  }

  Future<void> _openMistakesReview(List<QuizQuestion> mistakes) async {
    if (mistakes.isEmpty) return;
    HapticFeedback.selectionClick();
    await Navigator.of(context).push(
      buildFadeRoute(
        page: QuizSessionPage(
          title: 'مراجعة أخطائي',
          subtitle: 'تثبيت الأسئلة التي أخطأت فيها (${mistakes.length})',
          questions: mistakes,
        ),
      ),
    );
    await _loadStats();
  }

  ({FanQuiz fan, QuizLevel level, QuizActiveSession session})?
      _findFirstPausedSession(List<FanQuiz> founoun) {
    for (final fan in founoun) {
      for (final level in fan.levels) {
        final active = _progressService?.getActiveSession(level.id);
        if (active != null &&
            active.currentIndex > 0 &&
            active.currentIndex < level.totalQuestions) {
          return (fan: fan, level: level, session: active);
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final allFounoun = IslamicQuizCatalog.founoun;
    final activeGroup = _groups.firstWhere(
      (g) => g.id == _selectedGroup,
      orElse: () => _groups.first,
    );
    final filteredFounoun = activeGroup.fanIds.isEmpty
        ? allFounoun
        : allFounoun.where((f) => activeGroup.fanIds.contains(f.id)).toList();

    final pausedResume = _findFirstPausedSession(allFounoun);
    final mistakes = _progressService?.getWrongQuestions() ?? const [];

    final content = _isLoading
        ? Center(child: CircularProgressIndicator(color: palette.primary))
        : ListView(
            cacheExtent: 600,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.sm,
            ),
            children: [
              QuizHeroStatsBanner(stats: _userStats),
              const SizedBox(height: AppSpace.sm),

              if (pausedResume != null) ...[
                _buildResumeActiveQuizCard(
                  palette: palette,
                  fan: pausedResume.fan,
                  level: pausedResume.level,
                  session: pausedResume.session,
                ),
                const SizedBox(height: AppSpace.sm),
              ],

              _buildDailyChallengeCard(palette: palette),
              const SizedBox(height: AppSpace.sm),

              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'فنون العلم الشرعي المنهجية',
                          style: textTheme.titleSmall.copyWith(color: palette.text),
                        ),
                        Text(
                          '${allFounoun.length} فنون · ${IslamicQuizCatalog.totalLevelsCount} مستويات',
                          style: textTheme.caption.copyWith(
                            color: palette.textSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Flexible(
                    child: Wrap(
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xs,
                      alignment: WrapAlignment.end,
                      children: [
                        QuizCompactActionPill(
                          label: 'اختبار حر مخصص',
                          icon: Icons.tune_rounded,
                          bgColor: palette.primarySoft,
                          fgColor: palette.onPrimarySoft,
                          borderColor: palette.primary.withValues(alpha: 0.3),
                          onTap: _openCustomBuilder,
                        ),
                        if (mistakes.isNotEmpty)
                          QuizCompactActionPill(
                            label: 'مراجعة أخطائي (${mistakes.length})',
                            icon: Icons.history_edu_rounded,
                            bgColor: palette.goldSoft,
                            fgColor: palette.gold,
                            borderColor: palette.gold.withValues(alpha: 0.35),
                            onTap: () => _openMistakesReview(mistakes),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.xs),

              _buildGroupFilter(palette: palette),
              const SizedBox(height: AppSpace.sm),

              for (final fan in filteredFounoun)
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: AppSpace.md),
                  child: _buildFanCardItem(fan),
                ),

              SizedBox(height: AppSize.navClearance(context)),
            ],
          );

    if (!widget.showAppBar) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: content,
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: palette.bg,
        appBar: AppBar(
          backgroundColor: palette.surface,
          elevation: 0,
          leading: const AppBackButton(),
          centerTitle: true,
          title: Text('الاختبارات العلمية', style: textTheme.titleSmall.copyWith(color: palette.text)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: palette.border),
          ),
        ),
        body: content,
      ),
    );
  }

  Widget _buildResumeActiveQuizCard({
    required AppPalette palette,
    required FanQuiz fan,
    required QuizLevel level,
    required QuizActiveSession session,
  }) {
    final textTheme = context.text;
    final fanTheme = palette.fanColor(fan.id);

    return Semantics(
      button: true,
      label: 'استئناف اختبار ${fan.title}',
      child: Material(
        color: palette.surface,
        borderRadius: AppRadius.lgRadius,
        child: InkWell(
          borderRadius: AppRadius.lgRadius,
          onTap: () => _openFanLevels(fan),
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgRadius,
              border: Border.all(
                color: fanTheme.primary.withValues(alpha: 0.45),
              ),
              boxShadow: palette.shadow,
            ),
            child: Row(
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
                    Icons.play_arrow_rounded,
                    color: fanTheme.primary,
                    size: AppIcon.md,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'متابعة الاختبار المتوقف',
                        style: textTheme.captionBold.copyWith(
                          color: fanTheme.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        '${fan.title} · المستوى ${level.levelNumber} (السؤال ${session.currentIndex + 1} من ${level.totalQuestions})',
                        style: textTheme.bodyBold.copyWith(
                          color: palette.text,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: fanTheme.primary,
                  size: AppIcon.sm,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDailyChallengeCard({required AppPalette palette}) {
    final textTheme = context.text;
    final isDone = _progressService?.isDailyChallengeCompletedToday() ?? false;

    return Semantics(
      button: true,
      label: 'التحدي اليومي السريع',
      child: Material(
        color: palette.surface,
        borderRadius: AppRadius.lgRadius,
        child: InkWell(
          borderRadius: AppRadius.lgRadius,
          onTap: _openDailyChallenge,
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgRadius,
              border: Border.all(color: palette.border),
              boxShadow: palette.shadow,
            ),
            child: Row(
              children: [
                Container(
                  width: AppSize.tap,
                  height: AppSize.tap,
                  decoration: BoxDecoration(
                    color: isDone ? palette.primarySoft : palette.goldSoft,
                    borderRadius: AppRadius.mdRadius,
                    border: Border.all(
                      color: isDone
                          ? palette.primary.withValues(alpha: 0.3)
                          : palette.gold.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    isDone ? Icons.check_circle_rounded : Icons.bolt_rounded,
                    color: isDone ? palette.onPrimarySoft : palette.gold,
                    size: AppIcon.md,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpace.xs,
                        runSpacing: AppSpace.xxs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'التحدي اليومي السريع',
                            style: textTheme.titleSmall.copyWith(
                              color: palette.text,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: isDone
                                  ? palette.primarySoft
                                  : palette.goldSoft,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Text(
                              isDone ? 'مكتمل' : '+50 نقطة',
                              style: textTheme.captionBold.copyWith(
                                color: isDone
                                    ? palette.onPrimarySoft
                                    : palette.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        isDone
                            ? 'أُنجز تحدي اليوم بحمد الله'
                            : '10 أسئلة منتقاة يومياً لتثبيت العلم ومدارسته',
                        style: textTheme.caption.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: palette.textSubtle,
                  size: AppIcon.sm,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupFilter({required AppPalette palette}) {
    final textTheme = context.text;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          for (int i = 0; i < _groups.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.xs),
            Builder(
              builder: (context) {
                final group = _groups[i];
                final isSelected = _selectedGroup == group.id;

                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: group.label,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: AppRadius.pillRadius,
                    child: InkWell(
                      borderRadius: AppRadius.pillRadius,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedGroup = group.id);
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
                              color: isSelected
                                  ? palette.primary
                                  : palette.surfaceRaised,
                              borderRadius: AppRadius.pillRadius,
                              border: Border.all(
                                color: isSelected
                                    ? palette.primary
                                    : palette.border,
                              ),
                            ),
                            child: Text(
                              group.label,
                              style: (isSelected
                                      ? textTheme.captionBold
                                      : textTheme.caption)
                                  .copyWith(
                                color: isSelected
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

  Widget _buildFanCardItem(FanQuiz fan) {
    int fanStars = 0;
    int fanCompletedLevels = 0;
    int totalQuestionsInFan = 0;
    QuizActiveSession? fanActiveSession;
    QuizLevel? fanActiveLevel;

    for (final level in fan.levels) {
      totalQuestionsInFan += level.totalQuestions;
      final p = _userStats?.levelProgress[level.id];
      if (p != null) {
        fanStars += p.stars;
        if (p.isCompleted) fanCompletedLevels++;
      }

      if (fanActiveSession == null) {
        final active = _progressService?.getActiveSession(level.id);
        if (active != null &&
            active.currentIndex > 0 &&
            active.currentIndex < level.totalQuestions) {
          fanActiveSession = active;
          fanActiveLevel = level;
        }
      }
    }

    return QuizFanCard(
      fan: fan,
      earnedStars: fanStars,
      completedLevels: fanCompletedLevels,
      totalQuestions: totalQuestionsInFan,
      activeSession: fanActiveSession,
      activeLevel: fanActiveLevel,
      onTap: () => _openFanLevels(fan),
    );
  }
}
