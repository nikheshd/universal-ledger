import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_dashboard_calculator.dart';
import 'goal_chart_shared.dart';

/// Variant 2: Cumulative Pacing / Burn-Up curve from period start to period end.
class PacingBurnUpChart extends StatelessWidget {
  final PacingBurnUpData data;
  final GoalFrequency frequency;
  final int firstDayOfWeek;
  final Color accentColor;
  final double animationProgress;
  final double height;
  final GoalChartInteractionController? interactionController;

  const PacingBurnUpChart({
    super.key,
    required this.data,
    this.frequency = GoalFrequency.monthly,
    this.firstDayOfWeek = DateTime.monday,
    required this.accentColor,
    this.animationProgress = 1.0,
    this.height = 155,
    this.interactionController,
  });

  static const List<String> _weekdayLetters = [
    'M', 'Tu', 'W', 'Th', 'F', 'Sa', 'Su',
  ];
  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    final verticalGridTicks = switch (frequency) {
      GoalFrequency.weekly => 6,
      GoalFrequency.monthly => 5,
      GoalFrequency.yearly => 6,
      GoalFrequency.daily => 4,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GoalChartInteractiveViewport(
          height: height,
          controller: interactionController,
          builder: (context, zoomScale, panFraction, scrubXFraction) {
            return CustomPaint(
              size: Size.infinite,
              painter: _PacingBurnUpPainter(
                data: data,
                positiveColor: cs.primary,
                negativeColor: cs.error,
                gridColor: cs.outlineVariant,
                labelColor: cs.onSurfaceVariant,
                verticalTicks: verticalGridTicks,
                zoomScale: zoomScale,
                panFraction: panFraction,
                scrubXFraction: scrubXFraction,
                animationProgress: animationProgress,
              ),
            );
          },
          overlayBuilder: (context, controller, zoomScale, panFraction,
              scrubXFraction) {
            if (scrubXFraction == null) return const SizedBox.shrink();
            return _buildScrubBanner(
              context,
              controller: controller,
              zoomScale: zoomScale,
              panFraction: panFraction,
              scrubXFraction: scrubXFraction,
            );
          },
        ),
        SizedBox(height: styles.spacingSmall * 0.5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: _buildXAxisLabels(context),
        ),
      ],
    );
  }

  List<Widget> _buildXAxisLabels(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: cs.onSurfaceVariant,
      fontSize: 10,
    );

    switch (frequency) {
      case GoalFrequency.weekly:
        return [
          for (var offset = 0; offset < 7; offset++)
            Text(
              _weekdayLetters[(firstDayOfWeek - 1 + offset) % 7],
              style: style,
            ),
        ];
      case GoalFrequency.monthly:
        final totalMs = data.period.end.difference(data.period.start).inMilliseconds;
        return [
          for (var i = 0; i < 5; i++)
            Text(
              '${data.period.start.add(Duration(milliseconds: ((totalMs * i) / 4).round())).day}',
              style: style,
            ),
        ];
      case GoalFrequency.yearly:
        final startMonth = data.period.start.month;
        return [
          for (var i = 0; i < 6; i++)
            Text(
              _monthNames[(startMonth - 1 + i * 2) % 12],
              style: style,
            ),
        ];
      case GoalFrequency.daily:
        return [
          Text('Start', style: style),
          Text('Mid', style: style),
          Text('End', style: style),
        ];
    }
  }

  Widget _buildScrubBanner(
    BuildContext context, {
    required GoalChartInteractionController controller,
    required double zoomScale,
    required double panFraction,
    required double scrubXFraction,
  }) {
    final viewSpan = 1.0 / zoomScale;
    final domainX = (panFraction + scrubXFraction * viewSpan).clamp(0.0, 1.0);

    if (data.series.isEmpty || data.series.first.points.isEmpty) {
      return const SizedBox.shrink();
    }
    final s = data.series.first;
    PacingPoint nearest = s.points.first;
    double bestDist = (nearest.xFraction - domainX).abs();
    for (final p in s.points) {
      final d = (p.xFraction - domainX).abs();
      if (d < bestDist) {
        bestDist = d;
        nearest = p;
      }
    }

    final valStr = GoalMetricDefinition.formatNumber(nearest.value);
    final dateStr =
        '${_monthNames[nearest.time.month - 1]} ${nearest.time.day}';

    return GoalChartScrubPill(
      primaryText: '$dateStr · $valStr',
      accentColor: accentColor,
      onClearPin: controller.clearPin,
    );
  }
}

class _PacingBurnUpPainter extends CustomPainter {
  final PacingBurnUpData data;
  final Color positiveColor;
  final Color negativeColor;
  final Color gridColor;
  final Color labelColor;
  final int verticalTicks;
  final double zoomScale;
  final double panFraction;
  final double? scrubXFraction;
  final double animationProgress;

  _PacingBurnUpPainter({
    required this.data,
    required this.positiveColor,
    required this.negativeColor,
    required this.gridColor,
    required this.labelColor,
    required this.verticalTicks,
    required this.zoomScale,
    required this.panFraction,
    required this.scrubXFraction,
    required this.animationProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 6.0;
    const rightPad = 6.0;
    const topPad = 28.0;
    const bottomPad = 4.0;

    final plotRect = Rect.fromLTWH(
      leftPad,
      topPad,
      math.max(1.0, size.width - leftPad - rightPad),
      math.max(1.0, size.height - topPad - bottomPad),
    );

    final allValues = <double>[0.0];
    for (final s in data.series) {
      if (s.targetValue != null) allValues.add(s.targetValue!);
      for (final p in s.points) {
        allValues.add(p.value);
      }
    }
    final bounds = computeChartYBounds(allValues, anchorZero: true);

    // Subtle bottom baseline rule
    canvas.drawLine(
      Offset(plotRect.left, plotRect.bottom),
      Offset(plotRect.right, plotRect.bottom),
      Paint()
        ..color = gridColor.withValues(alpha: 0.4)
        ..strokeWidth = 1.0,
    );

    final viewSpan = 1.0 / zoomScale;
    final viewStart = panFraction;

    double mapX(double domainFrac) {
      final rel = (domainFrac - viewStart) / math.max(1e-6, viewSpan);
      return plotRect.left + rel * plotRect.width;
    }

    double mapY(double val) {
      final norm =
          (val - bounds.minY) / math.max(1e-6, bounds.maxY - bounds.minY);
      return plotRect.bottom - norm.clamp(0.0, 1.0) * plotRect.height;
    }

    canvas.save();
    canvas.clipRect(plotRect.inflate(4));

    final maxVisibleX =
        data.elapsedFraction * animationProgress.clamp(0.0, 1.0);

    if (data.series.isNotEmpty) {
      final series = data.series.first;
      final targetVal = series.targetValue;
      final isAtMost = series.metric.condition == GoalCondition.atMost;

      // Dashed straight pace diagonal from (0, 0) to (1, targetValue)
      if (targetVal != null) {
        drawDashedLine(
          canvas,
          Offset(mapX(0.0), mapY(0.0)),
          Offset(mapX(1.0), mapY(targetVal)),
          Paint()
            ..color = labelColor.withValues(alpha: 0.5)
            ..strokeWidth = 1.6,
        );
      }

      final visiblePoints = <PacingPoint>[];
      for (final p in series.points) {
        if (p.xFraction > maxVisibleX + 1e-6) break;
        visiblePoints.add(p);
      }

      for (var k = 0; k < visiblePoints.length - 1; k++) {
        final p1 = visiblePoints[k];
        final p2 = visiblePoints[k + 1];
        final o1 = Offset(mapX(p1.xFraction), mapY(p1.value));
        final o2 = Offset(mapX(p2.xFraction), mapY(p2.value));

        final paceAtMid = targetVal != null
            ? targetVal * ((p1.xFraction + p2.xFraction) / 2.0)
            : null;
        final valAtMid = (p1.value + p2.value) / 2.0;

        bool isPositive = true;
        if (paceAtMid != null) {
          isPositive = isAtMost ? valAtMid <= paceAtMid : valAtMid >= paceAtMid;
        }
        final segColor = isPositive ? positiveColor : negativeColor;

        final segFill = Path()
          ..moveTo(o1.dx, plotRect.bottom)
          ..lineTo(o1.dx, o1.dy)
          ..lineTo(o2.dx, o2.dy)
          ..lineTo(o2.dx, plotRect.bottom)
          ..close();

        canvas.drawPath(
          segFill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                segColor.withValues(alpha: 0.28),
                segColor.withValues(alpha: 0.02),
              ],
            ).createShader(plotRect)
            ..style = PaintingStyle.fill,
        );

        canvas.drawLine(
          o1,
          o2,
          Paint()
            ..color = segColor
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    if (scrubXFraction != null) {
      final sx = plotRect.left + scrubXFraction! * plotRect.width;
      canvas.drawLine(
        Offset(sx, plotRect.top),
        Offset(sx, plotRect.bottom),
        Paint()
          ..color = labelColor.withValues(alpha: 0.45)
          ..strokeWidth = 1.0,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PacingBurnUpPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.zoomScale != zoomScale ||
      oldDelegate.panFraction != panFraction ||
      oldDelegate.scrubXFraction != scrubXFraction ||
      oldDelegate.animationProgress != animationProgress;
}
