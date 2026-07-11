import 'dart:math' as math;
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/models/lesson_models.dart';

/// Generic, highly polished, and responsive Flame Game for interactive lessons.
/// Keeps game logic and physics on canvas, but delegate score, streak,
/// and question presentation to the standard Flutter overlays to maximize native accessbility.
class FlameLessonGame extends FlameGame with DragCallbacks {
  final LessonConfig lessonConfig;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  FlameLessonGame({
    required this.lessonConfig,
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
    required this.onStreakChanged,
    required this.onQuestionChanged,
  });

  late LessonQuestion _currentQuestion;
  int score = 0;
  int streak = 0;

  late AnswerSlotComponent _slot;
  final List<NumberBubbleComponent> _bubbles = [];

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _newQuestion();
  }

  void _newQuestion() {
    // Clear old visual components from parent
    for (final child in [...children]) {
      if (child is NumberBubbleComponent || child is AnswerSlotComponent) {
        child.removeFromParent();
      }
    }
    _bubbles.clear();

    _currentQuestion = lessonConfig.generateNextQuestion(
      currentScore: score,
      streak: streak,
    );
    onQuestionChanged(_currentQuestion);

    // Place Answer Slot in the center
    _slot = AnswerSlotComponent()
      ..size = Vector2(130, 70)
      ..anchor = Anchor.center;
    add(_slot);

    // Build Choice Bubbles
    for (int i = 0; i < _currentQuestion.choices.length; i++) {
      final valueText = _currentQuestion.choices[i];
      final isCorrect = lessonConfig.isAnswerCorrect(_currentQuestion, valueText);

      final bubble = NumberBubbleComponent(
        value: valueText,
        isCorrect: isCorrect,
        radius: 35.0,
        onDroppedInSlot: (correct) => _handleAnswerSubmission(correct),
      )..anchor = Anchor.center;

      _bubbles.add(bubble);
      add(bubble);
    }

    _layoutElements(size);
  }

  void _layoutElements(Vector2 canvasSize) {
    if (!isLoaded) return;

    final cx = canvasSize.x / 2;
    final cy = canvasSize.y / 2;

    // Position the Answer Slot somewhat higher than middle to leave space for choices
    _slot.position = Vector2(cx, cy - 30);

    // Distribute option bubbles horizontally near the bottom of the canvas
    final spacing = canvasSize.x / (_bubbles.length + 1);
    final bottomY = cy + 70;

    for (int i = 0; i < _bubbles.length; i++) {
      final bubble = _bubbles[i];
      // Wave placement offset slightly for fun visuals
      final verticalOffset = i.isEven ? 0.0 : 15.0;
      final startPos = Vector2(spacing * (i + 1), bottomY + verticalOffset);
      bubble.setOriginalPosition(startPos);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _layoutElements(size);
  }

  void _handleAnswerSubmission(bool correct) {
    if (correct) {
      score += 10 + (streak * 2);
      streak++;
      onScoreChanged(score);
      onStreakChanged(streak);
      onCorrect();

      // Trigger Confetti or celebration effects in the bubbles
      for (final bubble in _bubbles) {
        if (bubble.isCorrect) {
          bubble.celebrateExplosion();
        } else {
          bubble.fadeOut();
        }
      }

      Future.delayed(const Duration(milliseconds: 700), () {
        if (isMounted) {
          _newQuestion();
        }
      });
    } else {
      streak = 0;
      onStreakChanged(streak);
      onWrong();
      HapticFeedback.mediumImpact();

      // Shake bubbles to indicate incorrect selection
      for (final bubble in _bubbles) {
        bubble.shake();
      }
    }
  }
}

/// Flame Component for the destination Answer Slot
class AnswerSlotComponent extends PositionComponent {
  bool highlight = false;

  @override
  void render(Canvas canvas) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size.toSize(),
      const Radius.circular(20),
    );

    final paint = Paint()
      ..color = highlight
          ? const Color(0xFFFFB74D).withValues(alpha: 0.35)
          : const Color(0xFFECEFF4)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, paint);

    final border = Paint()
      ..color = highlight ? const Color(0xFFFF9800) : const Color(0xFFC5C9D6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawRRect(rrect, border);

    // Draw native-looking visual identifier on canvas
    final tp = TextPainter(
      text: const TextSpan(
        text: '?',
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w900,
          color: Color(0xFF8A8FA3),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, Offset((size.x - tp.width) / 2, (size.y - tp.height) / 2));
  }
}

/// Draggable circular number bubble component
class NumberBubbleComponent extends CircleComponent with DragCallbacks {
  final String value;
  final bool isCorrect;
  final void Function(bool correct) onDroppedInSlot;

  NumberBubbleComponent({
    required this.value,
    required this.isCorrect,
    required double radius,
    required this.onDroppedInSlot,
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
        fontSize: 24,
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
      // Floating physical idle animation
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
      ..color = (isCorrect
              ? const Color(0xFF5B7CFF)
              : const Color(0xFF7C8CFF))
          .withValues(alpha: _opacity)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, paint);

    // Draw 3D-like gloss shadow effect on the bubble
    final gloss = Paint()
      ..color = Colors.white.withValues(alpha: 0.25 * _opacity)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(radius * 0.7, radius * 0.65), radius * 0.35, gloss);

    // Answer text/number centered
    final tp = TextPainter(
      text: TextSpan(text: value, style: _textPaint.style),
      textDirection: TextDirection.ltr,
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

    // Dynamically highlight AnswerSlot if we drag near it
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

    // Physical snap-back dynamic animation with easing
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

class _Particle {
  Vector2 pos;
  Vector2 velocity;
  Color color;
  double radius;
  double life = 0.6;
  final double maxLife = 0.6;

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
