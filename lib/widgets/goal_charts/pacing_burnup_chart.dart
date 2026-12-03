import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_dashboard_calculator.dart';
import 'goal_chart_shared.dart';

/// Variant 2: Cumulative Pacing / Burn-Up curve from period start to period end.
class PacingBurnUpChart extends StatelessWidget {
  final PacingBurnUpData data;
  final List<DashboardMetricInfo> allMetrics;
  final String? selectedMetricId;
  final ValueChanged<String?>? onSelectMetric;
  final Color accentColor;
  final double animationProgress;
  final double height;

  const PacingBurnUpChart({
    super.key,
    required this.data,
    required this.allMetrics,
    this.selectedMetricId,
    this.onSelectMetric,
    required this.accentColor,
    this.animationProgress = 1.0,
    this.height = 170,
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
                  painter: _PacingBurnUpPainter(
                    data: data,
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
                  _buildScrubBanner(
                    context,
                    zoomScale: zoomScale,
                    panFraction: panFraction,
                    scrubXFraction: scrubXFraction,
                    palette: palette,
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
              _fmtDate(data.period.start),
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
            Text(
              data.period.label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 10,
              ),
            ),
            Text(
              _fmtDate(data.period.end),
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

  Widget _buildScrubBanner(
    BuildContext context, {
    required double zoomScale,
    required double panFraction,
    required double scrubXFraction,
    required List<Color> palette,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final viewSpan = 1.0 / zoomScale;
    final domainX = (panFraction + scrubXFraction * viewSpan).clamp(0.0, 1.0);

    final parts = <String>[];
    for (final s in data.series) {
      if (s.points.isEmpty) continue;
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

  String _fmtDate(DateTime d) => '${d.month}/${d.day}';
}

class _PacingBurnUpPainter extends CustomPainter {
  final PacingBurnUpData data;
  final List<Color> palette;
  final Color gridColor;
  final Color labelColor;
  final TextStyle labelStyle;
  final double zoomScale;
  final double panFraction;
  final double? scrubXFraction;
  final double animationProgress;

  _PacingBurnUpPainter({
    required this.data,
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

    final allValues = <double>[0.0];
    for (final s in data.series) {
      if (s.targetValue != null) allValues.add(s.targetValue!);
      for (final p in s.points) {
        allValues.add(p.value);
      }
    }
    final bounds = computeChartYBounds(allValues, anchorZero: true);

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
    final viewEnd = (viewStart + viewSpan).clamp(0.0, 1.0);

    double mapX(double domainFrac) {
      final rel = (domainFrac - viewStart) / math.max(1e-6, viewSpan);
      return plotRect.left + rel * plotRect.width;
    }

    double mapY(double val) {
      final norm = (val - bounds.minY) / math.max(1e-6, bounds.maxY - bounds.minY);
      return plotRect.bottom - norm.clamp(0.0, 1.0) * plotRect.height;
    }

    canvas.save();
    canvas.clipRect(plotRect.inflate(4));

    // Draw target lines & pace lines + cumulative curves
    for (var i = 0; i < data.series.length; i++) {
      final series = data.series[i];
      final color = GoalChartPalette.colorAt(palette, i);

      if (series.targetValue != null) {
        final ty = mapY(series.targetValue!);
        final targetPaint = Paint()
          ..color = color.withValues(alpha: 0.45)
          ..strokeWidth = 1.5;
        drawDashedLine(
          canvas,
          Offset(plotRect.left, ty),
          Offset(plotRect.right, ty),
          targetPaint,
        );
      }

      if (series.points.isEmpty) continue;

      final path = Path();
      final fillPath = Path();
      final maxVisibleX =
          data.elapsedFraction * animationProgress.clamp(0.0, 1.0);

      Offset? firstPt;
      Offset? lastPt;
      for (final p in series.points) {
        if (p.xFraction > maxVisibleX + 1e-6) break;
        final pt = Offset(mapX(p.xFraction), mapY(p.value));
        if (firstPt == null) {
          firstPt = pt;
          path.moveTo(pt.dx, pt.dy);
          fillPath.moveTo(pt.dx, plotRect.bottom);
          fillPath.lineTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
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
            ..color = color.withValues(alpha: 0.12)
            ..style = PaintingStyle.fill,
        );

        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..strokeWidth = 2.4
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );

        canvas.drawCircle(
          lastPt,
          3.5,
          Paint()..color = color,
        );
      }
    }

    // Current-time vertical marker
    if (data.elapsedFraction >= viewStart && data.elapsedFraction <= viewEnd) {
      final nowX = mapX(data.elapsedFraction);
      drawDashedLine(
        canvas,
        Offset(nowX, plotRect.top),
        Offset(nowX, plotRect.bottom),
        Paint()
          ..color = gridColor.withValues(alpha: 0.5)
          ..strokeWidth = 1.0,
        dashWidth: 3,
        dashGap: 3,
      );
    }

    // Scrub crosshair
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
