import 'package:flutter/material.dart';

import '../../blocs/goals/goals_state.dart';
import '../../database/database.dart';
import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_evaluator.dart';
import '../../utils/goal_period_calculator.dart';

/// Card widget displayed on the Home screen to track live progress of an individual pinned goal.
class HomeGoalCard extends StatelessWidget {
  final Goal goal;
  final Template template;
  final GoalsState goalsState;
  final List<Log> logs;
  final VoidCallback? onTap;
  final VoidCallback? onOpenStatusHistory;
  final DateTime? nowOverride;

  const HomeGoalCard({
    super.key,
    required this.goal,
    required this.template,
    required this.goalsState,
    required this.logs,
    this.onTap,
    this.onOpenStatusHistory,
    this.nowOverride,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    final isRecurring = goal.goalType == 'recurring';
    final isPaused = goal.status == 'paused';
    final isArchived = goal.status == 'archived';
    final activeVersion = goalsState.getActiveVersion(goal.id);

    final catColor = template.colorSeed != null
        ? Color(template.colorSeed!)
        : colorScheme.primary;

    double overallProgress = 0.0;
    String statusLabel = 'In Progress';
    Color statusColor = colorScheme.secondary;
    List<GoalMetricEvaluation> metricEvals = [];

    if (isArchived) {
      statusLabel = 'Archived';
      statusColor = colorScheme.outline;
    } else if (isPaused) {
      statusLabel = 'Paused';
      statusColor = colorScheme.outline;
    } else if (isRecurring) {
      final freq = GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
      final sod = GoalPeriodCalculator.resolveStartOfDay(goalCustomStartOfDay: goal.customStartOfDay);
      final fdow = GoalPeriodCalculator.resolveFirstDayOfWeek(goalCustomStartOfWeek: goal.customStartOfWeek);
      final som = GoalPeriodCalculator.resolveStartOfMonthDay(goalCustomStartOfMonth: goal.customStartOfMonth);
      final soy = GoalPeriodCalculator.resolveStartOfYearMonth(goalCustomStartOfYear: goal.customStartOfYear);

      final currentWindow = GoalPeriodCalculator.computeWindowForDate(
        frequency: freq,
        targetDate: nowOverride ?? DateTime.now(),
        startOfDay: sod,
        firstDayOfWeek: fdow,
        startOfMonthDay: som,
        startOfYearMonth: soy,
      );

      final filterResult = GoalEvaluator.filterLogsForGoal(
        allLogs: logs,
        goal: goal,
        windowStart: currentWindow.start,
        windowEnd: currentWindow.end,
      );

      final eval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: currentWindow,
        logsInWindow: filterResult.filteredLogs,
        activeVersion: activeVersion,
        excludedChildLogCount: filterResult.excludedChildLogCount,
        fieldLabels: GoalEvaluator.extractFieldLabels(template),
      );

      overallProgress = eval.progress;
      statusLabel = eval.status.label;
      metricEvals = eval.metricEvaluations;

      switch (eval.status) {
        case PeriodEvaluationStatus.met:
          statusColor = colorScheme.primary;
          break;
        case PeriodEvaluationStatus.missed:
          statusColor = colorScheme.error;
          break;
        case PeriodEvaluationStatus.inProgress:
          statusColor = colorScheme.secondary;
          break;
        case PeriodEvaluationStatus.paused:
        case PeriodEvaluationStatus.noData:
          statusColor = colorScheme.outline;
          break;
      }
    } else {
      // Milestone
      if (activeVersion != null) {
        final eval = GoalEvaluator.evaluateMilestone(
          goal: goal,
          activeVersion: activeVersion,
          logs: logs,
          fieldLabels: GoalEvaluator.extractFieldLabels(template),
        );
        overallProgress = (eval.progressPercentage / 100.0).clamp(0.0, 1.0);
        metricEvals = eval.metricEvaluations;

        if (eval.isCompleted) {
          statusLabel = 'Achieved';
          statusColor = colorScheme.primary;
        } else if (eval.isPastDeadline) {
          statusLabel = 'Past Deadline';
          statusColor = colorScheme.error;
        } else {
          statusLabel = '${eval.daysRemaining}d left';
          statusColor = colorScheme.secondary;
        }
      } else {
        statusLabel = 'No Version';
        statusColor = colorScheme.outline;
      }
    }

    final rawFreq = goal.frequency;
    final freqStr = isRecurring
        ? (rawFreq != null && rawFreq.isNotEmpty
            ? (rawFreq[0].toUpperCase() + rawFreq.substring(1))
            : 'Recurring')
        : 'Milestone';

    return Container(
      key: Key('home_goal_card_${goal.id}'),
      decoration: BoxDecoration(
        color: catColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        border: Border.all(
          color: catColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(styles.radiusMedium),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Row: Category Badge + Frequency Badge + Status Badge + Arrow Icon
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Category badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                        border: Border.all(color: catColor.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (template.icon != null) ...[
                            Text(template.icon!, style: const TextStyle(fontSize: 12)),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            template.name,
                            style: textTheme.labelSmall?.copyWith(
                              color: catColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Frequency badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                      ),
                      child: Text(
                        freqStr,
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),

                    if (onOpenStatusHistory != null) ...[
                      IconButton(
                        key: const Key('home_goal_card_status_history_btn'),
                        icon: const Icon(Icons.history_rounded, size: 20),
                        tooltip: 'Current Period History',
                        visualDensity: VisualDensity.compact,
                        onPressed: onOpenStatusHistory,
                      ),
                      const SizedBox(width: 4),
                    ],

                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        statusLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Title Row with optional status count badges on the same line
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        goal.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (metricEvals.length > 1) ...[
                      const SizedBox(width: 8),
                      Builder(
                        builder: (context) {
                          final inProgressCount = metricEvals
                              .where((m) => m.status == PeriodEvaluationStatus.inProgress)
                              .length;
                          final metCount = metricEvals
                              .where((m) => m.status == PeriodEvaluationStatus.met)
                              .length;
                          final missedCount = metricEvals
                              .where((m) => m.status == PeriodEvaluationStatus.missed)
                              .length;

                          return Flexible(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (inProgressCount > 0) ...[
                                      _buildCountBadge(
                                        count: inProgressCount,
                                        label: 'In Progress',
                                        color: catColor,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    if (metCount > 0) ...[
                                      _buildCountBadge(
                                        count: metCount,
                                        label: 'Met',
                                        color: colorScheme.primary,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    if (missedCount > 0)
                                      _buildCountBadge(
                                        count: missedCount,
                                        label: 'Missed',
                                        color: colorScheme.error,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),

                // Metrics Breakdown List (same compact UI as in goal status history view)
                if (metricEvals.isEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isPaused
                            ? 'Goal is paused'
                            : (isArchived ? 'Goal is archived' : 'No evaluation data'),
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${(overallProgress * 100).toInt()}%',
                        style: TextStyle(
                          color: isPaused || isArchived ? colorScheme.outlineVariant : statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: overallProgress.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isPaused || isArchived ? colorScheme.outlineVariant : statusColor,
                      ),
                    ),
                  ),
                ] else ...[
                  for (int i = 0; i < metricEvals.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _buildMetricPeriodRow(
                      context,
                      metricEvals[i],
                      isPaused || isArchived
                          ? colorScheme.outlineVariant
                          : _resolveMetricStatusColor(metricEvals[i], catColor, colorScheme),
                      index: metricEvals.length > 1 ? i : null,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricPeriodRow(
    BuildContext context,
    GoalMetricEvaluation mEval,
    Color metricStatusColor, {
    int? index,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final metric = mEval.metric;
    final target = mEval.target;

    final progressClamp = mEval.progress.clamp(0.0, 1.0);
    final percentStr = '${(mEval.progress * 100).toInt()}%';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (index != null) ...[
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '#${index + 1}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      metric.name,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    metric.formatValue(
                      mEval.evaluatedValue,
                      target: target.targetValue,
                      minTarget: target.minTarget,
                      maxTarget: target.maxTarget,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    percentStr,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: metricStatusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progressClamp,
                  minHeight: 4,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(metricStatusColor),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _resolveMetricStatusColor(
    GoalMetricEvaluation mEval,
    Color catColor,
    ColorScheme colorScheme,
  ) {
    switch (mEval.status) {
      case PeriodEvaluationStatus.met:
        return colorScheme.primary;
      case PeriodEvaluationStatus.missed:
        return colorScheme.error;
      case PeriodEvaluationStatus.inProgress:
        return catColor;
      case PeriodEvaluationStatus.paused:
      case PeriodEvaluationStatus.noData:
        return colorScheme.outline;
    }
  }

  Widget _buildCountBadge({
    required int count,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        '$count $label',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
