import 'package:flutter/material.dart';
import '../models/activity.dart';
import '../models/lesson.dart';
import '../models/topic.dart';
import '../models/vocab_word.dart';
import '../models/geo_shape.dart';

/// Fluent factory helpers to create a [LearningActivity].
///
/// These reduce the boilerplate for declaring lessons. Examples:
///   A.mc('id', 'question?', 'hint', ['a','b','c'], 'b')
///   A.tap('id', 'Count 🍎🍎🍎', 'count them', ['2','3','4'], '3')
class A {
  const A._();

  static LearningActivity mc(
    String id,
    String question,
    String hint,
    List<String> options,
    String correct,
  ) =>
      LearningActivity(
        id: id,
        type: ActivityType.multipleChoice,
        question: question,
        hint: hint,
        options: options,
        correctAnswer: correct,
      );

  static LearningActivity tap(
    String id,
    String question,
    String hint,
    List<String> options,
    String correct,
  ) =>
      LearningActivity(
        id: id,
        type: ActivityType.tapCorrect,
        question: question,
        hint: hint,
        options: options,
        correctAnswer: correct,
      );

  static LearningActivity fb(
    String id,
    String question,
    String hint,
    List<String> options,
    String correct,
  ) =>
      LearningActivity(
        id: id,
        type: ActivityType.fillBlank,
        question: question,
        hint: hint,
        options: options,
        correctAnswer: correct,
      );

  static LearningActivity drag(
    String id,
    String question,
    String hint,
    List<String> options,
    String correct,
  ) =>
      LearningActivity(
        id: id,
        type: ActivityType.dragOrder,
        question: question,
        hint: hint,
        options: options,
        correctAnswer: correct,
      );

  static LearningActivity nl(
    String id,
    String question,
    String hint,
    List<String> options,
    String correct,
  ) =>
      LearningActivity(
        id: id,
        type: ActivityType.numberLine,
        question: question,
        hint: hint,
        options: options,
        correctAnswer: correct,
      );

  static LearningActivity mp(
    String id,
    String question,
    String hint,
    List<String> options,
    String correct,
  ) =>
      LearningActivity(
        id: id,
        type: ActivityType.matchPairs,
        question: question,
        hint: hint,
        options: options,
        correctAnswer: correct,
      );
}

/// A lesson descriptor. Use [toLesson] to materialize it.
class L {
  final String id;
  final String title;
  final String objective;
  final String explanation;
  final String badgeName;
  final String badgeIcon;
  final int xp;
  final List<LearningActivity> activities;
  final List<VocabWord>? vocabWords;
  final List<ShapeIntro>? shapeIntros;

  const L(
    this.id,
    this.title,
    this.objective,
    this.explanation,
    this.badgeName,
    this.badgeIcon, {
    required this.activities,
    this.xp = 50,
    this.vocabWords,
    this.shapeIntros,
  });

  LearningLesson toLesson(Subject subject, {String? topicId}) {
    // Dynamically derive smart metadata fields based on educational principles
    final isCounting = topicId == 'counting';
    final isAddition = topicId == 'addition';
    final isSubtraction = topicId == 'subtraction';
    final isFractions = topicId == 'fractions';
    final isTime = topicId == 'time';
    final isMoney = topicId == 'money';
    final isGeometry = topicId == 'geometry';
    final isMeasurement = topicId == 'measurement';

    String strategy = 'explicit_teaching';
    if (subject == Subject.mathematics) {
      if (isCounting)
        strategy = 'counting_objects';
      else if (isAddition)
        strategy = 'joining_groups';
      else if (isSubtraction)
        strategy = 'taking_away';
      else if (isFractions)
        strategy = 'partitioned_shapes';
      else if (isTime)
        strategy = 'clock_visuals';
      else if (isMoney)
        strategy = 'coins_and_bills';
      else if (isGeometry)
        strategy = 'geometric_shapes';
      else if (isMeasurement) strategy = 'comparison_visuals';
    }

    // Interactive manipulatives demonstration is highly appropriate for early concrete concepts:
    // object counting and joining groups (addition) or taking away (subtraction)
    final demoAppropriate = isCounting || isAddition || isSubtraction;

    // TTS is strictly required for auditory/comprehension-driven English learning (listening, speaking, spelling)
    final ttsRequired = subject == Subject.english;

    // Learner production is required for active spelling and story-building
    final productionRequired =
        topicId == 'spelling' || topicId == 'creative_writing';

    return LearningLesson(
      id: id,
      title: title,
      objective: objective,
      explanation: explanation,
      activities: activities,
      xpReward: xp,
      badgeName: badgeName,
      badgeIcon: badgeIcon,
      vocabWords: vocabWords,
      shapeIntros: shapeIntros,
      subject: subject,
      topic: topicId,
      grade: null, // nullable gap reported as requested
      prerequisites: null,
      instructionStrategy: strategy,
      supportedActivityTypes: activities.map((e) => e.type).toSet().toList(),
      masteryRequirement: 0.80,
      isTtsRequired: ttsRequired,
      isLearnerProductionRequired: productionRequired,
      isInteractiveDemoAppropriate: demoAppropriate,
    );
  }
}

/// A topic descriptor with the metadata needed to build a [LearningTopic].
class T {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final int order;
  final List<L> lessons;

  const T({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.order,
    required this.lessons,
  });

  LearningTopic toTopic(Subject subject) => LearningTopic(
        id: id,
        title: title,
        description: description,
        icon: icon,
        color: color,
        order: order,
        lessons: lessons.map((l) => l.toLesson(subject, topicId: id)).toList(),
      );
}
