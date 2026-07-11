import 'package:flutter/material.dart';
import '../models/activity.dart';
import '../models/lesson.dart';
import '../models/topic.dart';
import '../models/vocab_word.dart';
import '../models/geo_shape.dart';

/// Maps JSON string representations to Flutter types.
class LearningJsonMapper {
  LearningJsonMapper._();

  static final Map<String, IconData> _iconMap = {
    'numbers': Icons.numbers,
    'dialpad': Icons.dialpad,
    'add': Icons.add,
    'remove': Icons.remove,
    'close': Icons.close,
    'call_split': Icons.call_split,
    'pie_chart': Icons.pie_chart,
    'more_horiz': Icons.more_horiz,
    'access_time': Icons.access_time,
    'attach_money': Icons.attach_money,
    'straighten': Icons.straighten,
    'category': Icons.category,
    'repeat': Icons.repeat,
    'quiz': Icons.quiz,
    'grid_view': Icons.grid_view,
    'abc': Icons.abc,
    'record_voice_over': Icons.record_voice_over,
    'book': Icons.book,
    'chrome_reader_mode': Icons.chrome_reader_mode,
    'text_fields': Icons.text_fields,
    'spellcheck': Icons.spellcheck,
    'view_column': Icons.view_column,
    'mic': Icons.mic,
    'headphones': Icons.headphones,
    'auto_stories': Icons.auto_stories,
    'theater_comedy': Icons.theater_comedy,
    'edit': Icons.edit,
    'tag': Icons.tag,
  };

  static IconData? iconFromString(String? name) {
    if (name == null) return null;
    return _iconMap[name] ?? Icons.help_outline;
  }

  static Color colorFromHex(String? hex) {
    if (hex == null) return Colors.grey;
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  static ActivityType activityTypeFromString(String? type) {
    switch (type) {
      case 'multipleChoice':
        return ActivityType.multipleChoice;
      case 'fillBlank':
        return ActivityType.fillBlank;
      case 'dragOrder':
        return ActivityType.dragOrder;
      case 'tapCorrect':
        return ActivityType.tapCorrect;
      case 'numberLine':
        return ActivityType.numberLine;
      case 'matchPairs':
        return ActivityType.matchPairs;
      default:
        return ActivityType.multipleChoice;
    }
  }

  static GeoShape? shapeFromString(String? name) {
    switch (name) {
      case 'circle':
        return GeoShape.circle;
      case 'square':
        return GeoShape.square;
      case 'rectangle':
        return GeoShape.rectangle;
      case 'triangle':
        return GeoShape.triangle;
      case 'pentagon':
        return GeoShape.pentagon;
      case 'hexagon':
        return GeoShape.hexagon;
      case 'trapezoid':
        return GeoShape.trapezoid;
      case 'rhombus':
        return GeoShape.rhombus;
      default:
        return null;
    }
  }

  static LearningTopic topicFromJson(Map<String, dynamic> json) {
    return LearningTopic(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      icon: iconFromString(json['icon'] as String?) ?? Icons.help_outline,
      color: colorFromHex(json['color'] as String?),
      order: json['order'] as int? ?? 0,
      lessons: (json['lessons'] as List<dynamic>)
          .map((e) => lessonFromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static LearningLesson lessonFromJson(Map<String, dynamic> json) {
    return LearningLesson(
      id: json['id'] as String,
      title: json['title'] as String,
      objective: json['objective'] as String,
      explanation: json['explanation'] as String,
      activities: (json['activities'] as List<dynamic>)
          .map((e) => activityFromJson(e as Map<String, dynamic>))
          .toList(),
      xpReward: json['xp'] as int? ?? 50,
      badgeName: json['badgeName'] as String? ?? '',
      badgeIcon: json['badgeIcon'] as String?,
      vocabWords: json['vocabWords'] != null
          ? (json['vocabWords'] as List<dynamic>)
              .map((e) => vocabWordFromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      shapeIntros: json['shapeIntros'] != null
          ? (json['shapeIntros'] as List<dynamic>)
              .map((e) => shapeIntroFromJson(e as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  static LearningActivity activityFromJson(Map<String, dynamic> json) {
    return LearningActivity(
      id: json['id'] as String,
      type: activityTypeFromString(json['type'] as String?),
      question: json['question'] as String,
      hint: json['hint'] as String? ?? '',
      options: (json['options'] as List<dynamic>).cast<String>(),
      correctAnswer: json['correctAnswer'] as String,
      difficulty: json['difficulty'] as int? ?? 1,
      order: json['order'] as int? ?? 0,
    );
  }

  static VocabWord vocabWordFromJson(Map<String, dynamic> json) {
    return VocabWord(
      json['emoji'] as String? ?? '',
      json['word'] as String,
      json['definition'] as String,
      json['example'] as String? ?? '',
    );
  }

  static ShapeIntro shapeIntroFromJson(Map<String, dynamic> json) {
    return ShapeIntro(
      shapeFromString(json['shape'] as String?) ?? GeoShape.circle,
      json['title'] as String,
      colorFromHex(json['color'] as String?),
      json['description'] as String,
    );
  }
}
