import 'package:flutter_test/flutter_test.dart';
import 'package:mbk_parent_portal/learning/data/content.dart';
import 'package:mbk_parent_portal/learning/models/topic.dart';
import 'package:mbk_parent_portal/learning/models/activity.dart';

void main() {
  group('Automated Curriculum Validator', () {
    test('validate all mathematics and english curriculum', () {
      final List<LearningTopic> mathTopics = LearningContent.mathematics;
      final List<LearningTopic> englishTopics = LearningContent.english;

      final allTopics = [...mathTopics, ...englishTopics];

      final Set<String> topicIds = {};
      final Set<String> lessonIds = {};
      final Set<String> activityIds = {};

      for (final topic in allTopics) {
        // 1. Topic validation
        expect(topic.id, isNotEmpty, reason: 'Topic ID must be non-empty.');
        expect(topicIds.add(topic.id), isTrue,
            reason: 'Topic ID ${topic.id} must be globally unique.');

        expect(topic.title, isNotEmpty,
            reason: 'Topic ${topic.id} must have a non-empty title.');
        expect(topic.description, isNotEmpty,
            reason: 'Topic ${topic.id} must have a non-empty description.');
        expect(topic.lessons, isNotEmpty,
            reason: 'Topic ${topic.id} must have at least one lesson.');

        for (final lesson in topic.lessons) {
          // 2. Lesson validation
          expect(lesson.id, isNotEmpty,
              reason: 'Lesson ID in topic ${topic.id} must be non-empty.');
          expect(lessonIds.add(lesson.id), isTrue,
              reason: 'Lesson ID ${lesson.id} must be globally unique.');

          expect(lesson.title, isNotEmpty,
              reason: 'Lesson ${lesson.id} must have a non-empty title.');
          expect(lesson.objective, isNotEmpty,
              reason: 'Lesson ${lesson.id} must have a non-empty objective.');
          expect(lesson.explanation, isNotEmpty,
              reason: 'Lesson ${lesson.id} must have a non-empty explanation.');
          expect(lesson.activities, isNotEmpty,
              reason: 'Lesson ${lesson.id} must have at least one activity.');

          for (final activity in lesson.activities) {
            // 3. Activity validation
            expect(activity.id, isNotEmpty,
                reason:
                    'Activity ID in lesson ${lesson.id} must be non-empty.');
            expect(activityIds.add(activity.id), isTrue,
                reason: 'Activity ID ${activity.id} must be globally unique.');

            expect(activity.question, isNotEmpty,
                reason:
                    'Activity ${activity.id} must have a non-empty question.');
            expect(activity.correctAnswer, isNotEmpty,
                reason:
                    'Activity ${activity.id} must have a non-empty correct answer.');

            // Validate activity options where applicable
            if (activity.type == ActivityType.multipleChoice ||
                activity.type == ActivityType.tapCorrect) {
              expect(activity.options, isNotEmpty,
                  reason:
                      'Activity ${activity.id} of type ${activity.type.name} must have options.');

              // Check for duplicate choices
              final Set<String> optionSet = activity.options.toSet();
              expect(optionSet.length, equals(activity.options.length),
                  reason:
                      'Activity ${activity.id} options must not contain duplicates.');

              // Check that correct answer exists in options
              // Skip empty/blank placeholders or specific non-choice questions if any
              if (activity.correctAnswer.isNotEmpty) {
                expect(optionSet.contains(activity.correctAnswer), isTrue,
                    reason:
                        'Activity ${activity.id} correct answer "${activity.correctAnswer}" must exist in options.');
              }
            }
          }
        }
      }

      print('Curriculum Validation Completed successfully!');
      print('Total Topics Validated: ${topicIds.length}');
      print('Total Lessons Validated: ${lessonIds.length}');
      print('Total Activities Validated: ${activityIds.length}');
    });
  });
}
