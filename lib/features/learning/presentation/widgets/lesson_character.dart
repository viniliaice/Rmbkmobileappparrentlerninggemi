import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart';
import '../controllers/lesson_animation_controller.dart';

/// Production-ready Rive character for lesson cards.
///
/// Features:
/// - Rive StateMachine with graceful fallback
/// - Idle: breathe (scale), blink (overlay), smile
/// - Tap: wave/jump/celebrate via Rive trigger + Flutter haptics
/// - 60 FPS, RepaintBoundary, proper disposal
/// - Accessibility: semanticLabel, excludeSemantics
class LessonCharacter extends StatefulWidget {
  final double size;
  final bool isHappy;
  final VoidCallback? onTap;
  final String semanticLabel;

  const LessonCharacter({
    super.key,
    this.size = 140,
    this.isHappy = false,
    this.onTap,
    this.semanticLabel = 'Math Racer, an animated learning buddy',
  });

  @override
  State<LessonCharacter> createState() => LessonCharacterState();
}

class LessonCharacterState extends State<LessonCharacter>
    with TickerProviderStateMixin {
  Artboard? _artboard;
  LessonCharacterHandle? _handle;

  // Flutter-driven micro-animations (supplement Rive)
  late final AnimationController _breatheController;
  late final AnimationController _blinkController;
  late final AnimationController _tapController;
  late final AnimationController _celebrateController;

  late final Animation<double> _breathe;
  late final Animation<double> _tapScale;

  bool _eyesClosed = false;
  Timer? _blinkTimer;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();

    // Breathe – 2.8s easeInOut loop, subtle scale 1.0 → 1.035
    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _breathe = Tween<double>(begin: 1.0, end: 1.035).animate(
      CurvedAnimation(parent: _breatheController, curve: Curves.easeInOut),
    );

    // Blink – quick close/open
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );

    // Tap scale – snappy
    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _tapScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 0.93)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 35),
      TweenSequenceItem(
          tween: Tween(begin: 0.93, end: 1.06)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 35),
      TweenSequenceItem(
          tween: Tween(begin: 1.06, end: 1.0)
              .chain(CurveTween(curve: Curves.elasticOut)),
          weight: 30),
    ]).animate(_tapController);

    // Celebrate – gentle wobble
    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _loadRive();
    _scheduleBlink();
  }

  Future<void> _loadRive() async {
    final file = await LessonAnimationController.loadFile();
    if (!mounted) return;
    final artboard = file.mainArtboard.instance();
    final controller = LessonAnimationController.createController(artboard);
    if (controller != null) {
      _handle = LessonCharacterHandle.fromController(controller);
      _handle!.idle();
    }
    setState(() {
      _artboard = artboard;
    });
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    final delay = Duration(milliseconds: 2200 + math.Random().nextInt(2800));
    _blinkTimer = Timer(delay, () async {
      if (!mounted) return;
      setState(() => _eyesClosed = true);
      await _blinkController.forward();
      await _blinkController.reverse();
      if (mounted) {
        setState(() => _eyesClosed = false);
        _scheduleBlink();
      }
    });
  }

  /// Public API – called by parent LessonCard
  Future<void> wave() async => _triggerTap(interaction: 'wave');
  Future<void> jump() async => _triggerTap(interaction: 'jump');
  Future<void> celebrate() async {
    await _triggerTap(interaction: 'celebrate');
    _celebrateController.forward(from: 0);
  }

  Future<void> startLesson() async {
    _handle?.startLesson();
    await celebrate();
  }

  Future<void> _triggerTap({String interaction = 'tap'}) async {
    if (!mounted) return;
    // Haptic
    HapticFeedback.lightImpact();
    // Rive
    switch (interaction) {
      case 'jump':
        _handle?.jump();
        break;
      case 'celebrate':
        await _handle?.celebrate();
        break;
      case 'wave':
      default:
        _handle?.tap();
    }
    // Flutter tap scale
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
    if (widget.isHappy != oldWidget.isHappy) {
      if (widget.isHappy) {
        _handle?.startLesson();
        _celebrateController.forward(from: 0);
      } else {
        _handle?.idle();
      }
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _breatheController.dispose();
    _blinkController.dispose();
    _tapController.dispose();
    _celebrateController.dispose();
    _handle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
              animation: Listenable.merge([
                _breatheController,
                _tapController,
                _celebrateController,
              ]),
              builder: (context, child) {
                final breatheScale = _breathe.value;
                final tapScale =
                    _tapController.isAnimating ? _tapScale.value : 1.0;
                final hoverScale = _isHovering ? 1.03 : 1.0;

                // Celebrate wobble
                double wobble = 0;
                if (_celebrateController.isAnimating) {
                  final t = _celebrateController.value;
                  wobble = math.sin(t * math.pi * 6) * 0.035 * (1 - t);
                }

                final totalScale = breatheScale * tapScale * hoverScale;

                return Transform.scale(
                  scale: totalScale,
                  child: Transform.rotate(
                    angle: wobble,
                    child: child,
                  ),
                );
              },
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  alignment: Alignment.center,
                  fit: StackFit.expand,
                  children: [
                    // Soft shadow / ground
                    Positioned(
                      bottom: 8,
                      child: AnimatedOpacity(
                        opacity: _isHovering ? 0.22 : 0.15,
                        duration: const Duration(milliseconds: 200),
                        child: Container(
                          width: widget.size * 0.55,
                          height: 18,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(100),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withValues(alpha: isDark ? 0.35 : 0.18),
                                blurRadius: 16,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Rive character
                    if (_artboard != null)
                      Rive(
                        artboard: _artboard!,
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                      )
                    else
                      // Loading placeholder – still accessible, no layout shift
                      Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2.5)),
                      ),

                    // Flutter-driven blink overlay (top-center, subtle)
                    // We fake eyes blinking with a dark bar – works for any Rive asset
                    if (_eyesClosed)
                      Positioned(
                        top: widget.size * 0.28,
                        child: Container(
                          width: widget.size * 0.38,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),

                    // Smile / happy sparkle overlay
                    if (widget.isHappy)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _celebrateController,
                            builder: (context, _) {
                              return CustomPaint(
                                painter: _SparklePainter(
                                  progress: _celebrateController.value,
                                  isDark: isDark,
                                ),
                              );
                            },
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

// Simple sparkle painter – 6 twinkles, 60fps, cheap
class _SparklePainter extends CustomPainter {
  final double progress;
  final bool isDark;
  _SparklePainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;
    final paint = Paint()
      ..color = (isDark ? Colors.amberAccent : Colors.amber)
          .withValues(alpha: (1 - progress) * 0.9)
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final points = [
      Offset(cx - 42, cy - 38),
      Offset(cx + 44, cy - 32),
      Offset(cx - 48, cy + 18),
      Offset(cx + 46, cy + 26),
      Offset(cx, cy - 52),
      Offset(cx, cy + 50),
    ];
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final scale = 0.7 + 0.3 * math.sin(progress * math.pi * 2 + i);
      final r = 2.8 * scale * (1 - progress * 0.3);
      canvas.drawCircle(p, r, paint);
      // cross sparkle
      canvas.drawRect(
          Rect.fromCenter(center: p, width: r * 4.5, height: r * 0.9), paint);
      canvas.drawRect(
          Rect.fromCenter(center: p, width: r * 0.9, height: r * 4.5), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) =>
      old.progress != progress || old.isDark != isDark;
}
