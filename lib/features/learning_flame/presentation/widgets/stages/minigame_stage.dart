import 'package:flutter/material.dart';
import '../../../../../../learning/models/activity.dart' as db;
import '../../../domain/models/lesson_models.dart';
import '../../../domain/models/activity_adapter.dart';
import '../lesson_character.dart';
import '../flame_widget.dart';
import '../../../domain/managers/audio_manager.dart';

class MinigameStageWidget extends StatefulWidget {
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
  State<MinigameStageWidget> createState() => _MinigameStageWidgetState();
}

class _MinigameStageWidgetState extends State<MinigameStageWidget> {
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
      // Audio-First Delivery: hide the textual prompt and overlay a speaker button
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

      // Blocker for the canvas until audio is heard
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
          ? Container(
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
                  widget.currentQuestion!.prompt,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: cs.onSecondaryContainer,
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
          difficulty: widget.difficulty,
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
      key: const ValueKey('stage_minigame_v2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            LessonCharacter(
              size: 72,
              isHappy: widget.happy,
              onTap: null,
              idleLottieAsset: widget.definition.idleLottieAsset,
              celebrateLottieAsset: widget.definition.celebrateLottieAsset,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.definition.title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Score: ${widget.score}  •  Streak: ${widget.streak}  •  (${widget.correctAnswers}/5 correct)',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: widget.onExit,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Exit'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        questionDisplay,
        gameDisplay,
        const SizedBox(height: 12),
        Text(
          mode == GameplayMode.dragDrop
              ? 'Drag the correct value bubble and drop it securely inside the central question target area.'
              : 'Tap or pop the floating balloons matching the correct value as fast as you can!',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
        ),
      ],
    );
  }
}
