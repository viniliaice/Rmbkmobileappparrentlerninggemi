import 'package:flutter_test/flutter_test.dart';
import 'package:mbk_parent_portal/learning/data/content.dart';
import 'package:mbk_parent_portal/learning/models/activity.dart';

void main() {
  group('Curriculum Structural and Pedagogical Validator (Phase 5)', () {
    test('Validate entire curriculum of 280 lessons and 1,120 activities', () {
      final mathTopics = LearningContent.mathematics;
      final englishTopics = LearningContent.english;

      final allTopics = [...mathTopics, ...englishTopics];

      final Set<String> uniqueTopicIds = {};
      final Set<String> uniqueLessonIds = {};
      final Set<String> uniqueActivityIds = {};

      int totalTopicsChecked = 0;
      int totalLessonsChecked = 0;
      int totalActivitiesChecked = 0;

      for (final topic in allTopics) {
        totalTopicsChecked++;

        // Rule: unique topic IDs
        expect(
          uniqueTopicIds.add(topic.id),
          isTrue,
          reason: 'Duplicate Topic ID found: ${topic.id}',
        );

        // Rule: nonempty topic title and description
        expect(topic.title, isNotEmpty,
            reason: 'Topic ${topic.id} has empty title');
        expect(topic.description, isNotEmpty,
            reason: 'Topic ${topic.id} has empty description');

        for (final lesson in topic.lessons) {
          totalLessonsChecked++;

          // Rule: unique lesson IDs
          expect(
            uniqueLessonIds.add(lesson.id),
            isTrue,
            reason:
                'Duplicate Lesson ID found: ${lesson.id} in Topic ${topic.id}',
          );

          // Rule: no empty lesson (must have at least one activity)
          expect(
            lesson.activities,
            isNotEmpty,
            reason:
                'Lesson ${lesson.id} in Topic ${topic.id} has no activities',
          );

          // Rule: nonempty objective and explanation
          expect(
            lesson.objective,
            isNotEmpty,
            reason: 'Lesson ${lesson.id} has empty learning objective',
          );
          expect(
            lesson.explanation,
            isNotEmpty,
            reason: 'Lesson ${lesson.id} has empty explanation text',
          );

          // Rule: explicit subject mapped
          expect(
            lesson.subject,
            isNotNull,
            reason: 'Lesson ${lesson.id} must explicitly declare its subject',
          );

          // Rule: mastery requirement is valid (0.0 to 1.0)
          expect(
            lesson.masteryRequirement,
            allOf(greaterThanOrEqualTo(0.0), lessThanOrEqualTo(1.0)),
            reason:
                'Lesson ${lesson.id} has invalid mastery requirement: ${lesson.masteryRequirement}',
          );

          // Rule: valid prerequisite references if present (placeholder/no-op since we don't have cyclic references)
          if (lesson.prerequisites != null) {
            for (final pr in lesson.prerequisites!) {
              expect(pr, isNotEmpty,
                  reason:
                      'Prerequisite for lesson ${lesson.id} cannot be empty');
            }
          }

          // Rule: supported activity types list contains valid types
          if (lesson.supportedActivityTypes != null) {
            for (final at in lesson.supportedActivityTypes!) {
              expect(ActivityType.values.contains(at), isTrue);
            }
          }

          for (final activity in lesson.activities) {
            totalActivitiesChecked++;

            // Rule: unique activity IDs
            expect(
              uniqueActivityIds.add(activity.id),
              isTrue,
              reason:
                  'Duplicate Activity ID found: ${activity.id} in Lesson ${lesson.id}',
            );

            // Rule: valid activity type
            expect(
              ActivityType.values.contains(activity.type),
              isTrue,
              reason:
                  'Activity ${activity.id} has invalid activity type: ${activity.type}',
            );

            // Rule: nonempty question / instruction
            expect(
              activity.question,
              isNotEmpty,
              reason:
                  'Activity ${activity.id} has empty instruction or question text',
            );

            // Rule: supported difficulty range (must be between 1 and 3)
            expect(
              activity.difficulty,
              allOf(greaterThanOrEqualTo(1), lessThanOrEqualTo(3)),
              reason:
                  'Activity ${activity.id} has invalid difficulty: ${activity.difficulty}',
            );

            // Rule: nonempty options where required
            final type = activity.type;
            if (type == ActivityType.multipleChoice ||
                type == ActivityType.tapCorrect ||
                type == ActivityType.fillBlank) {
              expect(
                activity.options,
                isNotEmpty,
                reason:
                    'Activity ${activity.id} of type $type has empty choices list',
              );

              // Rule: correct answer present among options where applicable
              expect(
                activity.options.contains(activity.correctAnswer),
                isTrue,
                reason:
                    'Activity ${activity.id} has correct answer "${activity.correctAnswer}" which is missing from options ${activity.options}',
              );

              // Rule: no duplicate choices among options
              final Set<String> optionSet = {};
              for (final opt in activity.options) {
                expect(
                  optionSet.add(opt),
                  isTrue,
                  reason:
                      'Activity ${activity.id} has duplicate choice: "$opt" in options ${activity.options}',
                );
              }
            }

            // Rule: valid matching-pair encoding
            if (type == ActivityType.matchPairs) {
              expect(
                activity.options,
                isNotEmpty,
                reason:
                    'Activity ${activity.id} of type matchPairs has empty pairs list',
              );
              for (final option in activity.options) {
                expect(
                  option.contains('='),
                  isTrue,
                  reason:
                      'Activity ${activity.id} matchPairs option "$option" must be encoded as key=value',
                );
                final parts = option.split('=');
                expect(parts[0], isNotEmpty);
                expect(parts[1], isNotEmpty);
              }
            }

            // Rule: valid sequence encoding
            if (type == ActivityType.dragOrder) {
              expect(
                activity.options,
                isNotEmpty,
                reason:
                    'Activity ${activity.id} of type dragOrder has empty choices list',
              );
              // Correct answer should be a comma-separated list of items
              final correctParts = activity.correctAnswer.split(',');
              expect(
                correctParts,
                isNotEmpty,
                reason:
                    'Activity ${activity.id} of type dragOrder correct answer cannot be empty',
              );
              for (final part in correctParts) {
                expect(
                  activity.options.contains(part),
                  isTrue,
                  reason:
                      'Activity ${activity.id} dragOrder correct answer part "$part" is missing from options ${activity.options}',
                );
              }
            }

            // Rule: number-line-compatible values
            if (type == ActivityType.numberLine) {
              final val = double.tryParse(activity.correctAnswer);
              expect(
                val,
                isNotNull,
                reason:
                    'Activity ${activity.id} of type numberLine correct answer "${activity.correctAnswer}" must be numeric',
              );
            }
          }
        }
      }

      print('\n=======================================');
      print('  🎉 CURRICULUM AUDIT REPORT SUCCESS 🎉');
      print('=======================================');
      print('Topics Checked:    $totalTopicsChecked');
      print('Lessons Checked:   $totalLessonsChecked');
      print('Activities Checked: $totalActivitiesChecked');
      print('=======================================\n');

      expect(totalTopicsChecked, greaterThanOrEqualTo(20));
      expect(totalLessonsChecked, greaterThanOrEqualTo(200));
      expect(totalActivitiesChecked, greaterThanOrEqualTo(1000));
    });
  });
}
