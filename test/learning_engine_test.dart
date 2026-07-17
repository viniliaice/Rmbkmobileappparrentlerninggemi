import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mbk_parent_portal/cache/hive_cache.dart';
import 'package:mbk_parent_portal/utils/connectivity_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mbk_parent_portal/learning/provider.dart';
import 'package:mbk_parent_portal/features/learning_flame/domain/models/activity_adapter.dart';
import 'package:mbk_parent_portal/features/learning_flame/domain/models/lesson_models.dart';
import 'package:mbk_parent_portal/learning/models/topic.dart' as db;
import 'package:mbk_parent_portal/learning/models/activity.dart' as db;
import 'package:mbk_parent_portal/learning/models/lesson.dart' as db;
import 'package:mbk_parent_portal/repositories/learning_repository.dart';

void main() {
  group('LearningEngineAdapter Unit Tests', () {
    test('getBestGameplayMode maps multipleChoice to balloonPop for Math', () {
      final mode = LearningEngineAdapter.getBestGameplayMode(
        db.ActivityType.multipleChoice,
        LessonSubject.math,
      );
      expect(mode, GameplayMode.balloonPop);
    });

    test('getBestGameplayMode maps multipleChoice to tapChallenge for English', () {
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

    test('adaptLessonToDefinition converts English db LearningLesson correctly', () {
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

  group('Student Scoping, Achievements and XP Loop Hole Tests', () {
    late _MockLearningRepository mockRepo;
    late _MockHiveCache mockCache;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      await GetIt.instance.reset();
      mockRepo = _MockLearningRepository();
      mockCache = _MockHiveCache();
      GetIt.instance.registerSingleton<HiveCache>(mockCache);
      GetIt.instance.registerSingleton<ConnectivityManager>(ConnectivityManager());
    });

    tearDown(() {
      GetIt.instance.reset();
    });

    test('completeLesson handles student isolation and XP loop hole correctly', () async {
      final provider = LearningProvider(learningRepository: mockRepo);
      await provider.loadProgress();

      // Complete lesson 1 for Student A
      await provider.completeLesson('student_a', 'lesson_1', 3, 5);
      expect(provider.getXp('student_a'), 50); // initial completion awards XP
      expect(provider.getStreak('student_a'), 1);
      expect(provider.getUnlockedCount('student_a'), 1);

      // Complete lesson 1 for Student B
      await provider.completeLesson('student_b', 'lesson_1', 3, 5);
      expect(provider.getXp('student_b'), 50); // initial completion awards XP
      expect(provider.getStreak('student_b'), 1);
      expect(provider.getUnlockedCount('student_b'), 1);

      // Verify Student A progress remains isolated
      expect(provider.getUnlockedCount('student_a'), 1);

      // Complete lesson 1 AGAIN for Student A
      await provider.completeLesson('student_a', 'lesson_1', 3, 5);
      expect(provider.getXp('student_a'), 50); // repeating lesson does NOT award XP again!
    });
  });
}

class _MockHiveCache extends HiveCache {
  final Map<String, dynamic> _data = {};

  @override
  Future<void> initialize() async {}

  @override
  Future<void> put(String key, dynamic data, {Duration ttl = const Duration(hours: 24)}) async {
    _data[key] = data;
  }

  @override
  dynamic get(String key) => _data[key];
}

class _MockLearningRepository implements LearningRepository {
  @override
  Future<db.LearningLesson?> findLesson(String lessonId) async {
    return const db.LearningLesson(
      id: 'lesson_1',
      title: 'Counting 1',
      objective: 'Count objects',
      explanation: 'Count up to five',
      activities: [],
      xpReward: 50,
    );
  }

  @override
  void clearCache() {}

  @override
  Future<List<db.LearningTopic>> getEnglishTopics() async => [];

  @override
  Future<List<db.LearningTopic>> getMathTopics() async => [];

  @override
  Future<List<db.LearningTopic>> getTopicsForSubject(bool isMath, {int? grade}) async => [];
}
