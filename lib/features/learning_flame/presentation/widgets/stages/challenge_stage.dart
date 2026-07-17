import 'package:flutter/material.dart';
import '../../../../../../learning/models/activity.dart' as db;
import '../../../domain/models/lesson_models.dart';
import '../../../domain/models/activity_adapter.dart';
import '../flame_widget.dart';
import '../../../domain/managers/audio_manager.dart';

class ChallengeStageWidget extends StatefulWidget {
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
  State<ChallengeStageWidget> createState() => _ChallengeStageWidgetState();
}

class _ChallengeStageWidgetState extends State<ChallengeStageWidget> {
  bool _audioPlayed = false;
  String? _lastQuestionId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Reset audio played flag when a new question is loaded
    if (widget.currentQuestion != null &&
        widget.currentQuestion!.id != _lastQuestionId) {
      _audioPlayed = false;
      _lastQuestionId = widget.currentQuestion!.id;
    }

    final currentSkin = LearningEngineAdapter.resolveLessonSkin(
      subject: widget.definition.subject,
      type: widget.definition.activities.isNotEmpty
          ? widget.definition.activities.first.questions.isNotEmpty
              ? widget.definition.activities.first.questions.first
                          .gameplayMode ==
                      GameplayMode.dragDrop
                  ? db.ActivityType.fillBlank
                  : db.ActivityType.multipleChoice
              : db.ActivityType.multipleChoice
          : db.ActivityType.multipleChoice,
      lessonId: widget.definition.id,
      difficulty: widget.definition.difficultyRating,
    );

    final mode = widget.definition.activities.isNotEmpty
        ? widget.definition.activities.first.questions.isNotEmpty
            ? widget.definition.activities.first.questions.first.gameplayMode
            : GameplayMode.balloonPop
        : GameplayMode.balloonPop;

    final isListeningComprehension = widget.definition.topicId == 'listening' ||
        widget.definition.isTtsRequired;

    Widget questionDisplay;
    Widget gameDisplay;

    if (isListeningComprehension && !_audioPlayed) {
      // Audio-First Delivery: hide prompt text and block canvas
      questionDisplay = Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: cs.primaryContainer.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
        ),
        child: InkWell(
          onTap: () {
            InteractiveLessonAudioManager.instance.playSystemSound('correct');
            InteractiveLessonAudioManager.instance
                .speakNarration(widget.currentQuestion!.prompt);
            setState(() {
              _audioPlayed = true;
            });
          },
          borderRadius: BorderRadius.circular(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.volume_up_rounded, color: cs.primary, size: 28),
              const SizedBox(width: 12),
              Text(
                "Tap to Listen to the Prompt",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: cs.primary,
                ),
              ),
            ],
          ),
        ),
      );

      gameDisplay = Container(
        height: 310,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF111420) : const Color(0xFFF7F5FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.headphones_rounded,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.4), size: 48),
              const SizedBox(height: 12),
              Text(
                "Hear the audio prompt first!",
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    } else {
      questionDisplay = widget.currentQuestion != null
          ? Semantics(
              label: 'Question',
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: cs.secondaryContainer.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.secondaryContainer),
                ),
                child: Center(
                  child: Text(
                    widget.currentQuestion!.prompt,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: cs.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink();

      gameDisplay = Container(
        height: 310,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF111420) : const Color(0xFFF7F5FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
        ),
        clipBehavior: Clip.antiAlias,
        child: FlameWidget(
          config: widget.config,
          difficulty: AdaptiveDifficulty.hard,
          skin: currentSkin,
          gameplayMode: mode,
          onCorrect: widget.onCorrect,
          onWrong: widget.onWrong,
          onScoreChanged: widget.onScoreChanged,
          onStreakChanged: widget.onStreakChanged,
          onQuestionChanged: widget.onQuestionChanged,
        ),
      );
    }

    return Column(
      key: const ValueKey('stage_challenge_v2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.bolt_rounded, color: cs.primary, size: 28),
            const SizedBox(width: 8),
            Text(
              "Challenge Mode!",
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "Great! Let's solve more equations to fully conquer the lesson!",
          style:
              theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        questionDisplay,
        gameDisplay,
      ],
    );
  }
}
