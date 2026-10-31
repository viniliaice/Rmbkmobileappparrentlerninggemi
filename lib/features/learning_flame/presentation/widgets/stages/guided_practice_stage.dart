import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../lesson_button.dart';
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
  State<GuidedPracticeStageWidget> createState() =>
      _GuidedPracticeStageWidgetState();
}

class _GuidedPracticeStageWidgetState extends State<GuidedPracticeStageWidget> {
  String? _activeHint;
  String? _wrongExplanation;
  bool _isCorrectSelected = false;
  final Set<String> _selectedWrongAnswers = {};

  void _triggerVoicePrompt(String text) {
    InteractiveLessonAudioManager.instance.speakNarration(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (_isCorrectSelected) {
      // High-fidelity mastery-oriented explanation card after correct answer selection
      final explanationText =
          "Excellent job! That is correct. ${widget.definition.subtitle}. We have successfully mastered this concept! Let's continue to the games!";
      return Column(
        key: const ValueKey('guided_success_explanation'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.stars_rounded, color: Colors.amber.shade700, size: 28),
              const SizedBox(width: 10),
              Text(
                "Brilliant! Correct!",
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w900, color: cs.primary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Concept Explanation:",
                  style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold, color: cs.primary),
                ),
                const SizedBox(height: 6),
                Text(
                  explanationText,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Continue to Games!",
              icon: Icons.sports_esports_rounded,
              onPressed: () {
                widget.onCorrectAnswer();
              },
              color: widget.definition.themePrimaryColor,
            ),
          ),
        ],
      );
    }

    return Column(
      key: const ValueKey('stage_guided_v2'),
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
              child: Icon(Icons.assignment_turned_in_rounded,
                  color: cs.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              "Guided Practice",
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          "Select the correct answer. Tips are shown on wrong choices!",
          style:
              theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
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
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w900, color: cs.primary),
              textAlign: TextAlign.center,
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
        if (_wrongExplanation != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade300),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    color: Colors.orange.shade800, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _wrongExplanation!,
                    style: TextStyle(
                        color: Colors.orange.shade900,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          )
        else if (_activeHint != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline_rounded,
                    color: Colors.amber.shade800, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _activeHint!,
                    style: TextStyle(
                        color: Colors.amber.shade900,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _buildPracticeChoices(ColorScheme cs) {
    if (widget.definition.activities.isEmpty ||
        widget.definition.activities.first.questions.isEmpty) {
      return [
        _buildChoiceButton("6", false, cs),
        _buildChoiceButton("8", true, cs),
        _buildChoiceButton("9", false, cs),
        _buildChoiceButton("10", false, cs),
      ];
    }
    final firstQ = widget.definition.activities.first.questions.first;
    return firstQ.choices.map((choice) {
      final isCorrect = choice.trim().toLowerCase() ==
          firstQ.correctAnswer.trim().toLowerCase();
      return _buildChoiceButton(choice, isCorrect, cs);
    }).toList();
  }

  Widget _buildChoiceButton(String text, bool isCorrect, ColorScheme cs) {
    final hasBeenSelectedWrong = _selectedWrongAnswers.contains(text);

    return Semantics(
      button: true,
      label: 'Choose option $text',
      child: OutlinedButton(
        onPressed: _isCorrectSelected || hasBeenSelectedWrong
            ? null
            : () {
                if (isCorrect) {
                  InteractiveLessonAudioManager.instance
                      .playSystemSound('correct');
                  widget.onAddScore(10);
                  setState(() {
                    _isCorrectSelected = true;
                  });
                  _triggerVoicePrompt(
                      "Brilliant job! That is absolutely correct. ${widget.definition.subtitle}.");
                } else {
                  InteractiveLessonAudioManager.instance
                      .playSystemSound('incorrect');
                  setState(() {
                    _selectedWrongAnswers.add(text);
                    _activeHint = widget.definition.activities.isNotEmpty &&
                            widget.definition.activities.first.questions
                                .isNotEmpty
                        ? widget.definition.activities.first.questions.first
                                .hint ??
                            "Try again! You can do it!"
                        : "Let's review the question together.";

                    // Compute dynamic off-by-one or common wrong-choice explanation
                    final firstQ =
                        widget.definition.activities.first.questions.first;
                    final correctNum = double.tryParse(firstQ.correctAnswer);
                    final chosenNum = double.tryParse(text);
                    if (correctNum != null && chosenNum != null) {
                      final diff = (correctNum - chosenNum).abs();
                      if (diff == 1) {
                        _wrongExplanation =
                            "Close! You are just off by one. Count carefully and try again!";
                      } else {
                        _wrongExplanation =
                            "That is a bit too far off. Try counting the visual items again!";
                      }
                    } else {
                      _wrongExplanation = "That is not quite it. Keep trying!";
                    }
                  });
                  _triggerVoicePrompt(_wrongExplanation ?? _activeHint!);
                }
              },
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color:
                hasBeenSelectedWrong ? Colors.red.shade300 : cs.outlineVariant,
            width: hasBeenSelectedWrong ? 2 : 1,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 12),
          backgroundColor: hasBeenSelectedWrong
              ? Colors.red.shade50.withValues(alpha: 0.3)
              : null,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: hasBeenSelectedWrong ? Colors.red.shade700 : null,
            decoration:
                hasBeenSelectedWrong ? TextDecoration.lineThrough : null,
          ),
        ),
      ),
    );
  }
}
