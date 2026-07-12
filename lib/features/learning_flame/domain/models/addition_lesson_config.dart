import 'dart:math' as math;
import 'lesson_models.dart';

/// Highly customizable configurations for Addition Lessons.
class AdditionLessonConfig implements LessonConfig {
  @override
  String get lessonType => 'addition';

  @override
  LessonQuestion generateNextQuestion({
    required int currentScore,
    required int streak,
    required AdaptiveDifficulty difficulty,
  }) {
    final rnd = math.Random();
    int minVal = 1;
    int maxVal = 10;

    switch (difficulty) {
      case AdaptiveDifficulty.easy:
        minVal = 1;
        maxVal = 10;
        break;
      case AdaptiveDifficulty.medium:
        minVal = 5;
        maxVal = 20;
        break;
      case AdaptiveDifficulty.hard:
        minVal = 10;
        maxVal = 40;
        break;
    }

    final a = minVal + rnd.nextInt(maxVal - minVal + 1);
    final b = minVal + rnd.nextInt(maxVal - minVal + 1);
    final sum = a + b;

    final choices = <String>{sum.toString()};
    while (choices.length < 4) {
      final offset = -4 + rnd.nextInt(9);
      final wrongChoice = (sum + offset).clamp(1, 100);
      choices.add(wrongChoice.toString());
    }

    final shuffledChoices = choices.toList()..shuffle(rnd);

    return LessonQuestion(
      id: 'add_${a}_$b',
      prompt: '$a + $b = ?',
      correctAnswer: sum.toString(),
      choices: shuffledChoices,
      hint: 'Count forward $b steps from $a.',
      difficulty: difficulty,
    );
  }

  @override
  bool isAnswerCorrect(LessonQuestion question, String chosenAnswer) {
    return question.correctAnswer == chosenAnswer;
  }
}

/// Customizable configurations for Subtraction Lessons.
class SubtractionLessonConfig implements LessonConfig {
  @override
  String get lessonType => 'subtraction';

  @override
  LessonQuestion generateNextQuestion({
    required int currentScore,
    required int streak,
    required AdaptiveDifficulty difficulty,
  }) {
    final rnd = math.Random();
    int maxVal = 10;

    switch (difficulty) {
      case AdaptiveDifficulty.easy:
        maxVal = 10;
        break;
      case AdaptiveDifficulty.medium:
        maxVal = 20;
        break;
      case AdaptiveDifficulty.hard:
        maxVal = 40;
        break;
    }

    final a = 5 + rnd.nextInt(maxVal - 4);
    final b = 1 + rnd.nextInt(a);
    final diff = a - b;

    final choices = <String>{diff.toString()};
    while (choices.length < 4) {
      final offset = -3 + rnd.nextInt(7);
      final wrongChoice = (diff + offset).clamp(0, 100);
      choices.add(wrongChoice.toString());
    }

    final shuffledChoices = choices.toList()..shuffle(rnd);

    return LessonQuestion(
      id: 'sub_${a}_$b',
      prompt: '$a - $b = ?',
      correctAnswer: diff.toString(),
      choices: shuffledChoices,
      hint: 'If you take $b away from $a, what remains?',
      difficulty: difficulty,
    );
  }

  @override
  bool isAnswerCorrect(LessonQuestion question, String chosenAnswer) {
    return question.correctAnswer == chosenAnswer;
  }
}
