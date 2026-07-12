import 'package:flutter/material.dart';
import '../../../../../../learning/models/activity.dart' as db;
import '../../../domain/models/lesson_models.dart';
import '../../../domain/models/activity_adapter.dart';
import '../flame_widget.dart';

class ChallengeStageWidget extends StatelessWidget {
  final LessonDefinition definition;
  final LessonConfig config;
  final int score;
  final int streak;
  final int correctAnswers;
  final LessonQuestion? currentQuestion;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  const ChallengeStageWidget({
    super.key,
    required this.definition,
    required this.config,
    required this.score,
    required this.streak,
    required this.correctAnswers,
    required this.currentQuestion,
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
      key: const ValueKey('stage_challenge'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.bolt_rounded, color: cs.primary, size: 28),
            const SizedBox(width: 8),
            Text(
              "Challenge Mode!",
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "Great! Let's solve more equations to fully conquer the lesson!",
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 16),

        if (currentQuestion != null)
          Semantics(
            label: 'Question',
            child: Container(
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
          ),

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
            difficulty: AdaptiveDifficulty.hard,
            skin: currentSkin,
            gameplayMode: mode,
            onCorrect: onCorrect,
            onWrong: onWrong,
            onScoreChanged: onScoreChanged,
            onStreakChanged: onStreakChanged,
            onQuestionChanged: onQuestionChanged,
          ),
        ),
      ],
    );
  }
}
