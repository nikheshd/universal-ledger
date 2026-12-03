import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_dashboard_calculator.dart';

/// Shared theme-derived palette, axis scaling, and canvas helpers for Goal Charts.
class GoalChartPalette {
  /// Returns an ordered list of distinct, theme-adherent colors for multi-metric series.
  static List<Color> seriesColors(BuildContext context, Color accentColor) {
    final cs = Theme.of(context).colorScheme;
    final candidates = <Color>[
      accentColor,
      cs.secondary,
      cs.tertiary,
      cs.primary,
      cs.error,
    ];
    final unique = <Color>[];
    for (final c in candidates) {
      if (!unique.any((u) => u.toARGB32() == c.toARGB32())) {
        unique.add(c);
      }
    }
    return unique;
  }

  static Color colorAt(List<Color> palette, int index) {
    return palette[index % palette.length];
  }
}

/// Computes clean `(minY, maxY)` bounds with headroom for chart plotting.
({double minY, double maxY}) computeChartYBounds(
  Iterable<double> values, {
  bool anchorZero = true,
}) {
  double? minV;
  double? maxV;
  for (final v in values) {
    if (!v.isFinite) continue;
    minV = minV == null ? v : math.min(minV, v);
    maxV = maxV == null ? v : math.max(maxV, v);
  }
  if (minV == null || maxV == null) {
    return (minY: 0.0, maxY: 10.0);
  }
  if (anchorZero) {
    minV = math.min(0.0, minV);
  }
  final span = (maxV - minV).abs();
  if (span < 1e-6) {
    final pad = maxV.abs() > 1 ? maxV.abs() * 0.2 : 1.0;
    return (minY: anchorZero ? 0.0 : minV - pad, maxY: maxV + pad);
  }
  final topPad = span * 0.14;
  final bottomPad = anchorZero ? 0.0 : span * 0.1;
  return (minY: minV - bottomPad, maxY: maxV + topPad);
}

/// Draws a horizontal or arbitrary dashed line between [p1] and [p2].
void drawDashedLine(
  Canvas canvas,
  Offset p1,
  Offset p2,
  Paint paint, {
  double dashWidth = 5.0,
  double dashGap = 4.0,
}) {
  final dx = p2.dx - p1.dx;
  final dy = p2.dy - p1.dy;
  final distance = math.sqrt(dx * dx + dy * dy);
  if (distance <= 0.001) return;

  final ux = dx / distance;
  final uy = dy / distance;
  double drawn = 0.0;
  while (drawn < distance) {
    final segEnd = math.min(drawn + dashWidth, distance);
    canvas.drawLine(
      Offset(p1.dx + ux * drawn, p1.dy + uy * drawn),
      Offset(p1.dx + ux * segEnd, p1.dy + uy * segEnd),
      paint,
    );
    drawn += dashWidth + dashGap;
  }
}

/// Paints subtle horizontal grid lines and left-edge Y-axis labels.
void paintChartGridAndYAxis({
  required Canvas canvas,
  required Rect plotRect,
  required double minY,
  required double maxY,
  required Color gridColor,
  required TextStyle labelStyle,
  int ticks = 3,
}) {
  final gridPaint = Paint()
    ..color = gridColor.withValues(alpha: 0.22)
    ..strokeWidth = 1.0;

  for (var i = 0; i <= ticks; i++) {
    final frac = i / ticks;
    final y = plotRect.bottom - frac * plotRect.height;
    canvas.drawLine(
      Offset(plotRect.left, y),
      Offset(plotRect.right, y),
      gridPaint,
    );

    final val = minY + (maxY - minY) * frac;
    final tp = TextPainter(
      text: TextSpan(
        text: GoalMetricDefinition.formatNumber(val),
        style: labelStyle,
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(
        (plotRect.left - tp.width - 6).clamp(0.0, plotRect.left),
        y - tp.height / 2,
      ),
    );
  }
}

/// Compact multi-metric filter pill bar (`All` + individual metric names).
class GoalChartMetricFilterBar extends StatelessWidget {
  final List<DashboardMetricInfo> allMetrics;
  final String? selectedMetricId;
  final ValueChanged<String?> onSelectMetric;
  final Color accentColor;

  const GoalChartMetricFilterBar({
    super.key,
    required this.allMetrics,
    required this.selectedMetricId,
    required this.onSelectMetric,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    if (allMetrics.length <= 1) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final palette = GoalChartPalette.seriesColors(context, accentColor);

    Widget buildChip({
      required String label,
      required bool selected,
      required Color chipColor,
      required VoidCallback onTap,
    }) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: selected
                ? chipColor.withValues(alpha: 0.16)
                : cs.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? chipColor.withValues(alpha: 0.6)
                  : cs.outlineVariant.withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: selected ? chipColor : cs.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          buildChip(
            label: 'All',
            selected: selectedMetricId == null,
            chipColor: accentColor,
            onTap: () => onSelectMetric(null),
          ),
          for (var i = 0; i < allMetrics.length; i++) ...[
            const SizedBox(width: 6),
            buildChip(
              label: allMetrics[i].name,
              selected: selectedMetricId == allMetrics[i].metricId,
              chipColor: GoalChartPalette.colorAt(palette, i),
              onTap: () => onSelectMetric(allMetrics[i].metricId),
            ),
          ],
        ],
      ),
    );
  }
}

/// Interactive zoom + scrub wrapper shared across Pacing, Historic, and Milestone charts.
///
/// Supports pinch-to-zoom (1x..4x), horizontal panning while zoomed, and tap/drag
/// scrubbing to inspect exact data points without fighting vertical scroll.
class GoalChartInteractiveViewport extends StatefulWidget {
  final double height;
  final Widget Function(
    BuildContext context,
    double zoomScale,
    double panFraction,
    double? scrubXFraction,
  ) builder;

  const GoalChartInteractiveViewport({
    super.key,
    this.height = 170,
    required this.builder,
  });

  @override
  State<GoalChartInteractiveViewport> createState() =>
      _GoalChartInteractiveViewportState();
}

class _GoalChartInteractiveViewportState
    extends State<GoalChartInteractiveViewport> {
  double _zoomScale = 1.0;
  double _baseScale = 1.0;
  double _panFraction = 0.0;
  double? _scrubXFraction;

  void _updateScrub(Offset localPosition, double width) {
    if (width <= 0) return;
    final frac = (localPosition.dx / width).clamp(0.0, 1.0);
    setState(() {
      _scrubXFraction = frac;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => _updateScrub(details.localPosition, width),
              onLongPressStart: (details) =>
                  _updateScrub(details.localPosition, width),
              onLongPressMoveUpdate: (details) =>
                  _updateScrub(details.localPosition, width),
              onScaleStart: (details) {
                _baseScale = _zoomScale;
              },
              onScaleUpdate: (details) {
                if (details.pointerCount >= 2 || _zoomScale > 1.01) {
                  final nextScale = (_baseScale * details.scale).clamp(1.0, 4.0);
                  final deltaPan = width > 0
                      ? -details.focalPointDelta.dx / (width * nextScale)
                      : 0.0;
                  final maxPan = (1.0 - (1.0 / nextScale)).clamp(0.0, 1.0);
                  setState(() {
                    _zoomScale = nextScale;
                    _panFraction = (_panFraction + deltaPan).clamp(0.0, maxPan);
                  });
                } else {
                  _updateScrub(details.localFocalPoint, width);
                }
              },
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: widget.builder(
                  context,
                  _zoomScale,
                  _panFraction,
                  _scrubXFraction,
                ),
              ),
            );
          },
        ),
        if (_zoomScale > 1.05 || _scrubXFraction != null) ...[
          SizedBox(height: styles.spacingSmall * 0.5),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_zoomScale > 1.05)
                GestureDetector(
                  onTap: () => setState(() {
                    _zoomScale = 1.0;
                    _panFraction = 0.0;
                  }),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Reset zoom (${_zoomScale.toStringAsFixed(1)}×)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              if (_zoomScale > 1.05 && _scrubXFraction != null)
                const SizedBox(width: 8),
              if (_scrubXFraction != null)
                GestureDetector(
                  onTap: () => setState(() => _scrubXFraction = null),
                  child: Text(
                    'Clear pin',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Compact period-count selector pill (`6`, `12`, `24`, `30`) used across charts.
class GoalChartPeriodPillRow extends StatelessWidget {
  final int lookbackPeriods;
  final ValueChanged<int> onChangeLookback;
  final Color accentColor;
  final List<int> options;

  const GoalChartPeriodPillRow({
    super.key,
    required this.lookbackPeriods,
    required this.onChangeLookback,
    required this.accentColor,
    this.options = const [6, 12, 24],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final opt in options) ...[
          GestureDetector(
            onTap: () => onChangeLookback(opt),
            child: Container(
              margin: const EdgeInsets.only(left: 4),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: lookbackPeriods == opt
                    ? accentColor.withValues(alpha: 0.16)
                    : cs.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${opt}P',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: lookbackPeriods == opt
                      ? accentColor
                      : cs.onSurfaceVariant,
                  fontWeight: lookbackPeriods == opt
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
