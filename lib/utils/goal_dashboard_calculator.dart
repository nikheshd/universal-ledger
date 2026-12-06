import 'dart:math' as math;

import '../blocs/preferences/preferences_state.dart';
import '../database/database.dart';
import '../models/goal_dashboard_models.dart';
import '../models/goal_models.dart';
import 'goal_evaluator.dart';
import 'goal_period_calculator.dart';

/// Lightweight descriptor for a metric plotted on a Goal Dashboard chart.
class DashboardMetricInfo {
  final String metricId;
  final String name;
  final String formula;
  final GoalCondition condition;
  final String? displayFormat;

  const DashboardMetricInfo({
    required this.metricId,
    required this.name,
    required this.formula,
    required this.condition,
    this.displayFormat,
  });
}

/// A single cumulative point on a [GoalDashboardVariant.pacingBurnUp] chart.
class PacingPoint {
  final DateTime time;
  final double xFraction;
  final double value;

  const PacingPoint({
    required this.time,
    required this.xFraction,
    required this.value,
  });
}

/// Cumulative pacing series for a single metric within a period.
class PacingMetricSeries {
  final DashboardMetricInfo metric;
  final double? targetValue;
  final List<PacingPoint> points;
  final double currentValue;

  const PacingMetricSeries({
    required this.metric,
    required this.targetValue,
    required this.points,
    required this.currentValue,
  });
}

/// Computed chart data for [GoalDashboardVariant.pacingBurnUp].
class PacingBurnUpData {
  final GoalPeriodWindow period;
  final double elapsedFraction;
  final List<PacingMetricSeries> series;

  const PacingBurnUpData({
    required this.period,
    required this.elapsedFraction,
    required this.series,
  });
}

/// One period bucket in a [GoalDashboardVariant.historicSeries] chart.
class HistoricPeriodBucket {
  final GoalPeriodWindow period;
  final Map<String, double?> metricValues;
  final Map<String, double?> metricTargets;
  final Map<String, PeriodEvaluationStatus> metricStatuses;
  final int logCount;
  final int daysInPeriod;

  const HistoricPeriodBucket({
    required this.period,
    required this.metricValues,
    required this.metricTargets,
    required this.metricStatuses,
    required this.logCount,
    required this.daysInPeriod,
  });
}

/// Marks a target version step-change between adjacent historic buckets.
class TargetVersionMarker {
  final int bucketIndex;
  final String metricId;
  final double oldTarget;
  final double newTarget;
  final DateTime effectiveFrom;

  const TargetVersionMarker({
    required this.bucketIndex,
    required this.metricId,
    required this.oldTarget,
    required this.newTarget,
    required this.effectiveFrom,
  });
}

/// Computed chart data for [GoalDashboardVariant.historicSeries].
class HistoricSeriesData {
  final List<DashboardMetricInfo> metrics;
  final List<HistoricPeriodBucket> buckets;
  final List<TargetVersionMarker> versionMarkers;

  const HistoricSeriesData({
    required this.metrics,
    required this.buckets,
    required this.versionMarkers,
  });
}

/// A point on a [GoalDashboardVariant.milestoneTrajectory] chart.
class MilestonePoint {
  final DateTime time;
  final double xFraction;
  final double value;

  const MilestonePoint({
    required this.time,
    required this.xFraction,
    required this.value,
  });
}

/// Trajectory series for one metric of a milestone goal.
class MilestoneMetricSeries {
  final DashboardMetricInfo metric;
  final double? startValue;
  final double? targetValue;
  final List<MilestonePoint> rawPoints;
  final List<MilestonePoint> smoothedPoints;

  const MilestoneMetricSeries({
    required this.metric,
    required this.startValue,
    required this.targetValue,
    required this.rawPoints,
    required this.smoothedPoints,
  });
}

/// Computed chart data for [GoalDashboardVariant.milestoneTrajectory].
class MilestoneTrajectoryData {
  final DateTime startDate;
  final DateTime targetDate;
  final double elapsedFraction;
  final List<MilestoneMetricSeries> series;

  const MilestoneTrajectoryData({
    required this.startDate,
    required this.targetDate,
    required this.elapsedFraction,
    required this.series,
  });
}

/// Pure calculation engine turning [Goal], [Log], and [GoalVersion] records
/// into chart-ready series for all Goal Dashboard variants.
class GoalDashboardCalculator {
  /// Resolves the [GoalVersion] active at [referenceTime].
  static GoalVersion? resolveVersionForDate(
    List<GoalVersion> versions,
    DateTime referenceTime, {
    GoalVersion? fallbackActive,
  }) {
    if (versions.isEmpty) return fallbackActive;
    final sorted = List<GoalVersion>.from(versions)
      ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));

    GoalVersion? matched;
    for (final v in sorted) {
      if (!v.effectiveFrom.isAfter(referenceTime)) {
        matched = v;
      } else {
        break;
      }
    }
    return matched ?? sorted.first;
  }

  /// Resolves the effective [GoalFrequency] for a dashboard's [aggregation].
  static GoalFrequency resolveEffectiveFrequency(
    Goal goal,
    DashboardAggregation aggregation,
  ) {
    switch (aggregation) {
      case DashboardAggregation.auto:
        return GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
      case DashboardAggregation.daily:
        return GoalFrequency.daily;
      case DashboardAggregation.weekly:
        return GoalFrequency.weekly;
      case DashboardAggregation.monthly:
        return GoalFrequency.monthly;
      case DashboardAggregation.yearly:
        return GoalFrequency.yearly;
    }
  }

  /// Computes [PacingBurnUpData] for the active (or specified [periodOverride]) window.
  static PacingBurnUpData computePacingBurnUp({
    required Goal goal,
    required Template template,
    required List<Log> allLogs,
    required GoalVersion? activeVersion,
    GoalDashboardConfig? config,
    PreferencesState? prefs,
    GoalPeriodWindow? periodOverride,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final freq = resolveEffectiveFrequency(
      goal,
      config?.aggregation ?? DashboardAggregation.auto,
    );
    final bounds = GoalPeriodCalculator.resolveBoundaries(goal, prefs: prefs);
    final period = periodOverride ??
        GoalPeriodCalculator.computeWindowForDate(
          frequency: freq,
          targetDate: now,
          referenceNow: now,
          startOfDay: bounds.startOfDay,
          firstDayOfWeek: bounds.firstDayOfWeek,
          startOfMonthDay: bounds.startOfMonthDay,
          startOfYearMonth: bounds.startOfYearMonth,
        );

    final totalMs =
        period.end.difference(period.start).inMilliseconds.clamp(1, 1 << 52);
    final effectiveEnd =
        period.isCurrent && now.isBefore(period.end) ? now : period.end;
    final elapsedMs =
        effectiveEnd.difference(period.start).inMilliseconds.clamp(0, totalMs);
    final elapsedFraction = (elapsedMs / totalMs).clamp(0.0, 1.0);

    final filterResult = GoalEvaluator.filterLogsForGoal(
      allLogs: allLogs,
      goal: goal,
      windowStart: period.start,
      windowEnd: effectiveEnd,
    );
    final logsAsc = List<Log>.from(filterResult.filteredLogs)
      ..sort((a, b) => a.logTime.compareTo(b.logTime));

    final fieldLabels = GoalEvaluator.extractFieldLabels(template);
    final metrics = _parseSelectedMetrics(goal, config?.selectedMetricId);
    final targetMap = _parseTargetMap(activeVersion);

    final seriesList = <PacingMetricSeries>[];
    for (final metric in metrics) {
      final targetObj = targetMap[metric.metricId] ?? targetMap['default'];
      final targetVal = _extractTargetValue(targetObj, metric.condition);

      final points = <PacingPoint>[
        PacingPoint(time: period.start, xFraction: 0.0, value: 0.0),
      ];

      final trimmedFormula = metric.formula.trim();
      final isSimpleCount = trimmedFormula.toUpperCase() == 'COUNT';
      final sumMatch = RegExp(
        r'^SUM\s*\(\s*([^)]+)\s*\)$',
        caseSensitive: false,
      ).firstMatch(trimmedFormula);
      final sumFieldIndex = sumMatch != null
          ? GoalEvaluator.resolveFieldIndex(sumMatch.group(1)!, fieldLabels)
          : null;

      final runningLogs = <Log>[];
      double latestVal = 0.0;

      for (final log in logsAsc) {
        double val;
        if (isSimpleCount) {
          val = latestVal + 1.0;
        } else if (sumFieldIndex != null) {
          val = latestVal + (_extractNumericField(log, sumFieldIndex) ?? 0.0);
        } else {
          runningLogs.add(log);
          final eval = GoalEvaluator.evaluateFormula(
            formula: metric.formula,
            logs: runningLogs,
            fieldLabels: fieldLabels,
          );
          val = eval.result ?? latestVal;
        }
        latestVal = val;
        final xFrac = (log.logTime.difference(period.start).inMilliseconds /
                totalMs)
            .clamp(0.0, 1.0);
        points.add(PacingPoint(time: log.logTime, xFraction: xFrac, value: val));
      }

      if (elapsedFraction > (points.last.xFraction)) {
        points.add(
          PacingPoint(
            time: now.isBefore(period.end) ? now : period.end,
            xFraction: elapsedFraction,
            value: latestVal,
          ),
        );
      }

      seriesList.add(
        PacingMetricSeries(
          metric: metric,
          targetValue: targetVal,
          points: points,
          currentValue: latestVal,
        ),
      );
    }

    return PacingBurnUpData(
      period: period,
      elapsedFraction: elapsedFraction,
      series: seriesList,
    );
  }

  /// Computes [HistoricSeriesData] ordered oldest-to-newest across [lookbackPeriods].
  static HistoricSeriesData computeHistoricSeries({
    required Goal goal,
    required Template template,
    required List<Log> allLogs,
    required List<GoalVersion> versions,
    GoalVersion? fallbackActiveVersion,
    GoalDashboardConfig? config,
    PreferencesState? prefs,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final aggregation = config?.aggregation ?? DashboardAggregation.auto;
    final freq = resolveEffectiveFrequency(goal, aggregation);
    final bounds = GoalPeriodCalculator.resolveBoundaries(goal, prefs: prefs);

    final anchorDate = config?.customRangeEnd ?? now;
    DateTime earliestStart = goal.createdAt;
    for (final v in versions) {
      if (v.effectiveFrom.isBefore(earliestStart)) {
        earliestStart = v.effectiveFrom;
      }
    }
    if (fallbackActiveVersion != null &&
        fallbackActiveVersion.effectiveFrom.isBefore(earliestStart)) {
      earliestStart = fallbackActiveVersion.effectiveFrom;
    }
    final startEstimate = config?.customRangeStart ?? earliestStart;

    // computePeriodWindows returns newest-first; reverse for chronological left-to-right.
    final windows = GoalPeriodCalculator.computePeriodWindows(
      frequency: freq,
      startDate: startEstimate,
      endDate: anchorDate,
      referenceNow: now,
      maxPeriods: 500,
      startOfDay: bounds.startOfDay,
      firstDayOfWeek: bounds.firstDayOfWeek,
      startOfMonthDay: bounds.startOfMonthDay,
      startOfYearMonth: bounds.startOfYearMonth,
    ).reversed.toList();

    final filteredWindows = (config?.customRangeStart != null)
        ? windows
            .where((w) => !w.end.isBefore(config!.customRangeStart!))
            .toList()
        : windows;

    final fieldLabels = GoalEvaluator.extractFieldLabels(template);
    final metrics = _parseSelectedMetrics(goal, config?.selectedMetricId);
    if (filteredWindows.isEmpty) {
      return HistoricSeriesData(
        metrics: metrics,
        buckets: const [],
        versionMarkers: const [],
      );
    }

    // Pre-filter logs once across the full span (eliminates N * windows scans).
    final spanFilter = GoalEvaluator.filterLogsForGoal(
      allLogs: allLogs,
      goal: goal,
      windowStart: filteredWindows.first.start,
      windowEnd: filteredWindows.last.end,
    );
    final preFilteredAsc = List<Log>.from(spanFilter.filteredLogs)
      ..sort((a, b) => a.logTime.compareTo(b.logTime));
    int logCursor = 0;

    final averageMode =
        config?.averageMode ?? GoalDashboardEligibility.defaultAverageMode(goal);
    final nativeFreq =
        GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
    final isRollup = aggregation != DashboardAggregation.auto && freq != nativeFreq;

    final buckets = <HistoricPeriodBucket>[];
    final versionMarkers = <TargetVersionMarker>[];
    final prevTargetByMetric = <String, double?>{};
    final prevVersionIdByMetric = <String, String?>{};

    for (var i = 0; i < filteredWindows.length; i++) {
      final window = filteredWindows[i];
      final version = resolveVersionForDate(
        versions,
        window.end,
        fallbackActive: fallbackActiveVersion,
      );

      while (logCursor < preFilteredAsc.length &&
          preFilteredAsc[logCursor].logTime.isBefore(window.start)) {
        logCursor++;
      }
      final logsInWindow = <Log>[];
      var scan = logCursor;
      while (scan < preFilteredAsc.length &&
          !preFilteredAsc[scan].logTime.isAfter(window.end)) {
        logsInWindow.add(preFilteredAsc[scan]);
        scan++;
      }
      logCursor = scan;

      final eval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: window,
        logsInWindow: logsInWindow,
        activeVersion: version,
        excludedChildLogCount: 0,
        fieldLabels: fieldLabels,
        referenceNow: now,
      );

      final logCount = logsInWindow.length;
      final daysInPeriod = GoalPeriodCalculator.daysElapsedInWindow(
        windowStart: window.start,
        windowEnd: window.end,
        referenceNow: now,
        startOfDay: bounds.startOfDay,
      );

      final metricValues = <String, double?>{};
      final metricTargets = <String, double?>{};
      final metricStatuses = <String, PeriodEvaluationStatus>{};

      for (final metric in metrics) {
        final metricEval = eval.metricEvaluations.cast<GoalMetricEvaluation?>().firstWhere(
              (m) => m?.metric.id == metric.metricId,
              orElse: () => null,
            );

        double? rawVal = metricEval?.evaluatedValue;
        double? targetVal = metricEval != null
            ? _extractTargetValue(metricEval.target, metric.condition)
            : null;

        final metricDef = _findMetricDefinition(goal, metric.metricId);
        final isAdditiveOrCount =
            metricDef != null && _isAdditiveOrCountFormula(metricDef.formula);

        if (rawVal != null && isAdditiveOrCount && isRollup) {
          final subPeriods = _subPeriodsInBucket(
            nativeFreq: nativeFreq,
            daysInPeriod: daysInPeriod,
          );
          rawVal = rawVal / subPeriods;
          metricStatuses[metric.metricId] = _evaluateRollupStatus(
            value: rawVal,
            target: targetVal,
            condition: metric.condition,
            isCurrent: window.isCurrent,
          );
        } else {
          if (rawVal != null &&
              isAdditiveOrCount &&
              averageMode == AverageMode.perLog &&
              metricDef.formula.toUpperCase().contains('SUM')) {
            rawVal = logCount > 0 ? rawVal / logCount : 0.0;
          }
          metricStatuses[metric.metricId] =
              metricEval?.status ?? PeriodEvaluationStatus.noData;
        }

        metricValues[metric.metricId] = rawVal;
        metricTargets[metric.metricId] = targetVal;

        final prevTarget = prevTargetByMetric[metric.metricId];
        final prevVersionId = prevVersionIdByMetric[metric.metricId];
        if (i > 0 &&
            version != null &&
            prevVersionId != null &&
            version.id != prevVersionId &&
            prevTarget != null &&
            targetVal != null &&
            (targetVal - prevTarget).abs() > 1e-6) {
          versionMarkers.add(
            TargetVersionMarker(
              bucketIndex: i,
              metricId: metric.metricId,
              oldTarget: prevTarget,
              newTarget: targetVal,
              effectiveFrom: version.effectiveFrom,
            ),
          );
        }
        prevTargetByMetric[metric.metricId] = targetVal;
        prevVersionIdByMetric[metric.metricId] = version?.id;
      }

      buckets.add(
        HistoricPeriodBucket(
          period: window,
          metricValues: metricValues,
          metricTargets: metricTargets,
          metricStatuses: metricStatuses,
          logCount: logCount,
          daysInPeriod: daysInPeriod,
        ),
      );
    }

    return HistoricSeriesData(
      metrics: metrics,
      buckets: buckets,
      versionMarkers: versionMarkers,
    );
  }

  /// Computes [MilestoneTrajectoryData] from goal start to target deadline.
  static MilestoneTrajectoryData computeMilestoneTrajectory({
    required Goal goal,
    required Template template,
    required List<Log> allLogs,
    required GoalVersion? activeVersion,
    GoalDashboardConfig? config,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final startDate =
        config?.customRangeStart ?? activeVersion?.effectiveFrom ?? goal.createdAt;
    final targetDate = config?.customRangeEnd ??
        activeVersion?.targetDate ??
        startDate.add(const Duration(days: 30));

    final totalMs =
        targetDate.difference(startDate).inMilliseconds.clamp(1, 1 << 52);
    final elapsedMs =
        now.difference(startDate).inMilliseconds.clamp(0, totalMs);
    final elapsedFraction = (elapsedMs / totalMs).clamp(0.0, 1.0);

    final filterResult = GoalEvaluator.filterLogsForGoal(
      allLogs: allLogs,
      goal: goal,
      windowStart: startDate,
      windowEnd: now.isAfter(targetDate) ? now : targetDate,
    );
    final logsAsc = List<Log>.from(filterResult.filteredLogs)
      ..sort((a, b) => a.logTime.compareTo(b.logTime));

    final fieldLabels = GoalEvaluator.extractFieldLabels(template);
    final metrics = _parseSelectedMetrics(goal, config?.selectedMetricId);
    final targetMap = _parseTargetMap(activeVersion);
    final smoothing = config?.smoothing ?? MilestoneSmoothing.none;

    final seriesList = <MilestoneMetricSeries>[];
    for (final metric in metrics) {
      final targetObj = targetMap[metric.metricId] ?? targetMap['default'];
      final startVal = targetObj?.startValue ?? activeVersion?.startValue;
      final targetVal = _extractTargetValue(targetObj, metric.condition);
      final def = _findMetricDefinition(goal, metric.metricId);

      final rawPoints = <MilestonePoint>[];
      for (final log in logsAsc) {
        final eval = GoalEvaluator.evaluateFormula(
          formula: def?.formula ?? goal.formula,
          logs: [log],
          fieldLabels: fieldLabels,
        );
        if (eval.result == null) continue;
        final xFrac = (log.logTime.difference(startDate).inMilliseconds /
                totalMs)
            .clamp(0.0, 1.0);
        rawPoints.add(
          MilestonePoint(
            time: log.logTime,
            xFraction: xFrac,
            value: eval.result!,
          ),
        );
      }

      final smoothedPoints = _applySmoothing(rawPoints, smoothing);
      seriesList.add(
        MilestoneMetricSeries(
          metric: metric,
          startValue: startVal,
          targetValue: targetVal,
          rawPoints: rawPoints,
          smoothedPoints: smoothedPoints,
        ),
      );
    }

    return MilestoneTrajectoryData(
      startDate: startDate,
      targetDate: targetDate,
      elapsedFraction: elapsedFraction,
      series: seriesList,
    );
  }

  static List<MilestonePoint> _applySmoothing(
    List<MilestonePoint> rawPoints,
    MilestoneSmoothing smoothing,
  ) {
    if (smoothing == MilestoneSmoothing.none || rawPoints.length <= 1) {
      return rawPoints;
    }
    final windowDuration = smoothing == MilestoneSmoothing.weekly
        ? const Duration(days: 7)
        : const Duration(days: 30);

    final smoothed = <MilestonePoint>[];
    for (var i = 0; i < rawPoints.length; i++) {
      final current = rawPoints[i];
      final cutoff = current.time.subtract(windowDuration);
      double sum = 0.0;
      int count = 0;
      for (var j = i; j >= 0; j--) {
        if (rawPoints[j].time.isBefore(cutoff)) break;
        sum += rawPoints[j].value;
        count++;
      }
      smoothed.add(
        MilestonePoint(
          time: current.time,
          xFraction: current.xFraction,
          value: count > 0 ? sum / count : current.value,
        ),
      );
    }
    return smoothed;
  }

  static List<DashboardMetricInfo> _parseSelectedMetrics(
    Goal goal,
    String? selectedMetricId,
  ) {
    final all = GoalMetricDefinition.parseList(
      goal.metricsJson,
      fallbackTitle: goal.title,
      fallbackFormula: goal.formula,
      fallbackUnit: goal.unitLabel,
      fallbackCondition: goal.targetCondition,
    );
    if (all.isEmpty) return const [];
    final matched = (selectedMetricId != null && selectedMetricId.isNotEmpty)
        ? all.where((m) => m.id == selectedMetricId).toList()
        : <GoalMetricDefinition>[all.first];
    final effective = matched.isNotEmpty ? matched : <GoalMetricDefinition>[all.first];

    return effective
        .map(
          (m) => DashboardMetricInfo(
            metricId: m.id,
            name: m.name,
            formula: m.formula,
            condition: m.targetCondition,
            displayFormat: m.displayFormat,
          ),
        )
        .toList();
  }

  static GoalMetricDefinition? _findMetricDefinition(Goal goal, String id) {
    final all = GoalMetricDefinition.parseList(
      goal.metricsJson,
      fallbackTitle: goal.title,
      fallbackFormula: goal.formula,
      fallbackUnit: goal.unitLabel,
      fallbackCondition: goal.targetCondition,
    );
    for (final m in all) {
      if (m.id == id) return m;
    }
    return null;
  }

  static Map<String, GoalMetricTarget> _parseTargetMap(GoalVersion? version) {
    if (version == null) return const {};
    return GoalMetricTarget.parseMap(
      version.metricsTargetsJson,
      fallbackTarget: version.targetValue,
      fallbackMin: version.minTarget,
      fallbackMax: version.maxTarget,
      fallbackStart: version.startValue,
    );
  }

  static double? _extractTargetValue(
    GoalMetricTarget? target,
    GoalCondition condition,
  ) {
    if (target == null) return null;
    if (condition == GoalCondition.atMost) {
      return target.targetValue ?? target.maxTarget ?? target.minTarget;
    }
    return target.targetValue ?? target.minTarget ?? target.maxTarget;
  }

  static bool _isAdditiveOrCountFormula(String formula) {
    final upper = formula.toUpperCase();
    return (upper.contains('SUM') || upper.contains('COUNT')) &&
        !upper.contains('AVG') &&
        !upper.contains('LATEST');
  }

  static double _subPeriodsInBucket({
    required GoalFrequency nativeFreq,
    required int daysInPeriod,
  }) {
    switch (nativeFreq) {
      case GoalFrequency.daily:
        return daysInPeriod.toDouble();
      case GoalFrequency.weekly:
        return math.max(1.0, daysInPeriod / 7.0);
      case GoalFrequency.monthly:
        return math.max(1.0, daysInPeriod / 30.0);
      case GoalFrequency.yearly:
        return math.max(1.0, daysInPeriod / 365.0);
    }
  }

  static PeriodEvaluationStatus _evaluateRollupStatus({
    required double value,
    required double? target,
    required GoalCondition condition,
    required bool isCurrent,
  }) {
    if (target == null) return PeriodEvaluationStatus.noData;
    if (condition == GoalCondition.atMost) {
      return value > target
          ? PeriodEvaluationStatus.exceeded
          : PeriodEvaluationStatus.met;
    }
    if (value >= target) return PeriodEvaluationStatus.met;
    return isCurrent
        ? PeriodEvaluationStatus.inProgress
        : PeriodEvaluationStatus.missed;
  }

  static double? _extractNumericField(Log log, int index) {
    switch (index) {
      case 1:
        return log.numeric1;
      case 2:
        return log.numeric2;
      case 3:
        return log.numeric3;
      case 4:
        return log.numeric4;
      case 5:
        return log.numeric5;
      case 6:
        return log.numeric6;
      case 7:
        return log.numeric7;
      case 8:
        return log.numeric8;
      case 9:
        return log.numeric9;
      case 10:
        return log.numeric10;
      default:
        return null;
    }
  }
}
