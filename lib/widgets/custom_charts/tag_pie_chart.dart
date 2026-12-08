import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/custom_dashboard_calculator.dart';

/// Shared vibrant multi-color palette helper for Composition Pie & Stacked Bar charts.
///
/// Ordered so early indices jump across opposite sides of the hue wheel with
/// subtle lightness alternation for maximum contrast when there are few tags.
List<Color> buildCompositionPalette(ColorScheme cs) {
  final isDark = cs.brightness == Brightness.dark;
  final baseHue = HSLColor.fromColor(cs.primary).hue;
  final sat = isDark ? 0.82 : 0.78;
  final baseLight = isDark ? 0.62 : 0.48;
  const offsets = [
    0.0,
    180.0,
    72.0,
    252.0,
    144.0,
    324.0,
    36.0,
    216.0,
    108.0,
    288.0,
  ];
  return [
    for (int i = 0; i < offsets.length; i++)
      HSLColor.fromAHSL(
        1.0,
        (baseHue + offsets[i]) % 360,
        sat,
        (baseLight + (i.isOdd ? 0.05 : -0.04)).clamp(0.28, 0.78),
      ).toColor(),
  ];
}

int _hashTagKey(String normalizedTag) {
  var hash = 0x811c9dc5;
  for (final codeUnit in normalizedTag.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

/// Returns a deterministic color for [tag] across all periods and chart types.
Color colorForCompositionTag(
  String tag,
  ColorScheme cs, {
  bool isNeutral = false,
  List<Color>? palette,
}) {
  final normalized = tag.trim().toLowerCase();
  if (isNeutral || normalized == 'untagged' || normalized == 'other') {
    return cs.outlineVariant;
  }
  final effectivePalette = palette ?? buildCompositionPalette(cs);
  return effectivePalette[_hashTagKey(normalized) % effectivePalette.length];
}

/// Builds a collision-free, period-stable tag-to-color map for [tags].
///
/// Sorts unique tags deterministically and resolves any hash slot collisions
/// via linear probing so distinct tags never share identical colors when
/// `tags.length <= palette.length`.
Map<String, Color> buildCompositionTagColorMap(
  Iterable<String> tags,
  ColorScheme cs, {
  List<Color>? palette,
}) {
  final effectivePalette = palette ?? buildCompositionPalette(cs);
  final seenNormalized = <String, String>{};
  for (final raw in tags) {
    final norm = raw.trim().toLowerCase();
    if (norm.isEmpty || norm == 'untagged' || norm == 'other') continue;
    seenNormalized.putIfAbsent(norm, () => raw);
  }
  final sortedNorms = seenNormalized.keys.toList()..sort();
  final usedSlots = <int>{};
  final result = <String, Color>{};

  for (final norm in sortedNorms) {
    final preferred = _hashTagKey(norm) % effectivePalette.length;
    var slot = preferred;
    if (usedSlots.length < effectivePalette.length) {
      while (usedSlots.contains(slot)) {
        slot = (slot + 1) % effectivePalette.length;
      }
      usedSlots.add(slot);
    }
    final color = effectivePalette[slot];
    result[norm] = color;
    result[seenNormalized[norm]!] = color;
  }
  return result;
}

/// Interactive Donut / Pie chart showing tag contributions for a single period
/// with heatmap-style `< Period >` navigation.
class TagPieChart extends StatefulWidget {
  final TagPieData data;
  final double animationProgress;
  final double size;
  final Map<String, Color>? tagColors;
  final VoidCallback? onStepBack;
  final VoidCallback? onStepForward;
  final ValueChanged<TagPieSlice?>? onSliceTap;

  const TagPieChart({
    super.key,
    required this.data,
    this.animationProgress = 1.0,
    this.size = 128,
    this.tagColors,
    this.onStepBack,
    this.onStepForward,
    this.onSliceTap,
  });

  @override
  State<TagPieChart> createState() => _TagPieChartState();
}

class _TagPieChartState extends State<TagPieChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant TagPieChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null &&
        _selectedIndex! >= widget.data.slices.length) {
      _selectedIndex = null;
    }
  }

  Color _colorForSlice(
    int index,
    TagPieSlice slice,
    List<Color> palette,
    ColorScheme cs,
    Map<String, Color> resolvedMap,
  ) {
    if (slice.isUntagged || slice.isOther) {
      return cs.outlineVariant;
    }
    return resolvedMap[slice.tag.trim().toLowerCase()] ??
        resolvedMap[slice.tag] ??
        colorForCompositionTag(slice.tag, cs, palette: palette);
  }

  void _handleTapDown(TapDownDetails details) {
    final slices = widget.data.slices;
    if (slices.isEmpty || widget.data.totalValue <= 0) return;

    final center = Offset(widget.size / 2, widget.size / 2);
    final delta = details.localPosition - center;
    final dist = delta.distance;
    final outerR = widget.size / 2;
    final innerR = outerR * 0.48;
    if (dist < innerR || dist > outerR) {
      setState(() => _selectedIndex = null);
      widget.onSliceTap?.call(null);
      return;
    }

    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;

    double cursor = 0;
    for (int i = 0; i < slices.length; i++) {
      final sweep = (slices[i].value / widget.data.totalValue) * 2 * math.pi;
      if (angle >= cursor && angle <= cursor + sweep) {
        final next = _selectedIndex == i ? null : i;
        setState(() => _selectedIndex = next);
        widget.onSliceTap?.call(next != null ? slices[next] : null);
        return;
      }
      cursor += sweep;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final palette = buildCompositionPalette(cs);
    final slices = widget.data.slices;
    final resolvedTagColors = widget.tagColors ??
        buildCompositionTagColorMap(
          slices.map((s) => s.tag),
          cs,
          palette: palette,
        );
    final selected = (_selectedIndex != null && _selectedIndex! < slices.length)
        ? slices[_selectedIndex!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.data.period != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                key: const Key('tag_pie_prev_period'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: cs.onSurfaceVariant,
                ),
                onPressed: widget.onStepBack,
              ),
              Text(
                widget.data.periodLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              IconButton(
                key: const Key('tag_pie_next_period'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                icon: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: widget.data.canGoForward
                      ? cs.onSurfaceVariant
                      : cs.outlineVariant.withValues(alpha: 0.4),
                ),
                onPressed: widget.data.canGoForward ? widget.onStepForward : null,
              ),
            ],
          ),
          const SizedBox(height: 2),
        ],
        if (slices.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                'No matching logs in ${widget.data.periodLabel}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTapDown: _handleTapDown,
                child: SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: Size.square(widget.size),
                        painter: _DonutPainter(
                          slices: slices,
                          total: widget.data.totalValue,
                          colors: [
                            for (int i = 0; i < slices.length; i++)
                              _colorForSlice(
                                i,
                                slices[i],
                                palette,
                                cs,
                                resolvedTagColors,
                              ),
                          ],
                          selectedIndex: _selectedIndex,
                          animationProgress: widget.animationProgress,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                GoalMetricDefinition.formatNumber(
                                  selected?.value ?? widget.data.totalValue,
                                ),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: cs.onSurface,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Text(
                              selected != null
                                  ? '${selected.percentage.toStringAsFixed(0)}%'
                                  : '${widget.data.totalLogs} logs',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontSize: 10,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: styles.spacingSmall + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < slices.length; i++) ...[
                      if (i > 0) const SizedBox(height: 3),
                      _buildLegendRow(
                        context,
                        slice: slices[i],
                        color: _colorForSlice(
                          i,
                          slices[i],
                          palette,
                          cs,
                          resolvedTagColors,
                        ),
                        isSelected: _selectedIndex == i,
                        cs: cs,
                        theme: theme,
                        onTap: () {
                          final next = _selectedIndex == i ? null : i;
                          setState(() => _selectedIndex = next);
                          widget.onSliceTap?.call(
                            next != null ? slices[next] : null,
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildLegendRow(
    BuildContext context, {
    required TagPieSlice slice,
    required Color color,
    required bool isSelected,
    required ColorScheme cs,
    required ThemeData theme,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: color.withValues(alpha: 0.75), width: 1.2)
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                slice.tag,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: cs.onSurface,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '${GoalMetricDefinition.formatNumber(slice.value)} · ${slice.percentage.toStringAsFixed(0)}%',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                color: isSelected ? cs.onSurface : cs.onSurfaceVariant,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<TagPieSlice> slices;
  final double total;
  final List<Color> colors;
  final int? selectedIndex;
  final double animationProgress;

  _DonutPainter({
    required this.slices,
    required this.total,
    required this.colors,
    required this.selectedIndex,
    required this.animationProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (slices.isEmpty || total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 4;
    final strokeWidth = radius * 0.38;
    final arcRadius = radius - strokeWidth / 2;

    double startAngle = -math.pi / 2;
    final sweepTotal = 2 * math.pi * animationProgress.clamp(0.0, 1.0);
    double drawn = 0;

    for (int i = 0; i < slices.length; i++) {
      final fullSweep = (slices[i].value / total) * 2 * math.pi;
      final remaining = sweepTotal - drawn;
      if (remaining <= 0) break;
      final sweep = math.min(fullSweep, remaining);
      final isSelected = selectedIndex == i;
      final isDimmed = selectedIndex != null && !isSelected;

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? strokeWidth + 4 : strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = isDimmed ? colors[i].withValues(alpha: 0.30) : colors[i];

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: arcRadius),
        startAngle,
        math.max(0.0, sweep - (slices.length > 1 ? 0.03 : 0.0)),
        false,
        paint,
      );

      startAngle += fullSweep;
      drawn += fullSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.slices != slices ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.animationProgress != animationProgress ||
        oldDelegate.total != total;
  }
}
