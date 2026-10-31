import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../lesson_button.dart';
import '../lesson_character.dart';

class WelcomeStageWidget extends StatelessWidget {
  final LessonDefinition definition;
  final VoidCallback onTapBuddy;
  final VoidCallback onNext;

  const WelcomeStageWidget({
    super.key,
    required this.definition,
    required this.onTapBuddy,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isWide = MediaQuery.of(context).size.width > 560;

    return Column(
      key: const ValueKey('stage_welcome_char'),
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Meet Your Friend!",
          style:
              theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          "I am your buddy, and we are going to explore wonderful things together today! Tap me to hear my welcome greeting!",
          style:
              theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Center(
          child: LessonCharacter(
            size: isWide ? 210 : 180,
            isHappy: true,
            onTap: onTapBuddy,
            semanticLabel: 'Lottie character welcoming you',
            idleLottieAsset: definition.idleLottieAsset,
            celebrateLottieAsset: definition.celebrateLottieAsset,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "What's our goal?",
            icon: Icons.flag_rounded,
            onPressed: onNext,
            color: definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }
}
