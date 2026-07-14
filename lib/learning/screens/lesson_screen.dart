import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/student.dart';
import '../../theme/aurora_background.dart';
import '../../widgets/responsive_content.dart';
import '../models/topic.dart';
import '../models/activity.dart' as db;
import '../provider.dart';
import '../../features/learning_flame/presentation/widgets/animated_lesson_card.dart';
import '../../features/learning_flame/domain/models/activity_adapter.dart';

class LessonScreen extends StatefulWidget {
  final Student student;
  final LearningLesson lesson;
  final Color color;

  const LessonScreen({
    super.key,
    required this.student,
    required this.lesson,
    required this.color,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final Stopwatch _timer = Stopwatch();
  bool _lessonComplete = false;

  @override
  void initState() {
    super.initState();
    _timer.start();
  }

  bool get _isEnglish =>
      widget.lesson.id.startsWith('abc_') ||
      widget.lesson.id.startsWith('ph_') ||
      widget.lesson.id.startsWith('voc_') ||
      widget.lesson.id.startsWith('read_') ||
      widget.lesson.id.startsWith('gr_') ||
      widget.lesson.id.startsWith('sp_') ||
      widget.lesson.id.startsWith('sb_') ||
      widget.lesson.id.startsWith('spk_') ||
      widget.lesson.id.startsWith('lis_') ||
      widget.lesson.id.startsWith('rc_') ||
      widget.lesson.id.startsWith('st_') ||
      widget.lesson.id.startsWith('cw_') ||
      widget.lesson.id.startsWith('punc_');

  @override
  Widget build(BuildContext context) {
    final subject = _isEnglish ? db.Subject.english : db.Subject.mathematics;

    // Adapt the db-based LearningLesson into a premium interactive LessonDefinition
    final definition = LearningEngineAdapter.adaptLessonToDefinition(
      widget.lesson,
      widget.color,
      subject,
    );

    // Initialize the adaptive generic Game configurations
    final config = GenericActivityLessonConfig(
      lesson: widget.lesson,
      dbSubject: subject,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lesson.title),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => _showExitDialog(context),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AuroraBackground(
              child: const SizedBox.shrink(),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: ResponsiveContent(
                  child: AnimatedLessonCard(
                    definition: definition,
                    config: config,
                    studentId: widget.student.id,
                    onStart: () {
                      // Custom start action hook if needed
                    },
                    onCompleted: (result) async {
                      _timer.stop();
                      setState(() => _lessonComplete = true);

                      // Register achievements, scores, XP and synchronize offline-first through existing provider
                      final lp = context.read<LearningProvider>();
                      await lp.completeLesson(
                        widget.student.id,
                        widget.lesson.id,
                        result.correctAnswers, // Use exact tracked correct count
                        result.totalPresented, // Use exact tracked presented questions
                        timeSpentInSeconds: _timer.elapsed.inSeconds > 0 ? _timer.elapsed.inSeconds : result.durationSeconds,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _showExitDialog(BuildContext context) {
    if (_lessonComplete) {
      Navigator.of(context).pop();
      return Future.value(false);
    }
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Leave Lesson?'),
        content: const Text('Your progress in this lesson will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop(true);
              Navigator.of(context).pop();
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    ).then((v) => v ?? false);
  }
}
