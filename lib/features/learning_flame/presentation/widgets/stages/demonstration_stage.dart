import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../lesson_button.dart';
import '../../../domain/managers/audio_manager.dart';

class DemonstrationStageWidget extends StatefulWidget {
  final LessonDefinition definition;
  final VoidCallback onNext;

  const DemonstrationStageWidget({
    super.key,
    required this.definition,
    required this.onNext,
  });

  @override
  State<DemonstrationStageWidget> createState() =>
      _DemonstrationStageWidgetState();
}

class _DemonstrationStageWidgetState extends State<DemonstrationStageWidget> {
  final List<bool> _demoTappedItems = [false, false, false, false, false];
  int _demoTapCount = 0;

  void _triggerVoicePrompt(String text) {
    InteractiveLessonAudioManager.instance.speakNarration(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final emoji = widget.definition.explanationItemEmoji;
    final totalCount = widget.definition.explanationGroupASize +
        widget.definition.explanationGroupBSize;

    return Column(
      key: const ValueKey('stage_demonstration'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Hands-On Counting!",
          style:
              theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          "Tap each floating object one-by-one to count them into the basket. Progress: $_demoTapCount / $totalCount",
          style:
              theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 20),

        // Overflow-proof container wrapping children inside a FittedBox
        Center(
          child: Container(
            height: 130,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1B1B2A) : const Color(0xFFF3F5FC),
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  totalCount,
                  (index) {
                    final isTapped = _demoTappedItems[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6.0),
                      child: GestureDetector(
                        onTap: isTapped
                            ? null
                            : () {
                                InteractiveLessonAudioManager.instance
                                    .playSystemSound('correct');
                                setState(() {
                                  _demoTappedItems[index] = true;
                                  _demoTapCount++;
                                });
                                final tapText = switch (_demoTapCount) {
                                  1 => "One!",
                                  2 => "Two!",
                                  3 => "Three!",
                                  4 => "Four!",
                                  5 => "Five!",
                                  _ => "$_demoTapCount"
                                };
                                _triggerVoicePrompt(tapText);
                                if (_demoTapCount == totalCount) {
                                  _triggerVoicePrompt(
                                      "Brilliant job! All objects counted. You are ready for practice!");
                                }
                              },
                        child: Opacity(
                          opacity: isTapped ? 0.35 : 1.0,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.elasticOut,
                            transform: Matrix4.diagonal3Values(
                                isTapped ? 0.85 : 1.15,
                                isTapped ? 0.85 : 1.15,
                                1.0),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isTapped
                                  ? Colors.transparent
                                  : cs.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: isTapped
                                  ? []
                                  : [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.08),
                                        blurRadius: 6,
                                        offset: const Offset(0, 3),
                                      )
                                    ],
                            ),
                            child: Text(emoji,
                                style: const TextStyle(fontSize: 34)),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 24),
        if (_demoTapCount == totalCount)
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Let's Practice!",
              icon: Icons.checklist_rounded,
              onPressed: widget.onNext,
              color: widget.definition.themePrimaryColor,
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Count Them First",
              icon: Icons.lock_outline_rounded,
              onPressed: null,
              color: widget.definition.themePrimaryColor,
            ),
          ),
      ],
    );
  }
}
