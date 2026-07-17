import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../lesson_button.dart';
import '../lesson_character.dart';

class SuccessStageWidget extends StatelessWidget {
  final LessonDefinition definition;
  final VoidCallback onNext;

  const SuccessStageWidget({
    super.key,
    required this.definition,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isWide = MediaQuery.of(context).size.width > 560;

    return Column(
      key: const ValueKey('stage_success'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Mission Accomplished!",
          style:
              theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          "You completed the active mini-game stage flawlessly!",
          style:
              theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        Center(
          child: LessonCharacter(
            size: isWide ? 200 : 170,
            isHappy: true,
            idleLottieAsset: definition.idleLottieAsset,
            celebrateLottieAsset: definition.celebrateLottieAsset,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "Check Rewards",
            icon: Icons.emoji_events_rounded,
            onPressed: onNext,
            color: definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }
}
