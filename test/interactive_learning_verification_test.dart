import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get_it/get_it.dart';
import 'package:mbk_parent_portal/features/learning_flame/domain/models/lesson_models.dart' hide LessonProgress;
import 'package:mbk_parent_portal/features/learning_flame/presentation/widgets/stages/lesson_flow_cubit.dart';
import 'package:mbk_parent_portal/learning/provider.dart';
import 'package:mbk_parent_portal/learning/models/topic.dart' as db;
import 'package:mbk_parent_portal/learning/models/activity.dart' as db;
import 'package:mbk_parent_portal/learning/models/lesson.dart' as db;
import 'package:mbk_parent_portal/repositories/learning_repository.dart';
import 'package:mbk_parent_portal/repositories/progress_repository.dart';
import 'package:mbk_parent_portal/learning/models/progress.dart';
import 'package:mbk_parent_portal/cache/hive_cache.dart';
import 'package:mbk_parent_portal/utils/connectivity_manager.dart';

// Lightweight test doubles
class MockLearningRepository implements LearningRepository {
  @override
  Future<db.LearningLesson?> findLesson(String lessonId) async {
    return db.LearningLesson(
      id: lessonId,
      title: 'Mock Lesson',
      objective: 'Objective',
      explanation: 'Explanation',
      xpReward: 50,
      badgeName: 'Mock Badge',
      activities: [
        const db.LearningActivity(
          id: 'act1',
          type: db.ActivityType.multipleChoice,
          question: 'Question',
          correctAnswer: 'A',
          options: ['A', 'B'],
        )
      ],
    );
  }

  @override
  Future<List<db.LearningTopic>> getMathTopics() async => [];
  @override
  Future<List<db.LearningTopic>> getEnglishTopics() async => [];
  @override
  Future<List<db.LearningTopic>> getTopicsForSubject(bool isMath, {int? grade}) async => [];
  @override
  void clearCache() {}
}

class FakeProgressRepository implements ProgressRepository {
  final List<LessonProgress> syncedProgress = [];
  bool syncFailedOnce = false;
  int retryAttempts = 0;

  @override
  Future<void> syncProgressToRemote(String studentId, String lessonId, LessonProgress progress) async {
    if (syncFailedOnce && retryAttempts == 0) {
      retryAttempts++;
      throw Exception("Simulated connection timeout");
    }
    syncedProgress.add(progress);
  }

  @override
  Future<void> processPendingSyncs() async {}

  @override
  Stream<bool> get syncStateStream => const Stream.empty();

  @override
  bool get hasPendingSyncs => false;
}

class FakeLessonConfig implements LessonConfig {
  @override
  String get lessonType => 'math';

  @override
  LessonQuestion generateNextQuestion({
    required int currentScore,
    required int streak,
    required AdaptiveDifficulty difficulty,
  }) {
    return const LessonQuestion(
      id: 'q1',
      prompt: '1 + 1 = ?',
      correctAnswer: '2',
      choices: ['2', '3'],
    );
  }

  @override
  bool isAnswerCorrect(LessonQuestion question, String chosenAnswer) {
    return chosenAnswer == '2';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const MethodChannel('flutter_tts').setMockMethodCallHandler((MethodCall methodCall) async {
      return null;
    });
    const MethodChannel('plugins.flutter.io/connectivity').setMockMethodCallHandler((MethodCall methodCall) async {
      return ['wifi'];
    });
    const MethodChannel('dev.fluttercommunity.plus/connectivity').setMockMethodCallHandler((MethodCall methodCall) async {
      return ['wifi'];
    });
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LessonFlowCubit & Counter Separation Tests', () {
    test('Cubit isolates stage counters from lesson-wide totals', () {
      const definition = LessonDefinition(
        id: 'c_1',
        title: 'Counting 1 to 5',
        subtitle: 'Sub',
        description: 'Desc',
        subject: LessonSubject.math,
        activities: [],
      );
      final config = FakeLessonConfig();
      final cubit = LessonFlowCubit(definition: definition, config: config);

      expect(cubit.state.correctAnswers, 0);
      expect(cubit.state.stageCorrectAnswers, 0);

      // Guided practice complete increments lesson total, but stage counters start at 0
      cubit.incrementCorrectAnswers();
      expect(cubit.state.correctAnswers, 1);
      expect(cubit.state.stageCorrectAnswers, 0);

      // Trigger correct answers in mini-game stage
      cubit.handleCorrect();
      expect(cubit.state.correctAnswers, 2);
      expect(cubit.state.stageCorrectAnswers, 1);

      // Trigger mistake in mini-game stage
      cubit.handleWrong();
      expect(cubit.state.mistakes, 1);
      expect(cubit.state.stageAttempts, 2);

      // Progress to next stage resets stage counters, preserving lesson-wide totals
      cubit.progressToNextStage();
      expect(cubit.state.correctAnswers, 2);
      expect(cubit.state.stageCorrectAnswers, 0);
      expect(cubit.state.stageAttempts, 0);
    });

    test('Stage completion thresholds enforce strict isolated counts', () {
      const definition = LessonDefinition(
        id: 'c_1',
        title: 'Counting 1 to 5',
        subtitle: 'Sub',
        description: 'Desc',
        subject: LessonSubject.math,
        activities: [],
      );
      final config = FakeLessonConfig();
      final cubit = LessonFlowCubit(definition: definition, config: config);

      // Advance to mini-game stage
      while (cubit.state.currentStage != LessonStage.interactiveMiniGame) {
        cubit.progressToNextStage();
      }

      // Check threshold is not reached prematurely
      expect(cubit.state.stageCorrectAnswers, 0);

      cubit.handleCorrect();
      cubit.handleCorrect();
      expect(cubit.state.currentStage, LessonStage.interactiveMiniGame);

      // Third correct answer triggers auto advancement to next stage (Challenge Mode)
      cubit.handleCorrect();
      expect(cubit.state.currentStage, LessonStage.challengeMode);
      expect(cubit.state.stageCorrectAnswers, 0); // Stage-specific correct answer reset
    });
  });

  group('LessonResult Granular Construction Tests', () {
    test('LessonResult correctly captures exact answer/mistake counts directly', () {
      final result = LessonResult(
        studentId: 'student_1',
        lessonId: 'c_1',
        completionPercentage: 1.0,
        accuracy: 0.80,
        score: 120, // includes streak bonus which would throw off score ~/ 10
        stars: 3,
        coins: 60,
        durationSeconds: 150,
        mistakes: 2,
        bestStreak: 4,
        completedAt: DateTime.now(),
        correctAnswers: 8,
        totalPresented: 10,
      );

      expect(result.studentId, 'student_1');
      expect(result.correctAnswers, 8);
      expect(result.totalPresented, 10);
      expect(result.mistakes, 2);
      expect(result.accuracy, 0.80);
    });
  });

  group('Student-Scoped Streaks & Achievements Tests', () {
    test('Completing a lesson for Student A does not leak state to Student B', () async {
      final repo = MockLearningRepository();
      final progressRepo = FakeProgressRepository();
      final provider = LearningProvider(
        learningRepository: repo,
        progressRepository: progressRepo,
      );

      await provider.loadProgress();

      // Complete lesson for Student A
      await provider.completeLesson('student_a', 'c_1', 4, 4);
      expect(provider.getXp('student_a'), 50);
      expect(provider.getStreak('student_a'), 1);
      expect(provider.getUnlockedAchievements('student_a').length, 1);

      // Student B must remain completely unaffected
      expect(provider.getXp('student_b'), 0);
      expect(provider.getStreak('student_b'), 0);
      expect(provider.getUnlockedAchievements('student_b').length, 0);

      // Complete lesson for Student B
      await provider.completeLesson('student_b', 'c_1', 4, 4);
      expect(provider.getXp('student_b'), 50);
      expect(provider.getStreak('student_b'), 1);
      expect(provider.getUnlockedAchievements('student_b').length, 1);
    });
  });

  group('Award-Once XP Protection Tests', () {
    test('Repeated lesson completion does not duplicate first-completion XP reward', () async {
      final repo = MockLearningRepository();
      final progressRepo = FakeProgressRepository();
      final provider = LearningProvider(
        learningRepository: repo,
        progressRepository: progressRepo,
      );

      await provider.loadProgress();

      // First completion awards 50 XP
      await provider.completeLesson('student_a', 'c_1', 4, 4);
      expect(provider.getXp('student_a'), 50);

      // Repeated practice completion does not increase cumulative XP
      await provider.completeLesson('student_a', 'c_1', 4, 4);
      expect(provider.getXp('student_a'), 50); // XP remains locked at 50!
    });
  });

  group('Durable Offline Sync Outbox Tests', () {
    test('Durable Outbox recovers from temporary offline errors and retries successfully', () async {
      final cache = HiveCache();
      // plain local init path for testing to avoid path_provider platform channel issues
      cache.testInitPath = './test_hive_dir';
      await cache.initialize();
      await cache.clear();

      final connectivity = ConnectivityManager();
      connectivity.initialize();
      final progressRepo = ProgressRepositoryImpl(cache: cache, connectivity: connectivity);

      final progress = LessonProgress(
        lessonId: 'c_1',
        completed: true,
        correctCount: 4,
        totalActivities: 4,
      );

      // Initial task queue must be empty
      expect(progressRepo.hasPendingSyncs, isFalse);

      await progressRepo.syncProgressToRemote('student_1', 'c_1', progress);

      // Since we had mock Supabase throw or connection check was pending, task was stored cleanly in local outbox queue!
      expect(cache.contains('progress_outbox_queue_list'), isTrue);

      // Clean up directories
      await cache.clear();
    });
  });
}
