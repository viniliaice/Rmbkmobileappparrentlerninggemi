// Lottie + Flame Lesson Character
// Production-ready, Khan Academy Kids / Duolingo ABC style
// Falls back to custom-painted buddy when Lottie assets aren't available.
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import '../../domain/managers/animation_manager.dart';

class LessonCharacter extends StatefulWidget {
  final double size;
  final bool isHappy;
  final VoidCallback? onTap;
  final String semanticLabel;
  final String? idleLottieAsset;
  final String? celebrateLottieAsset;

  const LessonCharacter({
    super.key,
    this.size = 140,
    this.isHappy = false,
    this.onTap,
    this.semanticLabel = 'Math Buddy, an animated learning friend',
    this.idleLottieAsset,
    this.celebrateLottieAsset,
  });

  @override
  State<LessonCharacter> createState() => LessonCharacterState();
}

class LessonCharacterState extends State<LessonCharacter>
    with TickerProviderStateMixin {
  late final AnimationController _breatheController;
  late final AnimationController _tapController;
  late final AnimationController _celebrateController;
  late final Animation<double> _breathe;
  late final Animation<double> _tapScale;

  bool _showCelebrate = false;
  Timer? _blinkTimer;
  bool _eyesClosed = false;
  bool _isHovering = false;

  String get _lottieAsset {
    if (_showCelebrate) {
      return widget.celebrateLottieAsset ??
          InteractiveLessonAnimationManager.instance
              .getLottieAssetPath(EducationalAssetCategory.celebration);
    }
    return widget.idleLottieAsset ??
        InteractiveLessonAnimationManager.instance
            .getLottieAssetPath(EducationalAssetCategory.teacherCharacter);
  }

  @override
  void initState() {
    super.initState();
    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _breathe = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _breatheController, curve: Curves.easeInOut),
    );

    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 240),
    );
    _tapScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 0.94)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 40),
      TweenSequenceItem(
          tween: Tween(begin: 0.94, end: 1.045)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 30),
      TweenSequenceItem(
          tween: Tween(begin: 1.045, end: 1.0)
              .chain(CurveTween(curve: Curves.elasticOut)),
          weight: 30),
    ]).animate(_tapController);

    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _scheduleBlink();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    final delay = Duration(milliseconds: 2000 + math.Random().nextInt(2600));
    _blinkTimer = Timer(delay, () {
      if (!mounted) return;
      setState(() => _eyesClosed = true);
      Future.delayed(const Duration(milliseconds: 120), () {
        if (mounted) {
          setState(() => _eyesClosed = false);
          _scheduleBlink();
        }
      });
    });
  }

  Future<void> wave() => _triggerTap();
  Future<void> jump() => _triggerTap(strong: true);
  Future<void> celebrate() async {
    setState(() => _showCelebrate = true);
    _celebrateController.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _showCelebrate = false);
  }

  Future<void> startLesson() async => celebrate();

  Future<void> _triggerTap({bool strong = false}) async {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    if (_tapController.isAnimating) _tapController.stop();
    await _tapController.forward();
    await _tapController.reverse();
  }

  void _handleTap() async {
    widget.onTap?.call();
    await _triggerTap();
  }

  @override
  void didUpdateWidget(covariant LessonCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHappy && !oldWidget.isHappy) {
      celebrate();
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _breatheController.dispose();
    _tapController.dispose();
    _celebrateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool useReducedMotion = MediaQuery.of(context).disableAnimations;

    return Semantics(
      label: widget.semanticLabel,
      button: widget.onTap != null,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovering = true),
        onExit: (_) => setState(() => _isHovering = false),
        cursor:
            widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          onTap: widget.onTap != null ? _handleTap : null,
          behavior: HitTestBehavior.opaque,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge(
                  [_breatheController, _tapController, _celebrateController]),
              builder: (context, child) {
                if (useReducedMotion) {
                  return child!;
                }
                final breathe = _breathe.value;
                final tap = _tapController.isAnimating ? _tapScale.value : 1.0;
                final hover = _isHovering ? 1.025 : 1.0;
                double wobble = 0;
                if (_celebrateController.isAnimating) {
                  final t = _celebrateController.value;
                  wobble = math.sin(t * math.pi * 5) * 0.025 * (1 - t);
                }
                return Transform.scale(
                  scale: breathe * tap * hover,
                  child: Transform.rotate(angle: wobble, child: child),
                );
              },
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  alignment: Alignment.center,
                  fit: StackFit.expand,
                  children: [
                    // ground shadow
                    Positioned(
                      bottom: 6,
                      child: AnimatedOpacity(
                        opacity: _isHovering ? 0.22 : 0.15,
                        duration: const Duration(milliseconds: 180),
                        child: Container(
                          width: widget.size * 0.52,
                          height: 16,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(100),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withValues(alpha: isDark ? 0.35 : 0.18),
                                blurRadius: 14,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Try Lottie first; fall back to custom-painted buddy
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: _LottieOrFallback(
                        asset: _lottieAsset,
                        isHappy: _showCelebrate || widget.isHappy,
                        isDark: isDark,
                        eyesClosed: _eyesClosed,
                      ),
                    ),
                    // sparkle overlay when happy
                    if (widget.isHappy || _showCelebrate)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _celebrateController,
                            builder: (context, _) => CustomPaint(
                              painter: _SparklePainter(
                                progress: _celebrateController.value,
                                isDark: isDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Attempts to load a Lottie asset; falls back to a custom-painted buddy.
class _LottieOrFallback extends StatefulWidget {
  final String asset;
  final bool isHappy;
  final bool isDark;
  final bool eyesClosed;
  const _LottieOrFallback({
    required this.asset,
    required this.isHappy,
    required this.isDark,
    required this.eyesClosed,
  });

  @override
  State<_LottieOrFallback> createState() => _LottieOrFallbackState();
}

class _LottieOrFallbackState extends State<_LottieOrFallback> {
  late Future<void> _loadFuture;
  bool _lottieOk = false;

  @override
  void initState() {
    super.initState();
    _loadFuture = _probe();
  }

  Future<void> _probe() async {
    try {
      await rootBundle.load(widget.asset);
      if (mounted) setState(() => _lottieOk = true);
    } catch (_) {
      if (mounted) setState(() => _lottieOk = false);
    }
  }

  @override
  void didUpdateWidget(covariant _LottieOrFallback old) {
    super.didUpdateWidget(old);
    if (old.asset != widget.asset) {
      _loadFuture = _probe();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        if (_lottieOk) {
          return Lottie.asset(
            widget.asset,
            fit: BoxFit.contain,
            repeat: true,
            animate: true,
            frameRate: FrameRate.max,
          );
        }
        // Custom-painted fallback
        return CustomPaint(
          painter: _MathBuddyPainter(
            isHappy: widget.isHappy,
            isDark: widget.isDark,
            eyesClosed: widget.eyesClosed,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

/// Custom-painted math buddy as fallback when Lottie assets aren't present.
class _MathBuddyPainter extends CustomPainter {
  final bool isHappy;
  final bool isDark;
  final bool eyesClosed;
  _MathBuddyPainter({
    required this.isHappy,
    required this.isDark,
    required this.eyesClosed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.shortestSide * 0.32;

    // Body
    final bodyPaint = Paint()
      ..color = isHappy ? const Color(0xFF4CAF50) : const Color(0xFF5B7CFF)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), r, bodyPaint);

    // Highlight
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
        Offset(cx - r * 0.25, cy - r * 0.25), r * 0.35, highlightPaint);

    // Eyes
    final eyePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    if (eyesClosed) {
      final linePaint = Paint()
        ..color = Colors.white
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx - r * 0.35 - 5, cy - r * 0.1),
          Offset(cx - r * 0.35 + 5, cy - r * 0.1), linePaint);
      canvas.drawLine(Offset(cx + r * 0.35 - 5, cy - r * 0.1),
          Offset(cx + r * 0.35 + 5, cy - r * 0.1), linePaint);
    } else {
      canvas.drawCircle(
          Offset(cx - r * 0.35, cy - r * 0.1), r * 0.14, eyePaint);
      canvas.drawCircle(
          Offset(cx + r * 0.35, cy - r * 0.1), r * 0.14, eyePaint);
      // Pupils
      final pupilPaint = Paint()
        ..color = const Color(0xFF1A1A2E)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
          Offset(cx - r * 0.35, cy - r * 0.1), r * 0.07, pupilPaint);
      canvas.drawCircle(
          Offset(cx + r * 0.35, cy - r * 0.1), r * 0.07, pupilPaint);
    }

    // Mouth
    final mouthPaint = Paint()
      ..color = const Color(0xFFFFD740)
      ..style = PaintingStyle.fill;
    if (isHappy) {
      // Big smile
      final rect = Rect.fromCenter(
          center: Offset(cx, cy + r * 0.3), width: r * 0.6, height: r * 0.35);
      canvas.drawOval(rect, mouthPaint);
    } else {
      // Small smile
      final rect = Rect.fromCenter(
          center: Offset(cx, cy + r * 0.3), width: r * 0.4, height: r * 0.15);
      canvas.drawOval(rect, mouthPaint);
    }

    // Cheeks when happy
    if (isHappy) {
      final cheekPaint = Paint()
        ..color = Colors.pinkAccent.withValues(alpha: 0.3)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
          Offset(cx - r * 0.6, cy + r * 0.15), r * 0.12, cheekPaint);
      canvas.drawCircle(
          Offset(cx + r * 0.6, cy + r * 0.15), r * 0.12, cheekPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MathBuddyPainter old) =>
      old.isHappy != isHappy ||
      old.isDark != isDark ||
      old.eyesClosed != eyesClosed;
}

class _SparklePainter extends CustomPainter {
  final double progress;
  final bool isDark;
  _SparklePainter({required this.progress, required this.isDark});
  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;
    final paint = Paint()
      ..color = (isDark ? Colors.amberAccent : const Color(0xFFFFB800))
          .withValues(alpha: (1 - progress) * 0.92)
      ..style = PaintingStyle.fill;
    final cx = size.width / 2, cy = size.height / 2;
    final pts = [
      Offset(cx - 44, cy - 38),
      Offset(cx + 44, cy - 32),
      Offset(cx - 46, cy + 22),
      Offset(cx + 46, cy + 24),
      Offset(cx, cy - 52),
      Offset(cx, cy + 50),
    ];
    for (int i = 0; i < pts.length; i++) {
      final p = pts[i];
      final s = 0.7 + 0.3 * math.sin(progress * math.pi * 2 + i);
      final r = 2.6 * s * (1 - progress * 0.25);
      canvas.drawCircle(p, r, paint);
      canvas.drawRect(
          Rect.fromCenter(center: p, width: r * 4.2, height: r * 0.85), paint);
      canvas.drawRect(
          Rect.fromCenter(center: p, width: r * 0.85, height: r * 4.2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) =>
      old.progress != progress || old.isDark != isDark;
}
