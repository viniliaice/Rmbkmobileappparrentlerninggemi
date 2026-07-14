import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../lesson_badge.dart';
import '../lesson_button.dart';
import '../lesson_character.dart';

class IntroStageWidget extends StatelessWidget {
  final LessonDefinition definition;
  final GlobalKey<LessonCharacterState> characterKey;
  final GlobalKey<LessonButtonState> buttonKey;
  final bool happy;
  final bool success;
  final VoidCallback onWave;
  final VoidCallback onStart;

  const IntroStageWidget({
    super.key,
    required this.definition,
    required this.characterKey,
    required this.buttonKey,
    required this.happy,
    required this.success,
    required this.onWave,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isWide = MediaQuery.of(context).size.width > 560;

    return Column(
      key: const ValueKey('stage_intro'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Lesson metadata details',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              LessonBadge(
                label: definition.badgeLabel.toUpperCase(),
                icon: Icons.local_fire_department_rounded,
                color: definition.themePrimaryColor,
              ),
              DifficultyBadge(level: definition.difficultyRating),
              DurationBadge(minutes: definition.estimatedMinutes),
              LessonBadge(
                label: '${definition.defaultXpReward} XP',
                icon: Icons.bolt_rounded,
                color: definition.themePrimaryColor,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: LessonCharacter(
            key: characterKey,
            size: isWide ? 170 : 150,
            isHappy: happy,
            onTap: onWave,
            semanticLabel: 'Tap Math Buddy to wave hello',
            idleLottieAsset: definition.idleLottieAsset,
            celebrateLottieAsset: definition.celebrateLottieAsset,
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(
            definition.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          definition.subtitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: cs.secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          definition.description,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            key: buttonKey,
            label: 'Start Adventure!',
            icon: Icons.play_arrow_rounded,
            success: success,
            onPressed: onStart,
            color: definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }
}
