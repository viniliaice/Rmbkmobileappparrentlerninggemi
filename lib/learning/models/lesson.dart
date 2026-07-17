import 'activity.dart';

class LearningActivity {
  final String id;
  final ActivityType type;
  final String question;
  final String hint;
  final List<String> options;
  final String correctAnswer;
  final int difficulty;
  final int order;

  const LearningActivity({
    required this.id,
    required this.type,
    required this.question,
    this.hint = '',
    this.options = const [],
    required this.correctAnswer,
    this.difficulty = 1,
    this.order = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'question': question,
        'hint': hint,
        'options': options,
        'correctAnswer': correctAnswer,
        'difficulty': difficulty,
        'order': order,
      };

  factory LearningActivity.fromJson(Map<String, dynamic> json) =>
      LearningActivity(
        id: json['id'] as String,
        type: ActivityType.values.firstWhere((e) => e.name == json['type'],
            orElse: () => ActivityType.multipleChoice),
        question: json['question'] as String,
        hint: json['hint'] as String? ?? '',
        options: (json['options'] as List?)?.cast<String>() ?? [],
        correctAnswer: json['correctAnswer'] as String,
        difficulty: json['difficulty'] as int? ?? 1,
        order: json['order'] as int? ?? 0,
      );
}
