import 'dart:convert';
import 'package:flutter/material.dart' show TimeOfDay;
import '../database/database.dart';
import '../models/goal_models.dart';
import 'formula_evaluator.dart';
import 'goal_period_calculator.dart';

/// Helper and evaluator for Goal metric queries, parent-child anti-double-counting,
/// tag filters, and period/milestone progress evaluations.
class GoalEvaluator {
  /// Regular expression for extracting metric aggregation tokens from a formula string:
  /// Matches `SUM(field)`, `AVG(field)`, `MIN(field)`, `MAX(field)`, `LATEST(field)`,
  /// `DAILY_AVG(field)`, `WEEKLY_AVG(field)`, `MONTHLY_AVG(field)`, or `COUNT`.
  static final RegExp metricTokenRegex = RegExp(
    r'(SUM|AVG|MIN|MAX|LATEST|DAILY_AVG|WEEKLY_AVG|MONTHLY_AVG)\s*\(\s*([^)]+)\s*\)|(COUNT)',
    caseSensitive: false,
  );

  /// Filters [allLogs] for [goal] within [[windowStart], [windowEnd]], applying:
  /// 1. Category template match.
  /// 2. Timestamp within period window.
  /// 3. Parent-child anti-double-counting (same-category child logs excluded).
  /// 4. Tag inclusion/exclusion filters.
  static ({List<Log> filteredLogs, int excludedChildLogCount}) filterLogsForGoal({
    required List<Log> allLogs,
    required Goal goal,
    required DateTime windowStart,
    required DateTime windowEnd,
    Map<String, String>? parentTemplateIdsById,
  }) {
    final templateId = goal.templateId;
    final parsedFilters =
        GoalTagFilters.parse(goal.tagFilterMode, goal.tagFiltersJson);
    final includeTags =
        parsedFilters.includeTags.map((t) => t.toLowerCase()).toSet();
    final excludeTags =
        parsedFilters.excludeTags.map((t) => t.toLowerCase()).toSet();

    // Build fast lookup for parent template IDs from allLogs if not provided
    final parentTemplateLookup = <String, String>{};
    if (parentTemplateIdsById != null) {
      parentTemplateLookup.addAll(parentTemplateIdsById);
    } else {
      for (final log in allLogs) {
        parentTemplateLookup[log.id] = log.templateId;
      }
    }

    final filtered = <Log>[];
    int excludedChildren = 0;

    for (final log in allLogs) {
      // 1. Template ID match
      if (log.templateId != templateId) continue;

      // 2. Window timestamp match
      if (log.logTime.isBefore(windowStart) || log.logTime.isAfter(windowEnd)) continue;

      // 3. Parent-child anti-double-counting:
      // If this is a child log and its parent belongs to the SAME category, exclude it!
      // Cross-category or orphaned child logs (parent absent or different category) must be included.
      if (log.parentLogId != null && log.parentLogId!.isNotEmpty) {
        final parentCat = parentTemplateLookup[log.parentLogId!];
        if (parentCat == templateId) {
          excludedChildren++;
          continue;
        }
      }

      // 4. Tag filtering (supports include, exclude, or both together)
      if (includeTags.isNotEmpty || excludeTags.isNotEmpty) {
        final logTags = extractLogTags(log);
        if (!GoalTagFilters.matchesTags(logTags, includeTags, excludeTags)) {
          continue;
        }
      }

      filtered.add(log);
    }

    return (filteredLogs: filtered, excludedChildLogCount: excludedChildren);
  }

  /// Extracts all populated non-empty tags from a [Log].
  static List<String> extractLogTags(Log log) {
    return [
      log.tag1, log.tag2, log.tag3, log.tag4, log.tag5,
      log.tag6, log.tag7, log.tag8, log.tag9, log.tag10,
    ]
        .where((t) => t != null && t.trim().isNotEmpty)
        .map((t) => t!.trim())
        .toList();
  }

  /// Extracts the field labels map (1..10 -> label) from a [Template].
  static Map<int, String> extractFieldLabels(Template template) {
    final map = <int, String>{};
    if (template.numeric1Label != null && template.numeric1Label!.isNotEmpty) map[1] = template.numeric1Label!;
    if (template.numeric2Label != null && template.numeric2Label!.isNotEmpty) map[2] = template.numeric2Label!;
    if (template.numeric3Label != null && template.numeric3Label!.isNotEmpty) map[3] = template.numeric3Label!;
    if (template.numeric4Label != null && template.numeric4Label!.isNotEmpty) map[4] = template.numeric4Label!;
    if (template.numeric5Label != null && template.numeric5Label!.isNotEmpty) map[5] = template.numeric5Label!;
    if (template.numeric6Label != null && template.numeric6Label!.isNotEmpty) map[6] = template.numeric6Label!;
    if (template.numeric7Label != null && template.numeric7Label!.isNotEmpty) map[7] = template.numeric7Label!;
    if (template.numeric8Label != null && template.numeric8Label!.isNotEmpty) map[8] = template.numeric8Label!;
    if (template.numeric9Label != null && template.numeric9Label!.isNotEmpty) map[9] = template.numeric9Label!;
    if (template.numeric10Label != null && template.numeric10Label!.isNotEmpty) map[10] = template.numeric10Label!;
    return map;
  }

  /// Resolves a field name/identifier string (e.g. "num1", "Calories", "Weight")
  /// to its 1-based numeric column index (1..10).
  static int? resolveFieldIndex(String fieldRef, Map<int, String>? fieldLabels) {
    final clean = fieldRef.trim().toLowerCase();
    for (int i = 1; i <= 10; i++) {
      if (clean == 'num$i' || clean == 'numeric$i') return i;
      if (fieldLabels != null && fieldLabels.containsKey(i)) {
        final label = fieldLabels[i]?.trim().toLowerCase();
        if (label != null && label.isNotEmpty && label == clean) return i;
      }
    }
    return null;
  }

  /// Evaluates an aggregation metric against a list of [logs].
  ///
  /// Supported [aggType]: 'SUM', 'AVG', 'MIN', 'MAX', 'LATEST', 'COUNT',
  /// 'DAILY_AVG', 'WEEKLY_AVG', 'MONTHLY_AVG'.
  static double? computeAggregation({
    required String aggType,
    int? fieldIndex,
    required List<Log> logs,
    DateTime? windowStart,
    DateTime? windowEnd,
    DateTime? referenceNow,
    TimeOfDay startOfDay = const TimeOfDay(hour: 0, minute: 0),
    int firstDayOfWeek = DateTime.monday,
    int startOfMonthDay = 1,
  }) {
    final upper = aggType.trim().toUpperCase();
    if (upper == 'COUNT') {
      return logs.length.toDouble();
    }

    if (fieldIndex == null || fieldIndex < 1 || fieldIndex > 10) return null;
    if (logs.isEmpty) return null;

    final values = <double>[];
    final validLogs = <({Log log, double val})>[];
    for (final log in logs) {
      final val = _getNumericValue(log, fieldIndex);
      if (val != null && !val.isNaN && !val.isInfinite) {
        values.add(val);
        validLogs.add((log: log, val: val));
      }
    }

    if (values.isEmpty) return null;

    switch (upper) {
      case 'SUM':
        return values.fold<double>(0.0, (acc, v) => acc + v);

      case 'AVG':
        final sum = values.fold<double>(0.0, (acc, v) => acc + v);
        return sum / values.length;

      case 'MIN':
        return values.reduce((curr, next) => curr < next ? curr : next);

      case 'MAX':
        return values.reduce((curr, next) => curr > next ? curr : next);

      case 'LATEST':
        // Find latest log with non-null value for this field
        final sorted = List<Log>.from(logs)..sort((a, b) => b.logTime.compareTo(a.logTime));
        for (final l in sorted) {
          final val = _getNumericValue(l, fieldIndex);
          if (val != null) return val;
        }
        return null;

      case 'DAILY_AVG':
        final totalSum = values.fold<double>(0.0, (acc, v) => acc + v);
        final int daysElapsed;
        if (windowStart != null && windowEnd != null) {
          daysElapsed = GoalPeriodCalculator.daysElapsedInWindow(
            windowStart: windowStart,
            windowEnd: windowEnd,
            referenceNow: referenceNow,
            startOfDay: startOfDay,
          );
        } else {
          var earliest = validLogs.first.log.logTime;
          for (final item in validLogs) {
            if (item.log.logTime.isBefore(earliest)) {
              earliest = item.log.logTime;
            }
          }
          final startLogical =
              GoalPeriodCalculator.logicalDateFor(earliest, startOfDay: startOfDay);
          final endLogical = GoalPeriodCalculator.logicalDateFor(
            referenceNow ?? DateTime.now(),
            startOfDay: startOfDay,
          );
          daysElapsed =
              (endLogical.difference(startLogical).inDays + 1).clamp(1, 10000);
        }
        return totalSum / daysElapsed;

      case 'WEEKLY_AVG':
      case 'MONTHLY_AVG':
        final freq = upper == 'WEEKLY_AVG'
            ? GoalFrequency.weekly
            : GoalFrequency.monthly;
        final buckets = <DateTime, ({double sum, int count})>{};
        for (final item in validLogs) {
          final bucketStart = GoalPeriodCalculator.computeWindowForDate(
            frequency: freq,
            targetDate: item.log.logTime,
            startOfDay: startOfDay,
            firstDayOfWeek: firstDayOfWeek,
            startOfMonthDay: startOfMonthDay,
          ).start;
          final existing = buckets[bucketStart];
          buckets[bucketStart] = (
            sum: (existing?.sum ?? 0.0) + item.val,
            count: (existing?.count ?? 0) + 1,
          );
        }
        if (buckets.isEmpty) return null;

        final now = referenceNow ?? DateTime.now();
        final currentBucketStart = GoalPeriodCalculator.computeWindowForDate(
          frequency: freq,
          targetDate: now,
          startOfDay: startOfDay,
          firstDayOfWeek: firstDayOfWeek,
          startOfMonthDay: startOfMonthDay,
        ).start;

        if (buckets.containsKey(currentBucketStart)) {
          final b = buckets[currentBucketStart]!;
          return b.sum / b.count;
        }

        // Fall back to the most recent week/month that has logs
        DateTime latestKey = buckets.keys.first;
        for (final key in buckets.keys) {
          if (key.isAfter(latestKey)) {
            latestKey = key;
          }
        }
        final latestBucket = buckets[latestKey]!;
        return latestBucket.sum / latestBucket.count;

      default:
        return null;
    }
  }

  /// Extracts the numeric field value for [index] (1..10) from [log].
  static double? _getNumericValue(Log log, int index) {
    switch (index) {
      case 1: return log.numeric1;
      case 2: return log.numeric2;
      case 3: return log.numeric3;
      case 4: return log.numeric4;
      case 5: return log.numeric5;
      case 6: return log.numeric6;
      case 7: return log.numeric7;
      case 8: return log.numeric8;
      case 9: return log.numeric9;
      case 10: return log.numeric10;
      default: return null;
    }
  }

  /// Evaluates a metric query [formula] against [logs].
  ///
  /// Replaces aggregation expressions with their computed numeric values, then
  /// evaluates arithmetic operations via [FormulaEvaluator].
  /// Returns a record with the overall computed value and the individual metric breakdown.
  static ({double? result, Map<String, double> breakdown}) evaluateFormula({
    required String formula,
    required List<Log> logs,
    Map<int, String>? fieldLabels,
    DateTime? windowStart,
    DateTime? windowEnd,
    DateTime? referenceNow,
    TimeOfDay startOfDay = const TimeOfDay(hour: 0, minute: 0),
    int firstDayOfWeek = DateTime.monday,
    int startOfMonthDay = 1,
  }) {
    final trimmed = formula.trim();
    if (trimmed.isEmpty) {
      return (result: null, breakdown: {});
    }

    final breakdown = <String, double>{};
    final matches = metricTokenRegex.allMatches(trimmed);

    // If formula is simply a single metric with no arithmetic operators
    if (matches.length == 1 && matches.first.group(0)?.trim() == trimmed) {
      final m = matches.first;
      final fullToken = m.group(0)!;
      final isCount = m.group(3) != null;
      final aggType = isCount ? 'COUNT' : m.group(1)!;
      final fieldRef = isCount ? null : m.group(2);
      final fieldIndex = fieldRef != null ? resolveFieldIndex(fieldRef, fieldLabels) : null;

      final val = computeAggregation(
        aggType: aggType,
        fieldIndex: fieldIndex,
        logs: logs,
        windowStart: windowStart,
        windowEnd: windowEnd,
        referenceNow: referenceNow,
        startOfDay: startOfDay,
        firstDayOfWeek: firstDayOfWeek,
        startOfMonthDay: startOfMonthDay,
      );

      if (val != null) {
        breakdown[fullToken] = val;
      }
      return (result: val, breakdown: breakdown);
    }

    // Formula with arithmetic operators: substitute each metric token with a temporary variable
    // e.g. "SUM(num1) / COUNT" -> "num1 / num2" with vars {1: 2100, 2: 4}
    // We sort matches in descending order of their start index to replace backwards safely without offset shifting.
    final sortedMatches = matches.toList()..sort((a, b) => b.start.compareTo(a.start));
    final tokenToVarIdx = <String, int>{};
    final variableValues = <int, double?>{};
    var varCounter = 1;

    for (final match in matches) {
      final fullToken = match.group(0)!;
      if (!tokenToVarIdx.containsKey(fullToken)) {
        tokenToVarIdx[fullToken] = varCounter;

        final isCount = match.group(3) != null;
        final aggType = isCount ? 'COUNT' : match.group(1)!;
        final fieldRef = isCount ? null : match.group(2);
        final fieldIndex = fieldRef != null ? resolveFieldIndex(fieldRef, fieldLabels) : null;

        final computedVal = computeAggregation(
          aggType: aggType,
          fieldIndex: fieldIndex,
          logs: logs,
          windowStart: windowStart,
          windowEnd: windowEnd,
          referenceNow: referenceNow,
          startOfDay: startOfDay,
          firstDayOfWeek: firstDayOfWeek,
          startOfMonthDay: startOfMonthDay,
        );

        if (computedVal != null) {
          breakdown[fullToken] = computedVal;
        }
        variableValues[varCounter] = computedVal;
        varCounter++;
      }
    }

    var arithmeticExpression = trimmed;
    for (final match in sortedMatches) {
      final fullToken = match.group(0)!;
      final vIdx = tokenToVarIdx[fullToken]!;
      arithmeticExpression = arithmeticExpression.replaceRange(match.start, match.end, 'num$vIdx');
    }

    final evalResult = FormulaEvaluator.evaluate(
      formula: arithmeticExpression,
      numericValues: variableValues,
    );

    return (result: evalResult, breakdown: breakdown);
  }

  /// Evaluates a recurring goal for a single [period] window.
  static GoalPeriodEvaluation evaluatePeriod({
    required Goal goal,
    required GoalPeriodWindow period,
    required List<Log> logsInWindow,
    required GoalVersion? activeVersion,
    Map<int, String>? fieldLabels,
    int excludedChildLogCount = 0,
    DateTime? referenceNow,
  }) {
    if (activeVersion == null) {
      return GoalPeriodEvaluation(
        period: period,
        activeVersion: null,
        evaluatedValue: null,
        status: PeriodEvaluationStatus.paused,
        progress: 0.0,
        metricBreakdown: {},
        contributingLogs: logsInWindow,
        excludedChildLogCount: excludedChildLogCount,
        metricEvaluations: const [],
      );
    }

    final metrics = GoalMetricDefinition.parseList(
      goal.metricsJson,
      fallbackTitle: goal.title,
      fallbackFormula: goal.formula,
      fallbackUnit: goal.unitLabel,
      fallbackCondition: goal.targetCondition,
    );

    final targetsMap = GoalMetricTarget.parseMap(
      activeVersion.metricsTargetsJson,
      fallbackTarget: activeVersion.targetValue,
      fallbackMin: activeVersion.minTarget,
      fallbackMax: activeVersion.maxTarget,
      fallbackStart: activeVersion.startValue,
    );

    final metricEvals = <GoalMetricEvaluation>[];
    final overallBreakdown = <String, double>{};

    final bounds = GoalPeriodCalculator.resolveBoundaries(goal);

    for (final metric in metrics) {
      final target = targetsMap[metric.id] ?? targetsMap['default'] ?? const GoalMetricTarget();
      final eval = evaluateFormula(
        formula: metric.formula,
        logs: logsInWindow,
        fieldLabels: fieldLabels,
        windowStart: period.start,
        windowEnd: period.end,
        referenceNow: referenceNow,
        startOfDay: bounds.startOfDay,
        firstDayOfWeek: bounds.firstDayOfWeek,
        startOfMonthDay: bounds.startOfMonthDay,
      );

      overallBreakdown.addAll(eval.breakdown);

      final cond = target.condition ?? metric.targetCondition;
      final val = eval.result;
      if (val == null) {
        final status = cond == GoalCondition.atMost
            ? PeriodEvaluationStatus.met
            : (period.isCurrent
                ? PeriodEvaluationStatus.inProgress
                : (logsInWindow.isEmpty ? PeriodEvaluationStatus.noData : PeriodEvaluationStatus.missed));
        metricEvals.add(GoalMetricEvaluation(
          metric: metric,
          target: target,
          evaluatedValue: null,
          status: status,
          progress: 0.0,
          breakdown: eval.breakdown,
        ));
        continue;
      }

      bool isMet = false;
      double progress = 0.0;
      switch (cond) {
        case GoalCondition.atLeast:
          final tgt = target.targetValue ?? activeVersion.targetValue;
          if (tgt != null && tgt > 0) {
            isMet = val >= tgt;
            progress = (val / tgt) < 0.0 ? 0.0 : (val / tgt);
          } else {
            isMet = val >= (tgt ?? 0.0);
            progress = isMet ? 1.0 : 0.0;
          }
          break;

        case GoalCondition.atMost:
          final tgt = target.targetValue ?? target.maxTarget ?? activeVersion.targetValue ?? activeVersion.maxTarget;
          if (tgt != null && tgt > 0) {
            isMet = val <= tgt;
            progress = (val / tgt) < 0.0 ? 0.0 : (val / tgt);
          } else {
            isMet = val <= (tgt ?? 0.0);
            progress = isMet ? 1.0 : 0.0;
          }
          break;
      }

      PeriodEvaluationStatus mStatus;
      if (cond == GoalCondition.atMost) {
        final tgt = target.targetValue ?? target.maxTarget ?? activeVersion.targetValue ?? activeVersion.maxTarget;
        if (tgt != null && val > tgt) {
          // Exceeded spending budget / limit!
          mStatus = PeriodEvaluationStatus.exceeded;
        } else {
          // Within upper limit -> Met!
          mStatus = PeriodEvaluationStatus.met;
        }
      } else {
        if (period.isCurrent) {
          mStatus = isMet ? PeriodEvaluationStatus.met : PeriodEvaluationStatus.inProgress;
        } else {
          mStatus = isMet ? PeriodEvaluationStatus.met : PeriodEvaluationStatus.missed;
        }
      }

      metricEvals.add(GoalMetricEvaluation(
        metric: metric,
        target: target,
        evaluatedValue: val,
        status: mStatus,
        progress: progress,
        breakdown: eval.breakdown,
      ));
    }

    // Determine overall evaluation
    final primaryEval = metricEvals.isNotEmpty ? metricEvals.first : null;
    final anyExceeded = metricEvals.any((e) => e.status == PeriodEvaluationStatus.exceeded);
    final allMet = metricEvals.isNotEmpty && metricEvals.every((e) => e.status == PeriodEvaluationStatus.met);
    final anyMissed = metricEvals.any((e) => e.status == PeriodEvaluationStatus.missed);
    final anyNoData = metricEvals.any((e) => e.status == PeriodEvaluationStatus.noData);

    PeriodEvaluationStatus overallStatus;
    if (metricEvals.isEmpty) {
      overallStatus = PeriodEvaluationStatus.noData;
    } else if (anyExceeded) {
      overallStatus = PeriodEvaluationStatus.exceeded;
    } else if (allMet) {
      overallStatus = PeriodEvaluationStatus.met;
    } else if (anyMissed) {
      overallStatus = PeriodEvaluationStatus.missed;
    } else if (period.isCurrent) {
      overallStatus = PeriodEvaluationStatus.inProgress;
    } else if (anyNoData) {
      overallStatus = PeriodEvaluationStatus.noData;
    } else {
      overallStatus = PeriodEvaluationStatus.missed;
    }

    final avgProgress = metricEvals.isNotEmpty
        ? (metricEvals.map((e) => e.progress).reduce((a, b) => a + b) / metricEvals.length)
        : 0.0;

    return GoalPeriodEvaluation(
      period: period,
      activeVersion: activeVersion,
      evaluatedValue: primaryEval?.evaluatedValue,
      status: overallStatus,
      progress: avgProgress,
      metricBreakdown: overallBreakdown,
      contributingLogs: logsInWindow,
      excludedChildLogCount: excludedChildLogCount,
      metricEvaluations: metricEvals,
    );
  }

  /// Evaluates progress for a milestone goal.
  static MilestoneEvaluation evaluateMilestone({
    required Goal goal,
    required GoalVersion activeVersion,
    required List<Log> logs,
    DateTime? referenceNow,
    Map<int, String>? fieldLabels,
  }) {
    final now = referenceNow ?? DateTime.now();
    final targetDate = activeVersion.targetDate ?? now.add(const Duration(days: 30));
    final startDate = activeVersion.effectiveFrom;

    final metrics = GoalMetricDefinition.parseList(
      goal.metricsJson,
      fallbackTitle: goal.title,
      fallbackFormula: goal.formula,
      fallbackUnit: goal.unitLabel,
      fallbackCondition: goal.targetCondition,
    );

    final targetsMap = GoalMetricTarget.parseMap(
      activeVersion.metricsTargetsJson,
      fallbackTarget: activeVersion.targetValue,
      fallbackMin: activeVersion.minTarget,
      fallbackMax: activeVersion.maxTarget,
      fallbackStart: activeVersion.startValue,
    );

    // Filter logs for this category with anti-double counting & tag filtering
    final filterResult = filterLogsForGoal(
      allLogs: logs,
      goal: goal,
      windowStart: DateTime.fromMillisecondsSinceEpoch(0),
      windowEnd: DateTime.now().add(const Duration(days: 36500)),
    );
    final catLogs = filterResult.filteredLogs;
    catLogs.sort((a, b) => b.logTime.compareTo(a.logTime));
    final latest = catLogs.isNotEmpty ? catLogs.first : null;

    final metricEvals = <GoalMetricEvaluation>[];
    double totalProgressPct = 0.0;
    bool allCompleted = true;

    final bounds = GoalPeriodCalculator.resolveBoundaries(goal);

    for (final metric in metrics) {
      final target = targetsMap[metric.id] ?? targetsMap['default'] ?? const GoalMetricTarget();
      final startVal = target.startValue ?? activeVersion.startValue ?? 0.0;
      final targetVal = target.targetValue ?? activeVersion.targetValue ?? 0.0;

      final formulaEval = evaluateFormula(
        formula: metric.formula,
        logs: catLogs,
        fieldLabels: fieldLabels,
        referenceNow: now,
        startOfDay: bounds.startOfDay,
        firstDayOfWeek: bounds.firstDayOfWeek,
        startOfMonthDay: bounds.startOfMonthDay,
      );

      final currentVal = formulaEval.result ?? startVal;
      final totalDelta = targetVal - startVal;
      final achievedDelta = currentVal - startVal;

      double progressPct = 0.0;
      bool isCompleted = false;

      if (totalDelta == 0) {
        progressPct = 100.0;
        isCompleted = true;
      } else if (totalDelta > 0) {
        progressPct = ((achievedDelta / totalDelta) * 100).clamp(0.0, 100.0);
        isCompleted = currentVal >= targetVal;
      } else {
        progressPct = ((achievedDelta / totalDelta) * 100).clamp(0.0, 100.0);
        isCompleted = currentVal <= targetVal;
      }

      if (!isCompleted) allCompleted = false;
      totalProgressPct += progressPct;

      final isPastDeadline = now.isAfter(targetDate);
      metricEvals.add(GoalMetricEvaluation(
        metric: metric,
        target: target,
        evaluatedValue: currentVal,
        status: isCompleted
            ? PeriodEvaluationStatus.met
            : (isPastDeadline ? PeriodEvaluationStatus.missed : PeriodEvaluationStatus.inProgress),
        progress: progressPct / 100.0,
        breakdown: formulaEval.breakdown,
      ));
    }

    final isPastDeadline = now.isAfter(targetDate);
    final daysRemaining = targetDate.difference(now).inDays;
    final primaryTarget = targetsMap[metrics.first.id] ?? targetsMap['default'] ?? const GoalMetricTarget();
    final primaryEval = metricEvals.isNotEmpty ? metricEvals.first : null;
    final avgProgressPct = metricEvals.isNotEmpty ? (totalProgressPct / metricEvals.length) : 0.0;

    return MilestoneEvaluation(
      startValue: primaryTarget.startValue ?? activeVersion.startValue ?? 0.0,
      currentValue: primaryEval?.evaluatedValue,
      targetValue: primaryTarget.targetValue ?? activeVersion.targetValue ?? 0.0,
      startDate: startDate,
      targetDate: targetDate,
      progressPercentage: avgProgressPct,
      daysRemaining: daysRemaining < 0 ? 0 : daysRemaining,
      isCompleted: allCompleted,
      isPastDeadline: isPastDeadline,
      latestLog: latest,
      consideredLogs: catLogs,
      metricEvaluations: metricEvals,
    );
  }
}
