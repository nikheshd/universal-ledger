import 'package:flutter/material.dart';

/// A sleek progress bar supporting an optional vertical tick marker showing period pace.
class PacedProgressBar extends StatelessWidget {
  final double progress;
  final double? pace;
  final Color color;
  final Color backgroundColor;
  final double height;

  const PacedProgressBar({
    super.key,
    required this.progress,
    this.pace,
    required this.color,
    required this.backgroundColor,
    this.height = 5.0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final barWidth = (progress * totalWidth).clamp(0.0, totalWidth);
        final paceX = pace != null ? (pace! * totalWidth).clamp(0.0, totalWidth) : null;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Background bar
            Container(
              height: height,
              width: totalWidth,
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
            // Progress fill
            Container(
              height: height,
              width: barWidth,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
            // Today's Pace Marker (Subtle vertical tick mark)
            if (paceX != null)
              Positioned(
                left: (paceX - 1).clamp(0.0, totalWidth - 2),
                top: -(height * 0.3),
                child: Container(
                  width: 2,
                  height: height * 1.6,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
