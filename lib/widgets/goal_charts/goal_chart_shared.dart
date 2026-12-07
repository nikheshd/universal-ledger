import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../utils/goal_dashboard_calculator.dart';
import '../app_notification.dart';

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

/// Paints a clean horizontal + vertical grid system without Y-axis numbers.
void paintChartGrid({
  required Canvas canvas,
  required Rect plotRect,
  required Color gridColor,
  int horizontalTicks = 3,
  int verticalTicks = 4,
}) {
  final gridPaint = Paint()
    ..color = gridColor.withValues(alpha: 0.18)
    ..strokeWidth = 1.0;

  for (var i = 0; i <= horizontalTicks; i++) {
    final frac = i / horizontalTicks;
    final y = plotRect.bottom - frac * plotRect.height;
    canvas.drawLine(
      Offset(plotRect.left, y),
      Offset(plotRect.right, y),
      gridPaint,
    );
  }

  for (var j = 1; j < verticalTicks; j++) {
    final frac = j / verticalTicks;
    final x = plotRect.left + frac * plotRect.width;
    canvas.drawLine(
      Offset(x, plotRect.top),
      Offset(x, plotRect.bottom),
      gridPaint,
    );
  }
}

/// Compact metric selector dropdown pill placed on the right side of the Goal Title
/// when a goal has multiple metrics.
class GoalChartMetricSelector extends StatelessWidget {
  final List<DashboardMetricInfo> allMetrics;
  final String? selectedMetricId;
  final ValueChanged<String?> onSelectMetric;
  final Color accentColor;

  const GoalChartMetricSelector({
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
    final active = allMetrics.firstWhere(
      (m) => m.metricId == selectedMetricId,
      orElse: () => allMetrics.first,
    );

    return PopupMenuButton<String>(
      tooltip: 'Select metric',
      onSelected: (id) => onSelectMetric(id),
      itemBuilder: (ctx) => allMetrics
          .map(
            (m) => PopupMenuItem<String>(
              value: m.metricId,
              child: Row(
                children: [
                  Icon(
                    m.metricId == active.metricId
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: 16,
                    color: m.metricId == active.metricId
                        ? accentColor
                        : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(m.name),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accentColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              active.name,
              style: theme.textTheme.labelSmall?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w700,
                fontSize: 10,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down_rounded, size: 15, color: accentColor),
          ],
        ),
      ),
    );
  }
}

/// Controller allowing a parent card header to inspect or clear scrub/zoom state
/// without changing the chart's height.
class GoalChartInteractionController extends ChangeNotifier {
  double _zoomScale = 1.0;
  double _panFraction = 0.0;
  double? _scrubXFraction;

  double get zoomScale => _zoomScale;
  double get panFraction => _panFraction;
  double? get scrubXFraction => _scrubXFraction;
  bool get hasPin => _scrubXFraction != null;
  bool get isZoomed => _zoomScale > 1.05;

  void setScrub(double? xFrac) {
    if (_scrubXFraction == xFrac) return;
    _scrubXFraction = xFrac;
    notifyListeners();
  }

  void setZoomPan(double scale, double pan) {
    if (_zoomScale == scale && _panFraction == pan) return;
    _zoomScale = scale;
    _panFraction = pan;
    notifyListeners();
  }

  void clearPin() {
    if (_scrubXFraction == null) return;
    _scrubXFraction = null;
    notifyListeners();
  }

  void resetZoom() {
    if (_zoomScale == 1.0 && _panFraction == 0.0) return;
    _zoomScale = 1.0;
    _panFraction = 0.0;
    notifyListeners();
  }
}

/// Interactive zoom + scrub wrapper with fixed height (no bottom toolbar).
class GoalChartInteractiveViewport extends StatefulWidget {
  final double height;
  final GoalChartInteractionController? controller;
  final Widget Function(
    BuildContext context,
    double zoomScale,
    double panFraction,
    double? scrubXFraction,
  ) builder;
  final Widget Function(
    BuildContext context,
    GoalChartInteractionController controller,
    double zoomScale,
    double panFraction,
    double? scrubXFraction,
  )? overlayBuilder;

  const GoalChartInteractiveViewport({
    super.key,
    this.height = 160,
    this.controller,
    required this.builder,
    this.overlayBuilder,
  });

  @override
  State<GoalChartInteractiveViewport> createState() =>
      _GoalChartInteractiveViewportState();
}

class _GoalChartInteractiveViewportState
    extends State<GoalChartInteractiveViewport> {
  late GoalChartInteractionController _internalController;
  double _baseScale = 1.0;

  GoalChartInteractionController get _ctrl =>
      widget.controller ?? _internalController;

  @override
  void initState() {
    super.initState();
    _internalController = GoalChartInteractionController();
    _ctrl.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant GoalChartInteractiveViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController).removeListener(_onChanged);
      _ctrl.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onChanged);
    _internalController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _updateScrub(Offset localPosition, double width) {
    if (width <= 0) return;
    _ctrl.setScrub((localPosition.dx / width).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) =>
                      _updateScrub(details.localPosition, width),
                  onLongPressStart: (details) =>
                      _updateScrub(details.localPosition, width),
                  onLongPressMoveUpdate: (details) =>
                      _updateScrub(details.localPosition, width),
                  onScaleStart: (details) {
                    _baseScale = _ctrl.zoomScale;
                  },
                  onScaleUpdate: (details) {
                    if (details.pointerCount >= 2 || _ctrl.zoomScale > 1.01) {
                      final nextScale =
                          (_baseScale * details.scale).clamp(1.0, 4.0);
                      final deltaPan = width > 0
                          ? -details.focalPointDelta.dx / (width * nextScale)
                          : 0.0;
                      final maxPan =
                          (1.0 - (1.0 / nextScale)).clamp(0.0, 1.0);
                      _ctrl.setZoomPan(
                        nextScale,
                        (_ctrl.panFraction + deltaPan).clamp(0.0, maxPan),
                      );
                    } else {
                      _updateScrub(details.localFocalPoint, width);
                    }
                  },
                  child: widget.builder(
                    context,
                    _ctrl.zoomScale,
                    _ctrl.panFraction,
                    _ctrl.scrubXFraction,
                  ),
                );
              },
            ),
          ),
          if (widget.overlayBuilder != null)
            widget.overlayBuilder!(
              context,
              _ctrl,
              _ctrl.zoomScale,
              _ctrl.panFraction,
              _ctrl.scrubXFraction,
            ),
          if (_ctrl.isZoomed)
            Positioned(
              bottom: 6,
              right: 6,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _ctrl.resetZoom,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .outlineVariant
                          .withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.zoom_out_map_rounded,
                        size: 12,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${_ctrl.zoomScale.toStringAsFixed(1)}×',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Measures single-line rendered width for [text] with [style].
double measureDashboardTextWidth(String text, TextStyle? style) {
  if (text.isEmpty) return 0;
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: 1,
    textDirection: TextDirection.ltr,
  )..layout();
  return tp.width;
}

/// Returns true when [title] fits cleanly inside the remaining horizontal space
/// of a dashboard header row after accounting for [occupiedWidth].
bool canInlineDashboardTitle({
  required String title,
  required TextStyle? titleStyle,
  required double maxWidth,
  required double occupiedWidth,
  double minRemainingGap = 16.0,
}) {
  if (!maxWidth.isFinite || maxWidth <= 0) return false;
  final available = maxWidth - occupiedWidth - minRemainingGap;
  if (available <= 0) return false;
  return measureDashboardTextWidth(title, titleStyle) <= available;
}

/// Compact floating scrub tooltip pill with an inline clear-pin icon.
class GoalChartScrubPill extends StatelessWidget {
  final String primaryText;
  final String? secondaryText;
  final Color accentColor;
  final VoidCallback onClearPin;

  const GoalChartScrubPill({
    super.key,
    required this.primaryText,
    this.secondaryText,
    required this.accentColor,
    required this.onClearPin,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Positioned(
      top: 28,
      right: 6,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 3, 4, 3),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.38),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  primaryText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                  ),
                ),
                if (secondaryText != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    secondaryText!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(width: 4),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClearPin,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.close_rounded,
                  size: 13,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wraps a goal or dashboard card with a standout floating Pin-to-Home button
/// on a layer above the card when [onTogglePin] is provided.
class GoalDashboardPinOverlay extends StatelessWidget {
  final Widget child;
  final bool isPinned;
  final VoidCallback? onTogglePin;
  final Color accentColor;

  const GoalDashboardPinOverlay({
    super.key,
    required this.child,
    required this.isPinned,
    required this.onTogglePin,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    if (onTogglePin == null) return child;

    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          Positioned(
            top: -14,
            right: 12,
            child: Material(
              elevation: 4,
              shadowColor: cs.shadow.withValues(alpha: 0.35),
              color: isPinned ? accentColor : cs.surfaceContainerHighest,
              shape: CircleBorder(
                side: BorderSide(
                  color: isPinned
                      ? accentColor
                      : accentColor.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
              child: InkWell(
                onTap: () {
                  final willPin = !isPinned;
                  onTogglePin!();
                  AppNotification.show(
                    context,
                    willPin ? 'Added to home tab' : 'Removed from home tab',
                    type: willPin ? ToastType.success : ToastType.delete,
                  );
                },
                customBorder: const CircleBorder(),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Icon(
                    isPinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    size: 20,
                    color: isPinned ? cs.onPrimary : accentColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
