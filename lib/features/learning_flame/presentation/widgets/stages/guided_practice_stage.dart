import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../../../domain/managers/audio_manager.dart';

class GuidedPracticeStageWidget extends StatefulWidget {
  final LessonDefinition definition;
  final ValueChanged<int> onAddScore;
  final VoidCallback onCorrectAnswer;

  const GuidedPracticeStageWidget({
    super.key,
    required this.definition,
    required this.onAddScore,
    required this.onCorrectAnswer,
  });

  @override
  State<GuidedPracticeStageWidget> createState() => _GuidedPracticeStageWidgetState();
}

class _GuidedPracticeStageWidgetState extends State<GuidedPracticeStageWidget> {
  String? _activeHint;

  void _triggerVoicePrompt(String text) {
    InteractiveLessonAudioManager.instance.speakNarration(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      key: const ValueKey('stage_guided'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Guided Practice",
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          "Select the correct answer below. We'll show you tips if you get stuck!",
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1F1B2E) : const Color(0xFFF3F1FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
          ),
          child: Center(
            child: Text(
              widget.definition.activities.isNotEmpty
                  ? widget.definition.activities.first.instruction
                  : "5 + 3 = ?",
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: cs.primary),
            ),
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          children: _buildPracticeChoices(cs),
        ),
        const SizedBox(height: 14),
        if (_activeHint != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline_rounded, color: Colors.amber.shade800, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _activeHint!,
                    style: TextStyle(color: Colors.amber.shade900, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _buildPracticeChoices(ColorScheme cs) {
    if (widget.definition.activities.isEmpty || widget.definition.activities.first.questions.isEmpty) {
      return [
        _buildChoiceButton("6", false, cs),
        _buildChoiceButton("8", true, cs),
        _buildChoiceButton("9", false, cs),
        _buildChoiceButton("10", false, cs),
      ];
    }
    final firstQ = widget.definition.activities.first.questions.first;
    return firstQ.choices.map((choice) {
      final isCorrect = choice.trim().toLowerCase() == firstQ.correctAnswer.trim().toLowerCase();
      return _buildChoiceButton(choice, isCorrect, cs);
    }).toList();
  }

  Widget _buildChoiceButton(String text, bool isCorrect, ColorScheme cs) {
    return Semantics(
      button: true,
      label: 'Choose option $text',
      child: OutlinedButton(
        onPressed: () {
          if (isCorrect) {
            InteractiveLessonAudioManager.instance.playSystemSound('correct');
            _triggerVoicePrompt("Brilliant job! That is absolutely correct.");
            widget.onAddScore(10);
            widget.onCorrectAnswer();
          } else {
            InteractiveLessonAudioManager.instance.playSystemSound('incorrect');
            setState(() {
              _activeHint = widget.definition.activities.isNotEmpty && widget.definition.activities.first.questions.isNotEmpty
                  ? widget.definition.activities.first.questions.first.hint ?? "Try again! You can do it!"
                  : "Let's review the question together.";
            });
            _triggerVoicePrompt(_activeHint!);
          }
        },
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: cs.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
