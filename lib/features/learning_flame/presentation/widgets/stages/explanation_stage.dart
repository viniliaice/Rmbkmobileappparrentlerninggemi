import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../lesson_button.dart';
import '../../../domain/managers/audio_manager.dart';

class ExplanationStageWidget extends StatefulWidget {
  final LessonDefinition definition;
  final VoidCallback onNext;

  const ExplanationStageWidget({
    super.key,
    required this.definition,
    required this.onNext,
  });

  @override
  State<ExplanationStageWidget> createState() => _ExplanationStageWidgetState();
}

class _ExplanationStageWidgetState extends State<ExplanationStageWidget> {
  bool _actionTriggered = false;
  final List<double> _scales = List.generate(10, (_) => 1.0);
  int _counterIndex = 0;
  final List<bool> _subtractionCrossed = List.generate(5, (_) => false);

  void _triggerVoicePrompt(String text) {
    InteractiveLessonAudioManager.instance.speakNarration(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final topic = widget.definition.topicId ?? '';

    Widget content;
    String actionLabel = "Learn Concept";
    IconData actionIcon = Icons.school_rounded;
    VoidCallback? onActionTap;

    // 1. COUNTING TOPIC
    if (topic == 'counting') {
      actionLabel = "Count Objects";
      actionIcon = Icons.pin_rounded;
      onActionTap = () async {
        InteractiveLessonAudioManager.instance.playSystemSound('correct');
        setState(() {
          _actionTriggered = true;
          _counterIndex = 0;
        });
        _triggerVoicePrompt("Let's count these items one by one!");
        for (int i = 0; i < 5; i++) {
          await Future.delayed(const Duration(milliseconds: 500));
          if (!mounted) return;
          setState(() {
            _scales[i] = 1.4;
            _counterIndex = i + 1;
          });
          final text = switch (i + 1) {
            1 => "One!",
            2 => "Two!",
            3 => "Three!",
            4 => "Four!",
            5 => "Five!",
            _ => "${i + 1}"
          };
          _triggerVoicePrompt(text);
          await Future.delayed(const Duration(milliseconds: 200));
          if (!mounted) return;
          setState(() {
            _scales[i] = 1.0;
          });
        }
        await Future.delayed(const Duration(milliseconds: 400));
        _triggerVoicePrompt("Incredible! We counted 5 items in total.");
      };

      content = Column(
        children: [
          Text(
              "Let's practice counting forward. Touch each balloon to count together!",
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Transform.scale(
                  scale: _scales[index],
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: index < _counterIndex
                          ? cs.primaryContainer
                          : cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('🎈', style: TextStyle(fontSize: 30)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _counterIndex > 0
                ? "Total Count: $_counterIndex"
                : "Tap below to start counting!",
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
          ),
        ],
      );
    }
    // 2. ADDITION TOPIC
    else if (topic == 'addition') {
      actionLabel = "Combine & Count";
      actionIcon = Icons.add_circle_outline_rounded;
      onActionTap = () async {
        InteractiveLessonAudioManager.instance.playSystemSound('correct');
        setState(() {
          _actionTriggered = true;
          _counterIndex = 0;
        });
        _triggerVoicePrompt(
            "Let's add group A and group B! Count them altogether.");
        for (int i = 0; i < 5; i++) {
          await Future.delayed(const Duration(milliseconds: 500));
          if (!mounted) return;
          setState(() {
            _scales[i] = 1.35;
            _counterIndex = i + 1;
          });
          final text = switch (i + 1) {
            1 => "One!",
            2 => "Two!",
            3 => "Three!",
            4 => "Four!",
            5 => "Five!",
            _ => "${i + 1}"
          };
          _triggerVoicePrompt(text);
          await Future.delayed(const Duration(milliseconds: 200));
          if (!mounted) return;
          setState(() {
            _scales[i] = 1.0;
          });
        }
        await Future.delayed(const Duration(milliseconds: 400));
        _triggerVoicePrompt("Excellent! Three plus two equals five!");
      };

      content = Column(
        children: [
          Text(
              "Addition means combining two separate groups into a single total.",
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Group A
                Row(
                  children: List.generate(
                    2,
                    (i) => Transform.scale(
                      scale: _scales[i],
                      child: const Text('🍎', style: TextStyle(fontSize: 28)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text("+",
                    style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold, color: cs.primary)),
                const SizedBox(width: 10),
                // Group B
                Row(
                  children: List.generate(
                    3,
                    (i) => Transform.scale(
                      scale: _scales[2 + i],
                      child: const Text('🍎', style: TextStyle(fontSize: 28)),
                    ),
                  ),
                ),
                if (_actionTriggered) ...[
                  const SizedBox(width: 10),
                  Text("=",
                      style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold, color: cs.primary)),
                  const SizedBox(width: 10),
                  Text("$_counterIndex",
                      style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900, color: cs.primary)),
                ]
              ],
            ),
          ),
        ],
      );
    }
    // 3. SUBTRACTION TOPIC
    else if (topic == 'subtraction') {
      actionLabel = "Take Away 2";
      actionIcon = Icons.remove_circle_outline_rounded;
      onActionTap = () async {
        InteractiveLessonAudioManager.instance.playSystemSound('correct');
        setState(() {
          _actionTriggered = true;
          _counterIndex = 5;
        });
        _triggerVoicePrompt(
            "Let's take away two items from five! Watch carefully.");
        await Future.delayed(const Duration(milliseconds: 600));
        if (!mounted) return;
        setState(() {
          _subtractionCrossed[4] = true;
          _counterIndex = 4;
        });
        _triggerVoicePrompt("One taken away, four left!");
        await Future.delayed(const Duration(milliseconds: 1000));
        if (!mounted) return;
        setState(() {
          _subtractionCrossed[3] = true;
          _counterIndex = 3;
        });
        _triggerVoicePrompt("Two taken away, three left!");
        await Future.delayed(const Duration(milliseconds: 600));
        _triggerVoicePrompt("Superb! Five minus two equals three!");
      };

      content = Column(
        children: [
          Text(
              "Subtraction means taking away items from a group and counting what is left.",
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: _subtractionCrossed[index] ? 0.25 : 1.0,
                      child: const Text('⭐', style: TextStyle(fontSize: 32)),
                    ),
                    if (_subtractionCrossed[index])
                      const Icon(Icons.close, color: Colors.red, size: 36),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _actionTriggered
                ? "Remaining: $_counterIndex"
                : "We start with 5 stars.",
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
          ),
        ],
      );
    }
    // 4. FRACTIONS TOPIC
    else if (topic == 'fractions') {
      actionLabel = "Explore Parts";
      actionIcon = Icons.pie_chart_outline_rounded;
      onActionTap = () {
        setState(() => _actionTriggered = true);
        _triggerVoicePrompt(
            "A fraction represents equal parts of a whole shape! This shape is divided into four equal sectors. One shaded sector represents one fourth of the shape.");
      };

      content = Column(
        children: [
          Text("Fractions help us divide a whole item into equal portions.",
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: cs.primary, width: 3),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        color: cs.primary.withValues(alpha: 0.35),
                        child: const Center(
                            child: Text("1/2",
                                style: TextStyle(fontWeight: FontWeight.bold))),
                      ),
                    ),
                    Container(width: 3, color: cs.primary),
                    Expanded(
                      child: Container(
                        color: Colors.transparent,
                        child: const Center(
                            child: Text("1/2",
                                style: TextStyle(fontWeight: FontWeight.bold))),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text("This circle is divided into 2 equal parts!",
              style: theme.textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ],
      );
    }
    // 5. OTHER MATH TOPICS (Geometry, Time, Money, Measurement)
    else if (widget.definition.subject == LessonSubject.math) {
      actionLabel = "Read Worked Example";
      actionIcon = Icons.visibility_rounded;
      onActionTap = () {
        setState(() => _actionTriggered = true);
        _triggerVoicePrompt(
            "Let's review this together. ${widget.definition.description}");
      };

      content = Column(
        children: [
          Text("Mathematical Core Concept Explanation:",
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold, color: cs.primary)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.primary.withValues(alpha: 0.15)),
            ),
            child: Text(
              widget.definition.description,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    }
    // 6. ENGLISH TOPICS (Phonics, Grammar, Vocabulary, Storytelling, Writing)
    else {
      actionLabel = "Listen & Model";
      actionIcon = Icons.volume_up_rounded;
      onActionTap = () {
        setState(() => _actionTriggered = true);
        _triggerVoicePrompt(
            "Let's learn this language rule. ${widget.definition.description}");
      };

      content = Column(
        children: [
          Text("Language Modeling & Explanation:",
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold, color: cs.primary)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Text(
                  widget.definition.title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.definition.description,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(height: 1.4, fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      key: const ValueKey('stage_explanation_v2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.menu_book_rounded, color: cs.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.definition.explanationTitle,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        content,
        const SizedBox(height: 24),
        if (!_actionTriggered)
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: actionLabel,
              icon: actionIcon,
              onPressed: onActionTap,
              color: widget.definition.themePrimaryColor,
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Continue Adventure!",
              icon: Icons.arrow_forward_rounded,
              onPressed: widget.onNext,
              color: widget.definition.themePrimaryColor,
            ),
          ),
      ],
    );
  }
}
