import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../learning/models/activity.dart' as db;
import '../../domain/models/lesson_models.dart';
import '../../domain/models/activity_adapter.dart';
import 'lesson_badge.dart';
import 'lesson_button.dart';
import 'lesson_character.dart';
import '../../domain/managers/audio_manager.dart';
import '../game/addition_game.dart';
import 'package:flame/game.dart' hide Matrix4;

/// Central Reusable Card which orchestrates the entire step-by-step generic Lesson Engine flow.
class AnimatedLessonCard extends StatefulWidget {
  final LessonDefinition definition;
  final LessonConfig config;
  final VoidCallback? onStart;
  final void Function(LessonResult)? onCompleted;

  const AnimatedLessonCard({
    super.key,
    required this.definition,
    required this.config,
    this.onStart,
    this.onCompleted,
  });

  @override
  State<AnimatedLessonCard> createState() => _AnimatedLessonCardState();
}

class _AnimatedLessonCardState extends State<AnimatedLessonCard>
    with TickerProviderStateMixin {
  final _characterKey = GlobalKey<LessonCharacterState>();
  final _buttonKey = GlobalKey<LessonButtonState>();

  // Learning Engine Stages
  LessonStage _currentStage = LessonStage.introduction;
  AdaptiveDifficulty _difficulty = AdaptiveDifficulty.easy;

  // Active Statistics
  int _score = 0;
  int _streak = 0;
  int _consecutiveCorrect = 0;
  int _consecutiveMistakes = 0;

  int _correctAnswers = 0;
  int _mistakes = 0;
  int _bestStreak = 0;

  LessonQuestion? _currentQuestion;
  bool _happy = false;
  bool _success = false;
  String? _activeHint;

  // Stage 4: Animated Explanation variables
  bool _explanationMerged = false;
  final List<double> _explanationScales = [1.0, 1.0, 1.0, 1.0, 1.0];
  int _explanationCountIndex = 0;

  // Stage 5: Interactive Demonstration variables
  final List<bool> _demoTappedItems = [false, false, false, false, false];
  int _demoTapCount = 0;

  late final AnimationController _entranceController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;
  late final DateTime _startTime;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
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

  void _triggerVoicePrompt(String text) {
    InteractiveLessonAudioManager.instance.speakNarration(text);
  }

  void _adjustDifficultyAdaptively() {
    if (_consecutiveCorrect >= 3) {
      _consecutiveCorrect = 0;
      if (_difficulty == AdaptiveDifficulty.easy) {
        setState(() => _difficulty = AdaptiveDifficulty.medium);
        _triggerVoicePrompt("Incredible progress! Advancing to Medium difficulty.");
      } else if (_difficulty == AdaptiveDifficulty.medium) {
        setState(() => _difficulty = AdaptiveDifficulty.hard);
        _triggerVoicePrompt("You are on fire! Scaling difficulty to Hard.");
      }
    }

    if (_consecutiveMistakes >= 2) {
      _consecutiveMistakes = 0;
      if (_difficulty == AdaptiveDifficulty.hard) {
        setState(() => _difficulty = AdaptiveDifficulty.medium);
        _triggerVoicePrompt("Taking a breather. Readjusting back to Medium difficulty.");
      } else if (_difficulty == AdaptiveDifficulty.medium) {
        setState(() => _difficulty = AdaptiveDifficulty.easy);
        _triggerVoicePrompt("Let's review the basics. Readjusting back to Easy difficulty.");
      }
    }
  }

  void _progressToStage(LessonStage nextStage) {
    setState(() {
      _currentStage = nextStage;
      _activeHint = null;
    });

    switch (nextStage) {
      case LessonStage.welcomeCharacter:
        _triggerVoicePrompt("Hi! Let's explore this subject together!");
        break;
      case LessonStage.learningObjective:
        _triggerVoicePrompt("Today, our learning objective is: ${widget.definition.subtitle}.");
        break;
      case LessonStage.animatedExplanation:
        setState(() {
          _explanationMerged = false;
          _explanationCountIndex = 0;
          for (int i = 0; i < _explanationScales.length; i++) {
            _explanationScales[i] = 1.0;
          }
        });
        _triggerVoicePrompt(widget.definition.explanationNarrative);
        break;
      case LessonStage.interactiveDemonstration:
        setState(() {
          _demoTapCount = 0;
          for (int i = 0; i < _demoTappedItems.length; i++) {
            _demoTappedItems[i] = false;
          }
        });
        _triggerVoicePrompt("Let's try hands-on! Tap each item to count them one by one!");
        break;
      case LessonStage.guidedPractice:
        _triggerVoicePrompt("Now, let's practice what we learned together.");
        break;
      case LessonStage.interactiveMiniGame:
        _triggerVoicePrompt("Time for the interactive game challenge!");
        break;
      case LessonStage.challengeMode:
        _triggerVoicePrompt("Unleash the power! Get ready for the challenge mode.");
        break;
      case LessonStage.successAnimation:
        _triggerVoicePrompt("Perfect! You solved the challenge successfully.");
        break;
      case LessonStage.rewards:
        _triggerVoicePrompt("Hooray! Look at all the amazing badges and coins you earned.");
        break;
      case LessonStage.summary:
        _triggerVoicePrompt("Fantastic work today. Let's look at your educational stats.");
        _saveLessonResults();
        break;
      default:
        break;
    }
  }

  void _saveLessonResults() {
    final double completionPercent = (_correctAnswers / 5.0).clamp(0.0, 1.0);
    final double acc = (_correctAnswers + _mistakes > 0)
        ? _correctAnswers / (_correctAnswers + _mistakes)
        : 0.0;

    int computedStars = 1;
    if (acc >= 0.90) {
      computedStars = 3;
    } else if (acc >= 0.70) {
      computedStars = 2;
    }

    final result = LessonResult(
      studentId: "child_student_beta",
      lessonId: widget.definition.id,
      completionPercentage: completionPercent,
      accuracy: acc,
      score: _score,
      stars: computedStars,
      coins: _score ~/ 2,
      durationSeconds: DateTime.now().difference(_startTime).inSeconds,
      mistakes: _mistakes,
      bestStreak: _bestStreak,
      completedAt: DateTime.now(),
    );

    widget.onCompleted?.call(result);
  }

  void _closeGame() {
    setState(() {
      _currentStage = LessonStage.introduction;
      _score = 0;
      _streak = 0;
      _correctAnswers = 0;
      _mistakes = 0;
      _bestStreak = 0;
      _activeHint = null;
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    InteractiveLessonAudioManager.instance.stopAll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final useReducedMotion = MediaQuery.of(context).disableAnimations;

    Widget cardContent = LayoutBuilder(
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
                  child: _buildStageLayout(theme, cs, isDark, isWide),
                ),
              ),
            ),
          ),
        );
      },
    );

    if (useReducedMotion) return cardContent;

    return FadeTransition(
      opacity: _fadeIn,
      child: SlideTransition(
        position: _slideUp,
        child: cardContent,
      ),
    );
  }

  Widget _buildStageLayout(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    switch (_currentStage) {
      case LessonStage.introduction:
        return _buildIntroductionStage(theme, cs, isDark, isWide);
      case LessonStage.welcomeCharacter:
        return _buildWelcomeCharacterStage(theme, cs, isWide);
      case LessonStage.learningObjective:
        return _buildLearningObjectiveStage(theme, cs, isWide);
      case LessonStage.animatedExplanation:
        return _buildAnimatedExplanationStage(theme, cs, isWide);
      case LessonStage.interactiveDemonstration:
        return _buildInteractiveDemonstrationStage(theme, cs, isDark, isWide);
      case LessonStage.guidedPractice:
        return _buildGuidedPracticeStage(theme, cs, isDark, isWide);
      case LessonStage.interactiveMiniGame:
        return _buildGameStage(theme, cs, isDark, isWide);
      case LessonStage.challengeMode:
        return _buildChallengeModeStage(theme, cs, isDark, isWide);
      case LessonStage.successAnimation:
        return _buildSuccessAnimationStage(theme, cs, isWide);
      case LessonStage.rewards:
        return _buildRewardsStage(theme, cs, isWide);
      case LessonStage.summary:
        return _buildSummaryStage(theme, cs, isWide);
    }
  }

  // --- STAGE 1: INTRODUCTION ---
  Widget _buildIntroductionStage(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    return Column(
      key: const ValueKey('stage_intro'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Lesson metadata details',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              LessonBadge(
                label: widget.definition.badgeLabel.toUpperCase(),
                icon: Icons.local_fire_department_rounded,
                color: widget.definition.themePrimaryColor,
              ),
              DifficultyBadge(level: widget.definition.difficultyRating),
              DurationBadge(minutes: widget.definition.estimatedMinutes),
              LessonBadge(
                label: '${widget.definition.defaultXpReward} XP',
                icon: Icons.bolt_rounded,
                color: widget.definition.themePrimaryColor,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: LessonCharacter(
            key: _characterKey,
            size: isWide ? 170 : 150,
            isHappy: _happy,
            onTap: () {
              InteractiveLessonAudioManager.instance.playSystemSound('button_tap');
              _characterKey.currentState?.wave();
            },
            semanticLabel: 'Tap Math Buddy to wave hello',
            idleLottieAsset: widget.definition.idleLottieAsset,
            celebrateLottieAsset: widget.definition.celebrateLottieAsset,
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
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            key: _buttonKey,
            label: 'Start Adventure!',
            icon: Icons.play_arrow_rounded,
            success: _success,
            onPressed: () {
              widget.onStart?.call();
              _progressToStage(LessonStage.welcomeCharacter);
            },
            color: widget.definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }

  // --- STAGE 2: WELCOME CHARACTER ---
  Widget _buildWelcomeCharacterStage(ThemeData theme, ColorScheme cs, bool isWide) {
    return Column(
      key: const ValueKey('stage_welcome_char'),
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Meet Your Friend!",
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          "I am Math Buddy, and we are going to explore wonderful things together today! Tap me to hear my welcome greeting!",
          style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Center(
          child: LessonCharacter(
            size: isWide ? 210 : 180,
            isHappy: true,
            onTap: () {
              InteractiveLessonAudioManager.instance.playSystemSound('button_tap');
              _triggerVoicePrompt("Hello there, young mathematician! I am so excited to learn with you today.");
            },
            semanticLabel: 'Lottie character welcoming you',
            idleLottieAsset: widget.definition.idleLottieAsset,
            celebrateLottieAsset: widget.definition.celebrateLottieAsset,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "What's our goal?",
            icon: Icons.flag_rounded,
            onPressed: () => _progressToStage(LessonStage.learningObjective),
            color: widget.definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }

  // --- STAGE 3: LEARNING OBJECTIVE ---
  Widget _buildLearningObjectiveStage(ThemeData theme, ColorScheme cs, bool isWide) {
    return Column(
      key: const ValueKey('stage_learning_obj'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Today's Mission",
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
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
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                widget.definition.subtitle,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
              ),
              const SizedBox(height: 8),
              Text(
                "We will learn step-by-step how to combine and count objects visually. This helps you understand real math!",
                style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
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
            onPressed: () => _progressToStage(LessonStage.animatedExplanation),
            color: widget.definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }

  // --- STAGE 4: ANIMATED EXPLANATION (TEACHING CORNERSTONE) ---
  Widget _buildAnimatedExplanationStage(ThemeData theme, ColorScheme cs, bool isWide) {
    final emoji = widget.definition.explanationItemEmoji;
    final aSize = widget.definition.explanationGroupASize;
    final bSize = widget.definition.explanationGroupBSize;

    return Column(
      key: const ValueKey('stage_explanation'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.definition.explanationTitle,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          "Let's count our groups. Tap 'Combine & Count' to merge them into a single equation!",
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 20),

        // Visual Merging Interface
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Group A
                Column(
                  children: [
                    Text("Group A", style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      children: List.generate(
                        aSize,
                        (index) => Transform.scale(
                          scale: _explanationScales[index],
                          child: Text(emoji, style: const TextStyle(fontSize: 32)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text("$aSize", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(width: 16),
                Text(
                  _explanationMerged ? "+" : "and",
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.primary),
                ),
                const SizedBox(width: 16),
                // Group B
                Column(
                  children: [
                    Text("Group B", style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      children: List.generate(
                        bSize,
                        (index) => Transform.scale(
                          scale: _explanationScales[aSize + index],
                          child: Text(emoji, style: const TextStyle(fontSize: 32)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text("$bSize", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  ],
                ),

                if (_explanationMerged) ...[
                  const SizedBox(width: 16),
                  Text("=", style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.primary)),
                  const SizedBox(width: 16),
                  // Result
                  Column(
                    children: [
                      Text("Total", style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold, color: cs.primary)),
                      const SizedBox(height: 6),
                      Text(
                        _explanationCountIndex > 0 ? "$_explanationCountIndex" : "?",
                        style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: cs.primary),
                      ),
                    ],
                  ),
                ]
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),
        if (!_explanationMerged)
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Combine & Count",
              icon: Icons.call_merge_rounded,
              onPressed: () async {
                InteractiveLessonAudioManager.instance.playSystemSound('correct');
                setState(() {
                  _explanationMerged = true;
                  _explanationCountIndex = 0;
                });
                _triggerVoicePrompt("Let's combine them! Now count all of them together.");

                // Let's count them one by one visually with spring scale animations
                for (int i = 0; i < (aSize + bSize); i++) {
                  await Future.delayed(const Duration(milliseconds: 450));
                  if (!mounted) return;
                  setState(() {
                    _explanationScales[i] = 1.35;
                    _explanationCountIndex = i + 1;
                  });
                  final numberWord = switch (i + 1) {
                    1 => "One",
                    2 => "Two",
                    3 => "Three",
                    4 => "Four",
                    5 => "Five",
                    _ => "${i + 1}"
                  };
                  _triggerVoicePrompt(numberWord);

                  await Future.delayed(const Duration(milliseconds: 200));
                  if (!mounted) return;
                  setState(() {
                    _explanationScales[i] = 1.0;
                  });
                }

                await Future.delayed(const Duration(milliseconds: 400));
                _triggerVoicePrompt("Fantastic! Two plus Three equals Five!");
              },
              color: widget.definition.themePrimaryColor,
            ),
          )
        else if (_explanationCountIndex == (aSize + bSize))
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Now You Try It!",
              icon: Icons.star_rounded,
              onPressed: () => _progressToStage(LessonStage.interactiveDemonstration),
              color: widget.definition.themePrimaryColor,
            ),
          ),
      ],
    );
  }

  // --- STAGE 5: INTERACTIVE DEMONSTRATION (ACTIVE HANDS-ON WORK) ---
  Widget _buildInteractiveDemonstrationStage(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    final emoji = widget.definition.explanationItemEmoji;
    final totalCount = widget.definition.explanationGroupASize + widget.definition.explanationGroupBSize;

    return Column(
      key: const ValueKey('stage_demonstration'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Hands-On Counting!",
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          "Tap each floating object one-by-one to count them into the basket. Progress: $_demoTapCount / $totalCount",
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 20),

        // Counting Items Container with subtle animations
        Center(
          child: Container(
            height: 130,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1B1B2A) : const Color(0xFFF3F5FC),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                totalCount,
                (index) {
                  final isTapped = _demoTappedItems[index];
                  return GestureDetector(
                    onTap: isTapped
                        ? null
                        : () {
                            InteractiveLessonAudioManager.instance.playSystemSound('correct');
                            setState(() {
                              _demoTappedItems[index] = true;
                              _demoTapCount++;
                            });
                            final tapText = switch (_demoTapCount) {
                              1 => "One!",
                              2 => "Two!",
                              3 => "Three!",
                              4 => "Four!",
                              5 => "Five!",
                              _ => "$_demoTapCount"
                            };
                            _triggerVoicePrompt(tapText);
                            if (_demoTapCount == totalCount) {
                              _triggerVoicePrompt("Brilliant job! All objects counted. You are ready for practice!");
                            }
                          },
                    child: Opacity(
                      opacity: isTapped ? 0.35 : 1.0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.elasticOut,
                        transform: Matrix4.diagonal3Values(isTapped ? 0.85 : 1.15, isTapped ? 0.85 : 1.15, 1.0),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isTapped ? Colors.transparent : cs.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: isTapped
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  )
                                ],
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 34)),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        const SizedBox(height: 24),
        if (_demoTapCount == totalCount)
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Let's Practice!",
              icon: Icons.checklist_rounded,
              onPressed: () => _progressToStage(LessonStage.guidedPractice),
              color: widget.definition.themePrimaryColor,
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            child: LessonButton(
              label: "Count Them First",
              icon: Icons.lock_outline_rounded,
              onPressed: null,
              color: widget.definition.themePrimaryColor,
            ),
          ),
      ],
    );
  }

  // --- STAGE 6: GUIDED PRACTICE ---
  Widget _buildGuidedPracticeStage(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    return Column(
      key: const ValueKey('stage_guided'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Guided Practice",
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          "Select the correct answer below. We'll show you tips if you get stuck!",
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1F1B2E) : const Color(0xFFF3F1FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
          ),
          child: Center(
            child: Text(
              widget.definition.activities.isNotEmpty
                  ? widget.definition.activities.first.instruction
                  : "5 + 3 = ?",
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: cs.primary),
            ),
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          children: _buildPracticeChoices(cs),
        ),
        const SizedBox(height: 14),
        if (_activeHint != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline_rounded, color: Colors.amber.shade800, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _activeHint!,
                    style: TextStyle(color: Colors.amber.shade900, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _buildPracticeChoices(ColorScheme cs) {
    if (widget.definition.activities.isEmpty || widget.definition.activities.first.questions.isEmpty) {
      return [
        _buildChoiceButton("6", false, cs),
        _buildChoiceButton("8", true, cs),
        _buildChoiceButton("9", false, cs),
        _buildChoiceButton("10", false, cs),
      ];
    }
    final firstQ = widget.definition.activities.first.questions.first;
    return firstQ.choices.map((choice) {
      final isCorrect = choice.trim().toLowerCase() == firstQ.correctAnswer.trim().toLowerCase();
      return _buildChoiceButton(choice, isCorrect, cs);
    }).toList();
  }

  Widget _buildChoiceButton(String text, bool isCorrect, ColorScheme cs) {
    return Semantics(
      button: true,
      label: 'Choose option $text',
      child: OutlinedButton(
        onPressed: () {
          if (isCorrect) {
            InteractiveLessonAudioManager.instance.playSystemSound('correct');
            _triggerVoicePrompt("Brilliant job! That is absolutely correct.");
            setState(() {
              _correctAnswers++;
              _score += 10;
            });
            _progressToStage(LessonStage.interactiveMiniGame);
          } else {
            InteractiveLessonAudioManager.instance.playSystemSound('incorrect');
            setState(() {
              _activeHint = widget.definition.activities.isNotEmpty && widget.definition.activities.first.questions.isNotEmpty
                  ? widget.definition.activities.first.questions.first.hint ?? "Try again! You can do it!"
                  : "Let's review the question together.";
            });
          }
        },
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: cs.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  // --- STAGE 7: INTERACTIVE MINI GAME ---
  Widget _buildGameStage(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    final currentSkin = LearningEngineAdapter.resolveLessonSkin(
      subject: widget.definition.subject,
      type: widget.definition.activities.isNotEmpty
          ? widget.definition.activities.first.questions.isNotEmpty
              ? widget.definition.activities.first.questions.first.gameplayMode == GameplayMode.dragDrop ? db.ActivityType.fillBlank : db.ActivityType.multipleChoice
              : db.ActivityType.multipleChoice
          : db.ActivityType.multipleChoice,
      lessonId: widget.definition.id,
      difficulty: widget.definition.difficultyRating,
    );

    final mode = widget.definition.activities.isNotEmpty
        ? widget.definition.activities.first.questions.isNotEmpty
            ? widget.definition.activities.first.questions.first.gameplayMode
            : GameplayMode.balloonPop
        : GameplayMode.balloonPop;

    return Column(
      key: const ValueKey('stage_game'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            LessonCharacter(
              key: _characterKey,
              size: 72,
              isHappy: _happy,
              onTap: () {
                InteractiveLessonAudioManager.instance.playSystemSound('button_tap');
              },
              idleLottieAsset: widget.definition.idleLottieAsset,
              celebrateLottieAsset: widget.definition.celebrateLottieAsset,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.definition.title,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Score: $_score  •  Streak: $_streak  •  ($_correctAnswers/5 correct)',
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => _progressToStage(LessonStage.introduction),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Exit'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_currentQuestion != null)
          Container(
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

        // Flame Canvas Container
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
            difficulty: _difficulty,
            skin: currentSkin,
            gameplayMode: mode,
            onCorrect: () async {
              InteractiveLessonAudioManager.instance.playSystemSound('correct');
              if (mounted) {
                setState(() {
                  _correctAnswers++;
                  _consecutiveCorrect++;
                  _consecutiveMistakes = 0;
                  _happy = true;
                });

                _adjustDifficultyAdaptively();

                if (_correctAnswers >= 3) {
                  _progressToStage(LessonStage.challengeMode);
                }

                Future.delayed(const Duration(milliseconds: 800), () {
                  if (mounted) setState(() => _happy = false);
                });
              }
            },
            onWrong: () {
              InteractiveLessonAudioManager.instance.playSystemSound('incorrect');
              if (mounted) {
                setState(() {
                  _mistakes++;
                  _consecutiveMistakes++;
                  _consecutiveCorrect = 0;
                });
                _adjustDifficultyAdaptively();
              }
            },
            onScoreChanged: (s) {
              if (mounted) setState(() => _score = s);
            },
            onStreakChanged: (str) {
              if (mounted) {
                setState(() {
                  _streak = str;
                  if (str > _bestStreak) {
                    _bestStreak = str;
                  }
                });
              }
            },
            onQuestionChanged: (q) {
              if (mounted) setState(() => _currentQuestion = q);
            },
          ),
        ),
        const SizedBox(height: 12),
        Text(
          mode == GameplayMode.dragDrop
              ? 'Drag the correct value bubble and drop it securely inside the central question target area.'
              : 'Tap or pop the floating balloons matching the correct math value as fast as you can!',
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
        ),
      ],
    );
  }

  // --- STAGE 8: CHALLENGE MODE ---
  Widget _buildChallengeModeStage(ThemeData theme, ColorScheme cs, bool isDark, bool isWide) {
    final currentSkin = LearningEngineAdapter.resolveLessonSkin(
      subject: widget.definition.subject,
      type: widget.definition.activities.isNotEmpty
          ? widget.definition.activities.first.questions.isNotEmpty
              ? widget.definition.activities.first.questions.first.gameplayMode == GameplayMode.dragDrop ? db.ActivityType.fillBlank : db.ActivityType.multipleChoice
              : db.ActivityType.multipleChoice
          : db.ActivityType.multipleChoice,
      lessonId: widget.definition.id,
      difficulty: widget.definition.difficultyRating,
    );

    final mode = widget.definition.activities.isNotEmpty
        ? widget.definition.activities.first.questions.isNotEmpty
            ? widget.definition.activities.first.questions.first.gameplayMode
            : GameplayMode.balloonPop
        : GameplayMode.balloonPop;

    return Column(
      key: const ValueKey('stage_challenge'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.bolt_rounded, color: cs.primary, size: 28),
            const SizedBox(width: 8),
            Text(
              "Challenge Mode!",
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "Great! Let's solve two more equations to fully conquer the lesson!",
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 16),

        // Native Accessible Question Overlay Card for Challenge Mode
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
            difficulty: AdaptiveDifficulty.hard,
            skin: currentSkin,
            gameplayMode: mode,
            onCorrect: () async {
              InteractiveLessonAudioManager.instance.playSystemSound('correct');
              if (mounted) {
                setState(() {
                  _correctAnswers++;
                  _consecutiveCorrect++;
                  _consecutiveMistakes = 0;
                  _happy = true;
                });

                if (_correctAnswers >= 5) {
                  _progressToStage(LessonStage.successAnimation);
                }

                Future.delayed(const Duration(milliseconds: 800), () {
                  if (mounted) setState(() => _happy = false);
                });
              }
            },
            onWrong: () {
              InteractiveLessonAudioManager.instance.playSystemSound('incorrect');
              if (mounted) {
                setState(() {
                  _mistakes++;
                  _consecutiveMistakes++;
                  _consecutiveCorrect = 0;
                });
              }
            },
            onScoreChanged: (s) {
              if (mounted) setState(() => _score = s);
            },
            onStreakChanged: (str) {
              if (mounted) {
                setState(() {
                  _streak = str;
                  if (str > _bestStreak) {
                    _bestStreak = str;
                  }
                });
              }
            },
            onQuestionChanged: (q) {
              if (mounted) setState(() => _currentQuestion = q);
            },
          ),
        ),
      ],
    );
  }

  // --- STAGE 9: SUCCESS ANIMATION ---
  Widget _buildSuccessAnimationStage(ThemeData theme, ColorScheme cs, bool isWide) {
    return Column(
      key: const ValueKey('stage_success'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Mission Accomplished!",
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          "You completed the active mini-game stage flawlessly!",
          style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        Center(
          child: LessonCharacter(
            size: isWide ? 200 : 170,
            isHappy: true,
            idleLottieAsset: widget.definition.idleLottieAsset,
            celebrateLottieAsset: widget.definition.celebrateLottieAsset,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "Check Rewards",
            icon: Icons.emoji_events_rounded,
            onPressed: () => _progressToStage(LessonStage.rewards),
            color: widget.definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }

  // --- STAGE 10: REWARDS ---
  Widget _buildRewardsStage(ThemeData theme, ColorScheme cs, bool isWide) {
    final coinsEarned = _score ~/ 2;
    return Column(
      key: const ValueKey('stage_rewards'),
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Rewards Unlocked",
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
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
              _buildRewardRow(Icons.bolt_rounded, "+${widget.definition.defaultXpReward} XP Base", cs),
              const Divider(height: 16),
              _buildRewardRow(Icons.monetization_on_rounded, "+$coinsEarned Golden Coins", cs),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "View Performance Summary",
            icon: Icons.bar_chart_rounded,
            onPressed: () => _progressToStage(LessonStage.summary),
            color: widget.definition.themePrimaryColor,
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

  // --- STAGE 11: SUMMARY ---
  Widget _buildSummaryStage(ThemeData theme, ColorScheme cs, bool isWide) {
    final double accPercent = (_correctAnswers + _mistakes > 0)
        ? (_correctAnswers / (_correctAnswers + _mistakes)) * 100
        : 100.0;

    return Column(
      key: const ValueKey('stage_summary'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Performance Summary",
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          "Here are your overall interactive statistics from this training session:",
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: _buildSummaryGridCard("Accuracy", "${accPercent.toStringAsFixed(0)}%", Icons.insights_rounded, cs)),
            const SizedBox(width: 10),
            Expanded(child: _buildSummaryGridCard("Best Streak", "$_bestStreak", Icons.bolt_rounded, cs)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildSummaryGridCard("Mistakes", "$_mistakes", Icons.warning_amber_rounded, cs)),
            const SizedBox(width: 10),
            Expanded(child: _buildSummaryGridCard("Final Score", "$_score", Icons.star_rounded, cs)),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: LessonButton(
            label: "Return Home",
            icon: Icons.home_rounded,
            onPressed: _closeGame,
            color: widget.definition.themePrimaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryGridCard(String label, String value, IconData icon, ColorScheme cs) {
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
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// Dynamic connector to integrate Flame Game Widget
class FlameWidget extends StatefulWidget {
  final LessonConfig config;
  final AdaptiveDifficulty difficulty;
  final LessonSkin skin;
  final GameplayMode gameplayMode;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;
  final ValueChanged<int> onScoreChanged;
  final ValueChanged<int> onStreakChanged;
  final ValueChanged<LessonQuestion> onQuestionChanged;

  const FlameWidget({
    super.key,
    required this.config,
    required this.difficulty,
    required this.skin,
    required this.gameplayMode,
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
      difficulty: widget.difficulty,
      skin: widget.skin,
      gameplayMode: widget.gameplayMode,
      onCorrect: widget.onCorrect,
      onWrong: widget.onWrong,
      onScoreChanged: widget.onScoreChanged,
      onStreakChanged: widget.onStreakChanged,
      onQuestionChanged: widget.onQuestionChanged,
    );
  }

  @override
  void didUpdateWidget(covariant FlameWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.difficulty != oldWidget.difficulty) {
      _game.setDifficulty(widget.difficulty);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameWidget(game: _game);
  }
}
