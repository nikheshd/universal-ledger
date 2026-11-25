import 'package:flutter/material.dart';

import '../../database/database.dart';
import '../../models/app_preferences.dart';
import '../../theme/app_theme.dart';
import '../../utils/heatmap_calculator.dart';
import '../../widgets/bootup_animations.dart';

/// A GitHub-style monthly activity heatmap widget.
///
/// Displays daily log volume grading from level 0 (empty) through level 4 (high activity),
/// supports month navigation (`< Prev`, `Next >`, `Today`), respects first-day-of-week
/// settings, and allows day cell inspection.
class MonthlyHeatmapWidget extends StatelessWidget {
  final int year;
  final int month;
  final List<Log> logs;
  final String? selectedTemplateId;
  final FirstDayOfWeek firstDayOfWeek;
  final ValueChanged<DateTime>? onMonthChanged;
  final ValueChanged<DateTime>? onDayTapped;
  final DateTime? todayOverride;
  final double animationProgress;

  const MonthlyHeatmapWidget({
    super.key,
    required this.year,
    required this.month,
    required this.logs,
    this.selectedTemplateId,
    this.firstDayOfWeek = FirstDayOfWeek.monday,
    this.onMonthChanged,
    this.onDayTapped,
    this.todayOverride,
    this.animationProgress = 1.0,
  });

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    final now = todayOverride ?? DateTime.now();
    final isCurrentMonth = (now.year == year && now.month == month);

    final matrix = HeatmapCalculator.buildMonthMatrix(
      logs: logs,
      year: year,
      month: month,
      templateId: selectedTemplateId,
      firstDayOfWeek: firstDayOfWeek,
      todayOverride: now,
    );

    final totalMonthLogs = HeatmapCalculator.calculateTotalLogsInMonth(
      logs: logs,
      year: year,
      month: month,
      templateId: selectedTemplateId,
    );

    final activeDays = HeatmapCalculator.calculateActiveDaysInMonth(
      logs: logs,
      year: year,
      month: month,
      templateId: selectedTemplateId,
    );

    final safeMonth = ((month - 1) % 12 + 12) % 12;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Month Navigation Header
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${_monthNames[safeMonth]} $year',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(styles.radiusSmall),
                        ),
                        child: Text(
                          '$totalMonthLogs ${totalMonthLogs == 1 ? 'log' : 'logs'}',
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isCurrentMonth)
                  Padding(
                    padding: const EdgeInsets.only(right: 4.0),
                    child: TextButton(
                      key: const Key('heatmap_today_button'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () {
                        onMonthChanged?.call(DateTime(now.year, now.month, 1));
                      },
                      child: const Text('Today'),
                    ),
                  ),
                IconButton(
                  key: const Key('heatmap_prev_month_button'),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Previous month',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    final prev = DateTime(year, month - 1, 1);
                    onMonthChanged?.call(prev);
                  },
                ),
                IconButton(
                  key: const Key('heatmap_next_month_button'),
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Next month',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    final next = DateTime(year, month + 1, 1);
                    onMonthChanged?.call(next);
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 2. Weekday Header Row
            _buildWeekdayHeader(context, colorScheme, textTheme),

            const SizedBox(height: 6),

            // 3. Heatmap Grid
            _buildCalendarGrid(context, colorScheme, textTheme, matrix),

            const SizedBox(height: 12),

            // 4. Footer Summary & Intensity Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '$activeDays active ${activeDays == 1 ? 'day' : 'days'} this month',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 8),
                _buildLegend(context, colorScheme, textTheme),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekdayHeader(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    final List<String> weekdays = firstDayOfWeek == FirstDayOfWeek.monday
        ? ['M', 'T', 'W', 'T', 'F', 'S', 'S']
        : ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return Row(
      children: weekdays.map((label) {
        return Expanded(
          child: Center(
            child: Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCalendarGrid(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    List<HeatmapDayCell?> matrix,
  ) {
    final rows = <Widget>[];
    final totalCells = matrix.length;
    for (int i = 0; i < matrix.length; i += 7) {
      final week = matrix.sublist(i, i + 7);
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.0),
          child: Row(
            children: List.generate(week.length, (j) {
              final cell = week[j];
              return Expanded(
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: Padding(
                    padding: const EdgeInsets.all(2.0),
                    child: cell == null
                        ? const SizedBox.shrink()
                        : _buildDayCell(
                            context,
                            colorScheme,
                            textTheme,
                            cell,
                            cellIndex: i + j,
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

    return Column(children: rows);
  }

  Widget _buildDayCell(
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
      progress: animationProgress,
      seed: month * 31 + year,
    );
    final cellColor = _getCellBackgroundColor(colorScheme, displayLevel);
    final textColor = _getCellTextColor(colorScheme, displayLevel);
    final todayBorderColor = _getTodayBorderColor(colorScheme, displayLevel);

    return InkWell(
      key: Key('heatmap_day_${cell.day}'),
      borderRadius: BorderRadius.circular(6),
      onTap: () => onDayTapped?.call(cell.date),
      child: Container(
        decoration: BoxDecoration(
          color: cellColor,
          borderRadius: BorderRadius.circular(6),
          border: cell.isToday
              ? Border.all(color: todayBorderColor, width: 2.0)
              : Border.all(color: Colors.transparent),
        ),
        child: Center(
          child: Text(
            '${cell.day}',
            style: textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: cell.isToday || displayLevel > 1 ? FontWeight.bold : FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }

  Color _getTodayBorderColor(ColorScheme colorScheme, int level) {
    return switch (level) {
      0 || 1 => colorScheme.primary,
      2 => colorScheme.onPrimaryContainer,
      3 || 4 => colorScheme.onPrimary,
      _ => colorScheme.primary,
    };
  }

  Color _getCellBackgroundColor(ColorScheme colorScheme, int level) {
    return switch (level) {
      0 => colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      1 => colorScheme.primary.withValues(alpha: 0.25),
      2 => colorScheme.primary.withValues(alpha: 0.50),
      3 => colorScheme.primary.withValues(alpha: 0.75),
      4 => colorScheme.primary,
      _ => colorScheme.surfaceContainerHighest,
    };
  }

  Color _getCellTextColor(ColorScheme colorScheme, int level) {
    if (level >= 3) {
      return colorScheme.onPrimary;
    }
    return colorScheme.onSurface;
  }

  Widget _buildLegend(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Less',
          style: textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontSize: 10,
          ),
        ),
        const SizedBox(width: 4),
        for (int lvl = 0; lvl <= 4; lvl++) ...[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: _getCellBackgroundColor(colorScheme, lvl),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (lvl < 4) const SizedBox(width: 2),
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
    );
  }
}
