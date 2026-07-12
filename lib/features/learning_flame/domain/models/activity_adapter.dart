import 'package:flutter/material.dart';
import '../../../../learning/models/topic.dart' as db;
import '../../../../learning/models/activity.dart' as db;
import 'lesson_models.dart';

/// Gameplay modes for different interactive components inside FlameGame
enum GameplayMode {
  dragDrop,      // Drag numbers/objects into answer slot
  balloonPop,    // Pop floating balloons containing answers
  tapChallenge,  // Tap the correct objects/emojis
  matchingCards, // Memory matching pairs
  sequenceTrain, // Arrange numbers/items in sequence
}

/// Themed skin visual configuration
class LessonSkin {
  final String backgroundTheme;
  final String draggableEmoji;
  final String targetEmoji;
  final Color primaryColor;
  final Color secondaryColor;

  const LessonSkin({
    required this.backgroundTheme,
    required this.draggableEmoji,
    required this.targetEmoji,
    required this.primaryColor,
    required this.secondaryColor,
  });
}

class LearningEngineAdapter {
  /// Maps a dynamic ActivityType and Subject to the best high-fidelity interactive GameplayMode.
  static GameplayMode getBestGameplayMode(db.ActivityType type, LessonSubject subject) {
    switch (type) {
      case db.ActivityType.multipleChoice:
        // Balloon pop is highly engaging for math multiple choice, English uses tap challenges
        return subject == LessonSubject.math ? GameplayMode.balloonPop : GameplayMode.tapChallenge;
      case db.ActivityType.fillBlank:
        return GameplayMode.dragDrop;
      case db.ActivityType.dragOrder:
      case db.ActivityType.numberLine:
        return GameplayMode.sequenceTrain;
      case db.ActivityType.tapCorrect:
        return GameplayMode.tapChallenge;
      case db.ActivityType.matchPairs:
        return GameplayMode.matchingCards;
    }
  }

  /// Resolves the optimal skin/assets based on Subject, Activity Type, and age (implied by grade)
  static LessonSkin resolveLessonSkin({
    required LessonSubject subject,
    required db.ActivityType type,
    required int difficulty,
  }) {
    if (subject == LessonSubject.math) {
      // Math themes: Apples, Stars, Blocks, Baskets
      final draggable = difficulty == 1 ? '🍎' : (difficulty == 2 ? '⭐' : '🧱');
      final target = '🧺';
      return LessonSkin(
        backgroundTheme: 'math_forest',
        draggableEmoji: draggable,
        targetEmoji: target,
        primaryColor: const Color(0xFFFF6D00),
        secondaryColor: const Color(0xFFFFB74D),
      );
    } else if (subject == LessonSubject.english) {
      // English/Reading themes: Letters, Picture Tiles, Word Builders
      final draggable = difficulty == 1 ? '🔤' : (difficulty == 2 ? '🧸' : '🐶');
      final target = '📥';
      return LessonSkin(
        backgroundTheme: 'english_city',
        draggableEmoji: draggable,
        targetEmoji: target,
        primaryColor: const Color(0xFF5B7CFF),
        secondaryColor: const Color(0xFF9E9DFF),
      );
    } else {
      // Science/Vocabulary/Fallbacks
      return LessonSkin(
        backgroundTheme: 'mystery_island',
        draggableEmoji: '🦖',
        targetEmoji: '🌋',
        primaryColor: const Color(0xFF4CAF50),
        secondaryColor: const Color(0xFF81C784),
      );
    }
  }

  /// Adapt the standard database curriculum model to the premium interactive LessonDefinition
  static LessonDefinition adaptLessonToDefinition(
    db.LearningLesson lesson,
    Color themeColor,
    db.Subject dbSubject,
  ) {
    final subject = dbSubject == db.Subject.mathematics ? LessonSubject.math : LessonSubject.english;

    final objectives = [
      LessonObjective(id: '${lesson.id}_obj', description: lesson.objective),
    ];

    // Determine visual emojis for animations
    final defaultSkin = resolveLessonSkin(
      subject: subject,
      type: lesson.activities.isNotEmpty ? lesson.activities.first.type : db.ActivityType.multipleChoice,
      difficulty: lesson.activities.isNotEmpty ? lesson.activities.first.difficulty : 1,
    );

    final adaptedActivities = lesson.activities.map((act) {
      return LessonActivity(
        id: act.id,
        instruction: act.question,
        questions: [
          LessonQuestion(
            id: act.id,
            prompt: act.question,
            correctAnswer: act.correctAnswer,
            choices: act.options,
            hint: act.hint,
            difficulty: act.difficulty == 3
                ? AdaptiveDifficulty.hard
                : act.difficulty == 2
                    ? AdaptiveDifficulty.medium
                    : AdaptiveDifficulty.easy,
          )
        ],
      );
    }).toList();

    return LessonDefinition(
      id: lesson.id,
      title: lesson.title,
      subtitle: lesson.objective,
      description: lesson.explanation,
      subject: subject,
      difficultyRating: lesson.activities.isNotEmpty ? lesson.activities.first.difficulty : 1,
      estimatedMinutes: 6,
      defaultXpReward: lesson.xpReward,
      badgeLabel: lesson.badgeName.isNotEmpty ? lesson.badgeName : 'Lesson Champion',
      themePrimaryColor: themeColor,
      themeSecondaryColor: themeColor.withValues(alpha: 0.6),
      idleLottieAsset: 'assets/lottie/math_buddy_idle.json',
      celebrateLottieAsset: 'assets/lottie/math_buddy_celebrate.json',
      objectives: objectives,
      activities: adaptedActivities,
      explanationTitle: "Let's Discover!",
      explanationNarrative: lesson.explanation,
      explanationGroupASize: 3,
      explanationGroupBSize: 2,
      explanationItemEmoji: defaultSkin.draggableEmoji,
    );
  }
}

/// Generic pedagogical LessonConfig adapter feeding database activities into the Flame Learning Engine.
class GenericActivityLessonConfig implements LessonConfig {
  final db.LearningLesson lesson;
  final db.Subject dbSubject;

  GenericActivityLessonConfig({
    required this.lesson,
    required this.dbSubject,
  });

  @override
  String get lessonType => dbSubject == db.Subject.mathematics ? 'mathematics' : 'english';

  @override
  LessonQuestion generateNextQuestion({
    required int currentScore,
    required int streak,
    required AdaptiveDifficulty difficulty,
  }) {
    final targetDiff = difficulty == AdaptiveDifficulty.hard
        ? 3
        : difficulty == AdaptiveDifficulty.medium
            ? 2
            : 1;

    // Filter activities by adaptive difficulty if any exist
    var filtered = lesson.activities.where((act) => act.difficulty == targetDiff).toList();
    if (filtered.isEmpty) {
      filtered = lesson.activities; // fallback to all if none match difficulty exactly
    }

    if (filtered.isEmpty) {
      // Complete safety fallback
      return const LessonQuestion(
        id: 'fallback_q',
        prompt: '1 + 1 = ?',
        correctAnswer: '2',
        choices: ['1', '2', '3', '4'],
        hint: 'Count one more after one.',
        difficulty: AdaptiveDifficulty.easy,
      );
    }

    // Sequentially or pseudo-randomly pick based on score
    final index = (currentScore ~/ 10) % filtered.length;
    final act = filtered[index];

    return LessonQuestion(
      id: act.id,
      prompt: act.question,
      correctAnswer: act.correctAnswer,
      choices: List<String>.from(act.options)..shuffle(),
      hint: act.hint,
      difficulty: difficulty,
    );
  }

  @override
  bool isAnswerCorrect(LessonQuestion question, String chosenAnswer) {
    return question.correctAnswer.trim().toLowerCase() == chosenAnswer.trim().toLowerCase();
  }
}
