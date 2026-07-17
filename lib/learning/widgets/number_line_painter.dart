import 'package:flutter/material.dart';

class NumberLinePainter extends CustomPainter {
  final int? selectedValue;
  final int? correctValue;
  final bool? isCorrect;
  final Color primaryColor;

  NumberLinePainter({
    this.selectedValue,
    this.correctValue,
    this.isCorrect,
    required this.primaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = primaryColor.withValues(alpha: 0.3)
      ..strokeWidth = 2;

    final y = size.height / 2;
    final left = 20.0;
    final right = size.width - 20;

    canvas.drawLine(Offset(left, y), Offset(right, y), paint);

    for (int i = 0; i <= 20; i++) {
      final x = left + (right - left) * (i / 20);
      final isMain = i % 5 == 0;
      final tickHeight = isMain ? 12.0 : 6.0;
      canvas.drawLine(
        Offset(x, y - tickHeight / 2),
        Offset(x, y + tickHeight / 2),
        paint,
      );
    }

    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i <= 20; i += 5) {
      final x = left + (right - left) * (i / 20);
      textPainter.text = TextSpan(
        text: '$i',
        style: const TextStyle(color: Colors.grey, fontSize: 10),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, y + 12));
    }

    if (selectedValue != null) {
      final x = left + (right - left) * (selectedValue! / 20);
      final color = isCorrect == true
          ? Colors.green
          : isCorrect == false
              ? Colors.red
              : primaryColor;
      canvas.drawCircle(
        Offset(x, y),
        10,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset(x, y),
        10,
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant NumberLinePainter old) =>
      old.selectedValue != selectedValue || old.isCorrect != isCorrect;
}
