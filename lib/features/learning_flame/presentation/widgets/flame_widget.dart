import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../../domain/models/lesson_models.dart';
import '../../domain/models/activity_adapter.dart';
import '../game/addition_game.dart';

/// Dynamic connector to integrate Flame Game Widget
class FlameWidget extends StatefulWidget {
  final LessonConfig config;
  final AdaptiveDifficulty difficulty;
  final LessonSkin skin;
  final GameplayMode gameplayMode;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  const FlameWidget({
    super.key,
    required this.config,
    required this.difficulty,
    required this.skin,
    required this.gameplayMode,
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
    required this.onStreakChanged,
    required this.onQuestionChanged,
  });

  @override
  State<FlameWidget> createState() => _FlameWidgetState();
}

class _FlameWidgetState extends State<FlameWidget> {
  late final FlameLessonGame _game;

  @override
  void initState() {
    super.initState();
    _game = FlameLessonGame(
      lessonConfig: widget.config,
      difficulty: widget.difficulty,
      skin: widget.skin,
      gameplayMode: widget.gameplayMode,
      onCorrect: widget.onCorrect,
      onWrong: widget.onWrong,
      onScoreChanged: widget.onScoreChanged,
      onStreakChanged: widget.onStreakChanged,
      onQuestionChanged: widget.onQuestionChanged,
    );
  }

  @override
  void didUpdateWidget(covariant FlameWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.difficulty != oldWidget.difficulty) {
      _game.setDifficulty(widget.difficulty);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameWidget(game: _game);
  }
}
