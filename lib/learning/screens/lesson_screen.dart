import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/student.dart';
import '../../theme/aurora_background.dart';
import '../../widgets/responsive_content.dart';
import '../models/topic.dart';
import '../provider.dart';
import '../../features/learning_flame/presentation/widgets/animated_lesson_card.dart';
import '../../features/learning_flame/domain/models/activity_adapter.dart';
import '../../features/learning_flame/domain/managers/audio_manager.dart';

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

  @override
  Widget build(BuildContext context) {
    final subject = widget.lesson.subject;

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
        actions: [
          Semantics(
            label: 'Repeat speech narration',
            child: IconButton(
              icon: const Icon(Icons.volume_up_rounded),
              tooltip: 'Repeat Narration',
              onPressed: () {
                InteractiveLessonAudioManager.instance
                    .speakNarration(widget.lesson.objective);
              },
            ),
          ),
          Semantics(
            label: 'Stop speech narration',
            child: IconButton(
              icon: const Icon(Icons.volume_off_rounded),
              tooltip: 'Stop Narration',
              onPressed: () {
                InteractiveLessonAudioManager.instance.stopAll();
              },
            ),
          ),
          const SizedBox(width: 8),
        ],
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: ResponsiveContent(
                  child: AnimatedLessonCard(
                    definition: definition,
                    config: config,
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
                        result.score ~/ 10, // approximate correct count
                        widget.lesson.activities.length,
                        timeSpentInSeconds: _timer.elapsed.inSeconds,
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
