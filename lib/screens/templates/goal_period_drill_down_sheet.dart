import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../utils/date_header_helper.dart';
import '../../utils/goal_dashboard_calculator.dart';
import '../../utils/goal_evaluator.dart';
import '../../utils/goal_period_calculator.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/goal_charts/historic_series_chart.dart';
import '../../widgets/goal_charts/milestone_trajectory_chart.dart';
import '../../widgets/goal_charts/pacing_burnup_chart.dart';
import '../../widgets/paced_progress_bar.dart';
import '../logs/logs_screen.dart';

/// Modal bottom sheet displaying detailed periodic evaluations, metric breakdowns,
/// and contributing logs for a goal period.
class GoalPeriodDrillDownSheet extends StatefulWidget {
  final Goal goal;
  final Template template;
  final List<GoalPeriodEvaluation> allEvals;
  final int initialIndex;
  final Color accent;
  final GoalDashboardConfig? dashboardConfig;
  final List<GoalVersion> allVersions;

  const GoalPeriodDrillDownSheet({
    super.key,
    required this.goal,
    required this.template,
    required this.allEvals,
    this.initialIndex = 0,
    required this.accent,
    this.dashboardConfig,
    this.allVersions = const [],
  });

  @override
  State<GoalPeriodDrillDownSheet> createState() => _GoalPeriodDrillDownSheetState();

  /// Opens the drill-down bottom sheet from the Home tab.
  static Future<void> showFromHome({
    required BuildContext context,
    required Goal goal,
    required Template template,
    required List<Log> logs,
    required List<GoalVersion> allVersions,
    GoalVersion? activeVersion,
    Color? accent,
    GoalDashboardConfig? dashboardConfig,
    DateTime? initialPeriodStart,
    DateTime? nowOverride,
  }) async {
    final effectiveAccent = accent ??
        (template.colorSeed != null
            ? Color(template.colorSeed!)
            : Theme.of(context).colorScheme.primary);

    PreferencesState? prefs;
    try {
      prefs = context.read<PreferencesBloc>().state;
    } catch (_) {}

    final evals = computeEvals(
      goal: goal,
      template: template,
      logs: logs,
      allVersions: allVersions,
      activeVersion: activeVersion,
      nowOverride: nowOverride,
      prefs: prefs,
    );

    if (evals.isEmpty) {
      AppNotification.show(context, 'No period history recorded for this goal yet.');
      return;
    }

    int initialIndex = 0;
    if (initialPeriodStart != null) {
      final targetDay = DateTime(
        initialPeriodStart.year,
        initialPeriodStart.month,
        initialPeriodStart.day,
      );
      final foundIdx = evals.indexWhere((e) {
        final d = e.period.start;
        return d.year == targetDay.year &&
            d.month == targetDay.month &&
            d.day == targetDay.day;
      });
      if (foundIdx >= 0) {
        initialIndex = foundIdx;
      }
    }

    await show(
      context: context,
      goal: goal,
      template: template,
      allEvals: evals,
      initialIndex: initialIndex,
      accent: effectiveAccent,
      dashboardConfig: dashboardConfig,
      allVersions: allVersions,
    );
  }

  /// Displays the drill-down modal bottom sheet for a specific initial index.
  static Future<void> show({
    required BuildContext context,
    required Goal goal,
    required Template template,
    required List<GoalPeriodEvaluation> allEvals,
    int initialIndex = 0,
    required Color accent,
    GoalDashboardConfig? dashboardConfig,
    List<GoalVersion> allVersions = const [],
  }) async {
    final colorScheme = Theme.of(context).colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => GoalPeriodDrillDownSheet(
        goal: goal,
        template: template,
        allEvals: allEvals,
        initialIndex: initialIndex,
        accent: accent,
        dashboardConfig: dashboardConfig,
        allVersions: allVersions,
      ),
    );
  }

  /// Computes evaluation windows and evaluates logs for all recurring periods or milestone.
  static List<GoalPeriodEvaluation> computeEvals({
    required Goal goal,
    required Template template,
    required List<Log> logs,
    required List<GoalVersion> allVersions,
    GoalVersion? activeVersion,
    DateTime? nowOverride,
    PreferencesState? prefs,
  }) {
    final effectiveNow = nowOverride ?? DateTime.now();
    final isRecurring = goal.goalType == 'recurring';
    if (!isRecurring) {
      final version = activeVersion ?? (allVersions.isNotEmpty ? allVersions.first : null);
      if (version == null) return const [];

      final eval = GoalEvaluator.evaluateMilestone(
        goal: goal,
        activeVersion: version,
        logs: logs,
        fieldLabels: GoalEvaluator.extractFieldLabels(template),
      );

      final filterResult = GoalEvaluator.filterLogsForGoal(
        allLogs: logs,
        goal: goal,
        windowStart: DateTime.fromMillisecondsSinceEpoch(0),
        windowEnd: effectiveNow.add(const Duration(days: 36500)),
      );

      return [
        GoalPeriodEvaluation(
          period: GoalPeriodWindow(
            start: version.effectiveFrom,
            end: version.targetDate ?? effectiveNow,
            label: 'Milestone',
            isCurrent: true,
            isPast: version.targetDate != null && version.targetDate!.isBefore(effectiveNow),
            isFuture: false,
          ),
          status: eval.isCompleted
              ? PeriodEvaluationStatus.met
              : (eval.isPastDeadline ? PeriodEvaluationStatus.missed : PeriodEvaluationStatus.inProgress),
          progress: (eval.progressPercentage / 100.0).clamp(0.0, 1.0),
          metricBreakdown: const {},
          metricEvaluations: eval.metricEvaluations,
          contributingLogs: filterResult.filteredLogs,
          excludedChildLogCount: filterResult.excludedChildLogCount,
        ),
      ];
    }

    final freq = GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
    final bounds = GoalPeriodCalculator.resolveBoundaries(goal, prefs: prefs);
    final sod = bounds.startOfDay;
    final fdow = bounds.firstDayOfWeek;
    final som = bounds.startOfMonthDay;
    final soy = bounds.startOfYearMonth;

    DateTime earliestStart = goal.createdAt;
    for (final v in allVersions) {
      if (v.effectiveFrom.isBefore(earliestStart)) {
        earliestStart = v.effectiveFrom;
      }
    }

    final windows = GoalPeriodCalculator.computePeriodWindows(
      frequency: freq,
      startDate: earliestStart,
      endDate: effectiveNow,
      referenceNow: effectiveNow,
      startOfDay: sod,
      firstDayOfWeek: fdow,
      startOfMonthDay: som,
      startOfYearMonth: soy,
      maxPeriods: 1000,
    );

    final evals = <GoalPeriodEvaluation>[];
    for (final win in windows) {
      final matchingVersion = allVersions.firstWhere(
        (v) => !v.effectiveFrom.isAfter(win.end) && (v.effectiveTo == null || !v.effectiveTo!.isBefore(win.start)),
        orElse: () => activeVersion ?? (allVersions.isNotEmpty ? allVersions.first : GoalVersion(
          id: 'fallback',
          goalId: goal.id,
          effectiveFrom: goal.createdAt,
          createdAt: goal.createdAt,
          updatedAt: goal.createdAt,
        )),
      );

      final filterResult = GoalEvaluator.filterLogsForGoal(
        allLogs: logs,
        goal: goal,
        windowStart: win.start,
        windowEnd: win.end,
      );

      final eval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: win,
        logsInWindow: filterResult.filteredLogs,
        activeVersion: matchingVersion,
        excludedChildLogCount: filterResult.excludedChildLogCount,
        fieldLabels: GoalEvaluator.extractFieldLabels(template),
        referenceNow: effectiveNow,
      );
      evals.add(eval);
    }
    return evals;
  }

  /// Applies date range and tag filters and navigates to the Logs tab.
  static void viewLogsForPeriod(
    BuildContext context,
    GoalPeriodEvaluation eval,
    Goal goal,
    Template template,
  ) {
    Set<String>? tags;
    final parsedFilters =
        GoalTagFilters.parse(goal.tagFilterMode, goal.tagFiltersJson);
    if (parsedFilters.includeTags.isNotEmpty) {
      final excludeLower =
          parsedFilters.excludeTags.map((e) => e.toLowerCase()).toSet();
      tags = parsedFilters.includeTags
          .where((t) => !excludeLower.contains(t.toLowerCase()))
          .toSet();
    } else if (parsedFilters.excludeTags.isNotEmpty) {
      final excluded =
          parsedFilters.excludeTags.map((e) => e.toLowerCase()).toSet();
      TagsBloc? tagsBloc;
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}
      final allCategoryTags = tagsBloc?.state
              .tagsForTemplate(template.id)
              .where((t) {
                final nameLower = t.name.trim().toLowerCase();
                return nameLower != 'imported' &&
                    nameLower != 'repetitive' &&
                    nameLower != 'automation' &&
                    nameLower != 'no tag' &&
                    nameLower != 'notag';
              })
              .map((t) => t.name)
              .toList() ??
          const <String>[];
      tags = allCategoryTags
          .where((t) => !excluded.contains(t.toLowerCase()))
          .toSet();
    }

    LogsScreen.applyExternalFilter(
      dateRange: DateTimeRange(start: eval.period.start, end: eval.period.end),
      categoryId: template.id,
      selectedTags: tags,
    );

    if (GoRouter.maybeOf(context) != null) {
      context.push('/logs', extra: {
        'templateId': template.id,
      });
    } else {
      final logsBloc = context.read<LogsBloc>();
      final templatesBloc = context.read<TemplatesBloc>();
      TagsBloc? tagsBloc;
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}

      Navigator.of(context).push(
        SlidePageRoute(
          child: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: LogsScreen(
              initialTemplateId: template.id,
            ),
          ),
        ),
      );
    }
  }

  static String _formatDate(DateTime d) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }
}

class _GoalPeriodDrillDownSheetState extends State<GoalPeriodDrillDownSheet> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  Goal get goal => widget.goal;
  Template get template => widget.template;
  List<GoalPeriodEvaluation> get allEvals => widget.allEvals;
  Color get accent => widget.accent;

  static String _formatDate(DateTime d) => GoalPeriodDrillDownSheet._formatDate(d);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Builder(
      builder: (ctx) {
        final eval = allEvals[_currentIndex.clamp(0, allEvals.length - 1)];
        final isMet = eval.status == PeriodEvaluationStatus.met;
        final isInProgress = eval.status == PeriodEvaluationStatus.inProgress;
        final isMulti = eval.metricEvaluations.length > 1;
        final metCount = eval.metricEvaluations.where((m) => m.status == PeriodEvaluationStatus.met).length;
        final totalCount = eval.metricEvaluations.length;

        Color statusColor;
        String statusLabel;
        if (isMulti) {
          statusLabel = '$metCount/$totalCount Met';
          if (metCount == totalCount) {
            statusColor = colorScheme.primary;
          } else if (metCount > 0 || isInProgress) {
            statusColor = accent;
          } else {
            statusColor = colorScheme.error;
          }
        } else {
          statusLabel = eval.status.label;
          if (isMet) {
            statusColor = colorScheme.primary;
          } else if (isInProgress) {
            statusColor = accent;
          } else if (eval.status == PeriodEvaluationStatus.paused) {
            statusColor = colorScheme.onSurfaceVariant;
          } else {
            statusColor = colorScheme.error;
          }
        }

        double? periodPace;
        if (eval.period.isCurrent) {
          PreferencesState? prefs;
          try {
            prefs = context.watch<PreferencesBloc>().state;
          } catch (_) {}
          periodPace = GoalPeriodCalculator.computePeriodPace(
            goal: goal,
            period: eval.period,
            endOfDayTime: prefs?.endOfDayTime,
          );
        }

        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (ctx, scrollController) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: ListView(
                controller: scrollController,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Navigation Row with < and >
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        tooltip: 'Previous Period',
                        onPressed: _currentIndex < allEvals.length - 1
                            ? () => setState(() => _currentIndex++)
                            : null,
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    eval.period.label,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: TextStyle(
                                      color: statusColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatDate(eval.period.start)} – ${_formatDate(eval.period.end)}',
                              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        tooltip: 'Next Period',
                        onPressed: _currentIndex > 0
                            ? () => setState(() => _currentIndex--)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Top Visual: Dashboard Chart (when opened from a chart card) or Compact Metrics Breakdown
                  if (widget.dashboardConfig != null &&
                      widget.dashboardConfig!.variant !=
                          GoalDashboardVariant.currentProgress) ...[
                    _buildDrillDownChart(context, eval, accent),
                  ] else if (eval.metricEvaluations.isNotEmpty) ...[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (int mIdx = 0; mIdx < eval.metricEvaluations.length; mIdx++) ...[
                            if (mIdx > 0) const SizedBox(height: 8),
                            _buildMetricPeriodRow(
                              context,
                              eval.metricEvaluations[mIdx],
                              _resolveMetricColor(eval.metricEvaluations[mIdx], accent, colorScheme),
                              pace: periodPace,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  if (eval.excludedChildLogCount > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${eval.excludedChildLogCount} sub-logs excluded from aggregation to prevent double-counting.',
                            style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Contributing Logs (${eval.contributingLogs.length})',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          GoalPeriodDrillDownSheet.viewLogsForPeriod(context, eval, goal, template);
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 14),
                        label: const Text('Show All Logs'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (eval.contributingLogs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'No contributing logs in this window.',
                          style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    )
                  else
                    Builder(
                      builder: (context) {
                        final Map<String, List<Log>> grouped = {};
                        for (final log in eval.contributingLogs) {
                          final h = DateHeaderHelper.formatDayHeader(log.logTime);
                          (grouped[h] ??= []).add(log);
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final entry in grouped.entries) ...[
                              Padding(
                                padding: const EdgeInsets.only(top: 10.0, bottom: 6.0, left: 4.0),
                                child: Text(
                                  entry.key,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              for (final log in entry.value)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: LogCard.fromLog(
                                    log: log,
                                    template: template,
                                    onTap: () {
                                      EditLogBottomSheet.show(
                                        context,
                                        log: log,
                                        template: template,
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ],
                        );
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Color _resolveMetricColor(
    GoalMetricEvaluation mEval,
    Color accent,
    ColorScheme colorScheme,
  ) {
    switch (mEval.status) {
      case PeriodEvaluationStatus.met:
        return colorScheme.primary;
      case PeriodEvaluationStatus.exceeded:
      case PeriodEvaluationStatus.missed:
        return colorScheme.error;
      case PeriodEvaluationStatus.inProgress:
        final cond = mEval.target.condition ?? mEval.metric.targetCondition;
        if (cond == GoalCondition.atMost && mEval.progress > 1.0) {
          return colorScheme.error;
        }
        return accent;
      case PeriodEvaluationStatus.paused:
      case PeriodEvaluationStatus.noData:
        return colorScheme.outlineVariant;
    }
  }

  int? _findEvalIndexForBucket(GoalPeriodWindow bucketPeriod) {
    // 1. Prefer exact period start match (standard native-frequency bars).
    for (int i = 0; i < allEvals.length; i++) {
      if (allEvals[i].period.start == bucketPeriod.start) {
        return i;
      }
    }
    // 2. Fallback: find the most recent evaluation whose period overlaps the bucket
    // (handles aggregated weekly/monthly bars on daily/weekly goals).
    int? bestIdx;
    for (int i = 0; i < allEvals.length; i++) {
      final p = allEvals[i].period;
      final overlaps =
          !p.end.isBefore(bucketPeriod.start) && !p.start.isAfter(bucketPeriod.end);
      if (overlaps) {
        if (bestIdx == null || p.start.isAfter(allEvals[bestIdx].period.start)) {
          bestIdx = i;
        }
      }
    }
    return bestIdx;
  }

  Widget _buildDrillDownChart(
    BuildContext context,
    GoalPeriodEvaluation eval,
    Color accent,
  ) {
    final cfg = widget.dashboardConfig!;
    final allLogs = context.watch<LogsBloc>().state.logs;
    PreferencesState? prefs;
    try {
      prefs = context.watch<PreferencesBloc>().state;
    } catch (_) {}
    List<GoalVersion> versions = widget.allVersions;
    if (versions.isEmpty) {
      try {
        versions = context.watch<GoalsBloc>().state.getVersions(widget.goal.id);
      } catch (_) {}
    }
    final activeVersion = GoalDashboardCalculator.resolveVersionForDate(
      versions,
      eval.period.end,
    );
    final effectiveFreq = GoalDashboardCalculator.resolveEffectiveFrequency(
      widget.goal,
      cfg.aggregation,
    );
    final bounds = GoalPeriodCalculator.resolveBoundaries(
      widget.goal,
      prefs: prefs,
    );

    final chartWidget = switch (cfg.variant) {
      GoalDashboardVariant.pacingBurnUp => PacingBurnUpChart(
          data: GoalDashboardCalculator.computePacingBurnUp(
            goal: widget.goal,
            template: widget.template,
            allLogs: allLogs,
            activeVersion: activeVersion,
            config: cfg,
            prefs: prefs,
            periodOverride: eval.period,
          ),
          frequency: effectiveFreq,
          firstDayOfWeek: bounds.firstDayOfWeek,
          accentColor: accent,
          height: 155,
        ),
      GoalDashboardVariant.historicSeries => HistoricSeriesChart(
          data: GoalDashboardCalculator.computeHistoricSeries(
            goal: widget.goal,
            template: widget.template,
            allLogs: allLogs,
            versions: versions,
            fallbackActiveVersion: activeVersion,
            config: cfg,
            prefs: prefs,
          ),
          frequency: effectiveFreq,
          chartStyle: cfg.chartStyle,
          accentColor: accent,
          height: 155,
          onBucketTap: (bucket) {
            final targetIdx = _findEvalIndexForBucket(bucket.period);
            if (targetIdx != null && targetIdx != _currentIndex) {
              setState(() {
                _currentIndex = targetIdx;
              });
            }
          },
        ),
      GoalDashboardVariant.milestoneTrajectory => MilestoneTrajectoryChart(
          data: GoalDashboardCalculator.computeMilestoneTrajectory(
            goal: widget.goal,
            template: widget.template,
            allLogs: allLogs,
            activeVersion: activeVersion,
            config: cfg,
          ),
          smoothing: cfg.smoothing,
          accentColor: accent,
          height: 155,
        ),
      GoalDashboardVariant.currentProgress ||
      GoalDashboardVariant.ultraCompact =>
        const SizedBox.shrink(),
    };

    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final unit = widget.goal.unitLabel?.trim();
    final unitSuffix = (unit != null && unit.isNotEmpty) ? ' $unit' : '';
    final mEval = eval.metricEvaluations.isNotEmpty
        ? eval.metricEvaluations.first
        : null;

    Widget? metricHeader;
    if (mEval != null) {
      final t = mEval.target;
      final tgtVal = t.targetValue ?? t.minTarget ?? t.maxTarget;
      final currStr =
          '${GoalMetricDefinition.formatNumber(mEval.evaluatedValue)}$unitSuffix';
      final tgtStr = tgtVal != null
          ? ' / ${GoalMetricDefinition.formatNumber(tgtVal)}$unitSuffix'
          : '';
      final pct = (mEval.progress * 100).round();
      final delta = GoalMetricDefinition.computeDelta(
        evaluatedValue: mEval.evaluatedValue,
        targetValue: tgtVal,
        condition: t.condition ?? mEval.metric.targetCondition,
      );
      final pctDelta = delta.isNotEmpty ? '$pct% • $delta' : '$pct%';
      final statusColor = _resolveMetricColor(mEval, accent, colorScheme);

      metricHeader = Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (mEval.metric.name.trim().isNotEmpty) ...[
            Flexible(
              child: Text(
                mEval.metric.name,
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
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: currStr,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                    fontSize: 20,
                    letterSpacing: -0.4,
                  ),
                ),
                if (tgtStr.isNotEmpty)
                  TextSpan(
                    text: tgtStr,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(width: 6),
          Text(
            pctDelta,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: statusColor,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (metricHeader != null) ...[
          metricHeader,
          const SizedBox(height: 6),
        ],
        chartWidget,
      ],
    );
  }

  Widget _buildMetricPeriodRow(
    BuildContext context,
    GoalMetricEvaluation mEval,
    Color statusColor, {
    double? pace,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final metric = mEval.metric;
    final target = mEval.target;

    final progressClamp = mEval.progress.clamp(0.0, 1.0);
    final percentVal = (mEval.progress * 100).toInt();

    final deltaStr = GoalMetricDefinition.computeDelta(
      evaluatedValue: mEval.evaluatedValue,
      condition: target.condition ?? metric.targetCondition,
      targetValue: target.targetValue ?? target.minTarget ?? target.maxTarget,
      minTarget: target.minTarget,
      maxTarget: target.maxTarget,
    );

    final percentWithDelta = deltaStr.isNotEmpty
        ? '$percentVal% • $deltaStr'
        : '$percentVal%';

    final showName = metric.name.trim().isNotEmpty;

    final Widget valWidget;
    if (goal.goalType == 'milestone' && target.startValue != null) {
      final baseStr = GoalMetricDefinition.formatNumber(target.startValue!);
      final currStr = GoalMetricDefinition.formatNumber(mEval.evaluatedValue);
      final tgtStr = GoalMetricDefinition.formatNumber(target.targetValue ?? target.minTarget ?? target.maxTarget);
      final unit = goal.unitLabel?.trim();
      final unitSuffix = (unit != null && unit.isNotEmpty) ? ' $unit' : '';
      valWidget = Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$currStr$unitSuffix',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
                fontSize: 11,
              ),
            ),
            TextSpan(
              text: ' / $baseStr → $tgtStr',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    } else {
      final valStr = metric.formatValue(
        mEval.evaluatedValue,
        target: target.targetValue,
        minTarget: target.minTarget,
        maxTarget: target.maxTarget,
      );
      valWidget = Text(
        valStr,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontSize: 11,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (showName) ...[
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
            valWidget,
            const SizedBox(width: 6),
            Text(
              percentWithDelta,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        PacedProgressBar(
          progress: progressClamp,
          pace: pace,
          color: statusColor,
          backgroundColor: colorScheme.surfaceContainerHighest,
        ),
      ],
    );
  }
}
