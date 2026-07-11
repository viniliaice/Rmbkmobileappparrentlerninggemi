import 'package:flutter/material.dart';
import '../../domain/models/lesson_models.dart';
import 'lesson_badge.dart';
import 'lesson_button.dart';
import 'lesson_character.dart';
import '../game/addition_game.dart';
import 'package:flame/game.dart';

/// Fully generic, robust Material 3 Lesson Card powered by Lottie and Flame.
/// Designed inspired by Khan Academy Kids and Duolingo ABC.
/// Follows strict layout and performance requirements.
class AnimatedLessonCard extends StatefulWidget {
  final LessonDefinition definition;
  final LessonConfig config;
  final VoidCallback? onStart;
  final bool isCompleted;

  const AnimatedLessonCard({
    super.key,
    required this.definition,
    required this.config,
    this.onStart,
    this.isCompleted = false,
  });

  @override
  State<AnimatedLessonCard> createState() => _AnimatedLessonCardState();
}

class _AnimatedLessonCardState extends State<AnimatedLessonCard>
    with TickerProviderStateMixin {
  final _characterKey = GlobalKey<LessonCharacterState>();
  final _buttonKey = GlobalKey<LessonButtonState>();

  bool _happy = false;
  bool _success = false;
  bool _showGame = false;
  int _score = 0;
  int _streak = 0;
  LessonQuestion? _currentQuestion;

  late final AnimationController _entranceController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    ));
    _entranceController.forward();
  }

  void _startLesson() async {
    setState(() => _happy = true);
    await _characterKey.currentState?.startLesson();
    await _buttonKey.currentState?.bounce();
    setState(() {
      _success = true;
      _showGame = true;
      _score = 0;
      _streak = 0;
    });
    widget.onStart?.call();
  }

  void _closeGame() {
    setState(() {
      _showGame = false;
      _happy = false;
      _success = false;
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final useReducedMotion = MediaQuery.of(context).disableAnimations;

    Widget cardBody = LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 560;
        return Container(
          constraints: const BoxConstraints(maxWidth: 680),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF1F1A30), Color(0xFF161828)]
                  : const [Color(0xFFFFF7F0), Color(0xFFF0F8FF)],
            ),
            boxShadow: [
              BoxShadow(
                color: cs.secondary.withValues(alpha: isDark ? 0.12 : 0.10),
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
                padding: EdgeInsets.all(isWide ? 28 : 20),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _showGame
                      ? _buildGameView(theme, cs, isDark, isWide)
                      : _buildIntroView(theme, cs, isDark, isWide),
                ),
              ),
            ),
          ),
        );
      },
    );

    if (useReducedMotion) {
      return cardBody;
    }

    return FadeTransition(
      opacity: _fadeIn,
      child: SlideTransition(
        position: _slideUp,
        child: cardBody,
      ),
    );
  }

  Widget _buildIntroView(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    return Column(
      key: const ValueKey('intro_view'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Lesson Info Tags',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              LessonBadge(
                label: widget.definition.badgeLabel.toUpperCase(),
                icon: Icons.local_fire_department_rounded,
                color: widget.definition.primaryColor,
              ),
              DifficultyBadge(level: widget.definition.difficulty),
              DurationBadge(minutes: widget.definition.durationMinutes),
              LessonBadge(
                label: '${widget.definition.xpReward} XP',
                icon: Icons.bolt_rounded,
                color: widget.definition.primaryColor,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Hero(
            tag: 'lesson-character-flame-${widget.definition.id}',
            child: LessonCharacter(
              key: _characterKey,
              size: isWide ? 170 : 150,
              isHappy: _happy,
              onTap: () => _characterKey.currentState?.wave(),
              semanticLabel: 'Interactive companion, tap to wave hello',
              idleLottieAsset: widget.definition.idleLottieAsset,
              celebrateLottieAsset: widget.definition.celebrateLottieAsset,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(
            widget.definition.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.definition.subtitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: cs.secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          widget.definition.description,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            _buildFeatureTag(context, Icons.touch_app_rounded, 'Drag & Drop'),
            _buildFeatureTag(context, Icons.sports_esports_rounded, '60 FPS Physics'),
            _buildFeatureTag(context, Icons.auto_awesome_rounded, 'Interactive Game'),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            key: _buttonKey,
            label: widget.isCompleted ? 'Play Again' : 'Start Lesson',
            icon: widget.isCompleted ? Icons.replay_rounded : Icons.play_arrow_rounded,
            success: _success,
            onPressed: _startLesson,
            color: widget.definition.primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildGameView(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    return Column(
      key: const ValueKey('game_view'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Accessible Game Header using native Flutter elements
        Row(
          children: [
            LessonCharacter(
              key: _characterKey,
              size: 72,
              isHappy: _happy,
              onTap: () => _characterKey.currentState?.jump(),
              idleLottieAsset: widget.definition.idleLottieAsset,
              celebrateLottieAsset: widget.definition.celebrateLottieAsset,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                label: 'Game progress indicator',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.definition.title,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Score: $_score  •  Streak: $_streak',
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _closeGame,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Exit'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Native Accessible Question Overlay Card
        if (_currentQuestion != null)
          Semantics(
            label: 'Question',
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: cs.secondaryContainer.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.secondaryContainer),
              ),
              child: Center(
                child: Text(
                  _currentQuestion!.prompt,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: cs.onSecondaryContainer,
                  ),
                ),
              ),
            ),
          ),

        // Flame Canvas Area (Resizes dynamically)
        Container(
          height: 310,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF111420) : const Color(0xFFF7F5FF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: FlameWidget(
            config: widget.config,
            onCorrect: () async {
              await _characterKey.currentState?.celebrate();
              if (mounted) {
                setState(() {
                  _happy = true;
                });
                Future.delayed(const Duration(milliseconds: 800), () {
                  if (mounted) setState(() => _happy = false);
                });
              }
            },
            onWrong: () {
              if (mounted) {
                setState(() {});
              }
            },
            onScoreChanged: (newScore) {
              if (mounted) {
                setState(() => _score = newScore);
              }
            },
            onStreakChanged: (newStreak) {
              if (mounted) {
                setState(() => _streak = newStreak);
              }
            },
            onQuestionChanged: (question) {
              if (mounted) {
                setState(() => _currentQuestion = question);
              }
            },
          ),
        ),
        const SizedBox(height: 12),

        // Informative guidance text fully supporting accessibility & larger dynamic fonts
        Semantics(
          label: 'Gameplay Instructions',
          child: Text(
            'Drag the floating bubble with the correct mathematical answer and drop it securely inside the dotted target area.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureTag(BuildContext context, IconData icon, String label) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: cs.onSurfaceVariant),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

/// Dynamic connector to integrate Flame Game Widget
class FlameWidget extends StatefulWidget {
  final LessonConfig config;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  const FlameWidget({
    super.key,
    required this.config,
    required this.onCorrect,
    required this.onWrong,
    required this.onScoreChanged,
    required this.onStreakChanged,
    required this.onQuestionChanged,
  });

  @override
  State<FlameWidget> createState() => _FlameWidgetState();
}

class _FlameWidgetState extends State<FlameWidget> {
  late final FlameLessonGame _game;

  @override
  void initState() {
    super.initState();
    _game = FlameLessonGame(
      lessonConfig: widget.config,
      onCorrect: widget.onCorrect,
      onWrong: widget.onWrong,
      onScoreChanged: widget.onScoreChanged,
      onStreakChanged: widget.onStreakChanged,
      onQuestionChanged: widget.onQuestionChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameWidget(game: _game);
  }
}
