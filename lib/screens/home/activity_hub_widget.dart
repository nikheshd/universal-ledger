import 'package:flutter/material.dart';

import '../../database/database.dart';
import '../../models/app_preferences.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/display_format_helper.dart';
import '../../utils/duration_utils.dart';
import '../../utils/formula_evaluator.dart';
import '../../utils/heatmap_calculator.dart';
import '../../widgets/bootup_animations.dart';
import '../../widgets/streak_fire_widget.dart';

/// Bundled Activity and Calendar Hub widget combining:
/// - Overview metrics (Total logs, Streak) reactive to Week vs Month view
/// - Week vs Month toggle
/// - Monthly 7-column calendar matrix
/// - Weekly 7-day view with 24-hour micro-heatmaps per day
/// - Prominent highlighting for "Today"
/// - Integrated Quick Log & Import buttons
class ActivityHubWidget extends StatefulWidget {
  final List<Log> logs;
  final List<ScheduledLog>? scheduledLogs;
  final List<Template> templates;
  final Map<String, Template> templateMap;
  final String? selectedTemplateId;
  final FirstDayOfWeek firstDayOfWeek;
  final DateTime? todayOverride;
  final double animationProgress;
  final void Function(DateTime date, int? hour)? onDayOrHourTapped;
  final VoidCallback? onQuickLog;
  final VoidCallback? onImport;
  final VoidCallback? onOpenInLogs;

  const ActivityHubWidget({
    super.key,
    required this.logs,
    this.scheduledLogs,
    required this.templates,
    required this.templateMap,
    this.selectedTemplateId,
    this.firstDayOfWeek = FirstDayOfWeek.monday,
    this.todayOverride,
    this.animationProgress = 1.0,
    this.onDayOrHourTapped,
    this.onQuickLog,
    this.onImport,
    this.onOpenInLogs,
  });

  @override
  State<ActivityHubWidget> createState() => _ActivityHubWidgetState();
}

class _ActivityHubWidgetState extends State<ActivityHubWidget> {
  HeatmapViewMode _viewMode = HeatmapViewMode.month;
  late DateTime _displayedDate;

  @override
  void initState() {
    super.initState();
    final now = widget.todayOverride ?? DateTime.now();
    _displayedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void didUpdateWidget(ActivityHubWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.todayOverride != oldWidget.todayOverride && widget.todayOverride != null) {
      _displayedDate = DateTime(
        widget.todayOverride!.year,
        widget.todayOverride!.month,
        widget.todayOverride!.day,
      );
    }
  }

  void _previousPeriod() {
    setState(() {
      if (_viewMode == HeatmapViewMode.month) {
        _displayedDate = DateTime(_displayedDate.year, _displayedDate.month - 1, 1);
      } else {
        _displayedDate = _displayedDate.subtract(const Duration(days: 7));
      }
    });
  }

  void _nextPeriod() {
    setState(() {
      if (_viewMode == HeatmapViewMode.month) {
        _displayedDate = DateTime(_displayedDate.year, _displayedDate.month + 1, 1);
      } else {
        _displayedDate = _displayedDate.add(const Duration(days: 7));
      }
    });
  }

  void _jumpToToday() {
    final now = widget.todayOverride ?? DateTime.now();
    setState(() {
      _displayedDate = DateTime(now.year, now.month, now.day);
    });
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
      case 0:
        return colorScheme.surfaceContainerHighest.withValues(alpha: 0.35);
      case 1:
        return colorScheme.primary.withValues(alpha: 0.25);
      case 2:
        return colorScheme.primary.withValues(alpha: 0.50);
      case 3:
        return colorScheme.primary.withValues(alpha: 0.75);
      case 4:
      default:
        return colorScheme.primary;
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
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final now = widget.todayOverride ?? DateTime.now();

    // 1. Streak calculation (reactive to Week vs Month view)
    final streak = _viewMode == HeatmapViewMode.week
        ? HeatmapCalculator.calculateWeeklyStreak(
            logs: widget.logs,
            scheduledLogs: widget.scheduledLogs,
            referenceDate: now,
            templateId: widget.selectedTemplateId,
            firstDayOfWeek: widget.firstDayOfWeek,
          )
        : HeatmapCalculator.calculateMonthlyStreak(
            logs: widget.logs,
            scheduledLogs: widget.scheduledLogs,
            referenceDate: now,
            templateId: widget.selectedTemplateId,
          );
    final streakLabel = _viewMode == HeatmapViewMode.week
        ? 'Streak (weeks)'
        : 'Streak (months)';

    // 2. Total logs calculation (Week vs Month)
    final int totalLogs;
    final String totalLogsLabel;
    if (_viewMode == HeatmapViewMode.week) {
      totalLogs = HeatmapCalculator.calculateTotalLogsInWeek(
        logs: widget.logs,
        scheduledLogs: widget.scheduledLogs,
        referenceDate: _displayedDate,
        templateId: widget.selectedTemplateId,
        firstDayOfWeek: widget.firstDayOfWeek,
      );
      final isCurrentWeek = HeatmapCalculator.getStartOfWeek(
            referenceDate: _displayedDate,
            firstDayOfWeek: widget.firstDayOfWeek,
          ) ==
          HeatmapCalculator.getStartOfWeek(
            referenceDate: now,
            firstDayOfWeek: widget.firstDayOfWeek,
          );
      totalLogsLabel = isCurrentWeek ? 'This Week' : 'Week Total';
    } else {
      totalLogs = HeatmapCalculator.calculateTotalLogsInMonth(
        logs: widget.logs,
        scheduledLogs: widget.scheduledLogs,
        year: _displayedDate.year,
        month: _displayedDate.month,
        templateId: widget.selectedTemplateId,
      );
      final isCurrentMonth = _displayedDate.year == now.year && _displayedDate.month == now.month;
      totalLogsLabel = isCurrentMonth ? 'This Month' : 'Month Total';
    }

    final selectedTemplate = widget.selectedTemplateId != null
        ? widget.templateMap[widget.selectedTemplateId]
        : null;

    String? categoryValueFormatted;
    if (selectedTemplate != null &&
        selectedTemplate.numeric1Label != null &&
        selectedTemplate.numeric1Label!.trim().isNotEmpty) {
      final sum = HeatmapCalculator.calculateNumeric1Sum(
        logs: widget.logs,
        year: _displayedDate.year,
        month: _displayedDate.month,
        templateId: selectedTemplate.id,
      );
      final durationMap = FormulaEvaluator.parseDurationNumericsFromConfig(
        selectedTemplate.fieldsConfigJson,
      );
      if (durationMap[1] == true) {
        categoryValueFormatted = DurationUtils.formatAggregatedMinutes(sum);
      } else {
        final numStr = DisplayFormatHelper.formatNumber(sum);
        final unit = selectedTemplate.unit1Label;
        categoryValueFormatted = (unit != null && unit.isNotEmpty) ? '$numStr $unit' : numStr;
      }
    }

    final topTags = selectedTemplate != null
        ? HeatmapCalculator.getTopTags(
            logs: widget.logs,
            templateId: selectedTemplate.id,
            limit: 3,
          )
        : null;

    final weekStart = HeatmapCalculator.getStartOfWeek(
      referenceDate: _displayedDate,
      firstDayOfWeek: widget.firstDayOfWeek,
    );

    final categoryAccent = selectedTemplate?.colorSeed != null
        ? Color(selectedTemplate!.colorSeed!)
        : null;

    return Card(
      key: const Key('home_activity_hub_card'),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar: Title & Week/Month View Toggle
            Row(
              children: [
                Icon(
                  Icons.insights_rounded,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedTemplate != null
                        ? '${selectedTemplate.name} Activity'
                        : 'Overview',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                // Compact Segmented Mode Selector [Week | Month]
                SegmentedButton<HeatmapViewMode>(
                  key: const Key('activity_hub_mode_toggle'),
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

            const SizedBox(height: 14),

            // Simplified Overview Metrics (Total Logs + Streak + Optional Category Value)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(styles.radiusMedium),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              totalLogsLabel,
                              key: const Key('activity_hub_total_logs_label'),
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            OdometerCountText(
                              target: totalLogs,
                              progress: widget.animationProgress,
                              textKey: const Key('activity_hub_total_logs_value'),
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 36,
                        width: 1,
                        color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              streakLabel,
                              key: const Key('activity_hub_streak_label'),
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                key: const Key('activity_hub_streak_value'),
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (streak > 0) ...[
                                    StreakFireWidget(
                                      streak: (streak * widget.animationProgress)
                                          .round()
                                          .clamp(0, streak),
                                      bootupProgress: widget.animationProgress,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  OdometerCountText(
                                    target: streak,
                                    progress: widget.animationProgress,
                                    style: textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (categoryValueFormatted != null) ...[
                        Container(
                          height: 36,
                          width: 1,
                          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                selectedTemplate?.numeric1Label ?? '',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                categoryValueFormatted,
                                style: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (topTags != null && topTags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 1),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.label_outline_rounded, size: 14, color: colorScheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Top tags: ${topTags.map((t) => '${t.key} (${t.value})').take(3).join(', ')}',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Action Buttons: Quick Log & Import side-by-side
            Row(
              children: [
                if (widget.onImport != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      key: widget.selectedTemplateId != null
                          ? Key('home_category_import_${widget.selectedTemplateId}')
                          : const Key('home_overview_import_button'),
                      icon: Icon(
                        Icons.file_download_outlined,
                        size: 18,
                        color: categoryAccent,
                      ),
                      label: Text(
                        'Import',
                        style: TextStyle(
                          color: categoryAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: BorderSide(
                          color: categoryAccent?.withValues(alpha: 0.8) ?? colorScheme.outline,
                          width: categoryAccent != null ? 1.5 : 1.0,
                        ),
                        backgroundColor: categoryAccent?.withValues(alpha: 0.08),
                      ),
                      onPressed: widget.onImport,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (widget.onQuickLog != null)
                  Expanded(
                    child: FilledButton.icon(
                      key: widget.selectedTemplateId != null
                          ? Key('home_quick_log_${widget.selectedTemplateId}')
                          : const Key('home_quick_log_button'),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(selectedTemplate != null ? 'Log ${selectedTemplate.name}' : 'Quick Log'),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        backgroundColor: categoryAccent,
                        foregroundColor: categoryAccent != null
                            ? (ThemeData.estimateBrightnessForColor(categoryAccent) == Brightness.dark
                                ? (theme.brightness == Brightness.dark ? colorScheme.onSurface : colorScheme.surface)
                                : (theme.brightness == Brightness.dark ? colorScheme.surface : colorScheme.onSurface))
                            : null,
                      ),
                      onPressed: widget.onQuickLog == null
                          ? null
                          : () {
                              AppHaptics.tap();
                              widget.onQuickLog!();
                            },
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 14),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 1),
            const SizedBox(height: 10),

            // Navigation Header (< Date Range >)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  key: _viewMode == HeatmapViewMode.month
                      ? const Key('heatmap_prev_month_button')
                      : const Key('activity_hub_prev_button'),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: _viewMode == HeatmapViewMode.month ? 'Previous month' : 'Previous week',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: _previousPeriod,
                ),
                Flexible(
                  child: GestureDetector(
                    onTap: _jumpToToday,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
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
                        if ((_viewMode == HeatmapViewMode.month &&
                                (_displayedDate.year != now.year || _displayedDate.month != now.month)) ||
                            (_viewMode == HeatmapViewMode.week &&
                                weekStart !=
                                    HeatmapCalculator.getStartOfWeek(
                                      referenceDate: now,
                                      firstDayOfWeek: widget.firstDayOfWeek,
                                    ))) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            key: const Key('heatmap_today_button'),
                            onTap: _jumpToToday,
                            borderRadius: BorderRadius.circular(styles.radiusSmall),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(styles.radiusSmall),
                              ),
                              child: Text(
                                'Today',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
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
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: _nextPeriod,
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Heatmap Content (Month or Week)
            if (_viewMode == HeatmapViewMode.month)
              _buildMonthGrid(context, colorScheme, textTheme, now)
            else
              _buildWeekHourlyView(context, colorScheme, textTheme, now),

            const SizedBox(height: 12),

            // Legend at bottom
            _buildLegend(context, colorScheme, textTheme),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Month Grid & Day Cells with High-Visibility Today Highlighting
  // -------------------------------------------------------------
  Widget _buildMonthGrid(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    DateTime now,
  ) {
    final matrix = HeatmapCalculator.buildMonthMatrix(
      logs: widget.logs,
      scheduledLogs: widget.scheduledLogs,
      year: _displayedDate.year,
      month: _displayedDate.month,
      templateId: widget.selectedTemplateId,
      firstDayOfWeek: widget.firstDayOfWeek,
      todayOverride: now,
    );

    final weekdays = widget.firstDayOfWeek == FirstDayOfWeek.monday
        ? ['M', 'T', 'W', 'T', 'F', 'S', 'S']
        : ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    final rows = <Widget>[];

    // Weekday headers
    rows.add(
      Row(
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
      ),
    );

    rows.add(const SizedBox(height: 6));

    // Calendar grid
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
                        : _buildMonthDayCell(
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
          // Prominent Today Border Highlighting: primary ring with shadow
          border: cell.isToday
              ? Border.all(
                  color: displayLevel >= 3 ? colorScheme.onPrimary : colorScheme.primary,
                  width: 2.2,
                )
              : Border.all(color: Colors.transparent),
          boxShadow: cell.isToday
              ? [
                  BoxShadow(
                    color: colorScheme.primary.withValues(alpha: 0.35),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: Text(
                '${cell.day}',
                style: textTheme.labelSmall?.copyWith(
                  color: textColor,
                  fontWeight: cell.isToday || displayLevel > 1 ? FontWeight.bold : FontWeight.w500,
                  fontSize: 11,
                ),
              ),
            ),
            // Today bottom indicator dot
            if (cell.isToday)
              Positioned(
                bottom: 2,
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: displayLevel >= 3 ? colorScheme.onPrimary : colorScheme.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Weekly View with 24-Hour Micro Heatmap per Day
  // -------------------------------------------------------------
  Widget _buildWeekHourlyView(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    DateTime now,
  ) {
    final days = HeatmapCalculator.buildWeekHourlyMatrix(
      logs: widget.logs,
      scheduledLogs: widget.scheduledLogs,
      referenceDate: _displayedDate,
      templateId: widget.selectedTemplateId,
      firstDayOfWeek: widget.firstDayOfWeek,
      todayOverride: now,
    );

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      children: [
        // Hourly Axis markers (0h, 6h, 12h, 18h, 23h)
        Padding(
          padding: const EdgeInsets.only(left: 48, right: 34, bottom: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0h', style: textTheme.labelSmall?.copyWith(fontSize: 9, color: colorScheme.onSurfaceVariant)),
              Text('6h', style: textTheme.labelSmall?.copyWith(fontSize: 9, color: colorScheme.onSurfaceVariant)),
              Text('12h', style: textTheme.labelSmall?.copyWith(fontSize: 9, color: colorScheme.onSurfaceVariant)),
              Text('18h', style: textTheme.labelSmall?.copyWith(fontSize: 9, color: colorScheme.onSurfaceVariant)),
              Text('23h', style: textTheme.labelSmall?.copyWith(fontSize: 9, color: colorScheme.onSurfaceVariant)),
            ],
          ),
        ),

        // 7 Day rows
        for (int i = 0; i < days.length; i++) ...[
          _buildWeekDayRow(
            context,
            colorScheme,
            textTheme,
            days[i],
            weekdays[days[i].date.weekday - 1],
          ),
          if (i < days.length - 1) const SizedBox(height: 3),
        ],
      ],
    );
  }

  Widget _buildWeekDayRow(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    HeatmapDayHourlyData dayData,
    String dayLabel,
  ) {
    return InkWell(
      key: Key('activity_hub_week_day_${dayData.date.weekday}'),
      borderRadius: BorderRadius.circular(6),
      onTap: () => widget.onDayOrHourTapped?.call(dayData.date, null),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          color: dayData.isToday
              ? colorScheme.primaryContainer.withValues(alpha: 0.22)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: dayData.isToday
              ? Border.all(color: colorScheme.primary.withValues(alpha: 0.5), width: 1.2)
              : null,
        ),
        child: Row(
          children: [
            // Prominent Today indicator bar & Day Label
            SizedBox(
              width: 44,
              child: Row(
                children: [
                  if (dayData.isToday)
                    Container(
                      width: 3,
                      height: 16,
                      margin: const EdgeInsets.only(right: 3),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      '$dayLabel ${dayData.date.day}',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: dayData.isToday ? FontWeight.bold : FontWeight.w600,
                        color: dayData.isToday ? colorScheme.primary : colorScheme.onSurface,
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 4),

            // 24 Hourly Micro-heatmaps (Responsive Flex Layout)
            Expanded(
              child: SizedBox(
                height: 18,
                child: Row(
                  children: List.generate(24, (hour) {
                    final rawLevel = dayData.hourlyLevels[hour];
                    final level = resolveShuffledHeatmapLevel(
                      cellIndex: (dayData.date.weekday - 1) * 24 + hour,
                      actualLevel: rawLevel,
                      totalCells: 7 * 24,
                      progress: widget.animationProgress,
                      seed: _displayedDate.day + _displayedDate.month * 31,
                    );
                    final count = dayData.hourlyCounts[hour];
                    final color = _getCellBackgroundColor(colorScheme, level);

                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => widget.onDayOrHourTapped?.call(dayData.date, hour),
                        child: Container(
                          key: Key('hourly_block_${dayData.date.weekday}_$hour'),
                          margin: const EdgeInsets.symmetric(horizontal: 0.5),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(2),
                            border: dayData.isToday && hour == (widget.todayOverride ?? DateTime.now()).hour
                                ? Border.all(color: colorScheme.primary, width: 1.0)
                                : null,
                          ),
                          child: Tooltip(
                            message: '${hour.toString().padLeft(2, '0')}:00 - $count ${count == 1 ? 'log' : 'logs'}',
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),

            const SizedBox(width: 6),

            // Day Total Count
            SizedBox(
              width: 24,
              child: Text(
                '${dayData.totalCount}',
                textAlign: TextAlign.end,
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: dayData.totalCount > 0 ? FontWeight.bold : FontWeight.normal,
                  color: dayData.totalCount > 0 ? colorScheme.primary : colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Legend
  // -------------------------------------------------------------
  Widget _buildLegend(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          'Less',
          style: textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontSize: 10,
          ),
        ),
        const SizedBox(width: 6),
        for (int lvl = 0; lvl <= 4; lvl++) ...[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: _getCellBackgroundColor(colorScheme, lvl),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (lvl < 4) const SizedBox(width: 3),
        ],
        const SizedBox(width: 6),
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
