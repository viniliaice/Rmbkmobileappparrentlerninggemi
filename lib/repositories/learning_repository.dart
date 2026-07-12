import 'package:flutter/foundation.dart';
import '../learning/models/topic.dart';
import '../learning/models/progress.dart';
import '../learning/data/content.dart';
import '../services/supabase_service.dart';
import '../cache/hive_cache.dart';
import '../utils/connectivity_manager.dart';

/// Abstract repository for learning content with comprehensive curriculum.
abstract class LearningRepository {
  /// Loads all math topics.
  Future<List<LearningTopic>> getMathTopics();

  /// Loads all english topics.
  Future<List<LearningTopic>> getEnglishTopics();

  /// Loads topics for a specific subject, optionally filtered by Grade (1-6).
  Future<List<LearningTopic>> getTopicsForSubject(bool isMath, {int? grade});

  /// Finds a lesson by ID across all subjects.
  Future<LearningLesson?> findLesson(String lessonId);

  /// Saves lesson progress for a student locally and attempts background sync.
  Future<void> saveProgress(String studentId, LessonProgress progress);

  /// Loads lesson progress for a student.
  Future<List<LessonProgress>> loadProgress(String studentId);

  /// Retries syncing any pending progress that failed during offline mode.
  Future<void> syncPendingProgress();

  /// Clears the in-memory cache.
  void clearCache();
}

class LearningRepositoryImpl implements LearningRepository {
  final SupabaseService _supabase;
  final HiveCache _cache;
  final ConnectivityManager _connectivity;

  List<LearningTopic>? _mathCache;
  List<LearningTopic>? _englishCache;

  LearningRepositoryImpl({
    required SupabaseService supabaseService,
    required HiveCache cache,
    required ConnectivityManager connectivity,
  })  : _supabase = supabaseService,
        _cache = cache,
        _connectivity = connectivity;

  /// Map defining which topic IDs belong to which specific Grade (Grades 1-6)
  /// to enforce grade-based access control.
  final Map<int, List<String>> _mathGradeMapping = {
    1: ['counting', 'number_recognition', 'patterns'],
    2: ['addition', 'subtraction', 'place_value'],
    3: ['multiplication', 'division'],
    4: ['fractions', 'decimals'],
    5: ['time', 'money'],
    6: ['measurement', 'geometry', 'word_problems'],
  };

  final Map<int, List<String>> _englishGradeMapping = {
    1: ['alphabet', 'phonics'],
    2: ['vocabulary', 'punctuation'],
    3: ['spelling', 'grammar'],
    4: ['reading', 'listening'],
    5: ['sentence_building', 'comprehension'],
    6: ['speaking', 'storytelling', 'creative_writing'],
  };

  @override
  Future<List<LearningTopic>> getMathTopics() async {
    if (_mathCache != null) return _mathCache!;
    _mathCache = LearningContent.mathematics;
    return _mathCache!;
  }

  @override
  Future<List<LearningTopic>> getEnglishTopics() async {
    if (_englishCache != null) return _englishCache!;
    _englishCache = LearningContent.english;
    return _englishCache!;
  }

  @override
  Future<List<LearningTopic>> getTopicsForSubject(bool isMath,
      {int? grade}) async {
    final List<LearningTopic> allTopics =
        isMath ? await getMathTopics() : await getEnglishTopics();
    if (grade == null) return allTopics;

    final allowedIds =
        isMath ? _mathGradeMapping[grade] : _englishGradeMapping[grade];
    if (allowedIds == null) return [];

    return allTopics.where((topic) => allowedIds.contains(topic.id)).toList();
  }

  @override
  Future<LearningLesson?> findLesson(String lessonId) async {
    final math = await getMathTopics();
    for (final topic in math) {
      for (final lesson in topic.lessons) {
        if (lesson.id == lessonId) return lesson;
      }
    }
    final english = await getEnglishTopics();
    for (final topic in english) {
      for (final lesson in topic.lessons) {
        if (lesson.id == lessonId) return lesson;
      }
    }
    return null;
  }

  @override
  Future<void> saveProgress(String studentId, LessonProgress progress) async {
    // 1. Update cache map
    final mapKey = 'progress_map_$studentId';
    final cachedMap = _cache.get(mapKey) as Map<String, dynamic>? ?? {};
    cachedMap[progress.lessonId] = progress.toJson();
    await _cache.put(mapKey, cachedMap, ttl: const Duration(days: 30));

    // 2. Sync / Queue
    final isOnline = await _connectivity.checkNow();
    if (isOnline) {
      try {
        await _supabase.saveLessonProgress(
          studentId: studentId,
          lessonId: progress.lessonId,
          completed: progress.completed,
          xpEarned: progress.xpEarned,
          totalAttempts: progress.totalAttempts,
          correctCount: progress.correctCount,
          totalActivities: progress.totalActivities,
          timeSpentSeconds: progress.timeSpentInSeconds,
          completedAt: progress.completedAt,
        );
      } catch (e) {
        debugPrint('Error saving progress to Supabase: $e');
        await _queuePendingSync(studentId, progress);
      }
    } else {
      await _queuePendingSync(studentId, progress);
    }
  }

  @override
  Future<List<LessonProgress>> loadProgress(String studentId) async {
    final mapKey = 'progress_map_$studentId';
    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cachedMap = _cache.get(mapKey) as Map<String, dynamic>?;
      if (cachedMap != null) {
        return cachedMap.values
            .map((e) => LessonProgress.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    }

    try {
      final rows = await _supabase.getLessonProgress(studentId);
      final list = rows.map((row) {
        return LessonProgress(
          lessonId: row['lesson_id'] as String,
          completed: row['completed'] as bool? ?? false,
          xpEarned: row['xp_earned'] as int? ?? 0,
          totalAttempts: row['total_attempts'] as int? ?? 0,
          correctCount: row['correct_count'] as int? ?? 0,
          totalActivities: row['total_activities'] as int? ?? 0,
          timeSpentInSeconds: row['time_spent_seconds'] as int? ?? 0,
          completedAt: row['completed_at'] != null
              ? DateTime.tryParse(row['completed_at'] as String)
              : null,
          lastAttemptedAt: row['completed_at'] != null
              ? DateTime.tryParse(row['completed_at'] as String)
              : null,
        );
      }).toList();

      final progressMap = {for (var p in list) p.lessonId: p.toJson()};
      await _cache.put(mapKey, progressMap, ttl: const Duration(days: 30));
      return list;
    } catch (e) {
      debugPrint('Error loading progress from Supabase: $e');
      final cachedMap = _cache.get(mapKey) as Map<String, dynamic>?;
      if (cachedMap != null) {
        return cachedMap.values
            .map((e) => LessonProgress.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    }
  }

  @override
  Future<void> syncPendingProgress() async {
    final key = 'pending_progress_syncs';
    final isOnline = await _connectivity.checkNow();
    if (!isOnline) return;

    final existing = _cache.get(key) as List<dynamic>?;
    if (existing == null || existing.isEmpty) return;

    final failed = <dynamic>[];
    for (final item in existing) {
      final map = item as Map<String, dynamic>;
      final studentId = map['studentId'] as String;
      final progress =
          LessonProgress.fromJson(map['progress'] as Map<String, dynamic>);
      try {
        await _supabase.saveLessonProgress(
          studentId: studentId,
          lessonId: progress.lessonId,
          completed: progress.completed,
          xpEarned: progress.xpEarned,
          totalAttempts: progress.totalAttempts,
          correctCount: progress.correctCount,
          totalActivities: progress.totalActivities,
          timeSpentSeconds: progress.timeSpentInSeconds,
          completedAt: progress.completedAt,
        );
      } catch (e) {
        debugPrint('Failed to sync item: $e');
        failed.add(item);
      }
    }

    if (failed.isEmpty) {
      await _cache.invalidate(key);
    } else {
      await _cache.put(key, failed, ttl: const Duration(days: 365));
    }
  }

  Future<void> _queuePendingSync(
      String studentId, LessonProgress progress) async {
    final key = 'pending_progress_syncs';
    final existing = _cache.get(key) as List<dynamic>? ?? [];
    final item = {
      'studentId': studentId,
      'progress': progress.toJson(),
    };
    final updated = List<dynamic>.from(existing)..add(item);
    await _cache.put(key, updated, ttl: const Duration(days: 365));
  }

  @override
  void clearCache() {
    _mathCache = null;
    _englishCache = null;
  }
}
