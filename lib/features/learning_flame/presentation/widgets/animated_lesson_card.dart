import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/models/lesson_models.dart';
import 'lesson_button.dart';
import 'lesson_character.dart';
import '../../domain/managers/audio_manager.dart';
import 'stages/intro_stage.dart';
import 'stages/welcome_stage.dart';
import 'stages/objective_stage.dart';
import 'stages/explanation_stage.dart';
import 'stages/demonstration_stage.dart';
import 'stages/guided_practice_stage.dart';
import 'stages/game_stage.dart';
import 'stages/challenge_stage.dart';
import 'stages/success_stage.dart';
import 'stages/rewards_stage.dart';
import 'stages/summary_stage.dart';

/// Central Reusable Card which orchestrates the entire step-by-step generic Lesson Engine flow.
class AnimatedLessonCard extends StatefulWidget {
  final LessonDefinition definition;
  final LessonConfig config;
  final VoidCallback? onStart;
  final void Function(LessonResult)? onCompleted;

  const AnimatedLessonCard({
    super.key,
    required this.definition,
    required this.config,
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

  // Learning Flow Sequence (Subject-Aware Routing Index)
  int _currentStageIndex = 0;
  AdaptiveDifficulty _difficulty = AdaptiveDifficulty.easy;

  // Active Performance Statistics
  int _score = 0;
  int _streak = 0;
  int _consecutiveCorrect = 0;
  int _consecutiveMistakes = 0;

  int _correctAnswers = 0;
  int _mistakes = 0;
  int _bestStreak = 0;

  LessonQuestion? _currentQuestion;
  bool _happy = false;
  bool _success = false;

  late final AnimationController _entranceController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;
  late final DateTime _startTime;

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

  /// Evaluates and filters the active stage sequence dynamically based on subject
  List<LessonStage> get _activeStages {
    final List<LessonStage> list = [
      LessonStage.introduction,
      LessonStage.welcomeCharacter,
      LessonStage.learningObjective,
    ];

    // Math lessons have visual combinational counts & hands-on active count demos.
    // English, Reading, Phonics, Vocabulary, and Science bypass those math counting stages.
    if (widget.definition.subject == LessonSubject.math) {
      list.add(LessonStage.animatedExplanation);
      list.add(LessonStage.interactiveDemonstration);
    }

    list.addAll([
      LessonStage.guidedPractice,
      LessonStage.interactiveMiniGame,
      LessonStage.challengeMode,
      LessonStage.successAnimation,
      LessonStage.rewards,
      LessonStage.summary,
    ]);

    return list;
  }

  LessonStage get _currentStage => _activeStages[_currentStageIndex];

  void _triggerVoicePrompt(String text) {
    InteractiveLessonAudioManager.instance.speakNarration(text);
  }

  void _progressToNextStage() {
    if (_currentStageIndex < _activeStages.length - 1) {
      setState(() {
        _currentStageIndex++;
      });
      _onStageActivated(_currentStage);
    }
  }

  void _onStageActivated(LessonStage stage) {
    switch (stage) {
      case LessonStage.welcomeCharacter:
        _triggerVoicePrompt("Hi! Let's explore this subject together!");
        break;
      case LessonStage.learningObjective:
        _triggerVoicePrompt("Today, our learning objective is: ${widget.definition.subtitle}.");
        break;
      case LessonStage.guidedPractice:
        _triggerVoicePrompt("Now, let's practice what we learned together.");
        break;
      case LessonStage.interactiveMiniGame:
        _triggerVoicePrompt("Time for the interactive game challenge!");
        break;
      case LessonStage.challengeMode:
        _triggerVoicePrompt("Unleash the power! Get ready for the challenge mode.");
        break;
      case LessonStage.successAnimation:
        _triggerVoicePrompt("Perfect! You solved the challenge successfully.");
        break;
      case LessonStage.rewards:
        _triggerVoicePrompt("Hooray! Look at all the amazing badges and coins you earned.");
        break;
      case LessonStage.summary:
        _triggerVoicePrompt("Fantastic work today. Let's look at your educational stats.");
        _saveLessonResults();
        break;
      default:
        break;
    }
  }

  void _adjustDifficultyAdaptively() {
    if (_consecutiveCorrect >= 3) {
      _consecutiveCorrect = 0;
      if (_difficulty == AdaptiveDifficulty.easy) {
        setState(() => _difficulty = AdaptiveDifficulty.medium);
        _triggerVoicePrompt("Incredible progress! Advancing to Medium difficulty.");
      } else if (_difficulty == AdaptiveDifficulty.medium) {
        setState(() => _difficulty = AdaptiveDifficulty.hard);
        _triggerVoicePrompt("You are on fire! Scaling difficulty to Hard.");
      }
    }

    if (_consecutiveMistakes >= 2) {
      _consecutiveMistakes = 0;
      if (_difficulty == AdaptiveDifficulty.hard) {
        setState(() => _difficulty = AdaptiveDifficulty.medium);
        _triggerVoicePrompt("Taking a breather. Readjusting back to Medium difficulty.");
      } else if (_difficulty == AdaptiveDifficulty.medium) {
        setState(() => _difficulty = AdaptiveDifficulty.easy);
        _triggerVoicePrompt("Let's review the basics. Readjusting back to Easy difficulty.");
      }
    }
  }

  void _saveLessonResults() {
    final double completionPercent = (_correctAnswers / 5.0).clamp(0.0, 1.0);
    final double acc = (_correctAnswers + _mistakes > 0)
        ? _correctAnswers / (_correctAnswers + _mistakes)
        : 0.0;

    int computedStars = 1;
    if (acc >= 0.90) {
      computedStars = 3;
    } else if (acc >= 0.70) {
      computedStars = 2;
    }

    final result = LessonResult(
      studentId: "child_student_beta",
      lessonId: widget.definition.id,
      completionPercentage: completionPercent,
      accuracy: acc,
      score: _score,
      stars: computedStars,
      coins: _score ~/ 2,
      durationSeconds: DateTime.now().difference(_startTime).inSeconds,
      mistakes: _mistakes,
      bestStreak: _bestStreak,
      completedAt: DateTime.now(),
    );

    widget.onCompleted?.call(result);
  }

  void _closeGame() {
    setState(() {
      _currentStageIndex = 0;
      _score = 0;
      _streak = 0;
      _correctAnswers = 0;
      _mistakes = 0;
      _bestStreak = 0;
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    InteractiveLessonAudioManager.instance.stopAll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final useReducedMotion = MediaQuery.of(context).disableAnimations;

    Widget cardContent = LayoutBuilder(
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
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _buildStageLayout(theme, cs, isDark, isWide),
                ),
              ),
            ),
          ),
        );
      },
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

  Widget _buildStageLayout(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    switch (_currentStage) {
      case LessonStage.introduction:
        return IntroStageWidget(
          definition: widget.definition,
          characterKey: _characterKey,
          buttonKey: _buttonKey,
          happy: _happy,
          success: _success,
          onWave: () {
            InteractiveLessonAudioManager.instance.playSystemSound('button_tap');
            _characterKey.currentState?.wave();
          },
          onStart: () async {
            setState(() => _happy = true);
            await _characterKey.currentState?.startLesson();
            await _buttonKey.currentState?.bounce();
            setState(() => _success = true);
            await Future.delayed(const Duration(milliseconds: 400));
            if (!mounted) return;
            widget.onStart?.call();
            _progressToNextStage();
            await Future.delayed(const Duration(milliseconds: 600));
            if (mounted) setState(() { _happy = false; _success = false; });
          },
        );
      case LessonStage.welcomeCharacter:
        return WelcomeStageWidget(
          definition: widget.definition,
          onTapBuddy: () {
            InteractiveLessonAudioManager.instance.playSystemSound('button_tap');
            _triggerVoicePrompt("Hello there! I am so excited to learn with you today.");
          },
          onNext: _progressToNextStage,
        );
      case LessonStage.learningObjective:
        return ObjectiveStageWidget(
          definition: widget.definition,
          onNext: _progressToNextStage,
        );
      case LessonStage.animatedExplanation:
        return ExplanationStageWidget(
          definition: widget.definition,
          onNext: _progressToNextStage,
        );
      case LessonStage.interactiveDemonstration:
        return DemonstrationStageWidget(
          definition: widget.definition,
          onNext: _progressToNextStage,
        );
      case LessonStage.guidedPractice:
        return GuidedPracticeStageWidget(
          definition: widget.definition,
          onAddScore: (s) => setState(() => _score += s),
          onCorrectAnswer: () {
            setState(() => _correctAnswers++);
            _progressToNextStage();
          },
        );
      case LessonStage.interactiveMiniGame:
        return GameStageWidget(
          definition: widget.definition,
          config: widget.config,
          difficulty: _difficulty,
          score: _score,
          streak: _streak,
          correctAnswers: _correctAnswers,
          happy: _happy,
          currentQuestion: _currentQuestion,
          onExit: () => setState(() => _currentStageIndex = 0),
          onCorrect: () {
            InteractiveLessonAudioManager.instance.playSystemSound('correct');
            if (mounted) {
              setState(() {
                _correctAnswers++;
                _consecutiveCorrect++;
                _consecutiveMistakes = 0;
                _happy = true;
              });

              _adjustDifficultyAdaptively();

              if (_correctAnswers >= 3) {
                _progressToNextStage();
              }

              Future.delayed(const Duration(milliseconds: 800), () {
                if (mounted) setState(() => _happy = false);
              });
            }
          },
          onWrong: () {
            InteractiveLessonAudioManager.instance.playSystemSound('incorrect');
            if (mounted) {
              setState(() {
                _mistakes++;
                _consecutiveMistakes++;
                _consecutiveCorrect = 0;
              });
              _adjustDifficultyAdaptively();
            }
          },
          onScoreChanged: (s) => setState(() => _score = s),
          onStreakChanged: (s) {
            setState(() {
              _streak = s;
              if (s > _bestStreak) _bestStreak = s;
            });
          },
          onQuestionChanged: (q) => setState(() => _currentQuestion = q),
        );
      case LessonStage.challengeMode:
        return ChallengeStageWidget(
          definition: widget.definition,
          config: widget.config,
          score: _score,
          streak: _streak,
          correctAnswers: _correctAnswers,
          currentQuestion: _currentQuestion,
          onCorrect: () {
            InteractiveLessonAudioManager.instance.playSystemSound('correct');
            if (mounted) {
              setState(() {
                _correctAnswers++;
                _consecutiveCorrect++;
                _consecutiveMistakes = 0;
                _happy = true;
              });

              if (_correctAnswers >= 5) {
                _progressToNextStage();
              }

              Future.delayed(const Duration(milliseconds: 800), () {
                if (mounted) setState(() => _happy = false);
              });
            }
          },
          onWrong: () {
            InteractiveLessonAudioManager.instance.playSystemSound('incorrect');
            if (mounted) {
              setState(() {
                _mistakes++;
                _consecutiveMistakes++;
                _consecutiveCorrect = 0;
              });
            }
          },
          onScoreChanged: (s) => setState(() => _score = s),
          onStreakChanged: (s) {
            setState(() {
              _streak = s;
              if (s > _bestStreak) _bestStreak = s;
            });
          },
          onQuestionChanged: (q) => setState(() => _currentQuestion = q),
        );
      case LessonStage.successAnimation:
        return SuccessStageWidget(
          definition: widget.definition,
          onNext: _progressToNextStage,
        );
      case LessonStage.rewards:
        return RewardsStageWidget(
          definition: widget.definition,
          score: _score,
          onNext: _progressToNextStage,
        );
      case LessonStage.summary:
        return SummaryStageWidget(
          correctAnswers: _correctAnswers,
          mistakes: _mistakes,
          bestStreak: _bestStreak,
          score: _score,
          buttonColor: widget.definition.themePrimaryColor,
          onHome: _closeGame,
        );
    }
  }
}
