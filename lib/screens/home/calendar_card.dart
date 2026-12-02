import 'package:flutter/material.dart';

import '../../database/database.dart';
import '../../models/app_preferences.dart';
import '../../utils/app_haptics.dart';
import '../../utils/heatmap_calculator.dart';
import '../../widgets/bootup_animations.dart';

/// Standalone Activity Calendar card providing:
/// - Week & Month view toggle (Month mode is default).
/// - Prominent, separate interactive "Today" jump button.
/// - Monthly 7-column calendar matrix with subtle accent border for today.
/// - Weekly view with Days on X-axis and 24 Hours on Y-axis.
/// - Horizontal scrolling to comfortably display all days.
/// - Start of Day preference adherence.
/// - Repetitive log installment visualization.
class HomeCalendarCard extends StatefulWidget {
  final List<Log> logs;
  final List<ScheduledLog>? scheduledLogs;
  final List<Template> templates;
  final Map<String, Template> templateMap;
  final String? selectedTemplateId;
  final FirstDayOfWeek firstDayOfWeek;
  final DateTime? todayOverride;
  final bool isEditMode;
  final double animationProgress;
  final void Function(DateTime date, int? hour)? onDayOrHourTapped;

  const HomeCalendarCard({
    super.key,
    required this.logs,
    this.scheduledLogs,
    required this.templates,
    required this.templateMap,
    this.selectedTemplateId,
    this.firstDayOfWeek = FirstDayOfWeek.monday,
    this.todayOverride,
    this.isEditMode = false,
    this.animationProgress = 1.0,
    this.onDayOrHourTapped,
  });

  @override
  State<HomeCalendarCard> createState() => _HomeCalendarCardState();
}

class _HomeCalendarCardState extends State<HomeCalendarCard> {
  HeatmapViewMode _viewMode = HeatmapViewMode.month;
  late DateTime _displayedDate;
  final ScrollController _weekVerticalController = ScrollController();

  @override
  void initState() {
    super.initState();
    final now = widget.todayOverride ?? DateTime.now();
    _displayedDate = DateTime(now.year, now.month, now.day);
    if (_viewMode == HeatmapViewMode.week) {
      _focusCurrentTime();
    }
  }

  @override
  void dispose() {
    _weekVerticalController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HomeCalendarCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.todayOverride != oldWidget.todayOverride && widget.todayOverride != null) {
      _displayedDate = DateTime(
        widget.todayOverride!.year,
        widget.todayOverride!.month,
        widget.todayOverride!.day,
      );
      if (_viewMode == HeatmapViewMode.week) {
        _focusCurrentTime();
      }
    }
  }

  void _focusCurrentTime({bool animate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _viewMode != HeatmapViewMode.week) return;
      final now = widget.todayOverride ?? DateTime.now();
      const hourHeight = 28.0;

      // Focus vertical scroll on current hour (centered in viewport)
      if (_weekVerticalController.hasClients) {
        final maxV = _weekVerticalController.position.maxScrollExtent;
        final viewportHeight = _weekVerticalController.position.viewportDimension;
        final targetV = ((now.hour * hourHeight) - (viewportHeight / 2 - hourHeight / 2)).clamp(0.0, maxV);
        if (animate) {
          _weekVerticalController.animateTo(
            targetV,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          _weekVerticalController.jumpTo(targetV);
        }
      }
    });
  }

  void _previousPeriod() {
    setState(() {
      if (_viewMode == HeatmapViewMode.month) {
        _displayedDate = DateTime(_displayedDate.year, _displayedDate.month - 1, 1);
      } else {
        _displayedDate = _displayedDate.subtract(const Duration(days: 7));
      }
    });
    if (_viewMode == HeatmapViewMode.week) {
      _focusCurrentTime(animate: true);
    }
  }

  void _nextPeriod() {
    setState(() {
      if (_viewMode == HeatmapViewMode.month) {
        _displayedDate = DateTime(_displayedDate.year, _displayedDate.month + 1, 1);
      } else {
        _displayedDate = _displayedDate.add(const Duration(days: 7));
      }
    });
    if (_viewMode == HeatmapViewMode.week) {
      _focusCurrentTime(animate: true);
    }
  }

  void _jumpToToday() {
    final now = widget.todayOverride ?? DateTime.now();
    setState(() {
      _displayedDate = DateTime(now.year, now.month, now.day);
    });
    if (_viewMode == HeatmapViewMode.week) {
      _focusCurrentTime(animate: true);
    }
  }

  String _formatMonthYear(DateTime dt) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  String _formatWeekRange(DateTime weekStart) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final weekEnd = weekStart.add(const Duration(days: 6));
    if (weekStart.month == weekEnd.month) {
      return '${months[weekStart.month - 1]} ${weekStart.day} – ${weekEnd.day}, ${weekStart.year}';
    } else {
      return '${months[weekStart.month - 1]} ${weekStart.day} – ${months[weekEnd.month - 1]} ${weekEnd.day}, ${weekEnd.year}';
    }
  }

  Color _getCellBackgroundColor(ColorScheme colorScheme, int level) {
    switch (level) {
      case 1:
        return colorScheme.primary.withValues(alpha: 0.25);
      case 2:
        return colorScheme.primary.withValues(alpha: 0.50);
      case 3:
        return colorScheme.primary.withValues(alpha: 0.75);
      case 4:
        return colorScheme.primary;
      case 0:
      default:
        return colorScheme.surfaceContainerHighest.withValues(alpha: 0.25);
    }
  }

  Color _getCellTextColor(ColorScheme colorScheme, int level) {
    if (level >= 3) {
      return colorScheme.onPrimary;
    }
    return colorScheme.onSurface;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final now = widget.todayOverride ?? DateTime.now();
    final selectedTemplate = widget.selectedTemplateId != null
        ? widget.templateMap[widget.selectedTemplateId]
        : null;

    final weekStart = HeatmapCalculator.getStartOfWeek(
      referenceDate: _displayedDate,
      firstDayOfWeek: widget.firstDayOfWeek,
    );

    return Card(
      key: const Key('home_calendar_card'),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Header Title & View Mode Toggle [Week | Month]
            Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedTemplate != null
                        ? '${selectedTemplate.name} Calendar'
                        : 'Activity Calendar',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (widget.isEditMode) ...[
                  IconButton(
                    key: const Key('edit_calendar_card_button'),
                    icon: const Icon(Icons.tune_rounded, size: 20),
                    tooltip: 'Configure Calendar Card',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {},
                  ),
                  const SizedBox(width: 4),
                ],
                const SizedBox(width: 6),
                SegmentedButton<HeatmapViewMode>(
                  key: const Key('calendar_view_mode_toggle'),
                  segments: const [
                    ButtonSegment(
                      value: HeatmapViewMode.week,
                      label: Text('Week', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: HeatmapViewMode.month,
                      label: Text('Month', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                  selected: {_viewMode},
                  onSelectionChanged: (newSelection) {
                    AppHaptics.selection();
                    setState(() {
                      _viewMode = newSelection.first;
                    });
                    if (_viewMode == HeatmapViewMode.week) {
                      _focusCurrentTime(animate: true);
                    }
                  },
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: WidgetStateProperty.all(
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            // Row 2: Navigation Bar (< Period Title >) & Distinct Interactive "Today" Button
            Row(
              children: [
                IconButton(
                  key: _viewMode == HeatmapViewMode.month
                      ? const Key('heatmap_prev_month_button')
                      : const Key('activity_hub_prev_button'),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: _viewMode == HeatmapViewMode.month ? 'Previous month' : 'Previous week',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  onPressed: _previousPeriod,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _viewMode == HeatmapViewMode.month
                          ? _formatMonthYear(_displayedDate)
                          : _formatWeekRange(weekStart),
                      key: const Key('activity_hub_period_title'),
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                IconButton(
                  key: _viewMode == HeatmapViewMode.month
                      ? const Key('heatmap_next_month_button')
                      : const Key('activity_hub_next_button'),
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: _viewMode == HeatmapViewMode.month ? 'Next month' : 'Next week',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  onPressed: _nextPeriod,
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  key: const Key('heatmap_today_button'),
                  onPressed: _jumpToToday,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    side: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Text('Today', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Heatmap View: Monthly Grid or Weekly Hourly View (same card size for both)
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
                final monthMatrix = HeatmapCalculator.buildMonthMatrix(
                  logs: widget.logs,
                  scheduledLogs: widget.scheduledLogs,
                  year: _displayedDate.year,
                  month: _displayedDate.month,
                  templateId: widget.selectedTemplateId,
                  firstDayOfWeek: widget.firstDayOfWeek,
                  todayOverride: now,
                );
                final rowCount = (monthMatrix.length / 7).ceil();
                const weekdayHeaderHeight = 20.0;
                const spacerHeight = 4.0;
                final monthGridHeight = weekdayHeaderHeight + spacerHeight + (rowCount * ((width / 7) + 2.0));

                if (_viewMode == HeatmapViewMode.month) {
                  return _buildMonthGrid(
                    context,
                    colorScheme,
                    textTheme,
                    now,
                    matrix: monthMatrix,
                    weekdayHeaderHeight: weekdayHeaderHeight,
                    spacerHeight: spacerHeight,
                  );
                } else {
                  return _buildWeekHourlyView(
                    context,
                    colorScheme,
                    textTheme,
                    now,
                    totalHeight: monthGridHeight,
                  );
                }
              },
            ),

            const SizedBox(height: 12),

            // Subtle Heatmap Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Less',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(width: 4),
                for (int level = 0; level <= 4; level++) ...[
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: _getCellBackgroundColor(colorScheme, level),
                      borderRadius: BorderRadius.circular(2),
                      border: level == 0
                          ? Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3), width: 0.5)
                          : null,
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                Text(
                  'More',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Month Grid with Subtle Accent Border for Today
  // -------------------------------------------------------------
  Widget _buildMonthGrid(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    DateTime now, {
    required List<HeatmapDayCell?> matrix,
    required double weekdayHeaderHeight,
    required double spacerHeight,
  }) {
    const baseLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final weekdays = List.generate(
      7,
      (i) => baseLabels[(widget.firstDayOfWeek.isoWeekday - 1 + i) % 7],
    );

    final rows = <Widget>[];

    // Day of week headers
    rows.add(
      SizedBox(
        height: weekdayHeaderHeight,
        child: Row(
          children: weekdays.map((day) {
            return Expanded(
              child: Center(
                child: Text(
                  day,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );

    rows.add(SizedBox(height: spacerHeight));

    // Calendar grid
    final totalCells = matrix.length;
    for (int i = 0; i < matrix.length; i += 7) {
      final week = matrix.sublist(i, i + 7);
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.0),
          child: Row(
            children: List.generate(week.length, (j) {
              final cell = week[j];
              final cellIndex = i + j;
              return Expanded(
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: Padding(
                    padding: const EdgeInsets.all(1.5),
                    child: cell == null
                        ? const SizedBox.shrink()
                        : _buildMonthDayCell(
                            context,
                            colorScheme,
                            textTheme,
                            cell,
                            cellIndex: cellIndex,
                            totalCells: totalCells,
                          ),
                  ),
                ),
              );
            }),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }

  Widget _buildMonthDayCell(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    HeatmapDayCell cell, {
    required int cellIndex,
    required int totalCells,
  }) {
    final displayLevel = resolveShuffledHeatmapLevel(
      cellIndex: cellIndex,
      actualLevel: cell.level,
      totalCells: totalCells,
      progress: widget.animationProgress,
      seed: _displayedDate.month * 31 + _displayedDate.year,
    );
    final cellColor = _getCellBackgroundColor(colorScheme, displayLevel);
    final textColor = _getCellTextColor(colorScheme, displayLevel);

    return InkWell(
      key: Key('heatmap_day_${cell.day}'),
      borderRadius: BorderRadius.circular(6),
      onTap: () => widget.onDayOrHourTapped?.call(cell.date, null),
      child: Container(
        decoration: BoxDecoration(
          color: cellColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.transparent),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${cell.day}',
                style: textTheme.labelSmall?.copyWith(
                  color: textColor,
                  fontWeight: cell.isToday || displayLevel > 1 ? FontWeight.bold : FontWeight.w500,
                  fontSize: 11,
                ),
              ),
              if (cell.isToday)
                Container(
                  key: const Key('heatmap_today_dot'),
                  width: 4,
                  height: 4,
                  margin: const EdgeInsets.only(top: 1.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: displayLevel >= 3 ? colorScheme.onPrimary : colorScheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Week View: Fits all 7 days on screen without horizontal slider
  // -------------------------------------------------------------
  Widget _buildWeekHourlyView(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    DateTime now, {
    required double totalHeight,
  }) {
    final days = HeatmapCalculator.buildWeekHourlyMatrix(
      logs: widget.logs,
      scheduledLogs: widget.scheduledLogs,
      referenceDate: _displayedDate,
      templateId: widget.selectedTemplateId,
      firstDayOfWeek: widget.firstDayOfWeek,
      todayOverride: now,
    );

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const hourHeight = 28.0;
    const timeColWidth = 36.0;
    const headerHeight = 38.0;
    const spacerHeight = 4.0;
    final bodyHeight = (totalHeight - headerHeight - spacerHeight).clamp(120.0, 500.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. Top Row: Pinned Corner Spacer + 7 Expanded Day Headers (fits whole week on screen)
        Row(
          children: [
            // Pinned corner spacer (hours column width)
            const SizedBox(width: timeColWidth, height: headerHeight),
            for (int i = 0; i < days.length; i++)
              Expanded(
                child: _buildDayHeader(
                  context: context,
                  colorScheme: colorScheme,
                  textTheme: textTheme,
                  dayData: days[i],
                  dayIndex: i,
                  weekdayName: weekdays[days[i].date.weekday - 1],
                  height: headerHeight,
                ),
              ),
          ],
        ),

        const SizedBox(height: spacerHeight),

        // 2. Body: Vertical Scroll View containing Pinned Hours Column + 7 Expanded Day Columns
        SizedBox(
          height: bodyHeight,
          child: SingleChildScrollView(
            key: const Key('week_view_vertical_scroll'),
            controller: _weekVerticalController,
            scrollDirection: Axis.vertical,
            physics: const BouncingScrollPhysics(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pinned Time Column (Y-axis 00:00 to 23:00)
                SizedBox(
                  width: timeColWidth,
                  child: Column(
                    children: [
                      for (int hour = 0; hour < 24; hour++)
                        SizedBox(
                          height: hourHeight,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${hour.toString().padLeft(2, '0')}:00',
                              style: textTheme.labelSmall?.copyWith(
                                fontSize: 9,
                                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // All 7 Day Grid Columns (each Expanded across remaining screen width)
                for (int dayIdx = 0; dayIdx < days.length; dayIdx++)
                  Expanded(
                    child: Column(
                      children: [
                        for (int hour = 0; hour < 24; hour++)
                          _buildHourGridCell(
                            context: context,
                            colorScheme: colorScheme,
                            textTheme: textTheme,
                            dayData: days[dayIdx],
                            dayIndex: dayIdx,
                            hour: hour,
                            height: hourHeight,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayHeader({
    required BuildContext context,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    required HeatmapDayHourlyData dayData,
    required int dayIndex,
    required String weekdayName,
    required double height,
  }) {
    final rawDayLevel = HeatmapCalculator.getIntensityLevel(dayData.totalCount);
    final dayLevel = resolveShuffledHeatmapLevel(
      cellIndex: dayIndex,
      actualLevel: rawDayLevel,
      totalCells: 7,
      progress: widget.animationProgress,
      seed: _displayedDate.day + 11,
    );
    final cellBgColor = _getCellBackgroundColor(colorScheme, dayLevel);
    final cellTextColor = _getCellTextColor(colorScheme, dayLevel);

    return InkWell(
      key: Key('activity_hub_week_day_$dayIndex'),
      onTap: () => widget.onDayOrHourTapped?.call(dayData.date, null),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: cellBgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: dayLevel > 0
                ? colorScheme.primary.withValues(alpha: 0.3)
                : colorScheme.outlineVariant.withValues(alpha: 0.2),
            width: 0.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              weekdayName,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: dayData.isToday ? FontWeight.bold : FontWeight.w600,
                fontSize: 10,
                color: dayLevel >= 3
                    ? cellTextColor.withValues(alpha: 0.85)
                    : (dayData.isToday ? colorScheme.primary : colorScheme.onSurfaceVariant),
              ),
            ),
            Text(
              '${dayData.date.day}',
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                color: cellTextColor,
              ),
            ),
            if (dayData.isToday)
              Container(
                key: const Key('week_header_today_dot'),
                width: 3.5,
                height: 3.5,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dayLevel >= 3 ? cellTextColor : colorScheme.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourGridCell({
    required BuildContext context,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    required HeatmapDayHourlyData dayData,
    required int dayIndex,
    required int hour,
    required double height,
  }) {
    final count = dayData.hourlyCounts[hour];
    final rawLevel = dayData.hourlyLevels[hour];
    final level = resolveShuffledHeatmapLevel(
      cellIndex: dayIndex * 24 + hour,
      actualLevel: rawLevel,
      totalCells: 7 * 24,
      progress: widget.animationProgress,
      seed: _displayedDate.day + _displayedDate.month * 31,
    );
    final bgColor = _getCellBackgroundColor(colorScheme, level);
    final now = widget.todayOverride ?? DateTime.now();
    final isCurrentDayHour = dayData.isToday && hour == now.hour;

    return InkWell(
      key: Key('hourly_block_${dayIndex}_$hour'),
      onTap: () => widget.onDayOrHourTapped?.call(dayData.date, hour),
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 0.5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(4),
          border: isCurrentDayHour
              ? Border.all(
                  color: level >= 3 ? colorScheme.onPrimary : colorScheme.primary,
                  width: 1.5,
                )
              : Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.2),
                  width: 0.5,
                ),
        ),
        child: count > 0
            ? Center(
                child: Text(
                  '$count',
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _getCellTextColor(colorScheme, level),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
