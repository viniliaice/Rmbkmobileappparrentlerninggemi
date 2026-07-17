import 'dart:math' as math;
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/models/lesson_models.dart';
import '../../domain/models/activity_adapter.dart';

/// Central Reusable Flame Canvas Component used to build modular, clean gameplay challenges.
/// Supports both Bubble Drag-and-drop challenges AND Floating Balloon Pop challenges!
class FlameLessonGame extends FlameGame with DragCallbacks {
  final LessonConfig lessonConfig;
  AdaptiveDifficulty difficulty;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;
  final GameplayMode gameplayMode;
  final LessonSkin skin;

  FlameLessonGame({
    required this.lessonConfig,
    required this.difficulty,
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
    required this.onStreakChanged,
    required this.onQuestionChanged,
    this.gameplayMode = GameplayMode.dragDrop,
    required this.skin,
  });

  late LessonQuestion _currentQuestion;
  int score = 0;
  int streak = 0;
  bool _isTransitioning = false;

  // Drag & Drop specific elements
  AnswerSlotComponent? _slot;
  final List<NumberBubbleComponent> _bubbles = [];

  // Balloon Pop / Tap specific elements
  final List<BalloonComponent> _balloons = [];

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _newQuestion();
  }

  void setDifficulty(AdaptiveDifficulty newDiff) {
    difficulty = newDiff;
  }

  void _newQuestion() {
    _isTransitioning = false;
    // Clean up previous components
    for (final child in [...children]) {
      if (child is NumberBubbleComponent ||
          child is AnswerSlotComponent ||
          child is BalloonComponent) {
        child.removeFromParent();
      }
    }
    _bubbles.clear();
    _balloons.clear();

    _currentQuestion = lessonConfig.generateNextQuestion(
      currentScore: score,
      streak: streak,
      difficulty: difficulty,
    );
    onQuestionChanged(_currentQuestion);

    if (gameplayMode == GameplayMode.dragDrop || gameplayMode == GameplayMode.sequenceTrain) {
      // Build Drag & Drop slots and floating bubble objects
      _slot = AnswerSlotComponent(skin: skin)
        ..size = Vector2(130, 70)
        ..anchor = Anchor.center;
      add(_slot!);

      for (int i = 0; i < _currentQuestion.choices.length; i++) {
        final valueText = _currentQuestion.choices[i];
        final isCorrect = lessonConfig.isAnswerCorrect(_currentQuestion, valueText);

        final bubble = NumberBubbleComponent(
          value: valueText,
          isCorrect: isCorrect,
          radius: 35.0,
          onDroppedInSlot: (correct) => _handleAnswerSubmission(correct),
          skin: skin,
        )..anchor = Anchor.center;

        _bubbles.add(bubble);
        add(bubble);
      }
    } else {
      // Balloon Pop / Tap Challenges mode
      final double spacing = size.x / (_currentQuestion.choices.length + 1);
      for (int i = 0; i < _currentQuestion.choices.length; i++) {
        final valueText = _currentQuestion.choices[i];
        final isCorrect = lessonConfig.isAnswerCorrect(_currentQuestion, valueText);

        final balloon = BalloonComponent(
          value: valueText,
          isCorrect: isCorrect,
          radius: 34.0,
          onPopped: (correct) => _handleAnswerSubmission(correct),
          skin: skin,
          gameSize: size,
          index: i,
          spacing: spacing,
        )..anchor = Anchor.center;

        _balloons.add(balloon);
        add(balloon);
      }
    }

    _layoutElements(size);
  }

  void _layoutElements(Vector2 canvasSize) {
    if (!isLoaded) return;

    final cx = canvasSize.x / 2;
    final cy = canvasSize.y / 2;

    if (gameplayMode == GameplayMode.dragDrop || gameplayMode == GameplayMode.sequenceTrain) {
      if (_slot != null) {
        _slot!.position = Vector2(cx, cy - 30);
      }

      final spacing = canvasSize.x / (_bubbles.length + 1);
      final bottomY = cy + 70;

      for (int i = 0; i < _bubbles.length; i++) {
        final bubble = _bubbles[i];
        final verticalOffset = i.isEven ? 0.0 : 15.0;
        final startPos = Vector2(spacing * (i + 1), bottomY + verticalOffset);
        bubble.setOriginalPosition(startPos);
      }
    } else {
      // Layout balloons floating upwards with staggered heights
      final double spacing = canvasSize.x / (_balloons.length + 1);
      for (int i = 0; i < _balloons.length; i++) {
        final balloon = _balloons[i];
        balloon.resetPosition(spacing * (i + 1), canvasSize);
      }
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _layoutElements(size);
  }

  void _handleAnswerSubmission(bool correct) {
    if (_isTransitioning) return;

    if (correct) {
      _isTransitioning = true;
      score += 10 + (streak * 2);
      streak++;
      onScoreChanged(score);
      onStreakChanged(streak);
      onCorrect();

      // Fun microcelebrations
      if (gameplayMode == GameplayMode.dragDrop || gameplayMode == GameplayMode.sequenceTrain) {
        for (final bubble in _bubbles) {
          if (bubble.isCorrect) {
            bubble.celebrateExplosion();
          } else {
            bubble.fadeOut();
          }
        }
      } else {
        for (final balloon in _balloons) {
          if (balloon.isCorrect) {
            balloon.popBalloon();
          } else {
            balloon.fadeOut();
          }
        }
      }

      Future.delayed(const Duration(milliseconds: 700), () {
        if (isMounted) {
          _newQuestion();
        }
      });
    } else {
      _isTransitioning = true;
      streak = 0;
      onStreakChanged(streak);
      onWrong();
      HapticFeedback.mediumImpact();

      if (gameplayMode == GameplayMode.dragDrop || gameplayMode == GameplayMode.sequenceTrain) {
        for (final bubble in _bubbles) {
          bubble.shake();
        }
      } else {
        for (final balloon in _balloons) {
          balloon.shake();
        }
      }

      Future.delayed(const Duration(milliseconds: 700), () {
        _isTransitioning = false;
      });
    }
  }
}

/// Flame Component for the destination Answer Slot
class AnswerSlotComponent extends PositionComponent {
  final LessonSkin skin;
  bool highlight = false;

  AnswerSlotComponent({required this.skin});

  @override
  void render(Canvas canvas) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size.toSize(),
      const Radius.circular(20),
    );

    final paint = Paint()
      ..color = highlight
          ? skin.secondaryColor.withValues(alpha: 0.35)
          : const Color(0xFFECEFF4)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, paint);

    final border = Paint()
      ..color = highlight ? skin.primaryColor : const Color(0xFFC5C9D6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawRRect(rrect, border);

    final tp = TextPainter(
      text: TextSpan(
        text: skin.targetEmoji,
        style: const TextStyle(
          fontSize: 30,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, Offset((size.x - tp.width) / 2, (size.y - tp.height) / 2));
  }
}

/// Draggable number/object bubble component
class NumberBubbleComponent extends CircleComponent with DragCallbacks {
  final String value;
  final bool isCorrect;
  final void Function(bool correct) onDroppedInSlot;
  final LessonSkin skin;

  NumberBubbleComponent({
    required this.value,
    required this.isCorrect,
    required double radius,
    required this.onDroppedInSlot,
    required this.skin,
  }) : super(radius: radius);

  late final TextPaint _textPaint;
  Vector2 _originalPos = Vector2.zero();
  bool _dragging = false;
  double _wobbleTime = 0.0;
  double _opacity = 1.0;
  bool _exploded = false;
  List<_Particle> _particles = [];

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _textPaint = TextPaint(
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w900,
        color: Colors.white,
      ),
    );
    _wobbleTime = math.Random().nextDouble() * 100;
  }

  void setOriginalPosition(Vector2 pos) {
    _originalPos = pos.clone();
    if (!_dragging) {
      position = pos.clone();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _wobbleTime += dt;

    if (!_dragging && !_exploded) {
      final floatOffset = math.sin(_wobbleTime * 2.5) * 4.0;
      position.y = _originalPos.y + floatOffset;
    }

    if (_exploded) {
      for (final p in _particles) {
        p.update(dt);
      }
      _particles.removeWhere((p) => p.life <= 0);
    }
  }

  @override
  void render(Canvas canvas) {
    if (_exploded) {
      for (final p in _particles) {
        p.render(canvas);
      }
      return;
    }

    final center = Offset(radius, radius);
    final paint = Paint()
      ..color = (isCorrect ? skin.primaryColor : skin.secondaryColor).withValues(alpha: _opacity)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, paint);

    final gloss = Paint()
      ..color = Colors.white.withValues(alpha: 0.25 * _opacity)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(radius * 0.7, radius * 0.65), radius * 0.35, gloss);

    // Render Draggable Skin Emoji alongside text if wanted
    final tp = TextPainter(
      text: TextSpan(text: '$value\n${skin.draggableEmoji}', style: _textPaint.style.copyWith(height: 1.1)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();

    tp.paint(canvas, Offset(radius - tp.width / 2, radius - tp.height / 2));
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (_exploded) return;
    _dragging = true;
    priority = 100;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (!_dragging) return;
    position += event.localDelta;

    final game = findGame()! as FlameLessonGame;
    final slot = game.children.whereType<AnswerSlotComponent>().firstOrNull;
    if (slot != null) {
      final isOver = _checkOverlap(slot);
      slot.highlight = isOver;
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragging = false;
    priority = 0;

    final game = findGame()! as FlameLessonGame;
    final slot = game.children.whereType<AnswerSlotComponent>().firstOrNull;

    if (slot != null) {
      slot.highlight = false;
      if (_checkOverlap(slot)) {
        onDroppedInSlot(isCorrect);
        return;
      }
    }

    add(
      _ComponentActionEffect(
        duration: 0.3,
        onUpdate: (progress) {
          position.setFrom(_originalPos + (position - _originalPos) * (1.0 - progress));
        },
      ),
    );
  }

  bool _checkOverlap(AnswerSlotComponent slot) {
    final slotRect = Rect.fromLTWH(
      slot.position.x - slot.size.x / 2,
      slot.position.y - slot.size.y / 2,
      slot.size.x,
      slot.size.y,
    );
    final bubbleCenter = Offset(position.x, position.y);
    return slotRect.contains(bubbleCenter);
  }

  void shake() {
    final startX = position.x;
    add(
      _ComponentActionEffect(
        duration: 0.35,
        onUpdate: (progress) {
          final wave = progress * 30;
          position.x = startX + math.sin(wave) * 7 * (1.0 - progress);
        },
        onComplete: () {
          position.x = startX;
        },
      ),
    );
  }

  void fadeOut() {
    add(
      _ComponentActionEffect(
        duration: 0.4,
        onUpdate: (progress) {
          _opacity = (1.0 - progress).clamp(0.0, 1.0);
        },
      ),
    );
  }

  void celebrateExplosion() {
    _exploded = true;
    final rnd = math.Random();
    _particles = List.generate(25, (_) {
      final angle = rnd.nextDouble() * math.pi * 2;
      final speed = 80.0 + rnd.nextDouble() * 120.0;
      return _Particle(
        pos: Vector2(radius, radius),
        velocity: Vector2(math.cos(angle) * speed, math.sin(angle) * speed),
        color: HSVColor.fromAHSV(1.0, rnd.nextDouble() * 360, 0.8, 0.9).toColor(),
        radius: 3.0 + rnd.nextDouble() * 4.0,
      );
    });
  }
}

/// Floating interactive Balloon Component for Balloon Pop / Tap Challenges
class BalloonComponent extends CircleComponent with TapCallbacks {
  final String value;
  final bool isCorrect;
  final void Function(bool correct) onPopped;
  final LessonSkin skin;
  final Vector2 gameSize;
  final int index;
  final double spacing;

  BalloonComponent({
    required this.value,
    required this.isCorrect,
    required double radius,
    required this.onPopped,
    required this.skin,
    required this.gameSize,
    required this.index,
    required this.spacing,
  }) : super(radius: radius);

  late final TextPaint _textPaint;
  double _opacity = 1.0;
  bool _popped = false;
  double _floatSpeed = 40.0;
  double _sinTime = 0.0;
  double _swayOffset = 0.0;
  Color _balloonColor = Colors.blue;
  List<_Particle> _particles = [];

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _textPaint = TextPaint(
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w900,
        color: Colors.white,
      ),
    );
    _sinTime = index * 2.0;
    _floatSpeed = 35.0 + math.Random().nextDouble() * 35.0;
    _swayOffset = math.Random().nextDouble() * 20.0;

    // Premium child-friendly pastel colors for balloon variety
    final colors = [
      const Color(0xFF64B5F6), // Pastel Blue
      const Color(0xFF81C784), // Pastel Green
      const Color(0xFFFFB74D), // Pastel Orange
      const Color(0xFFBA68C8), // Pastel Purple
      const Color(0xFFF06292), // Pastel Pink
      const Color(0xFF4DB6AC), // Pastel Teal
    ];
    _balloonColor = colors[index % colors.length];
  }

  void resetPosition(double x, Vector2 canvasSize) {
    _popped = false;
    _opacity = 1.0;
    _particles.clear();
    // Stagger balloon starting Y offsets organically so they do not rise clumped together
    final staggerY = canvasSize.y + radius + 10 + (index * 60.0) + math.Random().nextDouble() * 40.0;
    position = Vector2(x, staggerY);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _sinTime += dt;

    if (!_popped) {
      // Floating upwards sinusoidally
      position.y -= _floatSpeed * dt;
      position.x = spacing + math.sin(_sinTime * 2.5) * _swayOffset;

      // Wrap around screen if not popped
      if (position.y < -radius * 2) {
        position.y = gameSize.y + radius + 10 + math.Random().nextDouble() * 50.0;
      }
    } else {
      for (final p in _particles) {
        p.update(dt);
      }
      _particles.removeWhere((p) => p.life <= 0);
    }
  }

  @override
  void render(Canvas canvas) {
    if (_popped) {
      for (final p in _particles) {
        p.render(canvas);
      }
      return;
    }

    final center = Offset(radius, radius);
    final paint = Paint()
      ..color = _balloonColor.withValues(alpha: _opacity)
      ..style = PaintingStyle.fill;

    // Draw Balloon body
    canvas.drawCircle(center, radius, paint);

    // Balloon string/tail
    final tail = Path()
      ..moveTo(radius, radius * 2)
      ..lineTo(radius - 5, radius * 2 + 10)
      ..lineTo(radius + 5, radius * 2 + 10)
      ..close();
    canvas.drawPath(tail, paint);

    // Shiny gloss overlay
    final gloss = Paint()
      ..color = Colors.white.withValues(alpha: 0.28 * _opacity)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(radius * 0.7, radius * 0.65), radius * 0.35, gloss);

    // Render Answer Choices inside Balloon
    final tp = TextPainter(
      text: TextSpan(text: value, style: _textPaint.style),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, Offset(radius - tp.width / 2, radius - tp.height / 2));
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_popped) return;
    onPopped(isCorrect);
  }

  void popBalloon() {
    _popped = true;
    final rnd = math.Random();
    _particles = List.generate(20, (_) {
      final angle = rnd.nextDouble() * math.pi * 2;
      final speed = 100.0 + rnd.nextDouble() * 150.0;
      return _Particle(
        pos: Vector2(radius, radius),
        velocity: Vector2(math.cos(angle) * speed, math.sin(angle) * speed),
        color: _balloonColor,
        radius: 3.0 + rnd.nextDouble() * 4.0,
      );
    });
  }

  void shake() {
    final startX = position.x;
    add(
      _ComponentActionEffect(
        duration: 0.35,
        onUpdate: (progress) {
          final wave = progress * 30;
          position.x = startX + math.sin(wave) * 7 * (1.0 - progress);
        },
        onComplete: () {
          position.x = startX;
        },
      ),
    );
  }

  void fadeOut() {
    add(
      _ComponentActionEffect(
        duration: 0.4,
        onUpdate: (progress) {
          _opacity = (1.0 - progress).clamp(0.0, 1.0);
        },
      ),
    );
  }
}

class _Particle {
  Vector2 pos;
  Vector2 velocity;
  Color color;
  double radius;
  double life = 0.5;
  final double maxLife = 0.5;

  _Particle({
    required this.pos,
    required this.velocity,
    required this.color,
    required this.radius,
  });

  void update(double dt) {
    pos += velocity * dt;
    life -= dt;
  }

  void render(Canvas canvas) {
    final alpha = (life / maxLife).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(pos.x, pos.y), radius, paint);
  }
}

/// Internal action utility effect
class _ComponentActionEffect extends Component {
  final double duration;
  final void Function(double progress) onUpdate;
  final VoidCallback? onComplete;

  double _elapsed = 0.0;

  _ComponentActionEffect({
    required this.duration,
    required this.onUpdate,
    this.onComplete,
  });

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    final progress = (_elapsed / duration).clamp(0.0, 1.0);
    onUpdate(progress);

    if (progress >= 1.0) {
      onComplete?.call();
      removeFromParent();
    }
  }
}
