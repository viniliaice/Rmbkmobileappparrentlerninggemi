import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../cache/hive_cache.dart';
import '../utils/connectivity_manager.dart';
import '../learning/models/progress.dart';

class ProgressSyncTask {
  final String id;
  final String studentId;
  final String lessonId;
  final Map<String, dynamic> progressJson;
  int retryCount;
  final DateTime createdAt;

  ProgressSyncTask({
    required this.id,
    required this.studentId,
    required this.lessonId,
    required this.progressJson,
    this.retryCount = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studentId': studentId,
      'lessonId': lessonId,
      'progressJson': progressJson,
      'retryCount': retryCount,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ProgressSyncTask.fromMap(Map<String, dynamic> map) {
    return ProgressSyncTask(
      id: map['id'] as String,
      studentId: map['studentId'] as String,
      lessonId: map['lessonId'] as String,
      progressJson: (map['progressJson'] as Map<dynamic, dynamic>).cast<String, dynamic>(),
      retryCount: map['retryCount'] as int? ?? 0,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

abstract class ProgressRepository {
  Future<void> syncProgressToRemote(String studentId, String lessonId, LessonProgress progress);
  Future<void> processPendingSyncs();
  Stream<bool> get syncStateStream;
  bool get hasPendingSyncs;
}

class ProgressRepositoryImpl implements ProgressRepository {
  final HiveCache _cache;
  final ConnectivityManager _connectivity;
  final _syncController = StreamController<bool>.broadcast();
  bool _isProcessing = false;

  ProgressRepositoryImpl({
    required HiveCache cache,
    required ConnectivityManager connectivity,
  })  : _cache = cache,
        _connectivity = connectivity {
    _connectivity.onConnectivityChanged.listen((online) {
      if (isOnline) {
        processPendingSyncs();
      }
    });
  }

  bool get isOnline => _connectivity.isOnline;

  @override
  Stream<bool> get syncStateStream => _syncController.stream;

  @override
  bool get hasPendingSyncs {
    final tasks = _getQueuedTasksSync();
    return tasks.isNotEmpty;
  }

  @override
  Future<void> syncProgressToRemote(String studentId, String lessonId, LessonProgress progress) async {
    final taskId = 'task_${studentId}_$lessonId';
    final task = ProgressSyncTask(
      id: taskId,
      studentId: studentId,
      lessonId: lessonId,
      progressJson: progress.toJson(),
    );

    await _enqueueTask(task);
    await processPendingSyncs();
  }

  @override
  Future<void> processPendingSyncs() async {
    if (_isProcessing) return;
    final online = await _connectivity.checkNow();
    if (!online) return;

    _isProcessing = true;
    _syncController.add(true);

    try {
      final tasks = await _getQueuedTasks();
      for (final task in tasks) {
        if (task.retryCount >= 10) {
          debugPrint("Task ${task.id} exceeded max retries. Removing.");
          await _dequeueTask(task.id);
          continue;
        }

        try {
          final supabase = Supabase.instance.client;
          await supabase.from('student_lesson_progress').upsert({
            'student_id': task.studentId,
            'lesson_id': task.lessonId,
            'completed': true,
            'xp_earned': task.progressJson['xpEarned'],
            'total_attempts': task.progressJson['totalAttempts'],
            'correct_count': task.progressJson['correctCount'],
            'total_activities': task.progressJson['totalActivities'],
            'time_spent_seconds': task.progressJson['timeSpentInSeconds'],
            'completed_at': task.progressJson['completedAt'] ?? DateTime.now().toIso8601String(),
          });

          await _dequeueTask(task.id);
        } catch (e) {
          debugPrint("Failed to sync task ${task.id}: $e");
          if (e is PostgrestException && (e.code == '42501' || e.code == '42P01' || e.message.contains('policy') || e.message.contains('authorization'))) {
            debugPrint("Permanent remote policy or schema error. Removing from queue.");
            await _dequeueTask(task.id);
            continue;
          }

          task.retryCount++;
          await _updateTask(task);

          final delayMs = 100 * (1 << task.retryCount).clamp(1, 10);
          await Future.delayed(Duration(milliseconds: delayMs));
          break;
        }
      }
    } finally {
      _isProcessing = false;
      _syncController.add(false);
    }
  }

  Future<List<ProgressSyncTask>> _getQueuedTasks() async {
    final raw = _cache.get('progress_outbox_queue_list');
    if (raw == null) return [];
    final decoded = raw as List<dynamic>;
    return decoded.map((e) => ProgressSyncTask.fromMap(Map<String, dynamic>.from(e))).toList();
  }

  List<ProgressSyncTask> _getQueuedTasksSync() {
    final raw = _cache.get('progress_outbox_queue_list');
    if (raw == null) return [];
    final decoded = raw as List<dynamic>;
    return decoded.map((e) => ProgressSyncTask.fromMap(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> _enqueueTask(ProgressSyncTask task) async {
    final tasks = await _getQueuedTasks();
    tasks.removeWhere((t) => t.id == task.id); // Deduplicate operation ID
    tasks.add(task);
    await _saveQueuedTasks(tasks);
  }

  Future<void> _dequeueTask(String id) async {
    final tasks = await _getQueuedTasks();
    tasks.removeWhere((t) => t.id == id);
    await _saveQueuedTasks(tasks);
  }

  Future<void> _updateTask(ProgressSyncTask task) async {
    final tasks = await _getQueuedTasks();
    final idx = tasks.indexWhere((t) => t.id == task.id);
    if (idx != -1) {
      tasks[idx] = task;
      await _saveQueuedTasks(tasks);
    }
  }

  Future<void> _saveQueuedTasks(List<ProgressSyncTask> tasks) async {
    final mapped = tasks.map((t) => t.toMap()).toList();
    await _cache.put('progress_outbox_queue_list', mapped);
  }
}
