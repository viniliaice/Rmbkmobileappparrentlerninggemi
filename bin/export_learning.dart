import 'dart:convert';
import 'dart:io';
import 'package:mbk_parent_portal/learning/data/content.dart';

void main() async {
  final math = LearningContent.mathematics;
  final english = LearningContent.english;

  final mathJson = math.map((e) => e.toJson()).toList();
  final englishJson = english.map((e) => e.toJson()).toList();

  await File('assets/data/learning_math.json')
      .writeAsString(const JsonEncoder.withIndent('  ').convert(mathJson));
  await File('assets/data/learning_english.json')
      .writeAsString(const JsonEncoder.withIndent('  ').convert(englishJson));

  // ignore: avoid_print
  print(
      'Exported ${math.length} math topics, ${english.length} english topics');
  // ignore: avoid_print
  print(
      'Math size: ${File('assets/data/learning_math.json').lengthSync()} bytes');
  // ignore: avoid_print
  print(
      'English size: ${File('assets/data/learning_english.json').lengthSync()} bytes');
}
