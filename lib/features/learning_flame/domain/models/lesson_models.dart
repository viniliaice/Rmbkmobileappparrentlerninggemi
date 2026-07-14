import 'package:flutter/material.dart';

/// Enum representing the academic subject categories supported by the generic framework.
enum LessonSubject {
  math,
  english,
  science,
  reading,
  vocabulary,
}

extension LessonSubjectX on LessonSubject {
  String get nameString => switch (this) {
        LessonSubject.math => 'Math',
        LessonSubject.english => 'English',
        LessonSubject.science => 'Science',
        LessonSubject.reading => 'Reading',
        LessonSubject.vocabulary => 'Vocabulary',
      };

  IconData get icon => switch (this) {
        LessonSubject.math => Icons.calculate_rounded,
        LessonSubject.english => Icons.language_rounded,
        LessonSubject.science => Icons.science_rounded,
        LessonSubject.reading => Icons.menu_book_rounded,
        LessonSubject.vocabulary => Icons.translate_rounded,
      };
}

/// Enum representing the stages of the modular Learning Flow Engine.
enum LessonStage {
  introduction,
  welcomeCharacter,
  learningObjective,
  animatedExplanation,
  interactiveDemonstration,
  guidedPractice,
  interactiveMiniGame,
  challengeMode,
  successAnimation,
  rewards,
  summary,
}

/// Represents the level of complexity for adaptive lesson questions.
enum AdaptiveDifficulty {
  easy,
  medium,
  hard,
}

/// Gameplay modes for different interactive components inside FlameGame
enum GameplayMode {
  dragDrop,      // Drag numbers/objects into answer slot
  balloonPop,    // Pop floating balloons containing answers
  tapChallenge,  // Tap the correct objects/emojis
  matchingCards, // Memory matching pairs
  sequenceTrain, // Arrange numbers/items in sequence
}

/// Defines a specific pedagogical objective for the lesson.
class LessonObjective {
  final String id;
  final String description;

  const LessonObjective({
    required this.id,
    required this.description,
  });
}

/// Represents a distinct section within the overall learning flow.
class LessonSection {
  final String id;
  final String title;
  final String description;
  final LessonStage stage;

  const LessonSection({
    required this.id,
    required this.title,
    required this.description,
    required this.stage,
  });
}

/// Represents a specific activity that a student performs.
class LessonActivity {
  final String id;
  final String instruction;
  final List<LessonQuestion> questions;

  const LessonActivity({
    required this.id,
    required this.instruction,
    required this.questions,
  });
}

/// Holds information about questions parsed by the lesson game.
class LessonQuestion {
  final String id;
  final String prompt;
  final String correctAnswer;
  final List<String> choices;
  final String? hint;
  final String? audioNarrationAsset;
  final AdaptiveDifficulty difficulty;
  final GameplayMode gameplayMode;

  const LessonQuestion({
    required this.id,
    required this.prompt,
    required this.correctAnswer,
    required this.choices,
    this.hint,
    this.audioNarrationAsset,
    this.difficulty = AdaptiveDifficulty.easy,
    this.gameplayMode = GameplayMode.dragDrop,
  });
}

/// Model defining rewards earned during the lesson progression.
class LessonReward {
  final int xpEarned;
  final int stars; // 1 to 3 stars based on accuracy
  final int coins;
  final int comboStreakBonus;
  final bool isPerfectCompletion;

  const LessonReward({
    required this.xpEarned,
    required this.stars,
    required this.coins,
    required this.comboStreakBonus,
    required this.isPerfectCompletion,
  });
}

/// Live progress tracker throughout the active lesson session.
class LessonProgress {
  final String studentId;
  final String lessonId;
  int currentQuestionIndex;
  int totalQuestions;
  int correctAnswers;
  int mistakes;
  int currentStreak;
  int longestStreak;
  final DateTime startTime;
  DateTime? endTime;

  LessonProgress({
    required this.studentId,
    required this.lessonId,
    required this.totalQuestions,
    this.currentQuestionIndex = 0,
    this.correctAnswers = 0,
    this.mistakes = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    DateTime? startTime,
  }) : startTime = startTime ?? DateTime.now();

  double get completionPercentage {
    if (totalQuestions == 0) return 0.0;
    return (currentQuestionIndex / totalQuestions).clamp(0.0, 1.0);
  }

  double get accuracy {
    final attempts = correctAnswers + mistakes;
    if (attempts == 0) return 0.0;
    return correctAnswers / attempts;
  }

  Duration get duration {
    final end = endTime ?? DateTime.now();
    return end.difference(startTime);
  }
}

/// Configurable threshold values for interactive lesson completion to avoid scattered magic numbers.
class LessonCompletionRule {
  static const int requiredMiniGameCorrect = 3;
  static const int requiredChallengeCorrect = 5;
  static const double minChallengeAccuracy = 0.60;
  static const Set<LessonStage> mathMandatoryStages = {
    LessonStage.introduction,
    LessonStage.welcomeCharacter,
    LessonStage.learningObjective,
    LessonStage.animatedExplanation,
    LessonStage.interactiveDemonstration,
    LessonStage.guidedPractice,
    LessonStage.interactiveMiniGame,
    LessonStage.challengeMode,
    LessonStage.summary,
  };
  static const Set<LessonStage> englishMandatoryStages = {
    LessonStage.introduction,
    LessonStage.welcomeCharacter,
    LessonStage.learningObjective,
    LessonStage.guidedPractice,
    LessonStage.interactiveMiniGame,
    LessonStage.challengeMode,
    LessonStage.summary,
  };
}

/// Static historical record summarizing a completed lesson result.
class LessonResult {
  final String studentId;
  final String lessonId;
  final double completionPercentage;
  final double accuracy;
  final int score;
  final int stars;
  final int coins;
  final int durationSeconds;
  final int mistakes;
  final int bestStreak;
  final DateTime completedAt;
  final int correctAnswers;
  final int totalPresented;

  const LessonResult({
    required this.studentId,
    required this.lessonId,
    required this.completionPercentage,
    required this.accuracy,
    required this.score,
    required this.stars,
    required this.coins,
    required this.durationSeconds,
    required this.mistakes,
    required this.bestStreak,
    required this.completedAt,
    required this.correctAnswers,
    required this.totalPresented,
  });

  Map<String, dynamic> toMap() {
    return {
      'student_id': studentId,
      'lesson_id': lessonId,
      'completion_percentage': completionPercentage,
      'accuracy': accuracy,
      'score': score,
      'stars': stars,
      'coins': coins,
      'duration_seconds': durationSeconds,
      'mistakes': mistakes,
      'best_streak': bestStreak,
      'completed_at': completedAt.toIso8601String(),
      'correct_answers': correctAnswers,
      'total_presented': totalPresented,
    };
  }
}

/// Metadata configuration for the reusable modular interactive lesson.
class LessonDefinition {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final LessonSubject subject;
  final int difficultyRating; // 1-3 stars
  final int estimatedMinutes;
  final int defaultXpReward;
  final String badgeLabel;
  final Color themePrimaryColor;
  final Color themeSecondaryColor;
  final String idleLottieAsset;
  final String celebrateLottieAsset;
  final List<LessonObjective> objectives;
  final List<LessonSection> sections;
  final List<LessonActivity> activities;

  // Rich data-driven pedagogical explanation fields
  final String explanationTitle;
  final String explanationNarrative;
  final int explanationGroupASize;
  final int explanationGroupBSize;
  final String explanationItemEmoji;

  const LessonDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.subject,
    this.difficultyRating = 1,
    this.estimatedMinutes = 5,
    this.defaultXpReward = 50,
    this.badgeLabel = 'Lesson Hero',
    this.themePrimaryColor = const Color(0xFFFF6D00),
    this.themeSecondaryColor = const Color(0xFFFFAB40),
    this.idleLottieAsset = 'assets/lottie/math_buddy_idle.json',
    this.celebrateLottieAsset = 'assets/lottie/math_buddy_celebrate.json',
    this.objectives = const [],
    this.sections = const [],
    this.activities = const [],
    // Defaults for explanations
    this.explanationTitle = 'Let\'s Learn Together!',
    this.explanationNarrative = 'When we add things together, we join groups of objects and count them all!',
    this.explanationGroupASize = 2,
    this.explanationGroupBSize = 3,
    this.explanationItemEmoji = '🍎',
  });
}

/// Abstract pedagogical configuration interface for constructing adaptive interactive content.
abstract class LessonConfig {
  String get lessonType;
  LessonQuestion generateNextQuestion({
    required int currentScore,
    required int streak,
    required AdaptiveDifficulty difficulty,
  });
  bool isAnswerCorrect(LessonQuestion question, String chosenAnswer);
}
