import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/seasonal_theme/season_theme.dart';

// Shared cards / headers-il Christmas season active aakumpol mathram subtle festive strip kaanikkanulla accent widget.
class ChristmasAccents extends StatelessWidget {
  final Widget child;
  final bool showCornerSparkle;

  // Wrapped child widget-il optional festive accent corner overlay attach cheyyan.
  const ChristmasAccents({
    super.key,
    required this.child,
    this.showCornerSparkle = true,
  });

  // Christmas active allatha samayath zero overhead-ode child direct return cheyyan.
  @override
  Widget build(BuildContext context) {
    if (!context.isChristmasSeason || !showCornerSparkle) {
      return child;
    }

    final colors = context.seasonColors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -6,
          right: 10,
          child: IgnorePointer(
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.cardTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.borderHighlight),
                ),
                child: const Text(
                  '❄️',
                  style: TextStyle(fontSize: 10),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
