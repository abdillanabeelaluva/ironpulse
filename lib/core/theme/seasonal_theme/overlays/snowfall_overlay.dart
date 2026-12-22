import 'dart:math' as math;

import 'package:flutter/material.dart';

// Global Christmas overlay aayi screen-iloode gentle snowfall render cheyyunna widget.
class SnowfallOverlay extends StatefulWidget {
  final int flakeCount;

  // Snowfall particle count optional aayi pass cheyyanulla constructor.
  const SnowfallOverlay({super.key, this.flakeCount = 26});

  // Snowfall animation ticker state create cheyyan.
  @override
  State<SnowfallOverlay> createState() => _SnowfallOverlayState();
}

// SingleTickerProviderStateMixin upayogichu subtle snowfall animation loop manage cheyyunna state.
class _SnowfallOverlayState extends State<SnowfallOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Snowflake> _flakes;

  // Deterministic snowflakes create cheythu repeating fall animation start cheyyan.
  @override
  void initState() {
    super.initState();
    final random = math.Random(20261225);
    _flakes = List<_Snowflake>.generate(widget.flakeCount, (_) {
      return _Snowflake(
        xFraction: random.nextDouble(),
        yOffset: random.nextDouble(),
        radius: 1.4 + random.nextDouble() * 2.2,
        speedMultiplier: 0.65 + random.nextDouble() * 0.75,
        driftAmplitude: 0.012 + random.nextDouble() * 0.018,
        driftPhase: random.nextDouble() * math.pi * 2,
        alpha: 0.22 + random.nextDouble() * 0.34,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  // Screen unmount aakumpol AnimationController cleanly dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Touch events block cheyyathe RepaintBoundary + CustomPaint snowfall build cheyyan.
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: Material(
          type: MaterialType.transparency,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                size: Size.infinite,
                painter: _SnowfallPainter(
                  progress: _controller.value,
                  flakes: _flakes,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// Oru snowflake particle-inte normalized position & visual attributes store cheyyunna model.
class _Snowflake {
  final double xFraction;
  final double yOffset;
  final double radius;
  final double speedMultiplier;
  final double driftAmplitude;
  final double driftPhase;
  final double alpha;

  const _Snowflake({
    required this.xFraction,
    required this.yOffset,
    required this.radius,
    required this.speedMultiplier,
    required this.driftAmplitude,
    required this.driftPhase,
    required this.alpha,
  });
}

// Screen size-il ella snowflakes-um soft translucent circles aayi paint cheyyunna CustomPainter.
class _SnowfallPainter extends CustomPainter {
  final double progress;
  final List<_Snowflake> flakes;

  _SnowfallPainter({
    required this.progress,
    required this.flakes,
  });

  // Animation progress anusarichu oro flake-inte current X/Y position calculate cheythu paint cheyyan.
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()..style = PaintingStyle.fill;

    for (final flake in flakes) {
      final t = (progress * flake.speedMultiplier + flake.yOffset) % 1.0;
      final sway = math.sin(progress * math.pi * 2 + flake.driftPhase) *
          flake.driftAmplitude *
          size.width;
      final dx = (flake.xFraction * size.width + sway) % size.width;
      final dy = t * (size.height + 24) - 12;

      paint.color = Colors.white.withValues(alpha: flake.alpha);
      canvas.drawCircle(Offset(dx, dy), flake.radius, paint);
    }
  }

  // Frame progress maariyal mathram repaint cheyyan.
  @override
  bool shouldRepaint(covariant _SnowfallPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
