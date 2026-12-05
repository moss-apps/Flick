import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flick/features/recap/widgets/replay_style.dart';

/// Three finite, print-like registration pulses draw attention without glow or
/// an endless loop.
class OnboardingActionHighlight extends StatefulWidget {
  const OnboardingActionHighlight({
    super.key,
    required this.active,
    required this.color,
    required this.child,
  });

  final bool active;
  final Color color;
  final Widget child;

  @override
  State<OnboardingActionHighlight> createState() =>
      _OnboardingActionHighlightState();
}

class _OnboardingActionHighlightState extends State<OnboardingActionHighlight>
    with SingleTickerProviderStateMixin {
  late final _attention = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  bool _played = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMotion();
  }

  @override
  void didUpdateWidget(OnboardingActionHighlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateMotion();
  }

  void _updateMotion() {
    if (!widget.active || ReplayStyle.duration(context) == Duration.zero) {
      _attention.value = 1;
      if (widget.active) _played = true;
    } else if (!_played) {
      _played = true;
      _attention.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _attention.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _attention,
    child: widget.child,
    builder: (context, child) => CustomPaint(
      painter: _HaloPainter(color: widget.color, progress: _attention.value),
      foregroundPainter: _HighlightPainter(
        color: widget.color,
        progress: _attention.value,
      ),
      child: child,
    ),
  );
}

double _pulse(double progress) => (progress * 3) % 1;

class _HighlightPainter extends CustomPainter {
  const _HighlightPainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final pulse = _pulse(progress);
    final opacity = math.sin(pulse * math.pi) * .95;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).inflate(4 + pulse * 8),
        const Radius.circular(6),
      ),
      Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(_HighlightPainter oldDelegate) =>
      color != oldDelegate.color || progress != oldDelegate.progress;
}

/// A solid registration band behind the button, not a soft glow.
class _HaloPainter extends CustomPainter {
  const _HaloPainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final pulse = _pulse(progress);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).inflate(4 + pulse * 8),
        const Radius.circular(6),
      ),
      Paint()
        ..color = color.withValues(alpha: math.sin(pulse * math.pi) * .28)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_HaloPainter oldDelegate) =>
      color != oldDelegate.color || progress != oldDelegate.progress;
}
