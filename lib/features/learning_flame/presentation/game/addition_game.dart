// Flame Addition Game – drag number bubbles to answer
// Production-ready: 60fps, proper lifecycle, a11y via Flutter overlay
import 'dart:math' as math;
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

class AdditionGame extends FlameGame {
  AdditionGame({
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
  });

  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;

  late int a, b, answer;
  int score = 0;
  int streak = 0;
  final List<int> _choices = [];

  late AnswerSlot _slot;
  final List<NumberBubble> _bubbles = [];

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _newQuestion();
  }

  void _newQuestion() {
    // Clear old components
    for (final c in [...children]) {
      if (c is NumberBubble || c is AnswerSlot || c is TextComponent) {
        c.removeFromParent();
      }
    }
    _bubbles.clear();

    final rnd = math.Random();
    a = 1 + rnd.nextInt(9);
    b = 1 + rnd.nextInt(9);
    answer = a + b;

    // Build 4 choices, one correct
    _choices
      ..clear()
      ..add(answer);
    while (_choices.length < 4) {
      final w = (answer - 3 + rnd.nextInt(7)).clamp(2, 20);
      if (!_choices.contains(w)) _choices.add(w);
    }
    _choices.shuffle(rnd);

    final sizeX = size.x;
    final sizeY = size.y;

    // Question text
    add(TextComponent(
      text: '$a + $b = ?',
      textRenderer: TextPaint(
        style: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: Color(0xFF1A1A2E),
        ),
      ),
      position: Vector2(sizeX / 2, 36),
      anchor: Anchor.topCenter,
    ));

    // Streak badge
    if (streak > 1) {
      add(TextComponent(
        text: '🔥 $streak streak',
        textRenderer: TextPaint(
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Colors.orange.shade700,
          ),
        ),
        position: Vector2(sizeX - 12, 12),
        anchor: Anchor.topRight,
      ));
    }

    // Answer slot
    _slot = AnswerSlot()
      ..position = Vector2(sizeX / 2, 110)
      ..size = Vector2(120, 64)
      ..anchor = Anchor.center;
    add(_slot);

    // Bubbles
    const radius = 34.0;
    final startY = 190.0;
    final spacing = sizeX / 5;
    for (int i = 0; i < 4; i++) {
      final val = _choices[i];
      final bubble = NumberBubble(
        value: val,
        isCorrect: val == answer,
        radius: radius,
        onDroppedInSlot: (correct) => _onAnswer(correct),
      )
        ..position = Vector2(spacing * (i + 1), startY + (i.isEven ? 0 : 22))
        ..anchor = Anchor.center;
      _bubbles.add(bubble);
      add(bubble);
    }

    // Score
    add(TextComponent(
      text: 'Score: $score',
      textRenderer: TextPaint(
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade700,
        ),
      ),
      position: Vector2(12, sizeY - 18),
      anchor: Anchor.bottomLeft,
    )..priority = 10);
  }

  void _onAnswer(bool correct) {
    if (correct) {
      score += 10 + (streak * 2); // Bonus for streaks
      streak++;
      onScoreChanged(score);
      onCorrect();
      Future.delayed(const Duration(milliseconds: 650), _newQuestion);
    } else {
      streak = 0;
      onWrong();
      // Shake bubbles
      for (final b in _bubbles) {
        b.shake();
      }
    }
  }

  // onGameResize is handled by FlameGame base class
}

class AnswerSlot extends PositionComponent {
  bool highlight = false;

  @override
  void render(Canvas canvas) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size.toSize(),
      const Radius.circular(18),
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
      ..strokeWidth = 2.5;
    canvas.drawRRect(rrect, border);

    // "?" placeholder
    final tp = TextPainter(
      text: const TextSpan(
        text: '?',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: Color(0xFF8A8FA3),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((size.x - tp.width) / 2, (size.y - tp.height) / 2));
  }
}

class NumberBubble extends CircleComponent with DragCallbacks {
  NumberBubble({
    required this.value,
    required this.isCorrect,
    required double radius,
    required this.onDroppedInSlot,
  }) : super(radius: radius);

  final int value;
  final bool isCorrect;
  final void Function(bool correct) onDroppedInSlot;

  late final TextPaint _textPaint;
  Vector2 _startPos = Vector2.zero();
  bool _dragging = false;
  double _wobble = 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _textPaint = TextPaint(
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    );
    _startPos = position.clone();
  }

  @override
  void render(Canvas canvas) {
    // Bubble
    final paint = Paint()
      ..color = isCorrect
          ? const Color(0xFF5B7CFF)
          : const Color(0xFF7C8CFF)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(radius, radius), radius, paint);

    // Gloss
    final gloss = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(radius * 0.7, radius * 0.65), radius * 0.35, gloss);

    // Number
    final tp = TextPainter(
      text: TextSpan(text: '$value', style: _textPaint.style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas,
        Offset(radius - tp.width / 2, radius - tp.height / 2 + _wobble));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_dragging) {
      _wobble = math.sin(DateTime.now().millisecondsSinceEpoch / 240.0 + value) * 1.2;
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragging = true;
    priority = 10;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    position += event.localDelta;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragging = false;
    priority = 0;

    // Check if dropped in answer slot
    final game = findGame()! as AdditionGame;
    final slot = game.children.whereType<AnswerSlot>().firstOrNull;
    if (slot != null) {
      final slotRect = Rect.fromLTWH(
        slot.position.x - slot.size.x / 2,
        slot.position.y - slot.size.y / 2,
        slot.size.x,
        slot.size.y,
      );
      final bubbleCenter = Offset(position.x, position.y);
      if (slotRect.contains(bubbleCenter)) {
        onDroppedInSlot(isCorrect);
        return;
      }
    }
    // Snap back
    position = _startPos.clone();
  }

  void shake() {
    final start = position.x;
    add(
      _FnEffect(
        duration: 0.35,
        onUpdate: (p) {
          final t = p * 28;
          position.x = start + math.sin(t) * 6 * (1 - p);
        },
        onComplete: () => position.x = start,
      ),
    );
  }
}

/// Simple effect component
class _FnEffect extends Component {
  _FnEffect({required this.duration, required this.onUpdate, this.onComplete});
  final double duration;
  final void Function(double progress) onUpdate;
  final VoidCallback? onComplete;
  double _t = 0;
  @override
  void update(double dt) {
    _t += dt;
    final p = (_t / duration).clamp(0.0, 1.0);
    onUpdate(p);
    if (p >= 1.0) {
      onComplete?.call();
      removeFromParent();
    }
  }
}
