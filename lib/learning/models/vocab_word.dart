/// A structured vocabulary word used in ESL-focused vocabulary lessons.
///
/// Each [VocabWord] contains a visual emoji, the word itself, a
/// child-friendly definition, and an example sentence showing usage.
class VocabWord {
  final String emoji;
  final String word;
  final String definition;
  final String example;

  const VocabWord(this.emoji, this.word, this.definition, this.example);

  Map<String, dynamic> toJson() => {
        'emoji': emoji,
        'word': word,
        'definition': definition,
        'example': example,
      };

  factory VocabWord.fromJson(Map<String, dynamic> json) => VocabWord(
        json['emoji'] as String,
        json['word'] as String,
        json['definition'] as String,
        json['example'] as String,
      );
}
