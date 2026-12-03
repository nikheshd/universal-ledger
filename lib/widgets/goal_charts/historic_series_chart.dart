import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_dashboard_calculator.dart';
import 'goal_chart_shared.dart';

/// Variant 3: Period-by-period Line or Bar chart against stepped target versions.
class HistoricSeriesChart extends StatelessWidget {
  final HistoricSeriesData data;
  final List<DashboardMetricInfo> allMetrics;
  final String? selectedMetricId;
  final ValueChanged<String?>? onSelectMetric;
  final HistoricChartStyle chartStyle;
  final Color accentColor;
  final double animationProgress;
  final double height;

  const HistoricSeriesChart({
    super.key,
    required this.data,
    required this.allMetrics,
    this.selectedMetricId,
    this.onSelectMetric,
    this.chartStyle = HistoricChartStyle.line,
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

    if (data.buckets.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'No periods to display',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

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
                  painter: _HistoricSeriesPainter(
                    data: data,
                    chartStyle: chartStyle,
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
            Flexible(
              child: Text(
                data.buckets.first.period.label,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                data.buckets.last.period.label,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 10,
                ),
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
    final n = data.buckets.length;
    if (n == 0) return const SizedBox.shrink();

    final viewSpan = 1.0 / zoomScale;
    final domainX = (panFraction + scrubXFraction * viewSpan).clamp(0.0, 1.0);
    final bucketIdx = (domainX * (n - 1)).round().clamp(0, n - 1);
    final bucket = data.buckets[bucketIdx];

    final valueParts = <String>[];
    for (final m in data.metrics) {
      final v = bucket.metricValues[m.metricId];
      final valStr = v != null ? GoalMetricDefinition.formatNumber(v) : '—';
      valueParts.add(
        data.metrics.length > 1 ? '${m.name}: $valStr' : valStr,
      );
    }

    final marker = data.versionMarkers.cast<TargetVersionMarker?>().firstWhere(
          (mk) => mk?.bucketIndex == bucketIdx,
          orElse: () => null,
        );

    return Positioned(
      top: 2,
      right: 4,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${bucket.period.label} · ${valueParts.join(' · ')}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 10,
              ),
            ),
            if (marker != null) ...[
              const SizedBox(height: 2),
              Text(
                'Target: ${GoalMetricDefinition.formatNumber(marker.oldTarget)} → ${GoalMetricDefinition.formatNumber(marker.newTarget)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoricSeriesPainter extends CustomPainter {
  final HistoricSeriesData data;
  final HistoricChartStyle chartStyle;
  final List<Color> palette;
  final Color gridColor;
  final Color labelColor;
  final TextStyle labelStyle;
  final double zoomScale;
  final double panFraction;
  final double? scrubXFraction;
  final double animationProgress;

  _HistoricSeriesPainter({
    required this.data,
    required this.chartStyle,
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
    for (final b in data.buckets) {
      for (final m in data.metrics) {
        final v = b.metricValues[m.metricId];
        final t = b.metricTargets[m.metricId];
        if (v != null) allValues.add(v);
        if (t != null) allValues.add(t);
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

    final n = data.buckets.length;
    final viewSpan = 1.0 / zoomScale;
    final viewStart = panFraction;

    double mapBucketX(int idx) {
      final domainFrac = n <= 1 ? 0.5 : idx / (n - 1);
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

    // 1. Stepped dashed target lines & subtle glowing version-change dots
    for (var mIdx = 0; mIdx < data.metrics.length; mIdx++) {
      final metric = data.metrics[mIdx];
      final color = GoalChartPalette.colorAt(palette, mIdx);
      final targetPaint = Paint()
        ..color = color.withValues(alpha: 0.45)
        ..strokeWidth = 1.5;

      for (var i = 0; i < n; i++) {
        final tVal = data.buckets[i].metricTargets[metric.metricId];
        if (tVal == null) continue;
        final xStart = i == 0
            ? plotRect.left
            : (mapBucketX(i - 1) + mapBucketX(i)) / 2.0;
        final xEnd = i == n - 1
            ? plotRect.right
            : (mapBucketX(i) + mapBucketX(i + 1)) / 2.0;
        final y = mapY(tVal);

        drawDashedLine(
          canvas,
          Offset(xStart, y),
          Offset(xEnd, y),
          targetPaint,
        );

        // Step connector if previous target differed
        if (i > 0) {
          final prevT = data.buckets[i - 1].metricTargets[metric.metricId];
          if (prevT != null && (prevT - tVal).abs() > 1e-6) {
            drawDashedLine(
              canvas,
              Offset(xStart, mapY(prevT)),
              Offset(xStart, y),
              targetPaint,
            );
          }
        }
      }

      // Subtle glowing dot on version change (no text label)
      for (final marker in data.versionMarkers) {
        if (marker.metricId != metric.metricId) continue;
        final idx = marker.bucketIndex;
        if (idx <= 0 || idx >= n) continue;
        final dotX = (mapBucketX(idx - 1) + mapBucketX(idx)) / 2.0;
        final dotY = mapY(marker.newTarget);
        canvas.drawCircle(
          Offset(dotX, dotY),
          7.0,
          Paint()..color = color.withValues(alpha: 0.24),
        );
        canvas.drawCircle(
          Offset(dotX, dotY),
          3.4,
          Paint()..color = color,
        );
      }
    }

    // 2. Data series (Bar or Line)
    final anim = animationProgress.clamp(0.0, 1.0);
    if (chartStyle == HistoricChartStyle.bar) {
      final metricCount = math.max(1, data.metrics.length);
      final slotWidth =
          (plotRect.width / math.max(1, n)) * zoomScale * 0.68;
      final barWidth = (slotWidth / metricCount).clamp(3.0, 22.0);

      for (var i = 0; i < n; i++) {
        final centerX = mapBucketX(i);
        final totalGroupWidth = barWidth * metricCount;
        for (var mIdx = 0; mIdx < data.metrics.length; mIdx++) {
          final val = data.buckets[i].metricValues[data.metrics[mIdx].metricId];
          if (val == null) continue;
          final color = GoalChartPalette.colorAt(palette, mIdx);
          final targetY = mapY(val);
          final barHeight = (plotRect.bottom - targetY) * anim;
          final left = centerX - totalGroupWidth / 2 + mIdx * barWidth;

          final rrect = RRect.fromRectAndCorners(
            Rect.fromLTWH(
              left,
              plotRect.bottom - barHeight,
              math.max(2.0, barWidth - 1.5),
              barHeight,
            ),
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          );
          canvas.drawRRect(rrect, Paint()..color = color.withValues(alpha: 0.85));
        }
      }
    } else {
      final maxIdxVisible = (n - 1) * anim;
      for (var mIdx = 0; mIdx < data.metrics.length; mIdx++) {
        final metric = data.metrics[mIdx];
        final color = GoalChartPalette.colorAt(palette, mIdx);
        final path = Path();
        bool started = false;
        final points = <Offset>[];

        for (var i = 0; i < n; i++) {
          if (i > maxIdxVisible + 1e-6) break;
          final val = data.buckets[i].metricValues[metric.metricId];
          if (val == null) continue;
          final pt = Offset(mapBucketX(i), mapY(val));
          points.add(pt);
          if (!started) {
            path.moveTo(pt.dx, pt.dy);
            started = true;
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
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
          for (final pt in points) {
            canvas.drawCircle(pt, 3.0, Paint()..color = color);
          }
        }
      }
    }

    // 3. Scrub indicator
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
  bool shouldRepaint(covariant _HistoricSeriesPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.chartStyle != chartStyle ||
      oldDelegate.zoomScale != zoomScale ||
      oldDelegate.panFraction != panFraction ||
      oldDelegate.scrubXFraction != scrubXFraction ||
      oldDelegate.animationProgress != animationProgress;
}
