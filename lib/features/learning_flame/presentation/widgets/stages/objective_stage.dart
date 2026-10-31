import 'package:flutter/material.dart';
import '../../../domain/models/lesson_models.dart';
import '../lesson_button.dart';

class ObjectiveStageWidget extends StatelessWidget {
  final LessonDefinition definition;
  final VoidCallback onNext;

  const ObjectiveStageWidget({
    super.key,
    required this.definition,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      key: const ValueKey('stage_learning_obj'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Today's Mission",
          style:
              theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.primaryContainer),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: cs.primary, size: 26),
                  const SizedBox(width: 10),
                  Text(
                    "Our Objective:",
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                definition.subtitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                definition.description,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "Teach Me!",
            icon: Icons.school_rounded,
            onPressed: onNext,
            color: definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }
}
