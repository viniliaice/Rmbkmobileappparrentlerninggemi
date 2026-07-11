import 'package:flutter/material.dart';

/// Represents a single question within a lesson game.
class LessonQuestion {
  final String id;
  final String prompt;
  final String correctAnswer;
  final List<String> choices;
  final String? hint;

  const LessonQuestion({
    required this.id,
    required this.prompt,
    required this.correctAnswer,
    required this.choices,
    this.hint,
  });
}

/// Holds static metadata for a generic interactive lesson.
class LessonDefinition {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final int difficulty;
  final int durationMinutes;
  final int xpReward;
  final String badgeLabel;
  final Color primaryColor;
  final Color secondaryColor;
  final String idleLottieAsset;
  final String celebrateLottieAsset;

  const LessonDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    this.difficulty = 1,
    this.durationMinutes = 5,
    this.xpReward = 50,
    this.badgeLabel = 'Lesson Hero',
    this.primaryColor = const Color(0xFFFF6D00),
    this.secondaryColor = const Color(0xFFFFAB40),
    this.idleLottieAsset = 'assets/lottie/math_buddy_idle.json',
    this.celebrateLottieAsset = 'assets/lottie/math_buddy_celebrate.json',
  });
}

/// Abstract contract for generating lesson questions and validating answers.
abstract class LessonConfig {
  String get lessonType;
  LessonQuestion generateNextQuestion({required int currentScore, required int streak});
  bool isAnswerCorrect(LessonQuestion question, String chosenAnswer);
}
