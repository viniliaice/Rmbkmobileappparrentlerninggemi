import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Production-ready Lesson CTA button
/// - Material 3 FilledButton with extra bounce
/// - Loading / success states
/// - 48dp min tap target, accessibility
/// - Button bounce on Start Lesson
class LessonButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool success;
  final IconData icon;
  final bool bounceOnDemand;

  const LessonButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.success = false,
    this.icon = Icons.play_arrow_rounded,
    this.bounceOnDemand = false,
  });

  @override
  State<LessonButton> createState() => LessonButtonState();
}

class LessonButtonState extends State<LessonButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _bounceScale;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _bounceScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.06)
              .chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 30),
      TweenSequenceItem(
          tween: Tween(begin: 1.06, end: 0.985)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 25),
      TweenSequenceItem(
          tween: Tween(begin: 0.985, end: 1.025)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 20),
      TweenSequenceItem(
          tween: Tween(begin: 1.025, end: 1.0)
              .chain(CurveTween(curve: Curves.elasticOut)),
          weight: 25),
    ]).animate(_bounceController);
  }

  /// Public API – trigger bounce (used by LessonCard on Start Lesson)
  Future<void> bounce() async {
    if (!mounted) return;
    await _bounceController.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant LessonButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bounceOnDemand && !oldWidget.bounceOnDemand) {
      bounce();
    }
    if (widget.success && !oldWidget.success) {
      bounce();
      HapticFeedback.mediumImpact();
    }
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null && !widget.loading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: ScaleTransition(
        scale: _bounceScale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : [],
          ),
          child: FilledButton.icon(
            onPressed: enabled
                ? () {
                    HapticFeedback.lightImpact();
                    widget.onPressed!.call();
                  }
                : null,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: widget.loading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : widget.success
                      ? const Icon(Icons.check_rounded, key: ValueKey('check'))
                      : Icon(widget.icon, key: ValueKey(widget.icon)),
            ),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                widget.loading
                    ? 'Loading…'
                    : widget.success
                        ? 'Let\'s go!'
                        : widget.label,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 56),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
