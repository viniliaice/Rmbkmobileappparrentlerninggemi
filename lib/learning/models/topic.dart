import 'package:flutter/material.dart';
import 'lesson.dart';
import 'vocab_word.dart';
import 'geo_shape.dart';
import 'activity.dart';

class LearningTopic {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final int order;
  final List<LearningLesson> lessons;

  const LearningTopic({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.order,
    required this.lessons,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'iconCodePoint': icon.codePoint,
        'iconFontFamily': icon.fontFamily,
        'color': color.toARGB32,
        'order': order,
        'lessons': lessons.map((e) => e.toJson()).toList(),
      };

  factory LearningTopic.fromJson(Map<String, dynamic> json) => LearningTopic(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        // ignore: non_const_argument_for_const_parameter
        icon: IconData(json['iconCodePoint'] as int,
            fontFamily: json['iconFontFamily'] as String?),
        // ignore: non_const_argument_for_const_parameter
        color: Color(json['color'] as int),
        order: json['order'] as int,
        lessons: (json['lessons'] as List)
            .map((e) => LearningLesson.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class LearningLesson {
  final String id;
  final String title;
  final String objective;
  final String explanation;
  final List<LearningActivity> activities;
  final int xpReward;
  final String badgeName;
  final String? badgeIcon;
  final List<VocabWord>? vocabWords;
  final List<ShapeIntro>? shapeIntros;

  // New curriculum metadata properties
  final Subject subject;
  final String? topic;
  final String? grade;
  final List<String>? prerequisites;
  final String? instructionStrategy;
  final List<ActivityType>? supportedActivityTypes;
  final double masteryRequirement;
  final bool isTtsRequired;
  final bool isLearnerProductionRequired;
  final bool isInteractiveDemoAppropriate;

  const LearningLesson({
    required this.id,
    required this.title,
    required this.objective,
    required this.explanation,
    required this.activities,
    this.xpReward = 50,
    this.badgeName = '',
    this.badgeIcon,
    this.vocabWords,
    this.shapeIntros,
    this.subject = Subject.mathematics,
    this.topic,
    this.grade,
    this.prerequisites,
    this.instructionStrategy,
    this.supportedActivityTypes,
    this.masteryRequirement = 0.80,
    this.isTtsRequired = false,
    this.isLearnerProductionRequired = false,
    this.isInteractiveDemoAppropriate = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'objective': objective,
        'explanation': explanation,
        'activities': activities.map((e) => e.toJson()).toList(),
        'xpReward': xpReward,
        'badgeName': badgeName,
        'badgeIcon': badgeIcon,
        'vocabWords': vocabWords?.map((e) => e.toJson()).toList(),
        'shapeIntros': shapeIntros?.map((e) => e.toJson()).toList(),
        'subject': subject.name,
        'topic': topic,
        'grade': grade,
        'prerequisites': prerequisites,
        'instructionStrategy': instructionStrategy,
        'supportedActivityTypes':
            supportedActivityTypes?.map((e) => e.name).toList(),
        'masteryRequirement': masteryRequirement,
        'isTtsRequired': isTtsRequired,
        'isLearnerProductionRequired': isLearnerProductionRequired,
        'isInteractiveDemoAppropriate': isInteractiveDemoAppropriate,
      };

  factory LearningLesson.fromJson(Map<String, dynamic> json) => LearningLesson(
        id: json['id'] as String,
        title: json['title'] as String,
        objective: json['objective'] as String,
        explanation: json['explanation'] as String,
        activities: (json['activities'] as List)
            .map((e) => LearningActivity.fromJson(e as Map<String, dynamic>))
            .toList(),
        xpReward: json['xpReward'] as int? ?? 50,
        badgeName: json['badgeName'] as String? ?? '',
        badgeIcon: json['badgeIcon'] as String?,
        vocabWords: (json['vocabWords'] as List?)
            ?.map((e) => VocabWord.fromJson(e as Map<String, dynamic>))
            .toList(),
        shapeIntros: (json['shapeIntros'] as List?)
            ?.map((e) => ShapeIntro.fromJson(e as Map<String, dynamic>))
            .toList(),
        subject: json['subject'] != null
            ? Subject.values.firstWhere((e) => e.name == json['subject'])
            : (json['id'].toString().startsWith('abc_') ||
                    json['id'].toString().startsWith('ph_') ||
                    json['id'].toString().startsWith('voc_') ||
                    json['id'].toString().startsWith('read_') ||
                    json['id'].toString().startsWith('gr_') ||
                    json['id'].toString().startsWith('sp_') ||
                    json['id'].toString().startsWith('sb_') ||
                    json['id'].toString().startsWith('spk_') ||
                    json['id'].toString().startsWith('lis_') ||
                    json['id'].toString().startsWith('rc_') ||
                    json['id'].toString().startsWith('st_') ||
                    json['id'].toString().startsWith('cw_') ||
                    json['id'].toString().startsWith('punc_'))
                ? Subject.english
                : Subject.mathematics,
        topic: json['topic'] as String?,
        grade: json['grade'] as String?,
        prerequisites: (json['prerequisites'] as List?)?.cast<String>(),
        instructionStrategy: json['instructionStrategy'] as String?,
        supportedActivityTypes: (json['supportedActivityTypes'] as List?)
            ?.map((e) => ActivityType.values.firstWhere((at) => at.name == e))
            .toList(),
        masteryRequirement: json['masteryRequirement'] as double? ?? 0.80,
        isTtsRequired: json['isTtsRequired'] as bool? ?? false,
        isLearnerProductionRequired:
            json['isLearnerProductionRequired'] as bool? ?? false,
        isInteractiveDemoAppropriate:
            json['isInteractiveDemoAppropriate'] as bool? ?? false,
      );
}
