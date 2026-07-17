import 'package:flutter/material.dart';
import '../../domain/models/lesson_models.dart';
import '../../domain/models/addition_lesson_config.dart';
import '../widgets/animated_lesson_card.dart';

class AdditionLessonFlameDemo extends StatefulWidget {
  const AdditionLessonFlameDemo({super.key});

  @override
  State<AdditionLessonFlameDemo> createState() =>
      _AdditionLessonFlameDemoState();
}

class _AdditionLessonFlameDemoState extends State<AdditionLessonFlameDemo> {
  ThemeMode _mode = ThemeMode.system;
  double _textScale = 1.0;
  int _starts = 0;

  // Generic Lesson Metadata and Configuration Setup
  final LessonDefinition _additionDefinition = const LessonDefinition(
    id: 'addition_adventure',
    title: 'Addition Adventure',
    subtitle: 'Drag & Drop – Flame & Lottie Powered',
    description:
        'Solve fun addition equations by dragging floating bubbles into the dotted answer target. Supports full Material 3, Dark Mode, accessibility systems, and silky 60 FPS gameplay!',
    subject: LessonSubject.math,
    difficultyRating: 1,
    estimatedMinutes: 8,
    defaultXpReward: 50,
    badgeLabel: 'Flame Hero',
  );

  final LessonConfig _additionConfig = AdditionLessonConfig();

  @override
  Widget build(BuildContext context) {
    final light = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFF6D00),
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    );
    final dark = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFF6D00),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'Addition – Lottie + Flame',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: _mode,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(_textScale)),
        child: child!,
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Addition – Flame Beta',
              style: TextStyle(fontWeight: FontWeight.w700)),
          actions: [
            IconButton(
              tooltip: 'Toggle theme',
              icon: Icon(_mode == ThemeMode.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded),
              onPressed: () => setState(() => _mode =
                  _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark),
            ),
            PopupMenuButton<double>(
              initialValue: _textScale,
              onSelected: (v) => setState(() => _textScale = v),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 1.0, child: Text('Text 100%')),
                PopupMenuItem(value: 1.3, child: Text('Text 130%')),
                PopupMenuItem(value: 1.7, child: Text('Text 170%')),
                PopupMenuItem(value: 2.0, child: Text('Text 200%')),
              ],
              icon: const Icon(Icons.text_fields_rounded),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                AnimatedLessonCard(
                  definition: _additionDefinition,
                  config: _additionConfig,
                  onStart: () {
                    setState(() => _starts++);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Flame lesson started! (start #$_starts) 🔥'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  'Starts: $_starts • Lottie character • Flame drag-and-drop • 60 FPS',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'assets/lottie/math_buddy_*.json • flame: ^1.32.0 • lottie: ^3.3.1',
                  style: Theme.of(context).textTheme.labelSmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void main() => runApp(const AdditionLessonFlameDemo());
