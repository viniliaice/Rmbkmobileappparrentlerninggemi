import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../di/service_locator.dart';
import '../../providers/student_provider.dart';
import '../../repositories/learning_repository.dart';
import '../../theme/aurora_background.dart';
import '../models/topic.dart';
import '../provider.dart';
import '../../widgets/responsive_content.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  String? _selectedStudentId;
  List<LearningTopic>? _mathTopics;
  List<LearningTopic>? _englishTopics;
  bool _loadingTopics = true;

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  Future<void> _loadTopics() async {
    final repo = sl<LearningRepository>();
    final math = await repo.getMathTopics();
    final english = await repo.getEnglishTopics();
    if (mounted) {
      setState(() {
        _mathTopics = math;
        _englishTopics = english;
        _loadingTopics = false;
      });
    }
  }

  List<LearningTopic> _topicsForSubject(bool isMath) {
    return isMath ? (_mathTopics ?? []) : (_englishTopics ?? []);
  }

  int _totalLessons() {
    final math = _mathTopics ?? [];
    final english = _englishTopics ?? [];
    return math.fold<int>(0, (sum, t) => sum + t.lessons.length) +
        english.fold<int>(0, (sum, t) => sum + t.lessons.length);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Parent Dashboard',
            style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: false,
      ),
      body: AuroraBackground(
        child: ResponsiveContent(
          child: Consumer2<StudentProvider, LearningProvider>(
            builder: (context, sp, lp, _) {
              if (_loadingTopics || !lp.loaded) {
                return const Center(child: CircularProgressIndicator());
              }

              final children = sp.children;
              if (children.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.child_care_rounded,
                            size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'No Linked Children Found',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Connect a student account to view educational progress and statistics.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final studentId = _selectedStudentId ?? children.first.id;
              final xp = lp.getXp(studentId);
              final completed = lp.getCompletedLessonsCount(studentId);
              final accuracy = lp.getOverallAccuracy(studentId);
              final totalLessons = _totalLessons();
              final currentStreakCount = lp.getStreak(studentId);

              // Derive overall learning metrics
              final double avgAccuracy = accuracy.isNaN ? 0.0 : accuracy;
              final totalSeconds = lp.getTotalTimeSpent(studentId);
              final minutesSpent = (totalSeconds / 60).ceil();

              // Derive the next unlocked lesson to show as 'Current Lesson'
              String nextLessonTitle = 'All Completed! 🎉';
              final allMerged = [
                ...(_mathTopics ?? []),
                ...(_englishTopics ?? [])
              ];
              bool foundCurrent = false;
              for (final t in allMerged) {
                for (final l in t.lessons) {
                  if (!lp.isLessonCompleted(studentId, l.id) &&
                      lp.isLessonUnlocked(studentId, l.id, t.lessons)) {
                    nextLessonTitle = '${t.title}: ${l.title}';
                    foundCurrent = true;
                    break;
                  }
                }
                if (foundCurrent) break;
              }

              return FutureBuilder<Map<String, List<String>>>(
                future: lp.getWeakStrongTopics(studentId),
                builder: (context, snapshot) {
                  final weekTopics =
                      snapshot.data ?? {'weak': [], 'strong': []};

                  return ListView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 20),
                    children: [
                      if (children.length > 1)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: DropdownButtonFormField<String>(
                            value: studentId,
                            decoration: const InputDecoration(
                              labelText: 'Active Child',
                              border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(16))),
                            ),
                            items: children
                                .map((c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text(c.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                    ))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedStudentId = v),
                          ),
                        ),

                      // Section Title
                      Text(
                        'Learning Snapshot',
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900, letterSpacing: -0.2),
                      ),
                      const SizedBox(height: 12),

                      // Lessons Completed full-width card
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: Colors.green,
                                    size: 24),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Curriculum Mastery',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                              fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$completed / $totalLessons lessons completed',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.w900),
                                    ),
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Grid layout of metrics cards
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.45,
                        children: [
                          _buildStatCard(theme, colorScheme, 'Total XP', '$xp',
                              Icons.stars, Colors.amber),
                          _buildStatCard(
                              theme,
                              colorScheme,
                              'Daily Streak',
                              '$currentStreakCount days',
                              Icons.local_fire_department_rounded,
                              Colors.orange),
                          _buildStatCard(
                              theme,
                              colorScheme,
                              'Time Spent',
                              '$minutesSpent min',
                              Icons.timer_outlined,
                              Colors.purple),
                          _buildStatCard(
                              theme,
                              colorScheme,
                              'Accuracy',
                              '${(avgAccuracy * 100).toInt()}%',
                              Icons.insights_rounded,
                              Colors.blue),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Current Lesson Tracker Card
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(Icons.school_rounded,
                                    color: colorScheme.onSecondaryContainer,
                                    size: 24),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Current Lesson Target',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                              fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      nextLessonTitle,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.w900),
                                    ),
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      Text(
                        'Subject Completion Progress',
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900, letterSpacing: -0.2),
                      ),
                      const SizedBox(height: 12),
                      _buildSubjectProgress(
                          theme, colorScheme, lp, studentId, true),
                      const SizedBox(height: 10),
                      _buildSubjectProgress(
                          theme, colorScheme, lp, studentId, false),

                      // Weekly Progress Indicator
                      const SizedBox(height: 24),
                      Text(
                        'Weekly Learning Progress',
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900, letterSpacing: -0.2),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: List.generate(
                            7,
                            (index) {
                              final weekdayLabel = switch (index) {
                                0 => 'M',
                                1 => 'T',
                                2 => 'W',
                                3 => 'T',
                                4 => 'F',
                                5 => 'S',
                                6 => 'S',
                                _ => ''
                              };
                              // Highlight active days as completed if they have XP or lessons done
                              final isCompleted =
                                  index <= DateTime.now().weekday - 1 && xp > 0;
                              return Column(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: isCompleted
                                        ? Colors.green.withValues(alpha: 0.15)
                                        : Colors.grey.withValues(alpha: 0.1),
                                    child: Icon(
                                      isCompleted
                                          ? Icons.check_circle_rounded
                                          : Icons
                                              .radio_button_unchecked_rounded,
                                      color: isCompleted
                                          ? Colors.green
                                          : Colors.grey.shade400,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    weekdayLabel,
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: isCompleted
                                            ? Colors.green
                                            : Colors.grey),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),

                      if (weekTopics['strong']!.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Strong Topics',
                          style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900, letterSpacing: -0.2),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: weekTopics['strong']!
                              .map((t) => Chip(
                                    avatar: const Icon(Icons.star,
                                        size: 16, color: Colors.green),
                                    label: Text(t,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold)),
                                    backgroundColor:
                                        Colors.green.withValues(alpha: 0.1),
                                  ))
                              .toList(),
                        ),
                      ],
                      if (weekTopics['weak']!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Needs Practice',
                          style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900, letterSpacing: -0.2),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: weekTopics['weak']!
                              .map((t) => Chip(
                                    avatar: const Icon(Icons.trending_up,
                                        size: 16, color: Colors.orange),
                                    label: Text(t,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold)),
                                    backgroundColor:
                                        Colors.orange.withValues(alpha: 0.1),
                                  ))
                              .toList(),
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(ThemeData theme, ColorScheme colorScheme, String label,
      String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectProgress(ThemeData theme, ColorScheme colorScheme,
      LearningProvider lp, String studentId, bool isMath) {
    final topics = _topicsForSubject(isMath);
    final subjectName = isMath ? 'Mathematics' : 'English';
    final subjectColor = isMath ? Colors.blue : Colors.teal;

    int completed = 0;
    int total = 0;
    for (final topic in topics) {
      for (final lesson in topic.lessons) {
        total++;
        if (lp.isLessonCompleted(studentId, lesson.id)) completed++;
      }
    }
    final progress = total > 0 ? completed / total : 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: subjectColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isMath ? Icons.calculate : Icons.menu_book,
                color: subjectColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subjectName,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation(subjectColor),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$completed / $total lessons',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${(progress * 100).toInt()}%',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: subjectColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
