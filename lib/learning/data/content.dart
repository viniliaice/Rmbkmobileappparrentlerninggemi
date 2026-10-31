import '../models/topic.dart';
import '../models/activity.dart';
import 'content_math.dart';
import 'content_english.dart';

class LearningContent {
  static List<LearningTopic> get mathematics =>
      MathContent.topics.map((t) => t.toTopic(Subject.mathematics)).toList();

  static List<LearningTopic> get english =>
      EnglishContent.topics.map((t) => t.toTopic(Subject.english)).toList();

  static List<LearningTopic> topicsForSubject(bool isMath) =>
      isMath ? mathematics : english;
}
