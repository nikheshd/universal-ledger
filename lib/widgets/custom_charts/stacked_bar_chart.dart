import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/custom_dashboard_calculator.dart';
import 'tag_pie_chart.dart';

/// Stacked bar chart for Composition History showing per-tag stacks across periods
/// with a floating overlay tooltip (no card resize on tap).
class StackedBarChart extends StatefulWidget {
  final CompositionHistoryData data;
  final GoalFrequency frequency;
  final double animationProgress;
  final double height;
  final ValueChanged<CompositionHistoryBucket?>? onBucketTap;

  const StackedBarChart({
    super.key,
    required this.data,
    required this.frequency,
    this.animationProgress = 1.0,
    this.height = 135,
    this.onBucketTap,
  });

  @override
  State<StackedBarChart> createState() => _StackedBarChartState();
}

class _StackedBarChartState extends State<StackedBarChart> {
  static const int _maxVisible = 12;
  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _weekdayLetters = [
    'M', 'Tu', 'W', 'Th', 'F', 'Sa', 'Su',
  ];

  late final ScrollController _scrollController;
  int? _selectedIdx;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatTick(CompositionHistoryBucket b) {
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
            'No history data yet',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final palette = buildCompositionPalette(cs);
    final colorMap = buildCompositionTagColorMap(
      widget.data.tags,
      cs,
      palette: palette,
    );
    final tagColors = <String, Color>{
      for (final tag in widget.data.tags)
        tag: (tag == 'Untagged' || tag == 'Other')
            ? cs.outlineVariant
            : (colorMap[tag.trim().toLowerCase()] ??
                colorForCompositionTag(tag, cs, palette: palette)),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final availW = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : 300.0;
        final n = buckets.length;
        final visibleCount = math.min(n, _maxVisible);
        final slotWidth = availW / math.max(1, visibleCount);
        final contentWidth = math.max(availW, slotWidth * n);

        double maxTotal = 0;
        for (final b in buckets) {
          if (b.total > maxTotal) maxTotal = b.total;
        }
        if (maxTotal <= 0) maxTotal = 1.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.data.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    for (final tag in widget.data.tags)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: tagColors[tag],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            tag,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            Stack(
              children: [
                SingleChildScrollView(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  physics: n > _maxVisible
                      ? const AlwaysScrollableScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  child: SizedBox(
                    width: contentWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) {
                            final idx = (details.localPosition.dx / slotWidth)
                                .floor()
                                .clamp(0, n - 1);
                            final next = _selectedIdx == idx ? null : idx;
                            setState(() {
                              _selectedIdx = next;
                            });
                            widget.onBucketTap?.call(
                              next != null ? buckets[next] : null,
                            );
                          },
                          child: SizedBox(
                            height: widget.height,
                            width: contentWidth,
                            child: CustomPaint(
                              size: Size(contentWidth, widget.height),
                              painter: _StackedBarPainter(
                                buckets: buckets,
                                tags: widget.data.tags,
                                tagColors: tagColors,
                                maxTotal: maxTotal,
                                slotWidth: slotWidth,
                                selectedIdx: _selectedIdx,
                                animationProgress: widget.animationProgress,
                                gridColor: cs.outlineVariant,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: styles.spacingSmall * 0.4),
                        SizedBox(
                          height: 14,
                          child: Row(
                            children: [
                              for (int i = 0; i < n; i++)
                                SizedBox(
                                  width: slotWidth,
                                  child: Center(
                                    child: Text(
                                      _formatTick(buckets[i]),
                                      maxLines: 1,
                                      overflow: TextOverflow.clip,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        fontSize: 10,
                                        color: _selectedIdx == i
                                            ? cs.primary
                                            : cs.onSurfaceVariant,
                                        fontWeight: _selectedIdx == i
                                            ? FontWeight.w700
                                            : FontWeight.w500,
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
                if (_selectedIdx != null && _selectedIdx! < n)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Material(
                      elevation: 3,
                      borderRadius: BorderRadius.circular(10),
                      color: cs.surface.withValues(alpha: 0.94),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _selectedIdx = null),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: cs.outlineVariant.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${buckets[_selectedIdx!].period.label}: ${GoalMetricDefinition.formatNumber(buckets[_selectedIdx!].total)}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: cs.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StackedBarPainter extends CustomPainter {
  final List<CompositionHistoryBucket> buckets;
  final List<String> tags;
  final Map<String, Color> tagColors;
  final double maxTotal;
  final double slotWidth;
  final int? selectedIdx;
  final double animationProgress;
  final Color gridColor;

  _StackedBarPainter({
    required this.buckets,
    required this.tags,
    required this.tagColors,
    required this.maxTotal,
    required this.slotWidth,
    required this.selectedIdx,
    required this.animationProgress,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final chartH = size.height - 6;
    final baselineY = chartH + 3;
    final barW = (slotWidth * 0.68).clamp(6.0, 28.0);

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      gridPaint,
    );

    for (int i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      if (b.total <= 0) continue;

      final cx = (i + 0.5) * slotWidth;
      final left = cx - barW / 2;
      double currentBottom = baselineY;
      final isDimmed = selectedIdx != null && selectedIdx != i;

      for (final tag in tags) {
        final val = b.tagValues[tag] ?? 0;
        if (val <= 0) continue;
        final segH =
            (val / maxTotal) * chartH * animationProgress.clamp(0.0, 1.0);
        if (segH < 0.5) continue;

        final segRect = Rect.fromLTWH(
          left,
          currentBottom - segH,
          barW,
          segH,
        );
        final color = tagColors[tag] ?? gridColor;
        final paint = Paint()
          ..color = isDimmed ? color.withValues(alpha: 0.35) : color;
        canvas.drawRRect(
          RRect.fromRectAndRadius(segRect, const Radius.circular(2.5)),
          paint,
        );
        currentBottom -= segH;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StackedBarPainter oldDelegate) {
    return oldDelegate.buckets != buckets ||
        oldDelegate.selectedIdx != selectedIdx ||
        oldDelegate.animationProgress != animationProgress;
  }
}
