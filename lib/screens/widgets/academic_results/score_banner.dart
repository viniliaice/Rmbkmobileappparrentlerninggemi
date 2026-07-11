import 'package:flutter/material.dart';
import '../../../widgets/aurora_card.dart';

class ScoreBanner extends StatelessWidget {
  final String label;
  final double avg;
  final IconData icon;
  final Color color;

  const ScoreBanner({
    super.key,
    required this.label,
    required this.avg,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AuroraCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(
                '${avg.toStringAsFixed(1)}%',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: _scoreColor(avg, colorScheme),
                ),
              ),
            ],
          ),
          const Spacer(),
          _GradeBadge(grade: _gradeFromPercent(avg), colorScheme: colorScheme),
        ],
      ),
    );
  }

  Color _scoreColor(double percent, ColorScheme colorScheme) {
    if (percent >= 70) return Colors.green;
    if (percent >= 50) return Colors.orange;
    return Colors.red;
  }

  String _gradeFromPercent(double percent) {
    if (percent >= 90) return 'A+';
    if (percent >= 80) return 'A';
    if (percent >= 70) return 'B+';
    if (percent >= 60) return 'B';
    if (percent >= 50) return 'C';
    if (percent >= 40) return 'D';
    return 'F';
  }
}

class _GradeBadge extends StatelessWidget {
  final String grade;
  final ColorScheme colorScheme;

  const _GradeBadge({required this.grade, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (grade) {
      case 'A+':
      case 'A':
        color = Colors.green;
      case 'B+':
      case 'B':
        color = Colors.blue;
      case 'C+':
      case 'C':
        color = Colors.orange;
      case 'D':
        color = Colors.deepOrange;
      default:
        color = Colors.red;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        grade,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
