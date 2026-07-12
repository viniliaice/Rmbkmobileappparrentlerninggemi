import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../repositories/learning_repository.dart';
import 'models/progress.dart';
import 'models/achievement.dart';
import 'models/topic.dart';

class LearningProvider extends ChangeNotifier {
  static const _prefsKey = 'learning_progress';
  static const _xpKey = 'learning_xp';

  final LearningRepository _learningRepository;

  /// Constructor injection for testability.
  LearningProvider({required LearningRepository learningRepository})
      : _learningRepository = learningRepository;

  final Map<String, Map<String, LessonProgress>> _progressByStudent = {};
  final Map<String, int> _xpByStudent = {};

  // Student-specific streaks and achievements to avoid sharing state
  final Map<String, Set<String>> _unlockedAchievementsByStudent = {};
  final Map<String, DateTime> _lastActiveDateByStudent = {};
  final Map<String, int> _currentStreakByStudent = {};

  bool _loaded = false;
  Achievement? _lastUnlockedAchievement;

  // Lazy-loaded topic caches
  List<LearningTopic>? _mathTopics;
  List<LearningTopic>? _englishTopics;

  Map<String, Map<String, LessonProgress>> get progressByStudent =>
      _progressByStudent;
  Map<String, int> get xpByStudent => _xpByStudent;
  bool get loaded => _loaded;
  Achievement? get lastUnlockedAchievement => _lastUnlockedAchievement;

  LessonProgress? getProgress(String studentId, String lessonId) =>
      _progressByStudent[studentId]?[lessonId];

  int getXp(String studentId) => _xpByStudent[studentId] ?? 0;

  bool isLessonCompleted(String studentId, String lessonId) =>
      _progressByStudent[studentId]?[lessonId]?.completed ?? false;

  Set<String> getUnlockedAchievements(String studentId) =>
      _unlockedAchievementsByStudent[studentId] ?? {};

  int getStreak(String studentId) {
    final lastActive = _lastActiveDateByStudent[studentId];
    if (lastActive == null) return 0;
    final now = DateTime.now();
    final diff = now.difference(lastActive).inDays;
    if (diff > 1) {
      _currentStreakByStudent[studentId] = 0;
    }
    return _currentStreakByStudent[studentId] ?? 0;
  }

  bool isLessonUnlocked(
      String studentId, String lessonId, List<LearningLesson> topicLessons) {
    if (_progressByStudent[studentId] == null)
      return lessonId == topicLessons.first.id;
    for (int i = 0; i < topicLessons.length; i++) {
      if (topicLessons[i].id == lessonId) {
        if (i == 0) return true;
        return _progressByStudent[studentId]?[topicLessons[i - 1].id]
                ?.completed ??
            false;
      }
    }
    return false;
  }

  double getTopicProgress(String studentId, List<LearningLesson> topicLessons) {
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
  int getUnlockedCount(String studentId) =>
      _unlockedAchievementsByStudent[studentId]?.length ?? 0;

  int getCompletedLessonsCount(String studentId) {
    if (_progressByStudent[studentId] == null) return 0;
    return _progressByStudent[studentId]!
        .values
        .where((p) => p.completed)
        .length;
  }

  double getOverallAccuracy(String studentId) {
    if (_progressByStudent[studentId] == null) return 0;
    final lessons = _progressByStudent[studentId]!
        .values
        .where((p) => p.totalActivities > 0);
    if (lessons.isEmpty) return 0;
    final totalCorrect = lessons.fold<int>(0, (sum, p) => sum + p.correctCount);
    final total = lessons.fold<int>(0, (sum, p) => sum + p.totalActivities);
    if (total == 0) return 0;
    return totalCorrect / total;
  }

  /// Asynchronously loads/syncs progress for a specific student.
  Future<void> loadStudentProgress(String studentId) async {
    try {
      final list = await _learningRepository.loadProgress(studentId);
      _progressByStudent[studentId] = {for (var p in list) p.lessonId: p};

      final totalXp = list.fold<int>(0, (sum, p) => sum + p.xpEarned);
      _xpByStudent[studentId] = totalXp;

      notifyListeners();
    } catch (e) {
      debugPrint('Error loadStudentProgress: $e');
    }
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

    final streakCountRaw = prefs.getString('learning_streak_count_by_student');
    if (streakCountRaw != null) {
      try {
        final decoded = jsonDecode(streakCountRaw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _currentStreakByStudent[entry.key] = entry.value as int;
        }
      } catch (e) {
        debugPrint('LOAD_STREAK_COUNT_ERROR: $e');
      }
    }

    final streakDayRaw = prefs.getString('learning_streak_day_by_student');
    if (streakDayRaw != null) {
      try {
        final decoded = jsonDecode(streakDayRaw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _lastActiveDateByStudent[entry.key] =
              DateTime.fromMillisecondsSinceEpoch(entry.value as int);
        }
      } catch (e) {
        debugPrint('LOAD_STREAK_DAY_ERROR: $e');
      }
    }

    final achRaw = prefs.getString('learning_achievements_by_student');
    if (achRaw != null) {
      try {
        final decoded = jsonDecode(achRaw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _unlockedAchievementsByStudent[entry.key] =
              (entry.value as List<dynamic>).cast<String>().toSet();
        }
      } catch (e) {
        debugPrint('LOAD_ACHIEVEMENTS_ERROR: $e');
      }
    }

    // Best-effort remote retry synchronization
    try {
      await _learningRepository.syncPendingProgress();
    } catch (_) {}

    _loaded = true;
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

    final streakCountEncoded =
        _currentStreakByStudent.map((k, v) => MapEntry(k, v));
    await prefs.setString(
        'learning_streak_count_by_student', jsonEncode(streakCountEncoded));

    final streakDayEncoded = _lastActiveDateByStudent
        .map((k, v) => MapEntry(k, v.millisecondsSinceEpoch));
    await prefs.setString(
        'learning_streak_day_by_student', jsonEncode(streakDayEncoded));

    final achEncoded =
        _unlockedAchievementsByStudent.map((k, v) => MapEntry(k, v.toList()));
    await prefs.setString(
        'learning_achievements_by_student', jsonEncode(achEncoded));
  }

  int getTotalTimeSpent(String studentId) {
    if (_progressByStudent[studentId] == null) return 0;
    return _progressByStudent[studentId]!
        .values
        .fold<int>(0, (sum, p) => sum + p.timeSpentInSeconds);
  }

  Future<Achievement?> completeLesson(
      String studentId, String lessonId, int correctCount, int totalActivities,
      {int timeSpentInSeconds = 0}) async {
    _progressByStudent.putIfAbsent(studentId, () => {});
    final existing = _progressByStudent[studentId]![lessonId];
    _xpByStudent.putIfAbsent(studentId, () => 0);

    final lesson = await _findLesson(lessonId);
    if (lesson == null) return null;

    final isAlreadyCompleted = existing?.completed ?? false;
    final xpGained = isAlreadyCompleted ? 0 : lesson.xpReward;
    _xpByStudent[studentId] = _xpByStudent[studentId]! + xpGained;

    final updatedProgress = LessonProgress(
      lessonId: lessonId,
      completed: true,
      xpEarned: (existing?.xpEarned ?? 0) + xpGained,
      totalAttempts: (existing?.totalAttempts ?? 0) + 1,
      correctCount: (existing?.correctCount ?? 0) + correctCount,
      totalActivities: (existing?.totalActivities ?? 0) + totalActivities,
      timeSpentInSeconds:
          (existing?.timeSpentInSeconds ?? 0) + timeSpentInSeconds,
      lastAttemptedAt: DateTime.now(),
      completedAt: DateTime.now(),
    );

    _progressByStudent[studentId]![lessonId] = updatedProgress;

    _updateStreak(studentId);
    _lastUnlockedAchievement = _checkNewAchievements(studentId);

    // Save locally first
    await _saveProgress();

    // Async repository-first background save & synchronization
    _learningRepository
        .saveProgress(studentId, updatedProgress)
        .catchError((e) {
      debugPrint('Background progress sync failed: $e');
    });

    notifyListeners();
    return _lastUnlockedAchievement;
  }

  void _updateStreak(String studentId) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastActive = _lastActiveDateByStudent[studentId];

    if (lastActive == null) {
      _currentStreakByStudent[studentId] = 1;
    } else {
      final last = DateTime(lastActive.year, lastActive.month, lastActive.day);
      final diff = today.difference(last).inDays;
      if (diff == 1) {
        _currentStreakByStudent[studentId] =
            (_currentStreakByStudent[studentId] ?? 0) + 1;
      } else if (diff > 1) {
        _currentStreakByStudent[studentId] = 1;
      }
    }
    _lastActiveDateByStudent[studentId] = today;
  }

  Achievement? _checkNewAchievements(String studentId) {
    final xp = _xpByStudent[studentId] ?? 0;
    final completed = getCompletedLessonsCount(studentId);
    final accuracy = getOverallAccuracy(studentId);
    final streak = getStreak(studentId);

    _unlockedAchievementsByStudent.putIfAbsent(studentId, () => {});
    final unlockedSet = _unlockedAchievementsByStudent[studentId]!;

    for (final ach in achievements) {
      if (unlockedSet.contains(ach.id)) continue;
      bool unlock = false;
      if (ach.id == 'first_lesson' && completed >= 1) unlock = true;
      if (ach.id == 'five_lessons' && completed >= 5) unlock = true;
      if (ach.id == 'ten_lessons' && completed >= 10) unlock = true;
      if (ach.id == 'xp_100' && xp >= 100) unlock = true;
      if (ach.id == 'xp_500' && xp >= 500) unlock = true;
      if (ach.id == 'perfect_accuracy' && accuracy >= 0.9 && completed >= 3)
        unlock = true;
      if (ach.id == 'streak_3' && streak >= 3) unlock = true;
      if (ach.id == 'streak_7' && streak >= 7) unlock = true;
      if (ach.id == 'math_starter' && _isSubjectCompleted(studentId, true) >= 3)
        unlock = true;
      if (ach.id == 'eng_starter' && _isSubjectCompleted(studentId, false) >= 3)
        unlock = true;
      if (ach.id == 'scholar' && completed >= 15) unlock = true;
      if (unlock) {
        unlockedSet.add(ach.id);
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

  Future<Map<String, List<String>>> getWeakStrongTopics(
      String studentId) async {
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
