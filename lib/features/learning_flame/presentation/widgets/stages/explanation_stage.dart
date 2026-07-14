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
  bool _explanationMerged = false;
  final List<double> _explanationScales = [1.0, 1.0, 1.0, 1.0, 1.0];
  int _explanationCountIndex = 0;

  void _triggerVoicePrompt(String text) {
    InteractiveLessonAudioManager.instance.speakNarration(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final emoji = widget.definition.explanationItemEmoji;
    final aSize = widget.definition.explanationGroupASize;
    final bSize = widget.definition.explanationGroupBSize;

    return Column(
      key: const ValueKey('stage_explanation'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.definition.explanationTitle,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          "Let's count our groups. Tap 'Combine & Count' to merge them into a single equation!",
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 20),

        // Visual Merging Interface
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Group A
                Column(
                  children: [
                    Text("Group A", style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      children: List.generate(
                        aSize,
                        (index) => Transform.scale(
                          scale: _explanationScales[index],
                          child: Text(emoji, style: const TextStyle(fontSize: 32)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text("$aSize", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(width: 16),
                Text(
                  _explanationMerged ? "+" : "and",
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.primary),
                ),
                const SizedBox(width: 16),
                // Group B
                Column(
                  children: [
                    Text("Group B", style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      children: List.generate(
                        bSize,
                        (index) => Transform.scale(
                          scale: _explanationScales[aSize + index],
                          child: Text(emoji, style: const TextStyle(fontSize: 32)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text("$bSize", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  ],
                ),

                if (_explanationMerged) ...[
                  const SizedBox(width: 16),
                  Text("=", style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.primary)),
                  const SizedBox(width: 16),
                  // Result
                  Column(
                    children: [
                      Text("Total", style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold, color: cs.primary)),
                      const SizedBox(height: 6),
                      Text(
                        _explanationCountIndex > 0 ? "$_explanationCountIndex" : "?",
                        style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: cs.primary),
                      ),
                    ],
                  ),
                ]
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),
        if (!_explanationMerged)
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Combine & Count",
              icon: Icons.call_merge_rounded,
              onPressed: () async {
                InteractiveLessonAudioManager.instance.playSystemSound('correct');
                setState(() {
                  _explanationMerged = true;
                  _explanationCountIndex = 0;
                });
                _triggerVoicePrompt("Let's combine them! Now count all of them together.");

                // Let's count them one by one visually with spring scale animations
                for (int i = 0; i < (aSize + bSize); i++) {
                  await Future.delayed(const Duration(milliseconds: 450));
                  if (!mounted) return;
                  setState(() {
                    _explanationScales[i] = 1.35;
                    _explanationCountIndex = i + 1;
                  });
                  final numberWord = switch (i + 1) {
                    1 => "One",
                    2 => "Two",
                    3 => "Three",
                    4 => "Four",
                    5 => "Five",
                    _ => "${i + 1}"
                  };
                  _triggerVoicePrompt(numberWord);

                  await Future.delayed(const Duration(milliseconds: 200));
                  if (!mounted) return;
                  setState(() {
                    _explanationScales[i] = 1.0;
                  });
                }

                await Future.delayed(const Duration(milliseconds: 400));
                _triggerVoicePrompt("Fantastic! Combined sum is $_explanationCountIndex!");
              },
              color: widget.definition.themePrimaryColor,
            ),
          )
        else if (_explanationCountIndex == (aSize + bSize))
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Now You Try It!",
              icon: Icons.star_rounded,
              onPressed: widget.onNext,
              color: widget.definition.themePrimaryColor,
            ),
          ),
      ],
    );
  }
}
