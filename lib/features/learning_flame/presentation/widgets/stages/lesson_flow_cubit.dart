import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mbk_parent_portal/features/learning_flame/domain/models/lesson_models.dart';
import 'package:mbk_parent_portal/features/learning_flame/domain/managers/audio_manager.dart';

class LessonFlowState {
  final int currentStageIndex;
  final List<LessonStage> activeStages;
  final AdaptiveDifficulty difficulty;
  final int score;
  final int streak;
  final int consecutiveCorrect;
  final int consecutiveMistakes;
  final int correctAnswers;
  final int mistakes;
  final int bestStreak;
  final LessonQuestion? currentQuestion;
  final bool happy;
  final bool success;
  final String? activeHint;
  final int independentCorrectAnswers;
  final int independentAttempts;

  const LessonFlowState({
    required this.currentStageIndex,
    required this.activeStages,
    required this.difficulty,
    required this.score,
    required this.streak,
    required this.consecutiveCorrect,
    required this.consecutiveMistakes,
    required this.correctAnswers,
    required this.mistakes,
    required this.bestStreak,
    this.currentQuestion,
    required this.happy,
    required this.success,
    this.activeHint,
    this.independentCorrectAnswers = 0,
    this.independentAttempts = 0,
  });

  LessonStage get currentStage => activeStages[currentStageIndex];

  double get independentAccuracy => independentAttempts > 0
      ? independentCorrectAnswers / independentAttempts
      : 0.0;

  LessonFlowState copyWith({
    int? currentStageIndex,
    List<LessonStage>? activeStages,
    AdaptiveDifficulty? difficulty,
    int? score,
    int? streak,
    int? consecutiveCorrect,
    int? consecutiveMistakes,
    int? correctAnswers,
    int? mistakes,
    int? bestStreak,
    LessonQuestion? Function()? currentQuestion,
    bool? happy,
    bool? success,
    String? Function()? activeHint,
    int? independentCorrectAnswers,
    int? independentAttempts,
  }) {
    return LessonFlowState(
      currentStageIndex: currentStageIndex ?? this.currentStageIndex,
      activeStages: activeStages ?? this.activeStages,
      difficulty: difficulty ?? this.difficulty,
      score: score ?? this.score,
      streak: streak ?? this.streak,
      consecutiveCorrect: consecutiveCorrect ?? this.consecutiveCorrect,
      consecutiveMistakes: consecutiveMistakes ?? this.consecutiveMistakes,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      mistakes: mistakes ?? this.mistakes,
      bestStreak: bestStreak ?? this.bestStreak,
      currentQuestion:
          currentQuestion != null ? currentQuestion() : this.currentQuestion,
      happy: happy ?? this.happy,
      success: success ?? this.success,
      activeHint: activeHint != null ? activeHint() : this.activeHint,
      independentCorrectAnswers:
          independentCorrectAnswers ?? this.independentCorrectAnswers,
      independentAttempts: independentAttempts ?? this.independentAttempts,
    );
  }
}

class LessonFlowCubit extends Cubit<LessonFlowState> {
  final LessonDefinition definition;
  final LessonConfig config;

  LessonFlowCubit({
    required this.definition,
    required this.config,
  }) : super(LessonFlowState(
          currentStageIndex: 0,
          activeStages: _buildDataDrivenFlow(definition),
          difficulty: AdaptiveDifficulty.easy,
          score: 0,
          streak: 0,
          consecutiveCorrect: 0,
          consecutiveMistakes: 0,
          correctAnswers: 0,
          mistakes: 0,
          bestStreak: 0,
          happy: false,
          success: false,
        ));

  static List<LessonStage> _buildDataDrivenFlow(LessonDefinition definition) {
    final List<LessonStage> flow = [
      LessonStage.introduction,
      LessonStage.welcomeCharacter,
      LessonStage.learningObjective,
    ];

    // Explanation is included as part of explicit modeling/instruction
    flow.add(LessonStage.animatedExplanation);

    // Demonstration stage is included only if explicitly metadata-appropriate
    if (definition.isInteractiveDemoAppropriate) {
      flow.add(LessonStage.interactiveDemonstration);
    }

    flow.addAll([
      LessonStage.guidedPractice,
      LessonStage.interactiveMiniGame,
      LessonStage.challengeMode,
      LessonStage.successAnimation,
      LessonStage.rewards,
      LessonStage.summary,
    ]);

    return flow;
  }

  void progressToNextStage() {
    if (state.currentStageIndex < state.activeStages.length - 1) {
      emit(state.copyWith(
        currentStageIndex: state.currentStageIndex + 1,
        activeHint: () => null,
      ));
      _onStageActivated(state.currentStage);
    }
  }

  void _onStageActivated(LessonStage stage) {
    switch (stage) {
      case LessonStage.welcomeCharacter:
        _triggerVoicePrompt("Hi! Let's explore this subject together!");
        break;
      case LessonStage.learningObjective:
        _triggerVoicePrompt(
            "Today, our learning objective is: ${definition.subtitle}.");
        break;
      case LessonStage.guidedPractice:
        _triggerVoicePrompt("Now, let's practice what we learned together.");
        break;
      case LessonStage.interactiveMiniGame:
        _triggerVoicePrompt("Time for the interactive game challenge!");
        break;
      case LessonStage.challengeMode:
        _triggerVoicePrompt(
            "Unleash the power! Get ready for the challenge mode.");
        break;
      case LessonStage.successAnimation:
        _triggerVoicePrompt("Perfect! You solved the challenge successfully.");
        break;
      case LessonStage.rewards:
        _triggerVoicePrompt(
            "Hooray! Look at all the amazing badges and coins you earned.");
        break;
      case LessonStage.summary:
        _triggerVoicePrompt(
            "Fantastic work today. Let's look at your educational stats.");
        break;
      default:
        break;
    }
  }

  void _triggerVoicePrompt(String text) {
    InteractiveLessonAudioManager.instance.speakNarration(text);
  }

  void addScore(int val) {
    emit(state.copyWith(score: state.score + val));
  }

  void incrementCorrectAnswers() {
    emit(state.copyWith(correctAnswers: state.correctAnswers + 1));
  }

  void setHappy(bool val) {
    emit(state.copyWith(happy: val));
  }

  void setSuccess(bool val) {
    emit(state.copyWith(success: val));
  }

  void setHint(String? hint) {
    emit(state.copyWith(activeHint: () => hint));
  }

  void handleCorrect() {
    final nextCorrect = state.correctAnswers + 1;
    final nextStreak = state.streak + 1;
    final nextBest =
        nextStreak > state.bestStreak ? nextStreak : state.bestStreak;
    final nextConsecutiveCorrect = state.consecutiveCorrect + 1;

    final isIndependent =
        state.currentStage == LessonStage.interactiveMiniGame ||
            state.currentStage == LessonStage.challengeMode;

    emit(state.copyWith(
      correctAnswers: nextCorrect,
      streak: nextStreak,
      bestStreak: nextBest,
      consecutiveCorrect: nextConsecutiveCorrect,
      consecutiveMistakes: 0,
      happy: true,
      independentCorrectAnswers: isIndependent
          ? state.independentCorrectAnswers + 1
          : state.independentCorrectAnswers,
      independentAttempts: isIndependent
          ? state.independentAttempts + 1
          : state.independentAttempts,
    ));

    _adjustDifficultyAdaptively();

    // Guided Practice is single question, Mini-Game requires 3 correct, Challenge requires 5 correct
    if (state.currentStage == LessonStage.interactiveMiniGame &&
        state.correctAnswers >= 3) {
      progressToNextStage();
    } else if (state.currentStage == LessonStage.challengeMode &&
        state.correctAnswers >= 5) {
      progressToNextStage();
    }

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!isClosed) {
        emit(state.copyWith(happy: false));
      }
    });
  }

  void handleWrong() {
    final nextConsecutiveMistakes = state.consecutiveMistakes + 1;
    final isIndependent =
        state.currentStage == LessonStage.interactiveMiniGame ||
            state.currentStage == LessonStage.challengeMode;

    emit(state.copyWith(
      streak: 0,
      consecutiveMistakes: nextConsecutiveMistakes,
      consecutiveCorrect: 0,
      mistakes: state.mistakes + 1,
      independentAttempts: isIndependent
          ? state.independentAttempts + 1
          : state.independentAttempts,
    ));

    _adjustDifficultyAdaptively();
  }

  void _adjustDifficultyAdaptively() {
    if (state.consecutiveCorrect >= 3) {
      if (state.difficulty == AdaptiveDifficulty.easy) {
        emit(state.copyWith(
          difficulty: AdaptiveDifficulty.medium,
          consecutiveCorrect: 0,
        ));
        _triggerVoicePrompt(
            "Incredible progress! Advancing to Medium difficulty.");
      } else if (state.difficulty == AdaptiveDifficulty.medium) {
        emit(state.copyWith(
          difficulty: AdaptiveDifficulty.hard,
          consecutiveCorrect: 0,
        ));
        _triggerVoicePrompt("You are on fire! Scaling difficulty to Hard.");
      }
    }

    if (state.consecutiveMistakes >= 2) {
      if (state.difficulty == AdaptiveDifficulty.hard) {
        emit(state.copyWith(
          difficulty: AdaptiveDifficulty.medium,
          consecutiveMistakes: 0,
        ));
        _triggerVoicePrompt(
            "Taking a breather. Readjusting back to Medium difficulty.");
      } else if (state.difficulty == AdaptiveDifficulty.medium) {
        emit(state.copyWith(
          difficulty: AdaptiveDifficulty.easy,
          consecutiveMistakes: 0,
        ));
        _triggerVoicePrompt(
            "Let's review the basics. Readjusting back to Easy difficulty.");
      }
    }
  }

  void updateScore(int s) {
    emit(state.copyWith(score: s));
  }

  void updateStreak(int str) {
    final nextBest = str > state.bestStreak ? str : state.bestStreak;
    emit(state.copyWith(
      streak: str,
      bestStreak: nextBest,
    ));
  }

  void updateQuestion(LessonQuestion q) {
    emit(state.copyWith(currentQuestion: () => q));
  }

  void reset() {
    emit(LessonFlowState(
      currentStageIndex: 0,
      activeStages: _buildDataDrivenFlow(definition),
      difficulty: AdaptiveDifficulty.easy,
      score: 0,
      streak: 0,
      consecutiveCorrect: 0,
      consecutiveMistakes: 0,
      correctAnswers: 0,
      mistakes: 0,
      bestStreak: 0,
      happy: false,
      success: false,
    ));
  }
}
