import 'package:flutter/material.dart';
import '../lesson_button.dart';

class SummaryStageWidget extends StatelessWidget {
  final int correctAnswers;
  final int mistakes;
  final int bestStreak;
  final int score;
  final Color buttonColor;
  final VoidCallback onHome;

  const SummaryStageWidget({
    super.key,
    required this.correctAnswers,
    required this.mistakes,
    required this.bestStreak,
    required this.score,
    required this.buttonColor,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final double accPercent = (correctAnswers + mistakes > 0)
        ? (correctAnswers / (correctAnswers + mistakes)) * 100
        : 100.0;

    return Column(
      key: const ValueKey('stage_summary'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Performance Summary",
          style:
              theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          "Here are your overall interactive statistics from this training session:",
          style:
              theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
                child: _buildSummaryGridCard(
                    "Accuracy",
                    "${accPercent.toStringAsFixed(0)}%",
                    Icons.insights_rounded,
                    cs)),
            const SizedBox(width: 10),
            Expanded(
                child: _buildSummaryGridCard(
                    "Best Streak", "$bestStreak", Icons.bolt_rounded, cs)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
                child: _buildSummaryGridCard(
                    "Mistakes", "$mistakes", Icons.warning_amber_rounded, cs)),
            const SizedBox(width: 10),
            Expanded(
                child: _buildSummaryGridCard(
                    "Final Score", "$score", Icons.star_rounded, cs)),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "Return Home",
            icon: Icons.home_rounded,
            onPressed: onHome,
            color: buttonColor,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryGridCard(
      String label, String value, IconData icon, ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: cs.primary, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
                color: cs.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
