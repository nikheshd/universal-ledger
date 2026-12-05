import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_dashboard_calculator.dart';
import 'goal_chart_shared.dart';

/// Variant 4: Milestone `Baseline → Target` linear slope against actual/smoothed trend.
class MilestoneTrajectoryChart extends StatelessWidget {
  final MilestoneTrajectoryData data;
  final MilestoneSmoothing smoothing;
  final Color accentColor;
  final double animationProgress;
  final double height;
  final GoalChartInteractionController? interactionController;

  const MilestoneTrajectoryChart({
    super.key,
    required this.data,
    this.smoothing = MilestoneSmoothing.none,
    required this.accentColor,
    this.animationProgress = 1.0,
    this.height = 160,
    this.interactionController,
  });

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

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
              painter: _MilestoneTrajectoryPainter(
                data: data,
                smoothing: smoothing,
                accentColor: accentColor,
                gridColor: cs.outlineVariant,
                labelColor: cs.onSurfaceVariant,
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
            return _buildScrubCallout(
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
          children: _buildAxisDateTicks(context),
        ),
      ],
    );
  }

  List<Widget> _buildAxisDateTicks(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final totalMs = data.targetDate.difference(data.startDate).inMilliseconds;
    final ticks = <Widget>[];
    for (var i = 0; i < 4; i++) {
      final dt = data.startDate
          .add(Duration(milliseconds: ((totalMs * i) / 3).round()));
      final label = '${_months[dt.month - 1]} ${dt.day}';
      ticks.add(
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: cs.onSurfaceVariant,
            fontSize: 10,
          ),
        ),
      );
    }
    return ticks;
  }

  Widget _buildScrubCallout(
    BuildContext context, {
    required GoalChartInteractionController controller,
    required double zoomScale,
    required double panFraction,
    required double scrubXFraction,
  }) {
    final viewSpan = 1.0 / zoomScale;
    final domainX = (panFraction + scrubXFraction * viewSpan).clamp(0.0, 1.0);

    if (data.series.isEmpty) return const SizedBox.shrink();
    final s = data.series.first;
    final pts =
        smoothing == MilestoneSmoothing.none ? s.rawPoints : s.smoothedPoints;
    if (pts.isEmpty) return const SizedBox.shrink();

    MilestonePoint nearest = pts.first;
    double bestDist = (pts.first.xFraction - domainX).abs();
    for (final p in pts) {
      final d = (p.xFraction - domainX).abs();
      if (d < bestDist) {
        bestDist = d;
        nearest = p;
      }
    }

    final valStr = GoalMetricDefinition.formatNumber(nearest.value);
    final dateStr = '${_months[nearest.time.month - 1]} ${nearest.time.day}';

    return GoalChartScrubPill(
      primaryText: '$dateStr · $valStr',
      accentColor: accentColor,
      onClearPin: controller.clearPin,
    );
  }
}

class _MilestoneTrajectoryPainter extends CustomPainter {
  final MilestoneTrajectoryData data;
  final MilestoneSmoothing smoothing;
  final Color accentColor;
  final Color gridColor;
  final Color labelColor;
  final double zoomScale;
  final double panFraction;
  final double? scrubXFraction;
  final double animationProgress;

  _MilestoneTrajectoryPainter({
    required this.data,
    required this.smoothing,
    required this.accentColor,
    required this.gridColor,
    required this.labelColor,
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

    final allValues = <double>[];
    for (final s in data.series) {
      if (s.startValue != null) allValues.add(s.startValue!);
      if (s.targetValue != null) allValues.add(s.targetValue!);
      for (final p in s.rawPoints) {
        allValues.add(p.value);
      }
      for (final p in s.smoothedPoints) {
        allValues.add(p.value);
      }
    }
    final bounds = computeChartYBounds(allValues, anchorZero: false);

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
    canvas.clipRect(plotRect.inflate(6));

    final maxVisibleX = animationProgress.clamp(0.0, 1.0);

    if (data.series.isNotEmpty) {
      final series = data.series.first;

      // Baseline -> Target linear slope
      if (series.startValue != null && series.targetValue != null) {
        drawDashedLine(
          canvas,
          Offset(mapX(0.0), mapY(series.startValue!)),
          Offset(mapX(1.0), mapY(series.targetValue!)),
          Paint()
            ..color = labelColor.withValues(alpha: 0.45)
            ..strokeWidth = 1.6,
        );
      }

      final pts = smoothing == MilestoneSmoothing.none
          ? series.rawPoints
          : series.smoothedPoints;

      if (pts.isNotEmpty) {
        final linePath = Path();
        final fillPath = Path();
        Offset? firstPt;
        Offset? lastPt;

        for (final p in pts) {
          if (p.xFraction > maxVisibleX + 1e-6) break;
          final pt = Offset(mapX(p.xFraction), mapY(p.value));
          if (firstPt == null) {
            firstPt = pt;
            linePath.moveTo(pt.dx, pt.dy);
            fillPath.moveTo(pt.dx, plotRect.bottom);
            fillPath.lineTo(pt.dx, pt.dy);
          } else {
            linePath.lineTo(pt.dx, pt.dy);
            fillPath.lineTo(pt.dx, pt.dy);
          }
          lastPt = pt;
        }

        if (firstPt != null && lastPt != null) {
          fillPath.lineTo(lastPt.dx, plotRect.bottom);
          fillPath.close();

          canvas.drawPath(
            fillPath,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accentColor.withValues(alpha: 0.24),
                  accentColor.withValues(alpha: 0.01),
                ],
              ).createShader(plotRect)
              ..style = PaintingStyle.fill,
          );

          canvas.drawPath(
            linePath,
            Paint()
              ..color = accentColor
              ..strokeWidth = 2.6
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
        }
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
  bool shouldRepaint(covariant _MilestoneTrajectoryPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.smoothing != smoothing ||
      oldDelegate.zoomScale != zoomScale ||
      oldDelegate.panFraction != panFraction ||
      oldDelegate.scrubXFraction != scrubXFraction ||
      oldDelegate.animationProgress != animationProgress;
}
