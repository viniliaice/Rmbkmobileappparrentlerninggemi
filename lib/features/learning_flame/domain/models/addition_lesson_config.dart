import 'dart:math' as math;
import 'lesson_models.dart';

/// Config implementation for an Addition Lesson.
class AdditionLessonConfig implements LessonConfig {
  @override
  String get lessonType => 'addition';

  @override
  LessonQuestion generateNextQuestion({required int currentScore, required int streak}) {
    final rnd = math.Random();
    // Dynamically increase difficulty slightly based on current streak
    final maxNum = (10 + (streak ~/ 3) * 5).clamp(10, 30);
    final a = 1 + rnd.nextInt(maxNum - 1);
    final b = 1 + rnd.nextInt(maxNum - a);
    final sum = a + b;

    final choices = <String>{sum.toString()};
    while (choices.length < 4) {
      final offset = -3 + rnd.nextInt(7);
      final wrongChoice = (sum + offset).clamp(2, 60);
      choices.add(wrongChoice.toString());
    }

    final shuffledChoices = choices.toList()..shuffle(rnd);

    return LessonQuestion(
      id: 'add_${a}_$b',
      prompt: '$a + $b = ?',
      correctAnswer: sum.toString(),
      choices: shuffledChoices,
      hint: 'Try counting up from $a by $b units.',
    );
  }

  @override
  bool isAnswerCorrect(LessonQuestion question, String chosenAnswer) {
    return question.correctAnswer == chosenAnswer;
  }
}

/// Config implementation for a Subtraction Lesson to demonstrate reusability.
class SubtractionLessonConfig implements LessonConfig {
  @override
  String get lessonType => 'subtraction';

  @override
  LessonQuestion generateNextQuestion({required int currentScore, required int streak}) {
    final rnd = math.Random();
    final maxNum = (10 + (streak ~/ 3) * 5).clamp(10, 30);
    final a = 5 + rnd.nextInt(maxNum - 4);
    final b = 1 + rnd.nextInt(a - 1);
    final diff = a - b;

    final choices = <String>{diff.toString()};
    while (choices.length < 4) {
      final offset = -3 + rnd.nextInt(7);
      final wrongChoice = (diff + offset).clamp(1, 60);
      choices.add(wrongChoice.toString());
    }

    final shuffledChoices = choices.toList()..shuffle(rnd);

    return LessonQuestion(
      id: 'sub_${a}_$b',
      prompt: '$a - $b = ?',
      correctAnswer: diff.toString(),
      choices: shuffledChoices,
      hint: 'Take away $b from $a. What is left?',
    );
  }

  @override
  bool isAnswerCorrect(LessonQuestion question, String chosenAnswer) {
    return question.correctAnswer == chosenAnswer;
  }
}
