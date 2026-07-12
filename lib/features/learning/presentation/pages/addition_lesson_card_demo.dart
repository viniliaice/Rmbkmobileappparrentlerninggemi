import 'package:flutter/material.dart';
import '../widgets/animated_lesson_card.dart';

/// Production demo for the Addition Lesson Card
/// - Material 3
/// - Light / Dark toggle
/// - Accessibility text scale preview
class AdditionLessonCardDemo extends StatefulWidget {
  const AdditionLessonCardDemo({super.key});

  @override
  State<AdditionLessonCardDemo> createState() => _AdditionLessonCardDemoState();
}

class _AdditionLessonCardDemoState extends State<AdditionLessonCardDemo> {
  ThemeMode _mode = ThemeMode.system;
  double _textScale = 1.0;
  int _starts = 0;
  bool _completed = false;

  @override
  Widget build(BuildContext context) {
    final lightTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF5B7CFF),
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    );
    final darkTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF5B7CFF),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'Addition Lesson Card – Rive',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: _mode,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(_textScale)),
        child: child!,
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Addition Lesson Card',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          centerTitle: false,
          actions: [
            IconButton(
              tooltip: 'Toggle light / dark',
              icon: Icon(_mode == ThemeMode.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded),
              onPressed: () => setState(() {
                _mode =
                    _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
              }),
            ),
            PopupMenuButton<double>(
              tooltip: 'Text scale (a11y)',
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
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                AnimatedLessonCard(
                  title: 'Addition Adventure',
                  subtitle: 'Add numbers together',
                  description:
                      'Learn to add numbers up to 20 with fun visual counting. Tap the Math Racer to wave hello! Perfect for young mathematicians aged 5-8.',
                  difficulty: 1,
                  durationMinutes: 8,
                  xpReward: 50,
                  badgeLabel: 'Plus Hero',
                  isCompleted: _completed,
                  onStart: () {
                    setState(() {
                      _starts++;
                      _completed = true;
                    });
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Lesson started!  (start #$_starts)  🚀'),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Starts: $_starts  •  Tap the character to wave  •  60 FPS',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Rive: assets/rive/math_racer.riv  •  StateMachine: bumpy',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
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

void main() => runApp(const AdditionLessonCardDemo());
