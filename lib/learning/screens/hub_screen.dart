import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/student_provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/aurora_background.dart';
import '../../widgets/aurora_card.dart';
import '../../widgets/student_card.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/responsive.dart';
import 'subject_screen.dart';
import 'achievements_screen.dart';
import 'progress_screen.dart';
import '../../features/learning/presentation/widgets/animated_lesson_card.dart'
    as rive_lesson;
import '../../features/learning_flame/presentation/widgets/animated_lesson_card.dart'
    as flame_lesson;
import '../../features/learning_flame/domain/models/lesson_models.dart';
import '../../features/learning_flame/domain/models/addition_lesson_config.dart';

class LearningHubScreen extends StatefulWidget {
  const LearningHubScreen({super.key});

  @override
  State<LearningHubScreen> createState() => _LearningHubScreenState();
}

class _LearningHubScreenState extends State<LearningHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sp = context.read<StudentProvider>();
      if (sp.children.isEmpty) {
        final auth = context.read<AuthProvider>();
        if (auth.user != null) {
          sp.loadChildren(auth.user!.id);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final desktop = isDesktop(context);

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded,
                          color: colorScheme.primary),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Back',
                    ),
                    const SizedBox(width: 4),
                    Text('Interactive Learning',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        )),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.emoji_events_outlined,
                                color: colorScheme.primary),
                            tooltip: 'Achievements',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const AchievementsScreen()),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.bar_chart_outlined,
                                color: colorScheme.primary),
                            tooltip: 'Progress Report',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const ProgressScreen()),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Consumer<StudentProvider>(
                  builder: (context, sp, _) {
                    if (sp.loadingChildren) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (sp.children.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.child_care_outlined,
                                size: 64, color: colorScheme.onSurfaceVariant),
                            const SizedBox(height: 16),
                            Text('No children linked to your account'),
                          ],
                        ),
                      );
                    }
                    return ResponsiveContent(
                      child: ListView(
                        padding: desktop
                            ? const EdgeInsets.fromLTRB(0, 8, 0, 24)
                            : const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: [
                          AuroraCard(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(Icons.auto_awesome,
                                      color: colorScheme.primary, size: 28),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Interactive Learning',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          )),
                                      Text('Learn by doing!',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          )),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          // --- Interactive Beta Cards ---
                          _BetaLessonCard(),
                          const SizedBox(height: 12),
                          _FlameBetaLessonCard(),
                          const SizedBox(height: 24),
                          Text('Choose a Child',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              )),
                          const SizedBox(height: 14),
                          ...sp.children.map((student) => StudentCard(
                                student: student,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SubjectSelectionScreen(
                                        student: student),
                                  ),
                                ),
                              )),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive Beta – Rive-powered Addition Lesson Card
/// Tap "Try Beta" to open the full-screen interactive lesson.
class _BetaLessonCard extends StatelessWidget {
  const _BetaLessonCard();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: cs.tertiaryContainer.withValues(alpha: 0.55),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cs.tertiary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.science_rounded, color: cs.tertiary, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Interactive Beta',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  )),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: cs.tertiary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('RIVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            )),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('Addition Lesson Card – 60fps',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          )),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const _RiveLessonPage(),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text('Try Beta'),
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RiveLessonPage extends StatelessWidget {
  const _RiveLessonPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Addition – Rive Beta'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: rive_lesson.AnimatedLessonCard(
              onStart: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Rive Addition Lesson started! 🎉'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive Beta – Flame + Lottie Addition Lesson Card
class _FlameBetaLessonCard extends StatelessWidget {
  const _FlameBetaLessonCard();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: cs.secondaryContainer.withValues(alpha: 0.72),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cs.secondary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.local_fire_department_rounded,
                  color: cs.secondary, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Interactive Beta',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF6D00),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('FLAME',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('Addition – Lottie + Flame • drag & drop',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: cs.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const _FlameLessonPage()),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text('Try Beta'),
              style: FilledButton.styleFrom(
                backgroundColor: cs.secondaryContainer,
                foregroundColor: cs.onSecondaryContainer,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlameLessonPage extends StatefulWidget {
  const _FlameLessonPage();

  @override
  State<_FlameLessonPage> createState() => _FlameLessonPageState();
}

class _FlameLessonPageState extends State<_FlameLessonPage> {
  LessonDefinition? _selectedDefinition;
  LessonConfig? _selectedConfig;

  final List<Map<String, dynamic>> _availableLessons = [
    {
      'definition': const LessonDefinition(
        id: 'addition_adventure',
        title: 'Addition Adventure',
        subtitle: 'Drag & Drop – Flame & Lottie Powered',
        description:
            'Solve fun addition equations by dragging floating bubbles into the dotted answer target.',
        subject: LessonSubject.math,
        difficultyRating: 1,
        estimatedMinutes: 8,
        defaultXpReward: 50,
        badgeLabel: 'Flame Hero',
        themePrimaryColor: Color(0xFFFF6D00),
      ),
      'config': AdditionLessonConfig(),
    },
    {
      'definition': const LessonDefinition(
        id: 'subtraction_showdown',
        title: 'Subtraction Showdown',
        subtitle: 'Take Away Challenge',
        description:
            'Solve subtraction problems adaptively. Drag correct numbers to count down and win!',
        subject: LessonSubject.math,
        difficultyRating: 2,
        estimatedMinutes: 10,
        defaultXpReward: 60,
        badgeLabel: 'Minus Master',
        themePrimaryColor: Color(0xFFE91E63),
      ),
      'config': SubtractionLessonConfig(),
    }
  ];

  @override
  Widget build(BuildContext context) {
    if (_selectedDefinition != null && _selectedConfig != null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_selectedDefinition!.title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              setState(() {
                _selectedDefinition = null;
                _selectedConfig = null;
              });
            },
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: flame_lesson.AnimatedLessonCard(
                definition: _selectedDefinition!,
                config: _selectedConfig!,
                onStart: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Started ${_selectedDefinition!.title}! 🔥'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Flame Beta Lessons')),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _availableLessons.length,
        itemBuilder: (context, index) {
          final lesson = _availableLessons[index];
          final def = lesson['definition'] as LessonDefinition;
          final config = lesson['config'] as LessonConfig;

          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: def.themePrimaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.star_rounded,
                    color: def.themePrimaryColor, size: 28),
              ),
              title: Text(
                def.title,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(def.subtitle),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                setState(() {
                  _selectedDefinition = def;
                  _selectedConfig = config;
                });
              },
            ),
          );
        },
      ),
    );
  }
}
