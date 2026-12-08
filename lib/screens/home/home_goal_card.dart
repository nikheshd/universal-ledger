import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/goals/goals_state.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../database/database.dart';
import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/duration_utils.dart';
import '../../utils/goal_evaluator.dart';
import '../../utils/goal_period_calculator.dart';
import '../../widgets/bootup_animations.dart';
import '../../widgets/goal_charts/goal_chart_shared.dart';
import '../../widgets/goal_charts/segmented_count_progress.dart';
import '../../widgets/paced_progress_bar.dart';

/// Card widget displayed on the Home screen to track live progress of an individual pinned goal.
class HomeGoalCard extends StatelessWidget {
  final Goal goal;
  final Template template;
  final GoalsState goalsState;
  final List<Log> logs;
  final VoidCallback? onTap;
  final VoidCallback? onOpenGoalDetail;
  final VoidCallback? onOpenStatusHistory;
  final VoidCallback? onTogglePin;
  final VoidCallback? onCycleView;
  final bool isPinned;
  final bool hideProgressBar;
  final bool isHalfWidth;
  final DateTime? nowOverride;
  final double? animationProgress;
  final int bootupEpoch;
  final BootupAnimationCoordinator? bootupCoordinator;
  final ScrollController? scrollController;
  final bool bootupAnimationsEnabled;
  final bool bootupDataReady;

  const HomeGoalCard({
    super.key,
    required this.goal,
    required this.template,
    required this.goalsState,
    required this.logs,
    this.onTap,
    this.onOpenGoalDetail,
    this.onOpenStatusHistory,
    this.onTogglePin,
    this.onCycleView,
    this.isPinned = false,
    this.hideProgressBar = false,
    this.isHalfWidth = false,
    this.nowOverride,
    this.animationProgress,
    this.bootupEpoch = 0,
    this.bootupCoordinator,
    this.scrollController,
    this.bootupAnimationsEnabled = true,
    this.bootupDataReady = true,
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
    double? periodPace; // Pace tick position [0.0..1.0] for period progress marker
    GoalPeriodWindow? activeWindow;
    int activeFirstDayOfWeek = DateTime.monday;
    String? timeLeftStr;
    double? milestoneBaselineStart;
    double? milestoneTargetVal;

    final now = nowOverride ?? DateTime.now();

    if (isArchived) {
      statusLabel = 'Archived';
      statusColor = colorScheme.outline;
    } else if (isPaused) {
      statusLabel = 'Paused';
      statusColor = colorScheme.outline;
    } else if (isRecurring) {
      PreferencesState? prefs;
      try {
        prefs = context.watch<PreferencesBloc>().state;
      } catch (_) {}
      final freq = GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
      final bounds = GoalPeriodCalculator.resolveBoundaries(goal, prefs: prefs);
      final sod = bounds.startOfDay;
      final fdow = bounds.firstDayOfWeek;
      final som = bounds.startOfMonthDay;
      final soy = bounds.startOfYearMonth;

      final currentWindow = GoalPeriodCalculator.computeWindowForDate(
        frequency: freq,
        targetDate: now,
        startOfDay: sod,
        firstDayOfWeek: fdow,
        startOfMonthDay: som,
        startOfYearMonth: soy,
      );
      activeWindow = currentWindow;
      activeFirstDayOfWeek = fdow;

      // Compute period pace across all recurring goals (including daily) so UI matches goal history cards.
      periodPace = GoalPeriodCalculator.computePeriodPace(
        goal: goal,
        period: currentWindow,
        nowOverride: now,
        endOfDayTime: prefs?.endOfDayTime,
      );

      if (freq != GoalFrequency.daily) {
        timeLeftStr = GoalMetricDefinition.formatTimeLeft(
          goal: goal,
          period: currentWindow,
          nowOverride: now,
          endOfDayTime: prefs?.endOfDayTime,
        );
      }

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
        referenceNow: now,
      );

      overallProgress = eval.progress;
      metricEvals = eval.metricEvaluations;

      // Status pill determination
      if (eval.status == PeriodEvaluationStatus.exceeded) {
        statusLabel = 'Exceeded';
        statusColor = colorScheme.error;
      } else if (eval.status == PeriodEvaluationStatus.met) {
        statusLabel = 'Met';
        statusColor = colorScheme.primary;
      } else if (eval.status == PeriodEvaluationStatus.missed) {
        statusLabel = 'Missed';
        statusColor = colorScheme.error;
      } else {
        // In Progress: replace with time left for multi-day periods; keep 'In Progress' for daily
        statusLabel = (timeLeftStr != null && timeLeftStr.isNotEmpty) ? timeLeftStr : 'In Progress';
        statusColor = colorScheme.secondary;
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

        milestoneBaselineStart = activeVersion.startValue;
        milestoneTargetVal = activeVersion.targetValue;

        // Compute milestone elapsed pace if targetDate is defined
        if (activeVersion.targetDate != null) {
          final milestoneStart = goal.createdAt.isBefore(activeVersion.effectiveFrom)
              ? goal.createdAt
              : activeVersion.effectiveFrom;
          final totalDuration = activeVersion.targetDate!.difference(milestoneStart).inMilliseconds;
          final elapsed = now.difference(milestoneStart).inMilliseconds;
          if (totalDuration > 0) {
            periodPace = (elapsed / totalDuration).clamp(0.0, 1.0);
          }
        }

        timeLeftStr = GoalMetricDefinition.formatTimeLeft(
          goal: goal,
          period: GoalPeriodWindow(
            start: activeVersion.effectiveFrom,
            end: activeVersion.targetDate ?? now,
            label: 'Milestone',
            isCurrent: true,
            isPast: activeVersion.targetDate != null && activeVersion.targetDate!.isBefore(now),
            isFuture: false,
          ),
          nowOverride: now,
        );

        if (eval.isCompleted) {
          statusLabel = 'Achieved';
          statusColor = colorScheme.primary;
        } else if (eval.isPastDeadline) {
          statusLabel = 'Missed';
          statusColor = colorScheme.error;
        } else {
          statusLabel = timeLeftStr.isNotEmpty ? timeLeftStr : 'In Progress';
          statusColor = colorScheme.secondary;
        }
      } else {
        statusLabel = 'No Version';
        statusColor = colorScheme.outline;
      }
    }

    // For multi-metric cards: clean single summary pill in the top-right
    String? multiMetricMetLabel;
    if (metricEvals.length > 1 && !isArchived && !isPaused) {
      final metCount = metricEvals.where((m) => m.status == PeriodEvaluationStatus.met).length;
      final anyExceeded = metricEvals.any((m) => m.status == PeriodEvaluationStatus.exceeded);
      final total = metricEvals.length;

      multiMetricMetLabel = '$metCount/$total Met';
      statusLabel = multiMetricMetLabel;

      if (anyExceeded) {
        statusColor = colorScheme.error;
      } else if (metCount == total) {
        statusColor = colorScheme.primary;
      } else {
        statusColor = colorScheme.secondary;
      }
    }

    final rawFreq = goal.frequency;
    final freqStr = isRecurring
        ? (rawFreq != null && rawFreq.isNotEmpty
            ? (rawFreq[0].toUpperCase() + rawFreq.substring(1))
            : 'Recurring')
        : 'Milestone';

    return GoalDashboardPinOverlay(
      isPinned: isPinned,
      onTogglePin: onTogglePin,
      accentColor: catColor,
      child: Container(
        key: Key('home_goal_card_${goal.id}'),
      width: double.infinity,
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
          onTap: onOpenStatusHistory ?? onTap,
          child: Padding(
            padding: EdgeInsets.all(isHalfWidth ? 10.0 : 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Row: Category Badge + Frequency Badge (Left) and Status Badge (Right)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isHalfWidth ? 6 : 8,
                                vertical: 4,
                              ),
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
                                  Flexible(
                                    child: Text(
                                      template.name,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: catColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (!isHalfWidth) ...[
                            const SizedBox(width: 6),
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
                          ],
                        ],
                      ),
                    ),
                    SizedBox(width: isHalfWidth ? 4 : 8),

                    // Status / Met / Time left Pills (Aligned flush top-right)
                    Flexible(
                      flex: 0,
                      child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isHalfWidth &&
                            timeLeftStr != null &&
                            timeLeftStr.isNotEmpty &&
                            statusLabel != timeLeftStr) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              timeLeftStr,
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isHalfWidth ? 6 : 8,
                              vertical: 3,
                            ),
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
                                fontSize: isHalfWidth ? 10 : 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (onCycleView != null && !isHalfWidth) ...[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: 'Switch view',
                            child: InkWell(
                              onTap: onCycleView,
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Title Row (Clicking title opens Goal Detail)
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    key: Key('home_goal_card_title_${goal.id}'),
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                    onTap: onOpenGoalDetail ?? onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2.0),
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
                  ),
                ),
                const SizedBox(height: 10),

                // Metrics Breakdown List
                if (metricEvals.isEmpty) ...[
                  _buildPerBarAnimator(
                    sectionId: '${goal.id}_fallback',
                    builder: (context, barProgress) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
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
                              '${(overallProgress * 100 * barProgress).toInt()}%',
                              style: TextStyle(
                                color: isPaused || isArchived ? colorScheme.outlineVariant : statusColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        if (!hideProgressBar) ...[
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (overallProgress * barProgress).clamp(0.0, 1.0),
                              minHeight: 4,
                              backgroundColor: colorScheme.surfaceContainerHighest,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isPaused || isArchived ? colorScheme.outlineVariant : statusColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else ...[
                  for (int i = 0; i < metricEvals.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _buildPerBarAnimator(
                      sectionId: '${goal.id}_metric_${metricEvals[i].metric.id}',
                      builder: (context, barProgress) => _buildMetricPeriodRow(
                        context,
                        metricEvals[i],
                        isPaused || isArchived
                            ? colorScheme.outlineVariant
                            : _resolveMetricStatusColor(metricEvals[i], catColor, colorScheme),
                        barProgress: barProgress,
                        pace: periodPace,
                        categoryColor: catColor,
                        currentWindow: activeWindow,
                        firstDayOfWeek: activeFirstDayOfWeek,
                        isSingleMetric: metricEvals.length == 1,
                        milestoneStart: i == 0 ? milestoneBaselineStart : null,
                        milestoneTarget: i == 0 ? milestoneTargetVal : null,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildPerBarAnimator({
    required String sectionId,
    required Widget Function(BuildContext context, double progress) builder,
  }) {
    if (animationProgress != null) {
      return Builder(builder: (ctx) => builder(ctx, animationProgress!));
    }
    return BootupAnimatedCard(
      sectionId: sectionId,
      bootupEpoch: bootupEpoch,
      coordinator: bootupCoordinator,
      scrollController: scrollController,
      enabled: bootupAnimationsEnabled,
      dataReady: bootupDataReady,
      builder: builder,
    );
  }

  Widget _buildMetricPeriodRow(
    BuildContext context,
    GoalMetricEvaluation mEval,
    Color metricStatusColor, {
    double barProgress = 1.0,
    double? pace,
    Color? categoryColor,
    GoalPeriodWindow? currentWindow,
    int firstDayOfWeek = DateTime.monday,
    bool isSingleMetric = true,
    double? milestoneStart,
    double? milestoneTarget,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final metric = mEval.metric;
    final target = mEval.target;

    final progressClamp = (mEval.progress.clamp(0.0, 1.0) * barProgress).clamp(0.0, 1.0);
    final percentVal = (mEval.progress * 100 * barProgress).toInt();

    // Compute actionable delta
    final isDurationMetric = DurationUtils.isDurationFormula(metric.formula, template);
    final deltaStr = GoalMetricDefinition.computeDelta(
      evaluatedValue: mEval.evaluatedValue,
      condition: target.condition ?? metric.targetCondition,
      targetValue: target.targetValue ?? target.minTarget ?? target.maxTarget,
      minTarget: target.minTarget,
      maxTarget: target.maxTarget,
      isDuration: isDurationMetric,
    );

    final suppressRedundantMet = isSingleMetric && deltaStr == 'Met';
    final percentWithDelta = (deltaStr.isNotEmpty && !suppressRedundantMet)
        ? '$percentVal% • $deltaStr'
        : '$percentVal%';

    final hasName = metric.name.trim().isNotEmpty;
    final Widget metricDisplayWidget;
    if (milestoneStart != null) {
      final baseStr = GoalMetricDefinition.formatNumber(milestoneStart, isDuration: isDurationMetric);
      final currStr = GoalMetricDefinition.formatNumber(mEval.evaluatedValue, isDuration: isDurationMetric);
      final tgtStr = GoalMetricDefinition.formatNumber(milestoneTarget ?? target.targetValue, isDuration: isDurationMetric);
      final unit = goal.unitLabel?.trim();
      final unitSuffix = (!isDurationMetric && unit != null && unit.isNotEmpty) ? ' $unit' : '';
      metricDisplayWidget = Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$currStr$unitSuffix',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
                fontSize: 20,
                letterSpacing: -0.4,
              ),
            ),
            TextSpan(
              text: ' / $baseStr → $tgtStr',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    } else {
      final metricDisplayStr = metric.formatValue(
        mEval.evaluatedValue,
        target: target.targetValue,
        minTarget: target.minTarget,
        maxTarget: target.maxTarget,
        isDuration: isDurationMetric,
      );
      final slashIdx = metricDisplayStr.indexOf(' / ');
      final xFontSize = isHalfWidth ? 22.0 : 20.0;
      final yFontSize = isHalfWidth ? 15.0 : 14.0;
      if (slashIdx != -1) {
        final xPart = metricDisplayStr.substring(0, slashIdx);
        final yPart = metricDisplayStr.substring(slashIdx);
        metricDisplayWidget = Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: xPart,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                  fontSize: xFontSize,
                  letterSpacing: -0.4,
                ),
              ),
              TextSpan(
                text: yPart,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                  fontSize: yFontSize,
                ),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      } else {
        metricDisplayWidget = Text(
          metricDisplayStr,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurface,
            fontSize: xFontSize,
            letterSpacing: -0.4,
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isHalfWidth) ...[
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: metricDisplayWidget,
          ),
          const SizedBox(height: 2),
          Text(
            percentWithDelta,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: metricStatusColor,
              fontSize: 12,
            ),
          ),
        ] else
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (hasName) ...[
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
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: metricDisplayWidget,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                percentWithDelta,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: metricStatusColor,
                ),
              ),
            ],
          ),
        if (!hideProgressBar) ...[
          const SizedBox(height: 4),
          if (goal.goalType == 'recurring' &&
              metric.formula.trim().toUpperCase() == 'COUNT' &&
              (target.targetValue ?? target.minTarget ?? target.maxTarget) != null &&
              (target.targetValue ?? target.minTarget ?? target.maxTarget)! >= 1 &&
              (target.targetValue ?? target.minTarget ?? target.maxTarget)! <= 7)
            SegmentedCountProgress(
              goal: goal,
              currentCount: (mEval.evaluatedValue ?? 0).round(),
              targetCount:
                  (target.targetValue ?? target.minTarget ?? target.maxTarget)!.round(),
              currentWindow: currentWindow,
              logsInWindow: logs,
              firstDayOfWeek: firstDayOfWeek,
              accentColor: categoryColor ?? metricStatusColor,
              animationProgress: barProgress,
              nowOverride: nowOverride,
            )
          else
            PacedProgressBar(
              progress: progressClamp,
              pace: pace,
              color: metricStatusColor,
              backgroundColor: colorScheme.surfaceContainerHighest,
            ),
        ],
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
      case PeriodEvaluationStatus.exceeded:
        return colorScheme.error;
      case PeriodEvaluationStatus.inProgress:
        // For atMost goals, if progress > 1.0, show error red
        final cond = mEval.target.condition ?? mEval.metric.targetCondition;
        if (cond == GoalCondition.atMost && mEval.progress > 1.0) {
          return colorScheme.error;
        }
        return catColor;
      case PeriodEvaluationStatus.paused:
      case PeriodEvaluationStatus.noData:
        return colorScheme.outline;
    }
  }
}
