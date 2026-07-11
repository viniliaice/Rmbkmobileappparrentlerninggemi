import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flame/game.dart';
import 'lesson_character.dart';
import 'lesson_button.dart';
import 'lesson_badge.dart';
import '../game/addition_game.dart';

/// Lottie + Flame Addition Lesson Card
/// Production-ready, Khan Academy Kids / Duolingo ABC style
/// Coexists with the Rive version – do NOT modify Rive files.
///
/// Reusable architecture: swap [lessonType] and [gameBuilder] for future
/// lessons (Subtraction, English, etc.).
class AnimatedLessonCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String description;
  final int difficulty;
  final int durationMinutes;
  final int xpReward;
  final String badgeLabel;
  final VoidCallback? onStart;
  final bool isCompleted;
  final String lessonType;

  const AnimatedLessonCard({
    super.key,
    this.title = 'Addition Adventure',
    this.subtitle = 'Drag & drop – Flame powered',
    this.description = 'Solve addition problems by dragging number bubbles into the answer slot. Built with Flame + Lottie – 60 FPS!',
    this.difficulty = 1,
    this.durationMinutes = 8,
    this.xpReward = 50,
    this.badgeLabel = 'Flame Hero',
    this.onStart,
    this.isCompleted = false,
    this.lessonType = 'addition',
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
  int _questionsAnswered = 0;
  AdditionGame? _game;

  // Entrance animation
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
    setState(() { _success = true; _showGame = true; _questionsAnswered = 0; });
    await Future.delayed(const Duration(milliseconds: 350));
    widget.onStart?.call();
  }

  void _closeGame() {
    _game = null;
    setState(() { _showGame = false; _happy = false; _success = false; });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _game = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return FadeTransition(
      opacity: _fadeIn,
      child: SlideTransition(
        position: _slideUp,
        child: LayoutBuilder(builder: (context, constraints) {
          final isWide = constraints.maxWidth > 560;
          return Container(
            constraints: const BoxConstraints(maxWidth: 680),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: isDark ? const [Color(0xFF1F1A30), Color(0xFF161828)]
                    : const [Color(0xFFFFF7F0), Color(0xFFF0F8FF)],
              ),
              boxShadow: [
                BoxShadow(color: cs.secondary.withValues(alpha: isDark ? 0.12 : 0.10), blurRadius: 32, offset: const Offset(0, 16)),
                BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06), blurRadius: 12, offset: const Offset(0, 4)),
              ],
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.9),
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
        }),
      ),
    );
  }

  Widget _buildIntroView(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    return Column(
      key: const ValueKey('intro'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Badges row
        Wrap(spacing: 8, runSpacing: 8, children: [
          const LessonBadge(label: 'LOTTIE + FLAME', icon: Icons.local_fire_department_rounded),
          DifficultyChip(level: widget.difficulty),
          DurationChip(minutes: widget.durationMinutes),
          LessonBadge(label: '${widget.xpReward} XP', icon: Icons.bolt_rounded),
        ]),
        const SizedBox(height: 18),
        // Character
        Center(
          child: Hero(
            tag: 'lesson-character-flame-${widget.lessonType}',
            child: LessonCharacter(
              key: _characterKey,
              size: isWide ? 170 : 150,
              isHappy: _happy,
              onTap: () => _characterKey.currentState?.wave(),
              semanticLabel: 'Math Buddy Lottie, tap to wave',
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Title & subtitle
        Text(widget.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.2)),
        const SizedBox(height: 4),
        Text(widget.subtitle, style: theme.textTheme.titleMedium?.copyWith(color: cs.secondary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        // Description
        Text(widget.description, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.5)),
        const SizedBox(height: 14),
        // Feature chips
        Wrap(spacing: 14, runSpacing: 8, children: [
          _feat(context, Icons.touch_app_rounded, 'Drag & drop'),
          _feat(context, Icons.sports_esports_rounded, 'Flame 60 FPS'),
          _feat(context, Icons.auto_awesome_rounded, widget.badgeLabel),
        ]),
        const SizedBox(height: 20),
        // Start button
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            key: _buttonKey,
            label: widget.isCompleted ? 'Play Again' : 'Start Lesson',
            icon: widget.isCompleted ? Icons.replay_rounded : Icons.play_arrow_rounded,
            success: _success,
            onPressed: _startLesson,
          ),
        ),
      ],
    );
  }

  Widget _buildGameView(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    return Column(
      key: const ValueKey('game'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Game header
        Row(
          children: [
            LessonCharacter(
              key: _characterKey,
              size: 72,
              isHappy: _happy,
              onTap: () => _characterKey.currentState?.jump(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  Text(
                    'Drag the correct answer • Score: $_score',
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  if (_questionsAnswered > 0)
                    Text(
                      'Answered: $_questionsAnswered',
                      style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: _closeGame,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Close'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Game area
        Container(
          height: 300,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF111420) : const Color(0xFFF7F5FF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: GameWidget(
            game: _game ??= AdditionGame(
              onCorrect: () async {
                await _characterKey.currentState?.celebrate();
                if (mounted) {
                  setState(() {
                    _questionsAnswered++;
                    _happy = true;
                  });
                  // Reset happy after a moment
                  Future.delayed(const Duration(milliseconds: 800), () {
                    if (mounted) setState(() => _happy = false);
                  });
                }
              },
              onWrong: () {
                HapticFeedback.mediumImpact();
              },
              onScoreChanged: (s) => setState(() => _score = s),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Instructions
        Text(
          'Drag a number bubble into the ? box. Correct = +10 XP, streak bonus! Character celebrates with Lottie confetti.',
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _feat(BuildContext context, IconData icon, String label) {
    final cs = Theme.of(context).colorScheme;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 16, color: cs.onSurfaceVariant),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
    ]);
  }
}
