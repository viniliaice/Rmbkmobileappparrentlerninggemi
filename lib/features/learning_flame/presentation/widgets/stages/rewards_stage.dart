import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../lesson_button.dart';

class RewardsStageWidget extends StatelessWidget {
  final LessonDefinition definition;
  final int score;
  final VoidCallback onNext;

  const RewardsStageWidget({
    super.key,
    required this.definition,
    required this.score,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final coinsEarned = score ~/ 2;

    return Column(
      key: const ValueKey('stage_rewards'),
      crossAxisAlignment: CenterAlign.center, // use standard center alignment
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Text(
            "Rewards Unlocked",
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            3,
            (index) => const Icon(
              Icons.star_rounded,
              size: 48,
              color: Colors.amber,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          decoration: BoxDecoration(
            color: cs.secondaryContainer.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _buildRewardRow(Icons.bolt_rounded,
                  "+${definition.defaultXpReward} XP Base", cs),
              const Divider(height: 16),
              _buildRewardRow(Icons.monetization_on_rounded,
                  "+$coinsEarned Golden Coins", cs),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "View Performance Summary",
            icon: Icons.bar_chart_rounded,
            onPressed: onNext,
            color: definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildRewardRow(IconData icon, String text, ColorScheme cs) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: cs.secondary, size: 22),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ],
    );
  }
}

// simple layout helper
class CenterAlign {
  static const center = CrossAxisAlignment.center;
}
