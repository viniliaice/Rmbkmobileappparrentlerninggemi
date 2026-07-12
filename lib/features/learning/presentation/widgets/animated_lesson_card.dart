import 'package:flutter/material.dart';
import 'lesson_character.dart';
import 'lesson_button.dart';
import 'lesson_badge.dart';

/// Production-ready Addition Lesson Card
/// Khan Academy Kids / Duolingo ABC inspired
/// Material 3, responsive, dark/light, a11y, 60fps
class AnimatedLessonCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String description;
  final int difficulty; // 1..3
  final int durationMinutes;
  final int xpReward;
  final String badgeLabel;
  final VoidCallback? onStart;
  final bool isCompleted;

  const AnimatedLessonCard({
    super.key,
    this.title = 'Addition Adventure',
    this.subtitle = 'Add numbers together',
    this.description =
        'Learn to add numbers up to 20 with fun visual counting. Perfect for young mathematicians!',
    this.difficulty = 1,
    this.durationMinutes = 8,
    this.xpReward = 50,
    this.badgeLabel = 'Plus Hero',
    this.onStart,
    this.isCompleted = false,
  });

  @override
  State<AnimatedLessonCard> createState() => _AnimatedLessonCardState();
}

class _AnimatedLessonCardState extends State<AnimatedLessonCard>
    with SingleTickerProviderStateMixin {
  final _characterKey = GlobalKey<LessonCharacterState>();
  final _buttonKey = GlobalKey<LessonButtonState>();
  bool _happy = false;
  bool _success = false;

  Future<void> _handleStart() async {
    setState(() => _happy = true);
    await _characterKey.currentState?.startLesson();
    await _buttonKey.currentState?.bounce();
    setState(() => _success = true);
    await Future.delayed(const Duration(milliseconds: 420));
    if (mounted) widget.onStart?.call();
    // reset after a moment if staying on card
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted)
      setState(() {
        _happy = false;
        _success = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth > 520;
      final cardPadding = isWide ? 28.0 : 20.0;

      return Semantics(
        label:
            '${widget.title}. ${widget.subtitle}. Difficulty level ${widget.difficulty} of 3. ${widget.durationMinutes} minutes. ${widget.xpReward} XP.',
        button: false,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 640),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [
                      Color(0xFF1B2447),
                      Color(0xFF1A1F38),
                    ]
                  : const [
                      Color(0xFFFFF9F0),
                      Color(0xFFF0F7FF),
                    ],
            ),
            boxShadow: [
              BoxShadow(
                color: cs.primary.withValues(alpha: isDark ? 0.12 : 0.10),
                blurRadius: 32,
                offset: const Offset(0, 16),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.9),
              width: 1.2,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Material(
              color: Colors.transparent,
              child: Padding(
                padding: EdgeInsets.all(cardPadding),
                child: isWide ? _buildWide(context) : _buildNarrow(context),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildNarrow(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            DifficultyChip(level: widget.difficulty),
            const SizedBox(width: 8),
            DurationChip(minutes: widget.durationMinutes),
            const Spacer(),
            LessonBadge(
                label: '${widget.xpReward} XP', icon: Icons.bolt_rounded),
          ],
        ),
        const SizedBox(height: 18),
        Center(
          child: Hero(
            tag: 'lesson-character-addition',
            child: LessonCharacter(
              key: _characterKey,
              size: 156,
              isHappy: _happy,
              onTap: () => _characterKey.currentState?.wave(),
              semanticLabel: 'Math Racer, tap to wave',
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                height: 1.15,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.subtitle,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 10),
        Text(
          widget.description,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
        ),
        const SizedBox(height: 18),
        _buildFeatureRow(context),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            key: _buttonKey,
            label: widget.isCompleted ? 'Play Again' : 'Start Lesson',
            icon: widget.isCompleted
                ? Icons.replay_rounded
                : Icons.play_arrow_rounded,
            success: _success,
            onPressed: _handleStart,
          ),
        ),
      ],
    );
  }

  Widget _buildWide(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Hero(
          tag: 'lesson-character-addition',
          child: LessonCharacter(
            key: _characterKey,
            size: 178,
            isHappy: _happy,
            onTap: () => _characterKey.currentState?.wave(),
          ),
        ),
        const SizedBox(width: 28),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                DifficultyChip(level: widget.difficulty),
                DurationChip(minutes: widget.durationMinutes),
                LessonBadge(label: '${widget.xpReward} XP'),
                LessonBadge(
                    label: widget.badgeLabel, icon: Icons.emoji_events_rounded),
              ]),
              const SizedBox(height: 14),
              Text(
                widget.title,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.subtitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 16),
              _buildFeatureRow(context),
              const SizedBox(height: 18),
              LessonButton(
                key: _buttonKey,
                label: widget.isCompleted ? 'Play Again' : 'Start Lesson',
                icon: widget.isCompleted
                    ? Icons.replay_rounded
                    : Icons.play_arrow_rounded,
                success: _success,
                onPressed: _handleStart,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureRow(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = [
      (Icons.touch_app_rounded, 'Tap to count'),
      (Icons.volume_up_rounded, 'Audio hints'),
      (Icons.emoji_events_rounded, widget.badgeLabel),
    ];
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      children: items
          .map((e) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(e.$1, size: 16, color: cs.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    e.$2,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ))
          .toList(),
    );
  }
}
