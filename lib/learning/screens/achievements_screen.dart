import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/student_provider.dart';
import '../../theme/aurora_background.dart';
import '../provider.dart';
import '../widgets/badge.dart';
import '../../widgets/responsive_content.dart';

class AchievementsScreen extends StatefulWidget {
  final String? studentId;
  const AchievementsScreen({super.key, this.studentId});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  String? _selectedStudentId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Achievements')),
      body: AuroraBackground(
        child: Consumer2<StudentProvider, LearningProvider>(
          builder: (context, sp, lp, _) {
            if (!lp.loaded) {
              return const Center(child: CircularProgressIndicator());
            }
            final children = sp.children;
            if (children.isEmpty) {
              return const Center(
                  child: Text('No children linked to your account.'));
            }
            final studentId =
                widget.studentId ?? _selectedStudentId ?? children.first.id;
            final unlockedAchievements = lp.getUnlockedAchievements(studentId);
            final unlockedCount = lp.getUnlockedCount(studentId);
            final achievements = LearningProvider.achievements;

            return ResponsiveContent(
              child: Column(
                children: [
                  if (children.length > 1 && widget.studentId == null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: DropdownButtonFormField<String>(
                        value: studentId,
                        decoration: const InputDecoration(
                          labelText: 'Active Child',
                          border: OutlineInputBorder(),
                        ),
                        items: children.map((student) {
                          return DropdownMenuItem(
                            value: student.id,
                            child: Text(student.name),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedStudentId = val;
                          });
                        },
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: achievements.length + 2,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _buildHeader(
                              theme, colorScheme, unlockedCount);
                        }
                        if (index == 1) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                                '$unlockedCount / ${lp.totalAchievements} Unlocked',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                )),
                          );
                        }
                        final ach = achievements[index - 2];
                        final unlocked = unlockedAchievements.contains(ach.id);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                AchievementBadgeWidget(
                                  achievement: ach,
                                  unlocked: unlocked,
                                  size: 52,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(ach.name,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color:
                                                unlocked ? null : Colors.grey,
                                          )),
                                      const SizedBox(height: 2),
                                      Text(ach.description,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: unlocked
                                                ? colorScheme.onSurfaceVariant
                                                : Colors.grey,
                                          )),
                                    ],
                                  ),
                                ),
                                Icon(
                                  unlocked
                                      ? Icons.check_circle
                                      : Icons.lock_outline,
                                  color: unlocked ? Colors.green : Colors.grey,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(
      ThemeData theme, ColorScheme colorScheme, int unlockedCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.amber, Colors.orange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.emoji_events_rounded,
                color: Colors.white, size: 36),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Achievements',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    )),
                Text('$unlockedCount unlocked',
                    style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
