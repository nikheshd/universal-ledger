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
  final GoalFrequency frequency;
  final HistoricChartStyle chartStyle;
  final Color accentColor;
  final double animationProgress;
  final double height;
  final GoalChartInteractionController? interactionController;

  const HistoricSeriesChart({
    super.key,
    required this.data,
    this.frequency = GoalFrequency.daily,
    this.chartStyle = HistoricChartStyle.line,
    required this.accentColor,
    this.animationProgress = 1.0,
    this.height = 160,
    this.interactionController,
  });

  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _weekdayLetters = [
    'M', 'Tu', 'W', 'Th', 'F', 'Sa', 'Su',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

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
        GoalChartInteractiveViewport(
          height: height,
          controller: interactionController,
          builder: (context, zoomScale, panFraction, scrubXFraction) {
            return CustomPaint(
              size: Size.infinite,
              painter: _HistoricSeriesPainter(
                data: data,
                chartStyle: chartStyle,
                accentColor: accentColor,
                mutedBarColor: cs.surfaceContainerHighest,
                errorColor: cs.error,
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
            return _buildScrubTooltip(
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
          children: _buildXAxisTicks(context),
        ),
      ],
    );
  }

  List<Widget> _buildXAxisTicks(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: cs.onSurfaceVariant,
      fontSize: 10,
    );
    final n = data.buckets.length;
    if (n <= 1) {
      return [Text(_formatBucketTick(data.buckets.first), style: style)];
    }

    final tickCount = math.min(n, 5);
    final indices = <int>{};
    for (var i = 0; i < tickCount; i++) {
      indices.add(((n - 1) * i / (tickCount - 1)).round());
    }

    return indices
        .map((idx) => Text(_formatBucketTick(data.buckets[idx]), style: style))
        .toList();
  }

  String _formatBucketTick(HistoricPeriodBucket b) {
    final d = b.period.start;
    switch (frequency) {
      case GoalFrequency.daily:
        return data.buckets.length <= 7
            ? _weekdayLetters[d.weekday - 1]
            : '${d.day}';
      case GoalFrequency.weekly:
        return '${_monthNames[d.month - 1]} ${d.day}';
      case GoalFrequency.monthly:
        return _monthNames[d.month - 1];
      case GoalFrequency.yearly:
        return '${d.year}';
    }
  }

  Widget _buildScrubTooltip(
    BuildContext context, {
    required GoalChartInteractionController controller,
    required double zoomScale,
    required double panFraction,
    required double scrubXFraction,
  }) {
    final n = data.buckets.length;
    if (n == 0 || data.metrics.isEmpty) return const SizedBox.shrink();

    final viewSpan = 1.0 / zoomScale;
    final domainX = (panFraction + scrubXFraction * viewSpan).clamp(0.0, 1.0);
    final bucketIdx = (domainX * (n - 1)).round().clamp(0, n - 1);
    final bucket = data.buckets[bucketIdx];
    final m = data.metrics.first;
    final v = bucket.metricValues[m.metricId];
    final valStr = v != null ? GoalMetricDefinition.formatNumber(v) : '—';

    final marker = data.versionMarkers.cast<TargetVersionMarker?>().firstWhere(
          (mk) => mk?.bucketIndex == bucketIdx && mk?.metricId == m.metricId,
          orElse: () => null,
        );

    return GoalChartScrubPill(
      primaryText: '${bucket.period.label} · $valStr',
      secondaryText: marker != null
          ? 'Target: ${GoalMetricDefinition.formatNumber(marker.oldTarget)} → ${GoalMetricDefinition.formatNumber(marker.newTarget)}'
          : null,
      accentColor: accentColor,
      onClearPin: controller.clearPin,
    );
  }
}

class _HistoricSeriesPainter extends CustomPainter {
  final HistoricSeriesData data;
  final HistoricChartStyle chartStyle;
  final Color accentColor;
  final Color mutedBarColor;
  final Color errorColor;
  final Color gridColor;
  final Color labelColor;
  final double zoomScale;
  final double panFraction;
  final double? scrubXFraction;
  final double animationProgress;

  _HistoricSeriesPainter({
    required this.data,
    required this.chartStyle,
    required this.accentColor,
    required this.mutedBarColor,
    required this.errorColor,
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

    final allValues = <double>[0.0];
    if (data.metrics.isNotEmpty) {
      final mId = data.metrics.first.metricId;
      for (final b in data.buckets) {
        final v = b.metricValues[mId];
        final t = b.metricTargets[mId];
        if (v != null) allValues.add(v);
        if (t != null) allValues.add(t);
      }
    }
    final bounds = computeChartYBounds(allValues, anchorZero: true);

    canvas.drawLine(
      Offset(plotRect.left, plotRect.bottom),
      Offset(plotRect.right, plotRect.bottom),
      Paint()
        ..color = gridColor.withValues(alpha: 0.4)
        ..strokeWidth = 1.0,
    );

    final n = data.buckets.length;
    if (data.metrics.isEmpty || n == 0) return;

    final metric = data.metrics.first;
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

    // 1. Data series (Bar or Line — no regular point dots)
    final anim = animationProgress.clamp(0.0, 1.0);
    if (chartStyle == HistoricChartStyle.bar) {
      final barWidth =
          ((plotRect.width / math.max(1, n)) * zoomScale * 0.62).clamp(4.0, 26.0);

      for (var i = 0; i < n; i++) {
        final centerX = mapBucketX(i);
        final val = data.buckets[i].metricValues[metric.metricId];
        if (val == null) continue;
        final status = data.buckets[i].metricStatuses[metric.metricId];

        final barColor = switch (status) {
          PeriodEvaluationStatus.met => accentColor,
          PeriodEvaluationStatus.exceeded => errorColor.withValues(alpha: 0.8),
          _ => mutedBarColor.withValues(alpha: 0.85),
        };

        final targetY = mapY(val);
        final barHeight = (plotRect.bottom - targetY) * anim;
        final left = centerX - barWidth / 2;

        final rrect = RRect.fromRectAndCorners(
          Rect.fromLTWH(left, plotRect.bottom - barHeight, barWidth, barHeight),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(rrect, Paint()..color = barColor);
      }
    } else {
      final maxIdxVisible = (n - 1) * anim;
      final path = Path();
      final fillPath = Path();
      bool started = false;
      Offset? lastPt;

      for (var i = 0; i < n; i++) {
        if (i > maxIdxVisible + 1e-6) break;
        final val = data.buckets[i].metricValues[metric.metricId];
        if (val == null) continue;
        final pt = Offset(mapBucketX(i), mapY(val));
        if (!started) {
          path.moveTo(pt.dx, pt.dy);
          fillPath.moveTo(pt.dx, plotRect.bottom);
          fillPath.lineTo(pt.dx, pt.dy);
          started = true;
        } else {
          path.lineTo(pt.dx, pt.dy);
          fillPath.lineTo(pt.dx, pt.dy);
        }
        lastPt = pt;
      }

      if (started && lastPt != null) {
        fillPath.lineTo(lastPt.dx, plotRect.bottom);
        fillPath.close();
        canvas.drawPath(
          fillPath,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accentColor.withValues(alpha: 0.22),
                accentColor.withValues(alpha: 0.01),
              ],
            ).createShader(plotRect)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = accentColor
            ..strokeWidth = 2.5
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    // 2. Stepped dashed target line & category accent dots ONLY for version changes
    final targetPaint = Paint()
      ..color = labelColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.6;

    for (var i = 0; i < n; i++) {
      final tVal = data.buckets[i].metricTargets[metric.metricId];
      if (tVal == null) continue;
      final xStart =
          i == 0 ? plotRect.left : (mapBucketX(i - 1) + mapBucketX(i)) / 2.0;
      final xEnd = i == n - 1
          ? plotRect.right
          : (mapBucketX(i) + mapBucketX(i + 1)) / 2.0;
      final y = mapY(tVal);

      drawDashedLine(canvas, Offset(xStart, y), Offset(xEnd, y), targetPaint);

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

    // Category accent dots ONLY for version changes
    for (final marker in data.versionMarkers) {
      if (marker.metricId != metric.metricId) continue;
      final idx = marker.bucketIndex;
      if (idx <= 0 || idx >= n) continue;
      final dotX = (mapBucketX(idx - 1) + mapBucketX(idx)) / 2.0;
      final dotY = mapY(marker.newTarget);
      canvas.drawCircle(
        Offset(dotX, dotY),
        7.5,
        Paint()..color = accentColor.withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        Offset(dotX, dotY),
        4.2,
        Paint()..color = accentColor.withValues(alpha: 0.55),
      );
      canvas.drawCircle(
        Offset(dotX, dotY),
        3.0,
        Paint()..color = accentColor,
      );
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
  bool shouldRepaint(covariant _HistoricSeriesPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.chartStyle != chartStyle ||
      oldDelegate.zoomScale != zoomScale ||
      oldDelegate.panFraction != panFraction ||
      oldDelegate.scrubXFraction != scrubXFraction ||
      oldDelegate.animationProgress != animationProgress;
}
