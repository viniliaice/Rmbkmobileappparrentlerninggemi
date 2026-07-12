import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../di/service_locator.dart';
import '../../models/student.dart';
import '../../repositories/learning_repository.dart';
import '../models/topic.dart';
import '../provider.dart';
import '../../widgets/responsive_content.dart';
import 'lesson_screen.dart';

/// Helper mapping standard topic IDs to immersive thematic world descriptors.
String getThematicWorldName(String topicId) {
  return switch (topicId) {
    'counting' => '🌳 Numbers World',
    'addition' => '🌲 Addition Forest',
    'subtraction' => '🕳️ Subtraction Cave',
    'multiplication' => '🏔️ Multiplication Mountain',
    'division' => '🌊 Division Deep',
    'fractions' => '🏝️ Fraction Island',
    'decimals' => '🏜️ Decimal Dunes',
    'time' => '⏰ Time Temple',
    'money' => '🪙 Coin Oasis',
    'patterns' => '🎨 Symmetry Meadow',
    'word_problems' => '🧩 Puzzle Plaza',
    'place_value' => '🏰 Value Palace',
    'alphabet' => '🔤 Alphabet City',
    'phonics' => '📣 Phonics Forest',
    'vocabulary' => '📚 Vocabulary Village',
    'reading' => '🌊 Reading River',
    'grammar' => '🏡 Grammar Garden',
    'spelling' => '✍️ Spelling Castle',
    'sentence_building' => '🚢 Sentence Sea',
    'speaking' => '🗣️ Speaker Valley',
    'listening' => '🎧 Listening Lake',
    'comprehension' => '💭 Comprehension Cove',
    'storytelling' => '🎭 Storytelling Summit',
    'creative_writing' => '📝 Writing Woods',
    'punctuation' => '📍 Punctuation Peak',
    _ => '🗺️ Adventure Outpost',
  };
}

/// Helper mapping standard topic IDs to gorgeous theme colors.
Color getThematicWorldColor(String topicId) {
  return switch (topicId) {
    'counting' => Colors.green,
    'addition' => Colors.teal,
    'subtraction' => Colors.indigo,
    'multiplication' => Colors.deepPurple,
    'division' => Colors.blue,
    'fractions' => Colors.pink,
    'decimals' => Colors.amber,
    'time' => Colors.orange,
    'money' => Colors.lime,
    'patterns' => Colors.purple,
    'word_problems' => Colors.lightBlue,
    'place_value' => Colors.blueGrey,
    'alphabet' => Colors.red,
    'phonics' => Colors.pinkAccent,
    'vocabulary' => Colors.tealAccent.shade700,
    'reading' => Colors.indigoAccent,
    'grammar' => Colors.orangeAccent,
    'spelling' => Colors.cyan,
    'sentence_building' => Colors.amber,
    'speaking' => Colors.deepOrange,
    'listening' => Colors.blue,
    'comprehension' => Colors.purple,
    'storytelling' => Colors.deepPurple,
    'creative_writing' => Colors.lightGreen,
    'punctuation' => Colors.brown,
    _ => Colors.blue,
  };
}

class TopicListScreen extends StatefulWidget {
  final Student student;
  final bool isMath;

  const TopicListScreen({
    super.key,
    required this.student,
    required this.isMath,
  });

  @override
  State<TopicListScreen> createState() => _TopicListScreenState();
}

class _TopicListScreenState extends State<TopicListScreen> {
  List<LearningTopic>? _topics;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTopics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LearningProvider>().loadProgress();
    });
  }

  int _gradeForChild(Student student) {
    final match = RegExp(r'(\d+)').firstMatch(student.className);
    if (match != null) {
      final g = int.tryParse(match.group(1)!) ?? 1;
      return g.clamp(1, 6);
    }
    return 1;
  }

  Future<void> _loadTopics() async {
    final repo = sl<LearningRepository>();
    final int childGrade = _gradeForChild(widget.student);
    final topics =
        await repo.getTopicsForSubject(widget.isMath, grade: childGrade);
    if (mounted) {
      setState(() {
        _topics = topics;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectName = widget.isMath ? 'Mathematics' : 'English';
    final childGrade = _gradeForChild(widget.student);

    return Scaffold(
      appBar: AppBar(title: Text('$subjectName – Grade $childGrade')),
      body: Consumer<LearningProvider>(
        builder: (context, lp, _) {
          if (_loading || !lp.loaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final worlds = _topics ?? [];
          if (worlds.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.map_outlined,
                        size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      'World Map Coming Soon!',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'We are currently preparing more lessons for Grade $childGrade $subjectName.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return ResponsiveContent(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Column(
                children: [
                  Text(
                    'World Selection Map',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Complete lessons sequentially to unlock new mysterious worlds!',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: worlds.length,
                    itemBuilder: (context, index) {
                      final topic = worlds[index];
                      final progress =
                          lp.getTopicProgress(widget.student.id, topic.lessons);
                      final isLast = index == worlds.length - 1;

                      return Column(
                        children: [
                          _TopicCard(
                            topic: topic,
                            progress: progress,
                            color: getThematicWorldColor(topic.id),
                            student: widget.student,
                          ).animate().fadeIn(
                                duration: 300.ms,
                                delay: (50 * index).ms,
                                curve: Curves.easeOut,
                              ),
                          if (!isLast)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 8.0),
                              child: Center(
                                child: Container(
                                  width: 4,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: getThematicWorldColor(topic.id)
                                        .withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  final LearningTopic topic;
  final double progress;
  final Color color;
  final Student student;

  const _TopicCard({
    required this.topic,
    required this.progress,
    required this.color,
    required this.student,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final worldName = getThematicWorldName(topic.id);

    return Card(
      elevation: 4,
      shadowColor: color.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => LessonListScreen(
              student: student,
              topic: topic,
              color: color,
            ),
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.14),
                color.withValues(alpha: 0.02)
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(topic.icon, color: color, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        worldName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        topic.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LessonListScreen extends StatelessWidget {
  final Student student;
  final LearningTopic topic;
  final Color color;

  const LessonListScreen({
    super.key,
    required this.student,
    required this.topic,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final worldName = getThematicWorldName(topic.id);

    return Scaffold(
      appBar: AppBar(title: Text(worldName)),
      body: Consumer<LearningProvider>(
        builder: (context, lp, _) {
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            itemCount: topic.lessons.length,
            itemBuilder: (context, index) {
              final lesson = topic.lessons[index];
              final completed = lp.isLessonCompleted(student.id, lesson.id);
              final unlocked =
                  lp.isLessonUnlocked(student.id, lesson.id, topic.lessons);
              final isLast = index == topic.lessons.length - 1;

              return Column(
                children: [
                  _LessonCard(
                    lesson: lesson,
                    completed: completed,
                    unlocked: unlocked,
                    color: color,
                    student: student,
                  ).animate().fadeIn(
                        duration: 300.ms,
                        delay: (50 * index).ms,
                      ),
                  if (!isLast)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Center(
                        child: Container(
                          width: 3,
                          height: 24,
                          decoration: BoxDecoration(
                            color: unlocked
                                ? color.withValues(alpha: 0.3)
                                : Colors.grey.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final LearningLesson lesson;
  final bool completed;
  final bool unlocked;
  final Color color;
  final Student student;

  const _LessonCard({
    required this.lesson,
    required this.completed,
    required this.unlocked,
    required this.color,
    required this.student,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: unlocked ? 3 : 1,
      shadowColor: unlocked ? color.withValues(alpha: 0.1) : Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: unlocked
            ? () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LessonScreen(
                      student: student,
                      lesson: lesson,
                      color: color,
                    ),
                  ),
                )
            : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: completed
                      ? Colors.green.withValues(alpha: 0.15)
                      : unlocked
                          ? color.withValues(alpha: 0.12)
                          : Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  completed
                      ? Icons.check_circle
                      : unlocked
                          ? Icons.play_arrow_rounded
                          : Icons.lock_outline,
                  color: completed
                      ? Colors.green
                      : unlocked
                          ? color
                          : Colors.grey,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: unlocked ? null : Colors.grey,
                      ),
                    ),
                    Text(
                      lesson.objective,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: unlocked
                            ? colorScheme.onSurfaceVariant
                            : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: unlocked
                      ? color.withValues(alpha: 0.12)
                      : Colors.grey.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '+${lesson.xpReward} XP',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: unlocked ? color : Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
