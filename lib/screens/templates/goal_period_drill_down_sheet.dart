import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../models/goal_models.dart';
import '../../utils/date_header_helper.dart';
import '../../utils/goal_evaluator.dart';
import '../../utils/goal_period_calculator.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/app_notification.dart';
import '../logs/logs_screen.dart';

/// Modal bottom sheet displaying detailed periodic evaluations, metric breakdowns,
/// and contributing logs for a goal period.
class GoalPeriodDrillDownSheet extends StatelessWidget {
  final Goal goal;
  final Template template;
  final List<GoalPeriodEvaluation> allEvals;
  final int initialIndex;
  final Color accent;

  const GoalPeriodDrillDownSheet({
    super.key,
    required this.goal,
    required this.template,
    required this.allEvals,
    this.initialIndex = 0,
    required this.accent,
  });

  /// Opens the drill-down bottom sheet from the Home tab.
  static Future<void> showFromHome({
    required BuildContext context,
    required Goal goal,
    required Template template,
    required List<Log> logs,
    required List<GoalVersion> allVersions,
    GoalVersion? activeVersion,
    Color? accent,
  }) async {
    final effectiveAccent = accent ??
        (template.colorSeed != null
            ? Color(template.colorSeed!)
            : Theme.of(context).colorScheme.primary);

    final evals = computeEvals(
      goal: goal,
      template: template,
      logs: logs,
      allVersions: allVersions,
      activeVersion: activeVersion,
    );

    if (evals.isEmpty) {
      AppNotification.show(context, 'No period history recorded for this goal yet.');
      return;
    }

    await show(
      context: context,
      goal: goal,
      template: template,
      allEvals: evals,
      initialIndex: 0,
      accent: effectiveAccent,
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
      ),
    );
  }

  /// Computes evaluation windows and evaluates logs for all recurring periods.
  static List<GoalPeriodEvaluation> computeEvals({
    required Goal goal,
    required Template template,
    required List<Log> logs,
    required List<GoalVersion> allVersions,
    GoalVersion? activeVersion,
  }) {
    final isRecurring = goal.goalType == 'recurring';
    if (!isRecurring) return const [];

    final freq = GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
    final sod = GoalPeriodCalculator.resolveStartOfDay(goalCustomStartOfDay: goal.customStartOfDay);
    final fdow = GoalPeriodCalculator.resolveFirstDayOfWeek(goalCustomStartOfWeek: goal.customStartOfWeek);
    final som = GoalPeriodCalculator.resolveStartOfMonthDay(goalCustomStartOfMonth: goal.customStartOfMonth);
    final soy = GoalPeriodCalculator.resolveStartOfYearMonth(goalCustomStartOfYear: goal.customStartOfYear);

    DateTime earliestStart = goal.createdAt;
    for (final v in allVersions) {
      if (v.effectiveFrom.isBefore(earliestStart)) {
        earliestStart = v.effectiveFrom;
      }
    }

    final windows = GoalPeriodCalculator.computePeriodWindows(
      frequency: freq,
      startDate: earliestStart,
      endDate: DateTime.now(),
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
    if (goal.tagFilterMode == 'include' && goal.tagFiltersJson != null && goal.tagFiltersJson!.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(goal.tagFiltersJson!);
        if (decoded is List) {
          tags = decoded.map((e) => e.toString().trim()).toSet();
        }
      } catch (_) {}
    } else if (goal.tagFilterMode == 'exclude' && goal.tagFiltersJson != null && goal.tagFiltersJson!.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(goal.tagFiltersJson!);
        if (decoded is List) {
          final excluded = decoded.map((e) => e.toString().trim().toLowerCase()).toSet();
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
          tags = allCategoryTags.where((t) => !excluded.contains(t.toLowerCase())).toSet();
        }
      } catch (_) {}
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
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    int currentIndex = initialIndex;

    return StatefulBuilder(
      builder: (ctx, setSheetState) {
        final eval = allEvals[currentIndex.clamp(0, allEvals.length - 1)];
        final isMet = eval.status == PeriodEvaluationStatus.met;
        final isInProgress = eval.status == PeriodEvaluationStatus.inProgress;

        Color statusColor;
        if (isMet) {
          statusColor = colorScheme.primary;
        } else if (isInProgress) {
          statusColor = accent;
        } else if (eval.status == PeriodEvaluationStatus.paused) {
          statusColor = colorScheme.onSurfaceVariant;
        } else {
          statusColor = colorScheme.error;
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
                        onPressed: currentIndex < allEvals.length - 1
                            ? () => setSheetState(() => currentIndex++)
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
                                    eval.status.label,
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
                        onPressed: currentIndex > 0
                            ? () => setSheetState(() => currentIndex--)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Metrics Breakdown Cards (compact layout matching Goal Status History)
                  if (eval.metricEvaluations.isNotEmpty) ...[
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
                              statusColor,
                              index: eval.metricEvaluations.length > 1 ? mIdx : null,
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
                          viewLogsForPeriod(context, eval, goal, template);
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

  Widget _buildMetricPeriodRow(
    BuildContext context,
    GoalMetricEvaluation mEval,
    Color statusColor, {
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
                      color: statusColor,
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
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
