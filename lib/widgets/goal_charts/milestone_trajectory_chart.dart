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
  final List<DashboardMetricInfo> allMetrics;
  final String? selectedMetricId;
  final ValueChanged<String?>? onSelectMetric;
  final MilestoneSmoothing smoothing;
  final Color accentColor;
  final double animationProgress;
  final double height;

  const MilestoneTrajectoryChart({
    super.key,
    required this.data,
    required this.allMetrics,
    this.selectedMetricId,
    this.onSelectMetric,
    this.smoothing = MilestoneSmoothing.none,
    required this.accentColor,
    this.animationProgress = 1.0,
    this.height = 175,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final palette = GoalChartPalette.seriesColors(context, accentColor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (allMetrics.length > 1 && onSelectMetric != null) ...[
          GoalChartMetricFilterBar(
            allMetrics: allMetrics,
            selectedMetricId: selectedMetricId,
            onSelectMetric: onSelectMetric!,
            accentColor: accentColor,
          ),
          SizedBox(height: styles.spacingSmall),
        ],
        GoalChartInteractiveViewport(
          height: height,
          builder: (context, zoomScale, panFraction, scrubXFraction) {
            return Stack(
              children: [
                CustomPaint(
                  size: Size.infinite,
                  painter: _MilestoneTrajectoryPainter(
                    data: data,
                    smoothing: smoothing,
                    palette: palette,
                    gridColor: cs.outlineVariant,
                    labelColor: cs.onSurfaceVariant,
                    labelStyle: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: cs.onSurfaceVariant,
                        ) ??
                        const TextStyle(fontSize: 10),
                    zoomScale: zoomScale,
                    panFraction: panFraction,
                    scrubXFraction: scrubXFraction,
                    animationProgress: animationProgress,
                  ),
                ),
                if (scrubXFraction != null)
                  _buildScrubTooltip(
                    context,
                    zoomScale: zoomScale,
                    panFraction: panFraction,
                    scrubXFraction: scrubXFraction,
                  ),
              ],
            );
          },
        ),
        SizedBox(height: styles.spacingSmall * 0.5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Start · ${_fmtDate(data.startDate)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
            Text(
              'Target · ${_fmtDate(data.targetDate)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildScrubTooltip(
    BuildContext context, {
    required double zoomScale,
    required double panFraction,
    required double scrubXFraction,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final viewSpan = 1.0 / zoomScale;
    final domainX = (panFraction + scrubXFraction * viewSpan).clamp(0.0, 1.0);

    final parts = <String>[];
    for (final s in data.series) {
      final pts =
          smoothing == MilestoneSmoothing.none ? s.rawPoints : s.smoothedPoints;
      if (pts.isEmpty) continue;
      MilestonePoint nearest = pts.first;
      double bestDist = (nearest.xFraction - domainX).abs();
      for (final p in pts) {
        final d = (p.xFraction - domainX).abs();
        if (d < bestDist) {
          bestDist = d;
          nearest = p;
        }
      }
      final valStr = GoalMetricDefinition.formatNumber(nearest.value);
      parts.add(
        data.series.length > 1 ? '${s.metric.name}: $valStr' : valStr,
      );
    }
    if (parts.isEmpty) return const SizedBox.shrink();

    return Positioned(
      top: 2,
      right: 4,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          parts.join(' · '),
          style: theme.textTheme.labelSmall?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 10,
          ),
        ),
      ),
    );
  }

  String _fmtDate(DateTime d) => '${d.month}/${d.day}/${d.year % 100}';
}

class _MilestoneTrajectoryPainter extends CustomPainter {
  final MilestoneTrajectoryData data;
  final MilestoneSmoothing smoothing;
  final List<Color> palette;
  final Color gridColor;
  final Color labelColor;
  final TextStyle labelStyle;
  final double zoomScale;
  final double panFraction;
  final double? scrubXFraction;
  final double animationProgress;

  _MilestoneTrajectoryPainter({
    required this.data,
    required this.smoothing,
    required this.palette,
    required this.gridColor,
    required this.labelColor,
    required this.labelStyle,
    required this.zoomScale,
    required this.panFraction,
    required this.scrubXFraction,
    required this.animationProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 38.0;
    const rightPad = 10.0;
    const topPad = 12.0;
    const bottomPad = 10.0;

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

    paintChartGridAndYAxis(
      canvas: canvas,
      plotRect: plotRect,
      minY: bounds.minY,
      maxY: bounds.maxY,
      gridColor: gridColor,
      labelStyle: labelStyle,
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

    for (var i = 0; i < data.series.length; i++) {
      final series = data.series[i];
      final color = GoalChartPalette.colorAt(palette, i);

      // Baseline -> Target linear slope
      if (series.startValue != null && series.targetValue != null) {
        drawDashedLine(
          canvas,
          Offset(mapX(0.0), mapY(series.startValue!)),
          Offset(mapX(1.0), mapY(series.targetValue!)),
          Paint()
            ..color = color.withValues(alpha: 0.45)
            ..strokeWidth = 1.5,
        );
      }

      // Faint raw points when smoothing is active
      if (smoothing != MilestoneSmoothing.none) {
        for (final rp in series.rawPoints) {
          if (rp.xFraction > maxVisibleX + 1e-6) break;
          canvas.drawCircle(
            Offset(mapX(rp.xFraction), mapY(rp.value)),
            2.2,
            Paint()..color = color.withValues(alpha: 0.28),
          );
        }
      }

      final pts = smoothing == MilestoneSmoothing.none
          ? series.rawPoints
          : series.smoothedPoints;
      if (pts.isEmpty) continue;

      final path = Path();
      bool started = false;
      Offset? lastPt;
      for (final p in pts) {
        if (p.xFraction > maxVisibleX + 1e-6) break;
        final pt = Offset(mapX(p.xFraction), mapY(p.value));
        if (!started) {
          path.moveTo(pt.dx, pt.dy);
          started = true;
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
        lastPt = pt;
      }

      if (started) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..strokeWidth = 2.4
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        if (lastPt != null) {
          canvas.drawCircle(lastPt, 3.5, Paint()..color = color);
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
