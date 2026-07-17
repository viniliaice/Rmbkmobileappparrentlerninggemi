import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mbk_parent_portal/features/learning_flame/domain/models/activity_adapter.dart';
import 'package:mbk_parent_portal/features/learning_flame/domain/models/lesson_models.dart';
import 'package:mbk_parent_portal/learning/models/topic.dart' as db;
import 'package:mbk_parent_portal/learning/models/activity.dart' as db;
import 'package:mbk_parent_portal/learning/models/lesson.dart' as db;

void main() {
  group('LearningEngineAdapter Unit Tests', () {
    test('getBestGameplayMode maps multipleChoice to balloonPop for Math', () {
      final mode = LearningEngineAdapter.getBestGameplayMode(
        db.ActivityType.multipleChoice,
        LessonSubject.math,
      );
      expect(mode, GameplayMode.balloonPop);
    });

    test('getBestGameplayMode maps multipleChoice to tapChallenge for English',
        () {
      final mode = LearningEngineAdapter.getBestGameplayMode(
        db.ActivityType.multipleChoice,
        LessonSubject.english,
      );
      expect(mode, GameplayMode.tapChallenge);
    });

    test('resolveLessonSkin returns math skin with appropriate emojis', () {
      final skin = LearningEngineAdapter.resolveLessonSkin(
        subject: LessonSubject.math,
        type: db.ActivityType.fillBlank,
        lessonId: 'addition_adventure',
        difficulty: 1,
      );
      expect(skin.backgroundTheme, 'math_forest');
      expect(skin.draggableEmoji, '🍎');
      expect(skin.targetEmoji, '🧺');
    });

    test('adaptLessonToDefinition converts db LearningLesson correctly', () {
      const dbLesson = db.LearningLesson(
        id: 'test_lesson',
        title: 'Test Title',
        objective: 'Test Objective',
        explanation: 'Test Explanation',
        activities: [
          db.LearningActivity(
            id: 'act_1',
            type: db.ActivityType.fillBlank,
            question: 'What is 1+1?',
            correctAnswer: '2',
            options: ['1', '2', '3'],
            difficulty: 1,
          )
        ],
        xpReward: 100,
        badgeName: 'Test Badge',
      );

      final adapted = LearningEngineAdapter.adaptLessonToDefinition(
        dbLesson,
        Colors.blue,
        db.Subject.mathematics,
      );

      expect(adapted.id, 'test_lesson');
      expect(adapted.title, 'Test Title');
      expect(adapted.subtitle, 'Test Objective');
      expect(adapted.subject, LessonSubject.math);
      expect(adapted.defaultXpReward, 100);
      expect(adapted.badgeLabel, 'Test Badge');
      expect(adapted.activities.length, 1);
      expect(adapted.activities.first.id, 'act_1');
    });

    test('adaptLessonToDefinition converts English db LearningLesson correctly',
        () {
      const dbLesson = db.LearningLesson(
        id: 'test_english',
        title: 'Learn Alphabet',
        objective: 'Alphabet goal',
        explanation: 'Some letters',
        activities: [],
      );

      final adapted = LearningEngineAdapter.adaptLessonToDefinition(
        dbLesson,
        Colors.teal,
        db.Subject.english,
      );

      expect(adapted.subject, LessonSubject.english);
    });
  });

  group('GenericActivityLessonConfig Unit Tests', () {
    test('generateNextQuestion returns correct question data adaptively', () {
      const dbLesson = db.LearningLesson(
        id: 'test_lesson',
        title: 'Test Title',
        objective: 'Test Objective',
        explanation: 'Test Explanation',
        activities: [
          db.LearningActivity(
            id: 'act_easy',
            type: db.ActivityType.fillBlank,
            question: '1 + 1 = ?',
            correctAnswer: '2',
            options: ['1', '2', '3'],
            difficulty: 1,
          )
        ],
      );

      final config = GenericActivityLessonConfig(
        lesson: dbLesson,
        dbSubject: db.Subject.mathematics,
      );

      final question = config.generateNextQuestion(
        currentScore: 0,
        streak: 0,
        difficulty: AdaptiveDifficulty.easy,
      );

      expect(question.prompt, '1 + 1 = ?');
      expect(question.correctAnswer, '2');
      expect(question.choices, containsAll(['1', '2', '3']));
    });

    test('isAnswerCorrect returns true for exact and trimmed matches', () {
      const dbLesson = db.LearningLesson(
        id: 'test_lesson',
        title: 'Test Title',
        objective: 'Test Objective',
        explanation: 'Test Explanation',
        activities: [],
      );

      final config = GenericActivityLessonConfig(
        lesson: dbLesson,
        dbSubject: db.Subject.mathematics,
      );

      final question = const LessonQuestion(
        id: 'q1',
        prompt: 'test',
        correctAnswer: ' Apple ',
        choices: [],
      );

      expect(config.isAnswerCorrect(question, 'apple'), isTrue);
      expect(config.isAnswerCorrect(question, ' apple '), isTrue);
      expect(config.isAnswerCorrect(question, 'banana'), isFalse);
    });
  });
}
