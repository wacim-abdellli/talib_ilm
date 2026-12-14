import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/navigation/fade_page_route.dart';
import '../../data/models/islamic_quiz_models.dart';
import '../../data/services/quiz_dump_service.dart';
import '../../data/services/quiz_progress_service.dart';
import '../widgets/quiz_lesson_explanation_card.dart';
import '../widgets/quiz_option_tile.dart';
import '../widgets/quiz_question_navigator_sheet.dart';
import 'quiz_result_page.dart';

/// Active quiz session runner supporting runtime option shuffling, free
/// jumping via question map, previous/skip controls, and Mistakes Bank sync.
class QuizSessionPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? levelId;
  final List<QuizQuestion> questions;
  final bool isDailyChallenge;
  final int initialIndex;

  const QuizSessionPage({
    super.key,
    required this.title,
    required this.subtitle,
    this.levelId,
    required this.questions,
    this.isDailyChallenge = false,
    this.initialIndex = 0,
  });

  @override
  State<QuizSessionPage> createState() => _QuizSessionPageState();
}

class _QuizSessionPageState extends State<QuizSessionPage> {
  late int _shuffleSeed;
  late List<QuizQuestion> _sessionQuestions;
  late int _currentIndex;
  late List<int?> _userAnswers;

  int _currentStreak = 0;
  int _maxStreak = 0;

  final ScrollController _scrollController = ScrollController();

  QuizQuestion get _currentQuestion => _sessionQuestions[_currentIndex];
  int? get _selectedOptionIndex => _userAnswers[_currentIndex];
  bool get _isAnswered => _selectedOptionIndex != null;

  int get _answeredCount => _userAnswers.where((a) => a != null).length;

  int get _correctAnswers {
    int count = 0;
    for (int i = 0; i < _sessionQuestions.length; i++) {
      final ans = _userAnswers[i];
      if (ans != null && _sessionQuestions[i].isCorrect(ans)) {
        count++;
      }
    }
    return count;
  }

  String get _sessionKey =>
      widget.levelId ?? (widget.isDailyChallenge ? 'daily' : widget.title);
  late final String _sessionInstanceId =
      '${_sessionKey}_${DateTime.now().millisecondsSinceEpoch}';

  @override
  void initState() {
    super.initState();
    _shuffleSeed = DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF;
    _sessionQuestions = shuffleQuestionOptions(widget.questions, _shuffleSeed);
    _currentIndex = widget.questions.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.questions.length - 1);
    _userAnswers = List<int?>.filled(widget.questions.length, null);
    QuizDumpService.instance.loadDump();
    _restoreActiveSession();
  }

  Future<void> _restoreActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    final service = QuizProgressService(prefs);
    final session = service.getActiveSession(_sessionKey);
    if (session != null &&
        session.currentIndex > 0 &&
        session.currentIndex < widget.questions.length &&
        mounted) {
      setState(() {
        if (session.shuffleSeed != null) {
          _shuffleSeed = session.shuffleSeed!;
          _sessionQuestions = shuffleQuestionOptions(
            widget.questions,
            _shuffleSeed,
          );
        }
        _currentIndex = session.currentIndex;
        _currentStreak = session.currentStreak;
        _maxStreak = session.maxStreak;
        _userAnswers = List<int?>.filled(widget.questions.length, null);
        for (
          int i = 0;
          i < session.userAnswers.length && i < _userAnswers.length;
          i++
        ) {
          _userAnswers[i] = session.userAnswers[i];
        }
      });
    }
  }

  Future<void> _persistSession() async {
    if (_answeredCount == 0 && _currentIndex == 0) return;
    final prefs = await SharedPreferences.getInstance();
    final service = QuizProgressService(prefs);
    await service.saveActiveSession(
      _sessionKey,
      QuizActiveSession(
        currentIndex: _currentIndex,
        correctAnswers: _correctAnswers,
        currentStreak: _currentStreak,
        maxStreak: _maxStreak,
        userAnswers: _userAnswers,
        sessionId: _sessionInstanceId,
        shuffleSeed: _shuffleSeed,
      ),
    );
  }

  Future<void> _onOptionSelected(int index) async {
    if (_isAnswered) return;

    final isCorrect = _currentQuestion.isCorrect(index);
    HapticFeedback.selectionClick();

    setState(() {
      _userAnswers[_currentIndex] = index;
      if (isCorrect) {
        _currentStreak++;
        if (_currentStreak > _maxStreak) {
          _maxStreak = _currentStreak;
        }
      } else {
        _currentStreak = 0;
      }
    });

    final prefs = await SharedPreferences.getInstance();
    await QuizProgressService(prefs).recordQuestionOutcome(
      _currentQuestion.id,
      isCorrect: isCorrect,
    );
    await _persistSession();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: AppMotion.slow,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _jumpToIndex(int index) {
    if (index < 0 || index >= _sessionQuestions.length) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
    _persistSession();
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _openQuestionMap() async {
    final chosen = await QuizQuestionNavigatorSheet.show(
      context,
      questions: _sessionQuestions,
      userAnswers: _userAnswers,
      currentIndex: _currentIndex,
    );
    if (chosen != null && mounted) {
      _jumpToIndex(chosen);
    }
  }

  void _onSkipQuestion() {
    HapticFeedback.selectionClick();
    // Advance to the next unanswered question, or next sequential index
    for (int offset = 1; offset < _sessionQuestions.length; offset++) {
      final candidate = (_currentIndex + offset) % _sessionQuestions.length;
      if (_userAnswers[candidate] == null) {
        _jumpToIndex(candidate);
        return;
      }
    }
    if (_currentIndex + 1 < _sessionQuestions.length) {
      _jumpToIndex(_currentIndex + 1);
    }
  }

  Future<void> _onNextOrFinish() async {
    HapticFeedback.selectionClick();
    if (_currentIndex + 1 < _sessionQuestions.length &&
        _answeredCount < _sessionQuestions.length) {
      _jumpToIndex(_currentIndex + 1);
      return;
    }

    final firstUnanswered = _userAnswers.indexWhere((a) => a == null);
    if (firstUnanswered != -1 && _answeredCount < _sessionQuestions.length) {
      final finishAnyway = await showQuizSkippedFinishDialog(
        context,
        skippedCount: _sessionQuestions.length - _answeredCount,
        onReviewFirstSkipped: () => _jumpToIndex(firstUnanswered),
      );
      if (finishAnyway != true) return;
    }
    await _finishQuiz();
  }

  Future<void> _finishQuiz() async {
    final prefs = await SharedPreferences.getInstance();
    final progressService = QuizProgressService(prefs);

    await progressService.clearActiveSession(_sessionKey);

    final correctCount = _correctAnswers;
    QuizRecordResult? recordResult;
    if (widget.levelId != null) {
      recordResult = await progressService.recordLevelResult(
        levelId: widget.levelId!,
        correctCount: correctCount,
        totalQuestions: _sessionQuestions.length,
        maxStreak: _maxStreak,
        sessionCompletionId: _sessionInstanceId,
      );
    } else if (widget.isDailyChallenge) {
      await progressService.markDailyChallengeCompleted(
        correctCount,
        _sessionQuestions.length,
        sessionCompletionId: _sessionInstanceId,
      );
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      buildFadeRoute(
        page: QuizResultPage(
          title: widget.title,
          subtitle: widget.subtitle,
          levelId: widget.levelId,
          questions: _sessionQuestions,
          userAnswers: _userAnswers,
          correctCount: correctCount,
          maxStreak: _maxStreak,
          recordResult: recordResult,
          isDailyChallenge: widget.isDailyChallenge,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final total = _sessionQuestions.length;
    final progressFraction = total > 0 ? (_answeredCount / total) : 0.0;
    final allAnswered = _answeredCount >= total;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        _persistSession();
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: palette.bg,
          appBar: AppBar(
            backgroundColor: palette.surface,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: 'خروج من الاختبار',
              onPressed: () => _confirmExit(context),
            ),
            centerTitle: true,
            title: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  style: textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  widget.subtitle,
                  style: textTheme.caption.copyWith(color: palette.textSubtle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.grid_view_rounded),
                tooltip: 'خريطة الأسئلة',
                onPressed: _openQuestionMap,
              ),
              if (_currentStreak >= 2)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpace.sm),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: palette.goldSoft,
                        borderRadius: AppRadius.pillRadius,
                        border: Border.all(
                          color: palette.gold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        '🔥 $_currentStreak',
                        style: textTheme.labelBold.copyWith(
                          color: palette.gold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(AppSpace.xs),
              child: ClipRRect(
                borderRadius: AppRadius.pillRadius,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progressFraction),
                  duration: AppMotion.base,
                  curve: AppMotion.easeOut,
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      backgroundColor: palette.progressTrack,
                      valueColor: AlwaysStoppedAnimation<Color>(palette.gold),
                      minHeight: AppSpace.xs,
                    );
                  },
                ),
              ),
            ),
          ),
          body: ListView(
            controller: _scrollController,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.xl,
              vertical: AppSpace.lg,
            ),
            children: [
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    button: true,
                    label: 'فتح خريطة الأسئلة',
                    child: Material(
                      color: palette.goldSoft,
                      borderRadius: AppRadius.pillRadius,
                      child: InkWell(
                        borderRadius: AppRadius.pillRadius,
                        onTap: _openQuestionMap,
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppSize.tap,
                          ),
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.md,
                            vertical: AppSpace.xs,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.pillRadius,
                            border: Border.all(
                              color: palette.gold.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.grid_view_rounded,
                                size: AppIcon.sm,
                                color: palette.gold,
                              ),
                              const SizedBox(width: AppSpace.xs),
                              Flexible(
                                child: Text(
                                  'السؤال ${_currentIndex + 1} من $total',
                                  style: textTheme.labelBold.copyWith(
                                    color: palette.gold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Builder(
                    builder: (_) {
                      final diff = _currentQuestion.effectiveDifficulty;
                      final diffBg = diff >= 4
                          ? palette.goldSoft
                          : (diff == 3 ? palette.primarySoft : palette.surfaceMuted);
                      final diffFg = diff >= 4
                          ? palette.gold
                          : (diff == 3 ? palette.onPrimarySoft : palette.textMuted);
                      return Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.md,
                          vertical: AppSpace.xs,
                        ),
                        decoration: BoxDecoration(
                          color: diffBg,
                          borderRadius: AppRadius.pillRadius,
                        ),
                        child: Text(
                          QuizQuestion.difficultyLabelFor(diff),
                          style: textTheme.captionBold.copyWith(color: diffFg),
                        ),
                      );
                    },
                  ),
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceRaised,
                      borderRadius: AppRadius.pillRadius,
                      border: Border.all(color: palette.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: AppIcon.sm,
                          color: palette.primary,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Flexible(
                          child: Text(
                            'الصواب: $_correctAnswers',
                            style: textTheme.captionBold.copyWith(
                              color: palette.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),

              Container(
                padding: const EdgeInsetsDirectional.all(AppSpace.xl),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: AppRadius.xlRadius,
                  border: Border.all(
                    color: palette.gold.withValues(alpha: 0.35),
                  ),
                  boxShadow: palette.shadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: palette.primarySoft,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Text(
                              widget.title,
                              style: textTheme.captionBold.copyWith(
                                color: palette.onPrimarySoft,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Icon(
                          Icons.stars_rounded,
                          size: AppIcon.sm,
                          color: palette.gold,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.md),
                    Text(
                      _currentQuestion.question,
                      style: textTheme.titleSmall.copyWith(
                        color: palette.text,
                        fontWeight: FontWeight.bold,
                        height: 1.55,
                      ),
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.lg),

              ...List.generate(_currentQuestion.options.length, (index) {
                final optionText = _currentQuestion.options[index];
                return Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: AppSpace.sm,
                  ),
                  child: QuizOptionTile(
                    index: index,
                    text: optionText,
                    isAnswered: _isAnswered,
                    isSelected: _selectedOptionIndex == index,
                    isCorrect: _currentQuestion.correctIndex == index,
                    isEliminated: false,
                    onTap: () => _onOptionSelected(index),
                  ),
                );
              }),

              if (_isAnswered) ...[
                const SizedBox(height: AppSpace.md),
                QuizLessonExplanationCard(
                  question: _currentQuestion,
                  isUserCorrect:
                      _selectedOptionIndex == _currentQuestion.correctIndex,
                ),
                const SizedBox(height: AppSpace.xl),
              ],

              SizedBox(height: AppSize.navClearance(context)),
            ],
          ),
          bottomNavigationBar: QuizSessionBottomBar(
            currentIndex: _currentIndex,
            total: total,
            isAnswered: _isAnswered,
            allAnswered: allAnswered,
            onPrevious: () => _jumpToIndex(_currentIndex - 1),
            onNextOrFinish: _onNextOrFinish,
            onSkip: _onSkipQuestion,
          ),
        ),
      ),
    );
  }

  void _confirmExit(BuildContext context) {
    showQuizExitDialog(
      context,
      onSaveAndExit: _persistSession,
    );
  }
}
