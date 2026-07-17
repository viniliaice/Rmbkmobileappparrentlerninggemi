import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../repositories/learning_repository.dart';
import 'models/progress.dart';
import 'package:get_it/get_it.dart';
import '../utils/connectivity_manager.dart';
import '../cache/hive_cache.dart';
import 'models/achievement.dart';
import 'models/topic.dart';

class LearningProvider extends ChangeNotifier {
  static const _prefsKey = 'learning_progress';
  static const _xpKey = 'learning_xp';

  final LearningRepository _learningRepository;

  /// Constructor injection for testability.
  LearningProvider({required LearningRepository learningRepository})
      : _learningRepository = learningRepository {
    // Listen to connectivity changes to trigger automatic sync of persistent outbox
    try {
      GetIt.instance<ConnectivityManager>().onConnectivityChanged.listen((isOnline) {
        if (isOnline) {
          syncOutbox();
        }
      });
    } catch (e) {
      debugPrint('CONNECTIVITY_LISTENER_ERROR: $e');
    }
  }

  final Map<String, Map<String, LessonProgress>> _progressByStudent = {};
  final Map<String, int> _xpByStudent = {};
  final Map<String, Set<String>> _unlockedAchievementsByStudent = {};
  final Map<String, DateTime> _lastActiveDateByStudent = {};
  final Map<String, int> _streakByStudent = {};

  bool _loaded = false;
  Achievement? _lastUnlockedAchievement;

  // Lazy-loaded topic caches
  List<LearningTopic>? _mathTopics;
  List<LearningTopic>? _englishTopics;

  Map<String, Map<String, LessonProgress>> get progressByStudent =>
      _progressByStudent;
  Map<String, int> get xpByStudent => _xpByStudent;
  Set<String> get unlockedAchievements {
    if (_unlockedAchievementsByStudent.isNotEmpty) {
      return _unlockedAchievementsByStudent.values.first;
    }
    return {};
  }
  int get currentStreak {
    if (_streakByStudent.isNotEmpty) {
      return _streakByStudent.values.first;
    }
    return 0;
  }
  bool get loaded => _loaded;
  Achievement? get lastUnlockedAchievement => _lastUnlockedAchievement;

  Set<String> getUnlockedAchievements(String studentId) =>
      _unlockedAchievementsByStudent[studentId] ?? {};

  int getStreak(String studentId) => _streakByStudent[studentId] ?? 0;

  int getUnlockedCount(String studentId) =>
      getUnlockedAchievements(studentId).length;

  LessonProgress? getProgress(String studentId, String lessonId) =>
      _progressByStudent[studentId]?[lessonId];

  int getXp(String studentId) => _xpByStudent[studentId] ?? 0;

  bool isLessonCompleted(String studentId, String lessonId) =>
      _progressByStudent[studentId]?[lessonId]?.completed ?? false;

  bool isLessonUnlocked(String studentId, String lessonId,
      List<dynamic> topicLessons) {
    if (_progressByStudent[studentId] == null) return lessonId == topicLessons.first.id;
    for (int i = 0; i < topicLessons.length; i++) {
      if (topicLessons[i].id == lessonId) {
        if (i == 0) return true;
        return _progressByStudent[studentId]?[topicLessons[i - 1].id]?.completed ?? false;
      }
    }
    return false;
  }

  double getTopicProgress(String studentId, List<dynamic> topicLessons) {
    if (topicLessons.isEmpty) return 0;
    int completed = 0;
    for (final lesson in topicLessons) {
      if (_progressByStudent[studentId]?[lesson.id]?.completed ?? false) {
        completed++;
      }
    }
    return completed / topicLessons.length;
  }

  int get totalAchievements => achievements.length;
  int get unlockedCount {
    if (_unlockedAchievementsByStudent.isNotEmpty) {
      return _unlockedAchievementsByStudent.values.first.length;
    }
    return 0;
  }

  int getCompletedLessonsCount(String studentId) {
    if (_progressByStudent[studentId] == null) return 0;
    return _progressByStudent[studentId]!.values.where((p) => p.completed).length;
  }

  double getOverallAccuracy(String studentId) {
    if (_progressByStudent[studentId] == null) return 0;
    final lessons = _progressByStudent[studentId]!.values.where((p) => p.totalActivities > 0);
    if (lessons.isEmpty) return 0;
    final totalCorrect = lessons.fold<int>(0, (sum, p) => sum + p.correctCount);
    final total = lessons.fold<int>(0, (sum, p) => sum + p.totalActivities);
    if (total == 0) return 0;
    return totalCorrect / total;
  }

  Future<void> loadProgress() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final studentEntry in decoded.entries) {
          final studentId = studentEntry.key;
          final lessonsMap = studentEntry.value as Map<String, dynamic>;
          _progressByStudent[studentId] = {};
          for (final lessonEntry in lessonsMap.entries) {
            _progressByStudent[studentId]![lessonEntry.key] =
                LessonProgress.fromJson(
                    lessonEntry.value as Map<String, dynamic>);
          }
        }
      } catch (e, stackTrace) {
        debugPrint('LOAD_PROGRESS_ERROR: $e');
        debugPrint(stackTrace.toString());
        await prefs.remove(_prefsKey);
      }
    }
    final xpRaw = prefs.getString(_xpKey);
    if (xpRaw != null) {
      try {
        final decoded = jsonDecode(xpRaw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _xpByStudent[entry.key] = entry.value as int;
        }
      } catch (e, stackTrace) {
        debugPrint('LOAD_XP_ERROR: $e');
        debugPrint(stackTrace.toString());
        await prefs.remove(_xpKey);
      }
    }
    final keys = prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith('learning_achievements_')) {
        final studentId = key.substring('learning_achievements_'.length);
        final raw = prefs.getString(key);
        if (raw != null) {
          try {
            _unlockedAchievementsByStudent[studentId] =
                (jsonDecode(raw) as List<dynamic>).cast<String>().toSet();
          } catch (_) {}
        }
      } else if (key.startsWith('learning_streak_count_')) {
        final studentId = key.substring('learning_streak_count_'.length);
        _streakByStudent[studentId] = prefs.getInt(key) ?? 0;
      } else if (key.startsWith('learning_streak_day_')) {
        final studentId = key.substring('learning_streak_day_'.length);
        final val = prefs.getInt(key);
        if (val != null) {
          _lastActiveDateByStudent[studentId] =
              DateTime.fromMillisecondsSinceEpoch(val);
        }
      }
    }
    // Perform expiration checks for all loaded student streaks
    final now = DateTime.now();
    for (final entry in _lastActiveDateByStudent.entries) {
      final studentId = entry.key;
      final lastActive = entry.value;
      final diff = now.difference(lastActive).inDays;
      if (diff > 1) {
        _streakByStudent[studentId] = 0;
      }
    }
    _loaded = true;
    syncOutbox();
    notifyListeners();
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = <String, dynamic>{};
    for (final studentEntry in _progressByStudent.entries) {
      final lessonsMap = <String, dynamic>{};
      for (final lessonEntry in studentEntry.value.entries) {
        lessonsMap[lessonEntry.key] = lessonEntry.value.toJson();
      }
      encoded[studentEntry.key] = lessonsMap;
    }
    await prefs.setString(_prefsKey, jsonEncode(encoded));
    await prefs.setString(_xpKey, jsonEncode(_xpByStudent));
    for (final entry in _unlockedAchievementsByStudent.entries) {
      await prefs.setString('learning_achievements_${entry.key}',
          jsonEncode(entry.value.toList()));
    }
    for (final entry in _streakByStudent.entries) {
      await prefs.setInt('learning_streak_count_${entry.key}', entry.value);
    }
    for (final entry in _lastActiveDateByStudent.entries) {
      await prefs.setInt('learning_streak_day_${entry.key}',
          entry.value.millisecondsSinceEpoch);
    }
  }

  int getTotalTimeSpent(String studentId) {
    if (_progressByStudent[studentId] == null) return 0;
    return _progressByStudent[studentId]!.values
        .fold<int>(0, (sum, p) => sum + p.timeSpentInSeconds);
  }

  Future<void> syncOutbox() async {
    try {
      final connectivity = GetIt.instance<ConnectivityManager>();
      if (!connectivity.isOnline) return;

      final cache = GetIt.instance<HiveCache>();
      final List<dynamic>? rawOutbox = cache.get('pending_sync_outbox');
      if (rawOutbox == null || rawOutbox.isEmpty) return;

      final List<Map<String, dynamic>> outbox = List<Map<String, dynamic>>.from(
        rawOutbox.map((item) => Map<String, dynamic>.from(item as Map)),
      );

      final List<Map<String, dynamic>> remaining = [];

      for (final task in outbox) {
        try {
          final supabase = Supabase.instance.client;
          await supabase.from('student_lesson_progress').upsert(task);
        } catch (e) {
          debugPrint('RETRY_SYNC_FAILED_KEEPING_IN_OUTBOX: $e');
          remaining.add(task);
        }
      }

      await cache.put('pending_sync_outbox', remaining);
    } catch (e) {
      debugPrint('SYNC_OUTBOX_ERROR: $e');
    }
  }

  Future<Achievement?> completeLesson(
      String studentId, String lessonId, int correctCount, int totalActivities, {int timeSpentInSeconds = 0}) async {
    _progressByStudent.putIfAbsent(studentId, () => {});
    final existing = _progressByStudent[studentId]![lessonId];
    _xpByStudent.putIfAbsent(studentId, () => 0);

    final lesson = await _findLesson(lessonId);
    if (lesson == null) return null;

    final isFirstCompletion = existing == null || !existing.completed;
    final xpGained = isFirstCompletion ? lesson.xpReward : 0;
    _xpByStudent[studentId] = _xpByStudent[studentId]! + xpGained;

    final updatedProgress = LessonProgress(
      lessonId: lessonId,
      completed: true,
      xpEarned: (existing?.xpEarned ?? 0) + xpGained,
      totalAttempts: (existing?.totalAttempts ?? 0) + 1,
      correctCount: (existing?.correctCount ?? 0) + correctCount,
      totalActivities: (existing?.totalActivities ?? 0) + totalActivities,
      timeSpentInSeconds: (existing?.timeSpentInSeconds ?? 0) + timeSpentInSeconds,
      lastAttemptedAt: DateTime.now(),
      completedAt: DateTime.now(),
    );

    _progressByStudent[studentId]![lessonId] = updatedProgress;

    _updateStreak(studentId);
    _lastUnlockedAchievement = _checkNewAchievements(studentId);

    // Save locally first
    await _saveProgress();

    // Durable offline-first persistent Hive outbox queue integration
    final syncPayload = {
      'student_id': studentId,
      'lesson_id': lessonId,
      'completed': true,
      'xp_earned': updatedProgress.xpEarned,
      'total_attempts': updatedProgress.totalAttempts,
      'correct_count': updatedProgress.correctCount,
      'total_activities': updatedProgress.totalActivities,
      'time_spent_seconds': updatedProgress.timeSpentInSeconds,
      'completed_at': updatedProgress.completedAt?.toIso8601String(),
    };

    try {
      final cache = GetIt.instance<HiveCache>();
      final List<dynamic> currentOutbox = cache.get('pending_sync_outbox') ?? [];
      currentOutbox.add(syncPayload);
      await cache.put('pending_sync_outbox', currentOutbox);

      // Trigger automatic background synchronization
      await syncOutbox();
    } catch (e) {
      debugPrint('OUTBOX_QUEUE_PERSISTENCE_FAILED: $e');
    }

    notifyListeners();
    return _lastUnlockedAchievement;
  }

  void _updateStreak(String studentId) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastActive = _lastActiveDateByStudent[studentId];
    _streakByStudent.putIfAbsent(studentId, () => 0);

    if (lastActive == null) {
      _streakByStudent[studentId] = 1;
    } else {
      final last = DateTime(lastActive.year, lastActive.month, lastActive.day);
      final diff = today.difference(last).inDays;
      if (diff == 1) {
        _streakByStudent[studentId] = _streakByStudent[studentId]! + 1;
      } else if (diff > 1) {
        _streakByStudent[studentId] = 1;
      }
    }
    _lastActiveDateByStudent[studentId] = today;
  }

  Achievement? _checkNewAchievements(String studentId) {
    final xp = _xpByStudent[studentId] ?? 0;
    final completed = getCompletedLessonsCount(studentId);
    final accuracy = getOverallAccuracy(studentId);
    final currentStreak = getStreak(studentId);

    _unlockedAchievementsByStudent.putIfAbsent(studentId, () => {});
    final studentAchievements = _unlockedAchievementsByStudent[studentId]!;

    for (final ach in achievements) {
      if (studentAchievements.contains(ach.id)) continue;
      bool unlock = false;
      if (ach.id == 'first_lesson' && completed >= 1) unlock = true;
      if (ach.id == 'five_lessons' && completed >= 5) unlock = true;
      if (ach.id == 'ten_lessons' && completed >= 10) unlock = true;
      if (ach.id == 'xp_100' && xp >= 100) unlock = true;
      if (ach.id == 'xp_500' && xp >= 500) unlock = true;
      if (ach.id == 'perfect_accuracy' && accuracy >= 0.9 && completed >= 3) unlock = true;
      if (ach.id == 'streak_3' && currentStreak >= 3) unlock = true;
      if (ach.id == 'streak_7' && currentStreak >= 7) unlock = true;
      if (ach.id == 'math_starter' && _isSubjectCompleted(studentId, true) >= 3) unlock = true;
      if (ach.id == 'eng_starter' && _isSubjectCompleted(studentId, false) >= 3) unlock = true;
      if (ach.id == 'scholar' && completed >= 15) unlock = true;
      if (unlock) {
        studentAchievements.add(ach.id);
        return ach;
      }
    }
    return null;
  }

  int _isSubjectCompleted(String studentId, bool isMath) {
    final topics = isMath ? _mathTopics : _englishTopics;
    if (topics == null) return 0;
    int count = 0;
    for (final topic in topics) {
      for (final lesson in topic.lessons) {
        if (_progressByStudent[studentId]?[lesson.id]?.completed ?? false) {
          count++;
        }
      }
    }
    return count;
  }

  void clearLastAchievement() {
    _lastUnlockedAchievement = null;
    notifyListeners();
  }

  Future<LearningLesson?> _findLesson(String lessonId) async {
    return _learningRepository.findLesson(lessonId);
  }

  Future<Map<String, List<String>>> getWeakStrongTopics(String studentId) async {
    final weak = <String>[];
    final strong = <String>[];
    final math = await _learningRepository.getMathTopics();
    final english = await _learningRepository.getEnglishTopics();
    for (final topic in [...math, ...english]) {
      if (topic.lessons.isEmpty) continue;
      int completed = 0;
      for (final lesson in topic.lessons) {
        if (_progressByStudent[studentId]?[lesson.id]?.completed ?? false) {
          completed++;
        }
      }
      final ratio = completed / topic.lessons.length;
      if (ratio >= 0.8) {
        strong.add(topic.title);
      } else if (ratio < 0.4 && completed > 0) {
        weak.add(topic.title);
      }
    }
    return {'weak': weak, 'strong': strong};
  }

  static List<Achievement> get achievements => [
        const Achievement(
          id: 'first_lesson',
          name: 'First Steps',
          description: 'Complete your first lesson',
          icon: Icons.directions_walk,
          color: Colors.green,
        ),
        const Achievement(
          id: 'five_lessons',
          name: 'Eager Learner',
          description: 'Complete 5 lessons',
          icon: Icons.school,
          color: Colors.blue,
        ),
        const Achievement(
          id: 'ten_lessons',
          name: 'Dedicated Student',
          description: 'Complete 10 lessons',
          icon: Icons.auto_awesome,
          color: Colors.purple,
        ),
        const Achievement(
          id: 'xp_100',
          name: 'Point Collector',
          description: 'Earn 100 XP',
          icon: Icons.stars,
          color: Colors.amber,
        ),
        const Achievement(
          id: 'xp_500',
          name: 'XP Champion',
          description: 'Earn 500 XP',
          icon: Icons.emoji_events,
          color: Colors.orange,
        ),
        const Achievement(
          id: 'perfect_accuracy',
          name: 'Perfect Score',
          description: 'Score 90% or higher across 3+ lessons',
          icon: Icons.check_circle,
          color: Colors.green,
        ),
        const Achievement(
          id: 'streak_3',
          name: 'Coming Back',
          description: 'Maintain a 3-day streak',
          icon: Icons.local_fire_department,
          color: Colors.red,
        ),
        const Achievement(
          id: 'streak_7',
          name: 'Week Warrior',
          description: 'Maintain a 7-day streak',
          icon: Icons.whatshot,
          color: Colors.deepOrange,
        ),
        const Achievement(
          id: 'math_starter',
          name: 'Math Whiz',
          description: 'Complete 3 math lessons',
          icon: Icons.calculate,
          color: Colors.blue,
        ),
        const Achievement(
          id: 'eng_starter',
          name: 'Word Wizard',
          description: 'Complete 3 English lessons',
          icon: Icons.menu_book,
          color: Colors.teal,
        ),
        const Achievement(
          id: 'scholar',
          name: 'Scholar',
          description: 'Complete 15 lessons',
          icon: Icons.workspace_premium,
          color: Colors.indigo,
        ),
      ];
}
