import '../learning/models/topic.dart';
import '../learning/data/content.dart';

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

  /// Clears the in-memory cache.
  void clearCache();
}

class LearningRepositoryImpl implements LearningRepository {
  List<LearningTopic>? _mathCache;
  List<LearningTopic>? _englishCache;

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
  void clearCache() {
    _mathCache = null;
    _englishCache = null;
  }
}
