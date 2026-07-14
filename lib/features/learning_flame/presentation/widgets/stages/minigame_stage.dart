import 'package:flutter/material.dart';
import '../../../../../../learning/models/activity.dart' as db;
import '../../../domain/models/lesson_models.dart';
import '../../../domain/models/activity_adapter.dart';
import '../lesson_character.dart';
import '../flame_widget.dart';

class MinigameStageWidget extends StatelessWidget {
  final LessonDefinition definition;
  final LessonConfig config;
  final AdaptiveDifficulty difficulty;
  final int score;
  final int streak;
  final int correctAnswers;
  final bool happy;
  final LessonQuestion? currentQuestion;
  final VoidCallback onExit;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  const MinigameStageWidget({
    super.key,
    required this.definition,
    required this.config,
    required this.difficulty,
    required this.score,
    required this.streak,
    required this.correctAnswers,
    required this.happy,
    required this.currentQuestion,
    required this.onExit,
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
    required this.onStreakChanged,
    required this.onQuestionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final currentSkin = LearningEngineAdapter.resolveLessonSkin(
      subject: definition.subject,
      type: definition.activities.isNotEmpty
          ? definition.activities.first.questions.isNotEmpty
              ? definition.activities.first.questions.first.gameplayMode == GameplayMode.dragDrop ? db.ActivityType.fillBlank : db.ActivityType.multipleChoice
              : db.ActivityType.multipleChoice
          : db.ActivityType.multipleChoice,
      lessonId: definition.id,
      difficulty: definition.difficultyRating,
    );

    final mode = definition.activities.isNotEmpty
        ? definition.activities.first.questions.isNotEmpty
            ? definition.activities.first.questions.first.gameplayMode
            : GameplayMode.balloonPop
        : GameplayMode.balloonPop;

    return Column(
      key: const ValueKey('stage_minigame'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            LessonCharacter(
              size: 72,
              isHappy: happy,
              onTap: null,
              idleLottieAsset: definition.idleLottieAsset,
              celebrateLottieAsset: definition.celebrateLottieAsset,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    definition.title,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Score: $score  •  Streak: $streak  •  ($correctAnswers/5 correct)',
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onExit,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Exit'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (currentQuestion != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: cs.secondaryContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.secondaryContainer),
            ),
            child: Center(
              child: Text(
                currentQuestion!.prompt,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: cs.onSecondaryContainer,
                ),
              ),
            ),
          ),

        // Flame Canvas Container
        Container(
          height: 310,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF111420) : const Color(0xFFF7F5FF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: FlameWidget(
            config: config,
            difficulty: difficulty,
            skin: currentSkin,
            gameplayMode: mode,
            onCorrect: onCorrect,
            onWrong: onWrong,
            onScoreChanged: onScoreChanged,
            onStreakChanged: onStreakChanged,
            onQuestionChanged: onQuestionChanged,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          mode == GameplayMode.dragDrop
              ? 'Drag the correct value bubble and drop it securely inside the central question target area.'
              : 'Tap or pop the floating balloons matching the correct value as fast as you can!',
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
        ),
      ],
    );
  }
}
