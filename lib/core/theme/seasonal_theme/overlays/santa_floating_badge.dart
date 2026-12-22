import 'package:flutter/material.dart';

// Christmas season active aakumpol floating Santa greeting badge render cheyyunna overlay widget.
class SantaFloatingBadge extends StatefulWidget {
  const SantaFloatingBadge({super.key});

  // Gentle floating vertical animation state create cheyyan.
  @override
  State<SantaFloatingBadge> createState() => _SantaFloatingBadgeState();
}

// AnimationController lifecycle safely manage cheyyunna state class.
class _SantaFloatingBadgeState extends State<SantaFloatingBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Repeating float animation initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  // Screen unmount aakumpol AnimationController cleanly dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Taps pass-through cheyyunna transparent Material + RepaintBoundary Santa pill build cheyyan.
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: RepaintBoundary(
        child: Material(
          type: MaterialType.transparency,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final dy = -4.0 * _controller.value;
              return Transform.translate(
                offset: Offset(0, dy),
                child: child,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xE61E1718),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.primary.withValues(alpha: 0.7),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.primary.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '🎅',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Festive Mode',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
