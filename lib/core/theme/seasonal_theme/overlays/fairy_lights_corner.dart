import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// Screen top corners-il subtle glowing Christmas fairy lights render cheyyunna overlay widget.
class FairyLightsCorner extends StatefulWidget {
  const FairyLightsCorner({super.key});

  // Fairy lights twinkle animation state create cheyyan.
  @override
  State<FairyLightsCorner> createState() => _FairyLightsCornerState();
}

// Repeating twinkle AnimationController manage cheyyunna state class.
class _FairyLightsCornerState extends State<FairyLightsCorner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Gentle alternating bulb glow loop initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  // Unmount cheyyumpol AnimationController cleanly dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // SafeArea top padding consider cheythu RepaintBoundary + IgnorePointer corner lights render cheyyan.
  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return IgnorePointer(
      child: RepaintBoundary(
        child: Material(
          type: MaterialType.transparency,
          child: SizedBox(
            width: double.infinity,
            height: topInset + 54,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _FairyLightsPainter(
                    phase: _controller.value * math.pi * 2,
                    topInset: topInset,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// Top-left & top-right corner festive string arcs & glowing bulbs draw cheyyunna CustomPainter.
class _FairyLightsPainter extends CustomPainter {
  final double phase;
  final double topInset;

  static const List<Color> _bulbColors = [
    Color(0xFFDC2626),
    Color(0xFF16A34A),
    Color(0xFFFBBF24),
  ];

  // Frame thorum object allocation ozhivakkan reusable Paint-um Path-um hoist cheyyunnu.
  static final Paint _wirePaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.18)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  static final Paint _glowPaint = Paint();
  static final Paint _corePaint = Paint();
  static final Path _wirePath = Path();

  _FairyLightsPainter({
    required this.phase,
    required this.topInset,
  });

  // Left-um right-um subtle corner fairy-light strands draw cheyyan.
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final yStart = topInset + 2;
    _drawStrand(
      canvas: canvas,
      start: Offset(0, yStart + 28),
      control: Offset(size.width * 0.14, yStart + 40),
      end: Offset(size.width * 0.34, yStart + 4),
      seedOffset: 0,
    );
    _drawStrand(
      canvas: canvas,
      start: Offset(size.width, yStart + 28),
      control: Offset(size.width * 0.86, yStart + 40),
      end: Offset(size.width * 0.66, yStart + 4),
      seedOffset: 3,
    );
  }

  // Quadratic bezier wire-um athil radial-glow bulbs-um paint cheyyanulla shared helper.
  void _drawStrand({
    required Canvas canvas,
    required Offset start,
    required Offset control,
    required Offset end,
    required int seedOffset,
  }) {
    _wirePath
      ..reset()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    canvas.drawPath(_wirePath, _wirePaint);

    const int bulbCount = 5;
    for (int i = 0; i < bulbCount; i++) {
      final t = (i + 1) / (bulbCount + 1);
      final oneMinusT = 1 - t;
      final point = Offset(
        oneMinusT * oneMinusT * start.dx +
            2 * oneMinusT * t * control.dx +
            t * t * end.dx,
        oneMinusT * oneMinusT * start.dy +
            2 * oneMinusT * t * control.dy +
            t * t * end.dy,
      );

      final color = _bulbColors[(i + seedOffset) % _bulbColors.length];
      final intensity =
          0.55 + 0.45 * math.sin(phase + (i + seedOffset) * 1.1).abs();

      // MaskFilter.blur-inu pakaram single-pass smooth RadialGradient glow upayogikkunnu.
      _glowPaint.shader = ui.Gradient.radial(
        point,
        9.0,
        <Color>[
          color.withValues(alpha: 0.34 * intensity),
          color.withValues(alpha: 0.0),
        ],
        const <double>[0.0, 1.0],
      );
      canvas.drawCircle(point, 9.0, _glowPaint);

      _corePaint.color = color.withValues(alpha: 0.72 + 0.28 * intensity);
      canvas.drawCircle(point, 2.7, _corePaint);
    }
  }

  // Phase change aakumpol mathram bulbs repaint cheyyan.
  @override
  bool shouldRepaint(covariant _FairyLightsPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.topInset != topInset;
}
