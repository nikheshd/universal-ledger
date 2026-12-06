import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_dashboard_calculator.dart';
import 'goal_chart_shared.dart';

/// Variant 3: Period-by-period Bar chart against stepped target versions.
///
/// Shows up to 10 periods in the viewport (latest 10 on the right) and allows
/// horizontal scrolling back through earlier history when more than 10 periods exist.
class HistoricSeriesChart extends StatefulWidget {
  final HistoricSeriesData data;
  final GoalFrequency frequency;
  final HistoricChartStyle chartStyle;
  final Color accentColor;
  final double animationProgress;
  final double height;
  final GoalChartInteractionController? interactionController;
  final ValueChanged<HistoricPeriodBucket>? onBucketTap;

  const HistoricSeriesChart({
    super.key,
    required this.data,
    this.frequency = GoalFrequency.daily,
    this.chartStyle = HistoricChartStyle.bar,
    required this.accentColor,
    this.animationProgress = 1.0,
    this.height = 160,
    this.interactionController,
    this.onBucketTap,
  });

  @override
  State<HistoricSeriesChart> createState() => _HistoricSeriesChartState();
}

class _HistoricSeriesChartState extends State<HistoricSeriesChart> {
  static const int _maxVisiblePeriods = 14;
  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _weekdayLetters = [
    'M', 'Tu', 'W', 'Th', 'F', 'Sa', 'Su',
  ];

  late final ScrollController _horizontalController;
  late GoalChartInteractionController _internalController;
  int _lastBucketCount = 0;

  GoalChartInteractionController get _ctrl =>
      widget.interactionController ?? _internalController;

  @override
  void initState() {
    super.initState();
    _horizontalController = ScrollController();
    _internalController = GoalChartInteractionController();
    _ctrl.addListener(_onInteractionChanged);
    _scheduleScrollToLatest();
  }

  @override
  void didUpdateWidget(covariant HistoricSeriesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interactionController != widget.interactionController) {
      (oldWidget.interactionController ?? _internalController)
          .removeListener(_onInteractionChanged);
      _ctrl.addListener(_onInteractionChanged);
    }
    if (widget.data.buckets.length != _lastBucketCount) {
      _scheduleScrollToLatest();
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onInteractionChanged);
    _horizontalController.dispose();
    _internalController.dispose();
    super.dispose();
  }

  void _onInteractionChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleScrollToLatest() {
    _lastBucketCount = widget.data.buckets.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_horizontalController.hasClients) return;
      final maxExtent = _horizontalController.position.maxScrollExtent;
      if (maxExtent > 0) {
        _horizontalController.jumpTo(maxExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final buckets = widget.data.buckets;

    if (buckets.isEmpty) {
      return SizedBox(
        height: widget.height,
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

    final n = buckets.length;
    final scrubIdx = _ctrl.scrubXFraction != null
        ? (_ctrl.scrubXFraction! * (n - 1)).round().clamp(0, n - 1)
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final visibleCount = math.min(n, _maxVisiblePeriods);
        final slotWidth =
            visibleCount > 0 ? viewportWidth / visibleCount : viewportWidth;
        final contentWidth = math.max(viewportWidth, slotWidth * n);

        return SizedBox(
          height: widget.height + 20,
          width: viewportWidth,
          child: Stack(
            children: [
              SingleChildScrollView(
                controller: _horizontalController,
                scrollDirection: Axis.horizontal,
                physics: n > _maxVisiblePeriods
                    ? const BouncingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                child: SizedBox(
                  width: contentWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (details) =>
                            _selectBarAtDx(details.localPosition.dx, slotWidth, n),
                        onLongPressStart: (details) =>
                            _selectBarAtDx(details.localPosition.dx, slotWidth, n),
                        onLongPressMoveUpdate: (details) =>
                            _selectBarAtDx(details.localPosition.dx, slotWidth, n),
                        child: SizedBox(
                          height: widget.height,
                          width: contentWidth,
                          child: CustomPaint(
                            size: Size(contentWidth, widget.height),
                            painter: _HistoricBarPainter(
                              data: widget.data,
                              slotWidth: slotWidth,
                              accentColor: widget.accentColor,
                              mutedBarColor: cs.surfaceContainerHighest,
                              errorColor: cs.error,
                              gridColor: cs.outlineVariant,
                              labelColor: cs.onSurfaceVariant,
                              selectedIndex: scrubIdx,
                              animationProgress: widget.animationProgress,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: styles.spacingSmall * 0.5),
                      SizedBox(
                        height: 14,
                        child: Row(
                          children: [
                            for (var i = 0; i < n; i++)
                              SizedBox(
                                width: slotWidth,
                                child: Center(
                                  child: Text(
                                    _formatBucketTick(buckets[i], i),
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scrubIdx == i
                                          ? widget.accentColor
                                          : cs.onSurfaceVariant,
                                      fontWeight: scrubIdx == i
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (scrubIdx != null) _buildScrubTooltip(context, scrubIdx),
            ],
          ),
        );
      },
    );
  }

  void _selectBarAtDx(double dx, double slotWidth, int n) {
    if (n <= 0 || slotWidth <= 0) return;
    final idx = (dx / slotWidth).floor().clamp(0, n - 1);
    final frac = n <= 1 ? 0.0 : idx / (n - 1);
    _ctrl.setScrub(frac);
    widget.onBucketTap?.call(widget.data.buckets[idx]);
  }

  String _formatBucketTick(HistoricPeriodBucket b, int index) {
    final d = b.period.start;
    switch (widget.frequency) {
      case GoalFrequency.daily:
        return widget.data.buckets.length <= 7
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

  Widget _buildScrubTooltip(BuildContext context, int bucketIdx) {
    final buckets = widget.data.buckets;
    if (buckets.isEmpty || widget.data.metrics.isEmpty) {
      return const SizedBox.shrink();
    }
    final bucket = buckets[bucketIdx];
    final m = widget.data.metrics.first;
    final v = bucket.metricValues[m.metricId];
    final valStr = v != null ? GoalMetricDefinition.formatNumber(v) : '—';

    final marker =
        widget.data.versionMarkers.cast<TargetVersionMarker?>().firstWhere(
              (mk) => mk?.bucketIndex == bucketIdx && mk?.metricId == m.metricId,
              orElse: () => null,
            );

    return GoalChartScrubPill(
      primaryText: '${bucket.period.label} · $valStr',
      secondaryText: marker != null
          ? 'Target: ${GoalMetricDefinition.formatNumber(marker.oldTarget)} → ${GoalMetricDefinition.formatNumber(marker.newTarget)}'
          : null,
      accentColor: widget.accentColor,
      onClearPin: _ctrl.clearPin,
    );
  }
}

class _HistoricBarPainter extends CustomPainter {
  final HistoricSeriesData data;
  final double slotWidth;
  final Color accentColor;
  final Color mutedBarColor;
  final Color errorColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final double animationProgress;

  _HistoricBarPainter({
    required this.data,
    required this.slotWidth,
    required this.accentColor,
    required this.mutedBarColor,
    required this.errorColor,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
    required this.animationProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const topPad = 28.0;
    const bottomPad = 2.0;
    final plotRect = Rect.fromLTWH(
      0,
      topPad,
      math.max(1.0, size.width),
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

    double mapCenterX(int idx) => (idx + 0.5) * slotWidth;

    double mapY(double val) {
      final norm =
          (val - bounds.minY) / math.max(1e-6, bounds.maxY - bounds.minY);
      return plotRect.bottom - norm.clamp(0.0, 1.0) * plotRect.height;
    }

    // 1. Bars (one bar per period, compact gaps)
    final anim = animationProgress.clamp(0.0, 1.0);
    final barWidth = (slotWidth * 0.76).clamp(6.0, 28.0);

    for (var i = 0; i < n; i++) {
      final centerX = mapCenterX(i);
      final val = data.buckets[i].metricValues[metric.metricId];
      if (val == null) continue;
      final status = data.buckets[i].metricStatuses[metric.metricId];

      final baseColor = switch (status) {
        PeriodEvaluationStatus.met => accentColor,
        PeriodEvaluationStatus.missed ||
        PeriodEvaluationStatus.exceeded =>
          errorColor.withValues(alpha: 0.82),
        _ => mutedBarColor.withValues(alpha: 0.65),
      };

      final isSelected = selectedIndex == i;
      final barColor = (selectedIndex != null && !isSelected)
          ? baseColor.withValues(alpha: 0.45)
          : baseColor;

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

    // 2. Stepped dashed target line & category accent dots ONLY for version changes
    final targetPaint = Paint()
      ..color = labelColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.6;

    for (var i = 0; i < n; i++) {
      final tVal = data.buckets[i].metricTargets[metric.metricId];
      if (tVal == null) continue;
      final xStart = i * slotWidth;
      final xEnd = (i + 1) * slotWidth;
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
      final dotX = idx * slotWidth;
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
  }

  @override
  bool shouldRepaint(covariant _HistoricBarPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.slotWidth != slotWidth ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.animationProgress != animationProgress;
}
