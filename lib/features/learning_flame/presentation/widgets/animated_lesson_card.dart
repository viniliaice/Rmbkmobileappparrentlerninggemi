import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mbk_parent_portal/features/learning_flame/domain/models/lesson_models.dart';
import 'package:mbk_parent_portal/features/learning_flame/presentation/widgets/lesson_button.dart';
import 'package:mbk_parent_portal/features/learning_flame/presentation/widgets/lesson_character.dart';
import 'stages/lesson_flow_cubit.dart';
import 'stages/intro_stage.dart';
import 'stages/welcome_stage.dart';
import 'stages/objective_stage.dart';
import 'stages/explanation_stage.dart';
import 'stages/demonstration_stage.dart';
import 'stages/guided_practice_stage.dart';
import 'stages/minigame_stage.dart';
import 'stages/challenge_stage.dart';
import 'stages/success_stage.dart';
import 'stages/rewards_stage.dart';
import 'stages/summary_stage.dart';

/// Central Reusable Card which orchestrates the entire step-by-step generic Lesson Engine flow.
class AnimatedLessonCard extends StatefulWidget {
  final LessonDefinition definition;
  final LessonConfig config;
  final String studentId;
  final VoidCallback? onStart;
  final void Function(LessonResult)? onCompleted;

  const AnimatedLessonCard({
    super.key,
    required this.definition,
    required this.config,
    required this.studentId,
    this.onStart,
    this.onCompleted,
  });

  @override
  State<AnimatedLessonCard> createState() => _AnimatedLessonCardState();
}

class _AnimatedLessonCardState extends State<AnimatedLessonCard>
    with TickerProviderStateMixin {
  final _characterKey = GlobalKey<LessonCharacterState>();
  final _buttonKey = GlobalKey<LessonButtonState>();

  late final AnimationController _entranceController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;
  late final DateTime _startTime;
  bool _resultsSaved = false;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    ));
    _entranceController.forward();
  }

  void _saveLessonResults(LessonFlowState state) {
    if (_resultsSaved) return;

    final int totalAnswers = state.correctAnswers + state.mistakes;
    final double acc = totalAnswers > 0 ? state.correctAnswers / totalAnswers : 0.0;

    // Enforce explicit minimum challenge accuracy rule
    final double completionPercent = (acc >= LessonCompletionRule.minChallengeAccuracy) ? 1.0 : 0.0;

    _resultsSaved = true;

    int computedStars = 1;
    if (acc >= 0.90) {
      computedStars = 3;
    } else if (acc >= 0.70) {
      computedStars = 2;
    }

    final result = LessonResult(
      studentId: widget.studentId,
      lessonId: widget.definition.id,
      completionPercentage: completionPercent,
      accuracy: acc,
      score: state.score,
      stars: computedStars,
      coins: state.score ~/ 2,
      durationSeconds: DateTime.now().difference(_startTime).inSeconds,
      mistakes: state.mistakes,
      bestStreak: state.bestStreak,
      completedAt: DateTime.now(),
      correctAnswers: state.correctAnswers,
      totalPresented: totalAnswers,
    );

    widget.onCompleted?.call(result);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final useReducedMotion = MediaQuery.of(context).disableAnimations;

    Widget cardContent = BlocProvider(
      create: (_) => LessonFlowCubit(
        definition: widget.definition,
        config: widget.config,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 560;
          return Container(
            constraints: const BoxConstraints(maxWidth: 680),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF1F1A30), Color(0xFF161828)]
                    : const [Color(0xFFFFF7F0), Color(0xFFF0F8FF)],
              ),
              boxShadow: [
                BoxShadow(
                  color: cs.secondary.withValues(alpha: isDark ? 0.12 : 0.10),
                  blurRadius: 32,
                  offset: const Offset(0, 16),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.white.withValues(alpha: 0.9),
                width: 1.2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Material(
                color: Colors.transparent,
                child: Padding(
                  padding: EdgeInsets.all(isWide ? 28 : 20),
                  child: BlocConsumer<LessonFlowCubit, LessonFlowState>(
                    listenWhen: (prev, curr) => prev.currentStageIndex != curr.currentStageIndex && curr.currentStage == LessonStage.summary,
                    listener: (context, state) {
                      _saveLessonResults(state);
                    },
                    builder: (context, state) {
                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _buildStageLayout(context, state, theme, cs, isDark, isWide),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    if (useReducedMotion) return cardContent;

    return FadeTransition(
      opacity: _fadeIn,
      child: SlideTransition(
        position: _slideUp,
        child: cardContent,
      ),
    );
  }

  Widget _buildStageLayout(
    BuildContext context,
    LessonFlowState state,
    ThemeData theme,
    ColorScheme cs,
    bool isDark,
    bool isWide,
  ) {
    final cubit = context.read<LessonFlowCubit>();

    switch (state.currentStage) {
      case LessonStage.introduction:
        return IntroStageWidget(
          definition: widget.definition,
          characterKey: _characterKey,
          buttonKey: _buttonKey,
          happy: state.happy,
          success: state.success,
          onWave: () {
            _characterKey.currentState?.wave();
          },
          onStart: () async {
            cubit.setHappy(true);
            await _characterKey.currentState?.startLesson();
            await _buttonKey.currentState?.bounce();
            cubit.setSuccess(true);
            await Future.delayed(const Duration(milliseconds: 400));
            if (!context.mounted) return;
            widget.onStart?.call();
            cubit.progressToNextStage();
            await Future.delayed(const Duration(milliseconds: 600));
            if (context.mounted) {
              cubit.setHappy(false);
              cubit.setSuccess(false);
            }
          },
        );
      case LessonStage.welcomeCharacter:
        return WelcomeStageWidget(
          definition: widget.definition,
          onTapBuddy: () {},
          onNext: cubit.progressToNextStage,
        );
      case LessonStage.learningObjective:
        return ObjectiveStageWidget(
          definition: widget.definition,
          onNext: cubit.progressToNextStage,
        );
      case LessonStage.animatedExplanation:
        return ExplanationStageWidget(
          definition: widget.definition,
          onNext: cubit.progressToNextStage,
        );
      case LessonStage.interactiveDemonstration:
        return DemonstrationStageWidget(
          definition: widget.definition,
          onNext: cubit.progressToNextStage,
        );
      case LessonStage.guidedPractice:
        return GuidedPracticeStageWidget(
          definition: widget.definition,
          onAddScore: cubit.addScore,
          onCorrectAnswer: () {
            cubit.incrementCorrectAnswers();
            cubit.progressToNextStage();
          },
        );
      case LessonStage.interactiveMiniGame:
        return MinigameStageWidget(
          definition: widget.definition,
          config: widget.config,
          difficulty: state.difficulty,
          score: state.score,
          streak: state.streak,
          correctAnswers: state.correctAnswers,
          happy: state.happy,
          currentQuestion: state.currentQuestion,
          onExit: cubit.reset,
          onCorrect: cubit.handleCorrect,
          onWrong: cubit.handleWrong,
          onScoreChanged: cubit.updateScore,
          onStreakChanged: cubit.updateStreak,
          onQuestionChanged: cubit.updateQuestion,
        );
      case LessonStage.challengeMode:
        return ChallengeStageWidget(
          definition: widget.definition,
          config: widget.config,
          score: state.score,
          streak: state.streak,
          correctAnswers: state.correctAnswers,
          currentQuestion: state.currentQuestion,
          onCorrect: cubit.handleCorrect,
          onWrong: cubit.handleWrong,
          onScoreChanged: cubit.updateScore,
          onStreakChanged: cubit.updateStreak,
          onQuestionChanged: cubit.updateQuestion,
        );
      case LessonStage.successAnimation:
        return SuccessStageWidget(
          definition: widget.definition,
          onNext: cubit.progressToNextStage,
        );
      case LessonStage.rewards:
        return RewardsStageWidget(
          definition: widget.definition,
          score: state.score,
          onNext: cubit.progressToNextStage,
        );
      case LessonStage.summary:
        return SummaryStageWidget(
          correctAnswers: state.correctAnswers,
          mistakes: state.mistakes,
          bestStreak: state.bestStreak,
          score: state.score,
          buttonColor: widget.definition.themePrimaryColor,
          onHome: cubit.reset,
        );
    }
  }
}
