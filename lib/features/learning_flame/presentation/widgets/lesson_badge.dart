import 'package:flutter/material.dart';

class LessonBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;

  const LessonBadge({
    super.key,
    required this.label,
    this.icon = Icons.local_fire_department_rounded,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = color ?? cs.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: c.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: c),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: c,
              letterSpacing: 0.15,
            ),
          ),
        ],
      ),
    );
  }
}

class DifficultyBadge extends StatelessWidget {
  final int level;
  final Color? color;

  const DifficultyBadge({
    super.key,
    required this.level,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final defaultColor = level == 1
        ? Colors.green
        : level == 2
            ? Colors.amber.shade700
            : Colors.red.shade400;
    final displayColor = color ?? defaultColor;

    return Semantics(
      label: 'Difficulty level $level of 3',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: displayColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            3,
            (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Icon(
                i < level ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 14,
                color: displayColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DurationBadge extends StatelessWidget {
  final int minutes;

  const DurationBadge({
    super.key,
    required this.minutes,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            '$minutes min',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
