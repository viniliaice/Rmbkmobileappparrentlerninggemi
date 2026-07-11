import 'dart:convert';
import 'package:flutter/services.dart';
import '../learning/data/json_mapper.dart';
import '../learning/models/topic.dart';

/// Abstract repository for learning content.
/// Content is loaded lazily from JSON assets instead of inline Dart.
abstract class LearningRepository {
  /// Loads math topics from JSON asset. Cached after first load.
  Future<List<LearningTopic>> getMathTopics();

  /// Loads english topics from JSON asset. Cached after first load.
  Future<List<LearningTopic>> getEnglishTopics();

  /// Loads topics for a specific subject. Cached after first load.
  Future<List<LearningTopic>> getTopicsForSubject(bool isMath);

  /// Finds a lesson by ID across all subjects.
  Future<LearningLesson?> findLesson(String lessonId);

  /// Clears the in-memory cache to free RAM.
  void clearCache();
}

class LearningRepositoryImpl implements LearningRepository {
  List<LearningTopic>? _mathCache;
  List<LearningTopic>? _englishCache;

  @override
  Future<List<LearningTopic>> getMathTopics() async {
    if (_mathCache != null) return _mathCache!;
    _mathCache = await _loadTopicsFromAsset('assets/learning/math_topics.json');
    return _mathCache!;
  }

  @override
  Future<List<LearningTopic>> getEnglishTopics() async {
    if (_englishCache != null) return _englishCache!;
    _englishCache = await _loadTopicsFromAsset('assets/learning/english_topics.json');
    return _englishCache!;
  }

  @override
  Future<List<LearningTopic>> getTopicsForSubject(bool isMath) async {
    return isMath ? getMathTopics() : getEnglishTopics();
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
  void clearCache() {
    _mathCache = null;
    _englishCache = null;
  }

  Future<List<LearningTopic>> _loadTopicsFromAsset(String path) async {
    final jsonString = await rootBundle.loadString(path);
    final jsonList = jsonDecode(jsonString) as List<dynamic>;
    return jsonList
        .map((e) => LearningJsonMapper.topicFromJson(e as Map<String, dynamic>))
        .toList();
  }
}
