import 'package:flutter/material.dart';

import '../blocs/preferences/preferences_state.dart';
import '../database/database.dart';
import '../models/custom_dashboard_models.dart';
import '../models/goal_dashboard_models.dart';
import '../models/goal_models.dart';
import 'goal_dashboard_calculator.dart';
import 'goal_evaluator.dart';
import 'goal_period_calculator.dart';

/// A single slice in a Composition (Tag Pie) custom dashboard.
class TagPieSlice {
  final String tag;
  final double value;
  final double percentage;
  final int logCount;
  final bool isUntagged;
  final bool isOther;

  const TagPieSlice({
    required this.tag,
    required this.value,
    required this.percentage,
    required this.logCount,
    this.isUntagged = false,
    this.isOther = false,
  });
}

/// Computed dataset for a [CustomDashboardVariant.composition] card.
class TagPieData {
  final GoalPeriodWindow? period;
  final String periodLabel;
  final double totalValue;
  final int totalLogs;
  final List<TagPieSlice> slices;
  final bool canGoForward;

  const TagPieData({
    required this.period,
    required this.periodLabel,
    required this.totalValue,
    required this.totalLogs,
    required this.slices,
    required this.canGoForward,
  });
}

/// One period bucket in a Composition stacked-bar history chart.
class CompositionHistoryBucket {
  final GoalPeriodWindow period;
  final Map<String, double> tagValues;
  final double total;

  const CompositionHistoryBucket({
    required this.period,
    required this.tagValues,
    required this.total,
  });
}

/// Computed stacked-bar dataset for Composition History.
class CompositionHistoryData {
  final List<String> tags;
  final List<CompositionHistoryBucket> buckets;

  const CompositionHistoryData({
    required this.tags,
    required this.buckets,
  });
}

/// Lifecycle bucket for a scheduled entry in an Upcoming dashboard.
enum UpcomingLogStatus { overdue, dueToday, scheduled }

/// Enriched upcoming scheduled log entry with resolved template and value.
class UpcomingLogItem {
  final ScheduledLog scheduledLog;
  final Template? template;
  final UpcomingLogStatus status;
  final double value;

  const UpcomingLogItem({
    required this.scheduledLog,
    required this.template,
    required this.status,
    required this.value,
  });
}

/// Computed dataset for a [CustomDashboardVariant.upcoming] card.
class UpcomingLogsData {
  final GoalPeriodWindow? period;
  final String periodLabel;
  final double totalValue;
  final double overdueTotal;
  final double dueTodayTotal;
  final double scheduledTotal;
  final int overdueCount;
  final int dueTodayCount;
  final int scheduledCount;
  final List<UpcomingLogItem> items;
  final bool canGoBack;

  const UpcomingLogsData({
    required this.period,
    required this.periodLabel,
    required this.totalValue,
    required this.overdueTotal,
    required this.dueTodayTotal,
    required this.scheduledTotal,
    required this.overdueCount,
    required this.dueTodayCount,
    required this.scheduledCount,
    required this.items,
    this.canGoBack = false,
  });

  int get totalCount => overdueCount + dueTodayCount + scheduledCount;
}

/// Computed metric value for a [CustomDashboardVariant.summary] card.
class SummaryMetricValue {
  final GoalMetricDefinition metric;
  final double value;

  const SummaryMetricValue({
    required this.metric,
    required this.value,
  });
}

/// Pure computation helpers for goal-free Custom Dashboards.
class CustomDashboardCalculator {
  static const Set<String> _systemTagNames = {
    'imported',
    'repetitive',
    'automation',
    'no tag',
    'notag',
  };

  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Returns true when [tagName] is an internal system tag that must be hidden
  /// from dashboard tag selection, primary tag priority, and pie slices.
  static bool isSystemTag(String tagName) {
    return _systemTagNames.contains(tagName.trim().toLowerCase());
  }

  /// Extracts non-system tags from [log] in priority order.
  static List<String> extractNonSystemTags(Log log) {
    return GoalEvaluator.extractLogTags(log)
        .where((t) => !isSystemTag(t))
        .toList();
  }

  /// Extracts non-system tags from [s] in priority order.
  static List<String> extractNonSystemTagsFromScheduled(ScheduledLog s) {
    return [
      s.tag1, s.tag2, s.tag3, s.tag4, s.tag5,
      s.tag6, s.tag7, s.tag8, s.tag9, s.tag10,
    ]
        .where((t) => t != null && t.trim().isNotEmpty)
        .map((t) => t!.trim())
        .where((t) => !isSystemTag(t))
        .toList();
  }

  /// Resolves the period window at [periodOffset] (`0` = current, `-1` = previous, `+1` = next).
  static ({GoalPeriodWindow? window, String label, bool canGoForward})
      resolvePeriodWindow({
    required GoalFrequency? frequency,
    int periodOffset = 0,
    bool allowFuture = false,
    PreferencesState? prefs,
    DateTime? nowOverride,
  }) {
    if (frequency == null) {
      return (window: null, label: 'All Time', canGoForward: false);
    }

    final now = nowOverride ?? DateTime.now();
    final safeOffset = (!allowFuture && periodOffset > 0) ? 0 : periodOffset;
    final sod = prefs?.startOfDayTime ?? const TimeOfDay(hour: 0, minute: 0);
    final fdow = prefs?.firstDayOfWeek.isoWeekday ?? DateTime.monday;
    final som = prefs?.startOfMonthDay ?? 1;
    final soy = prefs?.startOfYearMonth ?? 1;

    DateTime targetRef;
    switch (frequency) {
      case GoalFrequency.daily:
        targetRef = now.add(Duration(days: safeOffset));
        break;
      case GoalFrequency.weekly:
        targetRef = now.add(Duration(days: safeOffset * 7));
        break;
      case GoalFrequency.monthly:
        targetRef = DateTime(
          now.year,
          now.month + safeOffset,
          now.day.clamp(1, 28),
          now.hour,
          now.minute,
        );
        break;
      case GoalFrequency.yearly:
        targetRef = DateTime(
          now.year + safeOffset,
          now.month,
          now.day.clamp(1, 28),
          now.hour,
          now.minute,
        );
        break;
    }

    final win = GoalPeriodCalculator.computeWindowForDate(
      frequency: frequency,
      targetDate: targetRef,
      referenceNow: now,
      startOfDay: sod,
      firstDayOfWeek: fdow,
      startOfMonthDay: som,
      startOfYearMonth: soy,
    );

    final label = formatWindowLabel(frequency, win);
    return (window: win, label: label, canGoForward: safeOffset < 0);
  }

  /// Formats a human-friendly period label for [frequency] and [win].
  static String formatWindowLabel(
    GoalFrequency? frequency,
    GoalPeriodWindow? win,
  ) {
    if (frequency == null || win == null) return 'All Time';
    final s = win.start;
    switch (frequency) {
      case GoalFrequency.daily:
        return '${_monthNames[s.month - 1]} ${s.day}, ${s.year}';
      case GoalFrequency.weekly:
        final e = win.end;
        return '${_monthNames[s.month - 1]} ${s.day} – ${_monthNames[e.month - 1]} ${e.day}';
      case GoalFrequency.monthly:
        return '${_monthNames[s.month - 1]} ${s.year}';
      case GoalFrequency.yearly:
        return '${s.year}';
    }
  }

  /// Returns filtered logs for [config] within optional [windowStart]..[windowEnd].
  static List<Log> getContributingLogs({
    required CustomDashboardConfig config,
    required List<Log> allLogs,
    DateTime? windowStart,
    DateTime? windowEnd,
  }) {
    Map<String, String>? parentTemplateLookup;

    final selectedLower =
        config.selectedTags.map((e) => e.trim().toLowerCase()).toSet();
    final excludeLower =
        config.excludeTags.map((e) => e.trim().toLowerCase()).toSet();

    final out = <Log>[];
    for (final log in allLogs) {
      if (!config.matchesTemplate(log.templateId)) {
        continue;
      }
      if (windowStart != null && log.logTime.isBefore(windowStart)) {
        continue;
      }
      if (windowEnd != null && log.logTime.isAfter(windowEnd)) {
        continue;
      }
      if (log.parentLogId != null && log.parentLogId!.isNotEmpty) {
        parentTemplateLookup ??= {
          for (final l in allLogs) l.id: l.templateId,
        };
        if (parentTemplateLookup[log.parentLogId!] == log.templateId) {
          continue;
        }
      }

      if (excludeLower.isNotEmpty || selectedLower.isNotEmpty) {
        final nonSysTags = extractNonSystemTags(log);
        if (excludeLower.isNotEmpty &&
            nonSysTags.any((t) => excludeLower.contains(t.toLowerCase()))) {
          continue;
        }
        if (selectedLower.isNotEmpty &&
            !nonSysTags.any((t) => selectedLower.contains(t.toLowerCase()))) {
          continue;
        }
      }
      out.add(log);
    }
    return out;
  }

  /// Computes tag contribution slices for [CustomDashboardVariant.composition].
  static TagPieData computeTagPie({
    required CustomDashboardConfig config,
    required Map<String, Template> templateMap,
    required List<Log> allLogs,
    int periodOffset = 0,
    PreferencesState? prefs,
    DateTime? nowOverride,
    int maxDirectSlices = 5,
    bool alreadyFilteredByConfig = false,
  }) {
    final resolved = resolvePeriodWindow(
      frequency: config.frequency,
      periodOffset: periodOffset,
      prefs: prefs,
      nowOverride: nowOverride,
    );

    final List<Log> logs;
    if (alreadyFilteredByConfig) {
      final ws = resolved.window?.start;
      final we = resolved.window?.end;
      logs = (ws == null && we == null)
          ? allLogs
          : [
              for (final log in allLogs)
                if ((ws == null || !log.logTime.isBefore(ws)) &&
                    (we == null || !log.logTime.isAfter(we)))
                  log,
            ];
    } else {
      logs = getContributingLogs(
        config: config,
        allLogs: allLogs,
        windowStart: resolved.window?.start,
        windowEnd: resolved.window?.end,
      );
    }

    final selectedLower =
        config.selectedTags.map((e) => e.trim().toLowerCase()).toSet();
    final tagSums = <String, double>{};
    final tagCounts = <String, int>{};
    double untaggedSum = 0;
    int untaggedCount = 0;

    final primaryMetric = config.effectiveMetrics.first;
    final trimmedFormula = primaryMetric.formula.trim();
    final isCount = trimmedFormula.toUpperCase() == 'COUNT';
    final fieldLabelsCache = <String, Map<int, String>>{};
    final fieldIndexCache = <String, int?>{};

    // Pre-parse simple single-token formulas (e.g. SUM(numeric1), AVG(Amount))
    // so we read the numeric field directly instead of invoking regex + map
    // allocations for every log in the period.
    String? simpleFieldRef;
    bool useSimpleFieldFastPath = false;
    if (!isCount && trimmedFormula.isNotEmpty) {
      final matches = GoalEvaluator.metricTokenRegex.allMatches(trimmedFormula);
      if (matches.length == 1 && matches.first.group(0)?.trim() == trimmedFormula) {
        final m = matches.first;
        if (m.group(3) != null) {
          useSimpleFieldFastPath = true;
          simpleFieldRef = null;
        } else {
          final aggType = m.group(1)!.toUpperCase();
          if (aggType == 'SUM' ||
              aggType == 'AVG' ||
              aggType == 'MIN' ||
              aggType == 'MAX' ||
              aggType == 'LATEST') {
            useSimpleFieldFastPath = true;
            simpleFieldRef = m.group(2);
          }
        }
      }
    }

    Map<int, String> labelsFor(String templateId) {
      return fieldLabelsCache.putIfAbsent(templateId, () {
        final t = templateMap[templateId];
        return t != null
            ? GoalEvaluator.extractFieldLabels(t)
            : const <int, String>{};
      });
    }

    int? fieldIndexFor(String templateId) {
      return fieldIndexCache.putIfAbsent(templateId, () {
        if (simpleFieldRef == null) return null;
        return GoalEvaluator.resolveFieldIndex(
          simpleFieldRef,
          labelsFor(templateId),
        );
      });
    }

    double logContribution(Log log) {
      if (isCount) return 1.0;
      if (useSimpleFieldFastPath) {
        if (simpleFieldRef == null) return 1.0;
        final idx = fieldIndexFor(log.templateId);
        if (idx == null) return 0.0;
        return _extractNumericField(log, idx) ?? 0.0;
      }
      final res = GoalEvaluator.evaluateFormula(
        formula: trimmedFormula,
        logs: [log],
        fieldLabels: labelsFor(log.templateId),
      );
      return res.result ?? 0.0;
    }

    double overallTotal = 0;
    for (final log in logs) {
      final contrib = logContribution(log);
      if (contrib <= 0 && !isCount) continue;

      var tags = extractNonSystemTags(log);
      if (selectedLower.isNotEmpty) {
        tags = tags
            .where((t) => selectedLower.contains(t.toLowerCase()))
            .toList();
      }

      if (tags.isEmpty) {
        if (selectedLower.isEmpty) {
          untaggedSum += contrib;
          untaggedCount++;
          overallTotal += contrib;
        }
        continue;
      }

      if (config.tagMultiMode == TagMultiMode.primaryOnly) {
        final primary = tags.first;
        tagSums[primary] = (tagSums[primary] ?? 0.0) + contrib;
        tagCounts[primary] = (tagCounts[primary] ?? 0) + 1;
        overallTotal += contrib;
      } else {
        for (final t in tags) {
          tagSums[t] = (tagSums[t] ?? 0.0) + contrib;
          tagCounts[t] = (tagCounts[t] ?? 0) + 1;
          overallTotal += contrib;
        }
      }
    }

    final rawSlices =
        <({String tag, double value, int count, bool isUntagged})>[];
    for (final entry in tagSums.entries) {
      final sum = entry.value;
      if (sum > 0) {
        rawSlices.add((
          tag: entry.key,
          value: sum,
          count: tagCounts[entry.key] ?? 0,
          isUntagged: false,
        ));
      }
    }
    if (untaggedSum > 0) {
      rawSlices.add((
        tag: 'Untagged',
        value: untaggedSum,
        count: untaggedCount,
        isUntagged: true,
      ));
    }

    rawSlices.sort((a, b) => b.value.compareTo(a.value));

    final slices = <TagPieSlice>[];
    if (overallTotal > 0) {
      final top = rawSlices.take(maxDirectSlices).toList();
      final rest = rawSlices.skip(maxDirectSlices).toList();

      for (final item in top) {
        slices.add(
          TagPieSlice(
            tag: item.tag,
            value: item.value,
            percentage: (item.value / overallTotal) * 100.0,
            logCount: item.count,
            isUntagged: item.isUntagged,
          ),
        );
      }

      if (rest.isNotEmpty) {
        double otherVal = 0;
        int otherCount = 0;
        for (final item in rest) {
          otherVal += item.value;
          otherCount += item.count;
        }
        slices.add(
          TagPieSlice(
            tag: 'Other',
            value: otherVal,
            percentage: (otherVal / overallTotal) * 100.0,
            logCount: otherCount,
            isOther: true,
          ),
        );
      }
    }

    return TagPieData(
      period: resolved.window,
      periodLabel: resolved.label,
      totalValue: overallTotal,
      totalLogs: logs.length,
      slices: slices,
      canGoForward: resolved.canGoForward,
    );
  }

  /// Computes stacked-bar Composition History across periods with D/W/M rollup.
  static CompositionHistoryData computeCompositionHistory({
    required CustomDashboardConfig config,
    required Map<String, Template> templateMap,
    required List<Log> allLogs,
    PreferencesState? prefs,
    DateTime? nowOverride,
    int maxDirectTags = 5,
  }) {
    final now = nowOverride ?? DateTime.now();
    final effectiveFreq = _resolveEffectiveFrequency(config);
    final logs = getContributingLogs(
      config: config,
      allLogs: allLogs,
      windowEnd: now,
    );

    DateTime start = now;
    for (final l in logs) {
      if (l.logTime.isBefore(start)) start = l.logTime;
    }
    if (logs.isEmpty) start = config.createdAt;

    final sod = prefs?.startOfDayTime ?? const TimeOfDay(hour: 0, minute: 0);
    final fdow = prefs?.firstDayOfWeek.isoWeekday ?? DateTime.monday;
    final som = prefs?.startOfMonthDay ?? 1;
    final soy = prefs?.startOfYearMonth ?? 1;

    // computePeriodWindows returns newest-first; reverse for chronological ASC left-to-right.
    final windows = GoalPeriodCalculator.computePeriodWindows(
      frequency: effectiveFreq,
      startDate: start,
      endDate: now,
      referenceNow: now,
      startOfDay: sod,
      firstDayOfWeek: fdow,
      startOfMonthDay: som,
      startOfYearMonth: soy,
      maxPeriods: 120,
    ).reversed.toList();

    final selectedLower =
        config.selectedTags.map((e) => e.trim().toLowerCase()).toSet();
    final primaryMetric = config.effectiveMetrics.first;
    final isCount = primaryMetric.formula.trim().toUpperCase() == 'COUNT';
    final singleTid = config.effectiveTemplateIds.length == 1
        ? config.effectiveTemplateIds.first
        : null;
    final template = singleTid != null ? templateMap[singleTid] : null;
    final fieldLabels = template != null
        ? GoalEvaluator.extractFieldLabels(template)
        : const <int, String>{};

    double logContribution(Log log) {
      if (isCount) return 1.0;
      final t = template ?? templateMap[log.templateId];
      final labels =
          t != null ? GoalEvaluator.extractFieldLabels(t) : fieldLabels;
      final res = GoalEvaluator.evaluateFormula(
        formula: primaryMetric.formula,
        logs: [log],
        fieldLabels: labels,
      );
      return res.result ?? 0.0;
    }

    // Track overall tag totals to pick consistent top tags across all stacked bars.
    final globalTagTotals = <String, double>{};
    final perBucketRaw = <({GoalPeriodWindow win, Map<String, double> map})>[];

    for (final win in windows) {
      final bucketMap = <String, double>{};
      final periodLogs = logs.where(
        (l) => !l.logTime.isBefore(win.start) && !l.logTime.isAfter(win.end),
      );
      for (final log in periodLogs) {
        final contrib = logContribution(log);
        if (contrib <= 0 && !isCount) continue;
        var tags = extractNonSystemTags(log);
        if (selectedLower.isNotEmpty) {
          tags = tags
              .where((t) => selectedLower.contains(t.toLowerCase()))
              .toList();
        }
        if (tags.isEmpty) {
          if (selectedLower.isEmpty) {
            bucketMap['Untagged'] = (bucketMap['Untagged'] ?? 0) + contrib;
            globalTagTotals['Untagged'] =
                (globalTagTotals['Untagged'] ?? 0) + contrib;
          }
          continue;
        }
        if (config.tagMultiMode == TagMultiMode.primaryOnly) {
          final tag = tags.first;
          bucketMap[tag] = (bucketMap[tag] ?? 0) + contrib;
          globalTagTotals[tag] = (globalTagTotals[tag] ?? 0) + contrib;
        } else {
          for (final tag in tags) {
            bucketMap[tag] = (bucketMap[tag] ?? 0) + contrib;
            globalTagTotals[tag] = (globalTagTotals[tag] ?? 0) + contrib;
          }
        }
      }
      perBucketRaw.add((win: win, map: bucketMap));
    }

    final sortedTags = globalTagTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topTags = sortedTags.take(maxDirectTags).map((e) => e.key).toList();
    final hasOther = sortedTags.length > maxDirectTags;
    final orderedTags = [...topTags, if (hasOther) 'Other'];

    final buckets = <CompositionHistoryBucket>[];
    for (final entry in perBucketRaw) {
      final merged = <String, double>{};
      double total = 0;
      for (final kv in entry.map.entries) {
        final key = topTags.contains(kv.key) ? kv.key : 'Other';
        merged[key] = (merged[key] ?? 0) + kv.value;
        total += kv.value;
      }
      buckets.add(
        CompositionHistoryBucket(
          period: entry.win,
          tagValues: merged,
          total: total,
        ),
      );
    }

    return CompositionHistoryData(tags: orderedTags, buckets: buckets);
  }

  /// Computes upcoming/overdue/scheduled totals & items for [CustomDashboardVariant.upcoming].
  static UpcomingLogsData computeUpcomingLogs({
    required CustomDashboardConfig config,
    required Map<String, Template> templateMap,
    required List<ScheduledLog> scheduledLogs,
    int periodOffset = 0,
    PreferencesState? prefs,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final safeOffset = periodOffset < 0 ? 0 : periodOffset;
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    final resolved = resolvePeriodWindow(
      frequency: config.frequency,
      periodOffset: safeOffset,
      allowFuture: true,
      prefs: prefs,
      nowOverride: now,
    );

    final primaryFormula = config.effectiveMetrics.first.formula;
    final isCount = primaryFormula.trim().toUpperCase() == 'COUNT';
    final selectedLower =
        config.selectedTags.map((e) => e.trim().toLowerCase()).toSet();
    final excludeLower =
        config.excludeTags.map((e) => e.trim().toLowerCase()).toSet();

    final items = <UpcomingLogItem>[];
    double overdueTotal = 0;
    double dueTodayTotal = 0;
    double scheduledTotal = 0;
    int overdueCount = 0;
    int dueTodayCount = 0;
    int scheduledCount = 0;

    for (final s in scheduledLogs) {
      if (!config.matchesTemplate(s.templateId)) {
        continue;
      }
      final sTags = extractNonSystemTagsFromScheduled(s);
      if (excludeLower.isNotEmpty &&
          sTags.any((t) => excludeLower.contains(t.toLowerCase()))) {
        continue;
      }
      if (selectedLower.isNotEmpty &&
          !sTags.any((t) => selectedLower.contains(t.toLowerCase()))) {
        continue;
      }

      final isOverdue = s.scheduledDate.isBefore(todayStart);
      if (isOverdue && (!config.includeOverdue || safeOffset > 0)) continue;

      if (!isOverdue && resolved.window != null) {
        if (safeOffset > 0 && s.scheduledDate.isBefore(resolved.window!.start)) {
          continue;
        }
        if (s.scheduledDate.isAfter(resolved.window!.end)) continue;
      }

      final UpcomingLogStatus status;
      if (isOverdue) {
        status = UpcomingLogStatus.overdue;
      } else if (!s.scheduledDate.isAfter(todayEnd)) {
        status = UpcomingLogStatus.dueToday;
      } else {
        status = UpcomingLogStatus.scheduled;
      }

      final template = templateMap[s.templateId];
      final value = isCount
          ? 1.0
          : _evaluateScheduledNumeric(s, template, primaryFormula);

      switch (status) {
        case UpcomingLogStatus.overdue:
          overdueTotal += value;
          overdueCount++;
          break;
        case UpcomingLogStatus.dueToday:
          dueTodayTotal += value;
          dueTodayCount++;
          break;
        case UpcomingLogStatus.scheduled:
          scheduledTotal += value;
          scheduledCount++;
          break;
      }

      items.add(
        UpcomingLogItem(
          scheduledLog: s,
          template: template,
          status: status,
          value: value,
        ),
      );
    }

    items.sort(
      (a, b) =>
          a.scheduledLog.scheduledDate.compareTo(b.scheduledLog.scheduledDate),
    );

    return UpcomingLogsData(
      period: resolved.window,
      periodLabel: resolved.label,
      totalValue: overdueTotal + dueTodayTotal + scheduledTotal,
      overdueTotal: overdueTotal,
      dueTodayTotal: dueTodayTotal,
      scheduledTotal: scheduledTotal,
      overdueCount: overdueCount,
      dueTodayCount: dueTodayCount,
      scheduledCount: scheduledCount,
      items: items,
      canGoBack: safeOffset > 0,
    );
  }

  /// Computes future period bars for [CustomDashboardVariant.upcoming] (no D/W/M toggle).
  ///
  /// Overdue entries are included in the first (current) period bar (`index == 0`);
  /// subsequent bars include only scheduled logs due in that future period.
  static HistoricSeriesData computeUpcomingFutureSeries({
    required CustomDashboardConfig config,
    required Map<String, Template> templateMap,
    required List<ScheduledLog> scheduledLogs,
    PreferencesState? prefs,
    DateTime? nowOverride,
    int futurePeriods = 10,
  }) {
    final now = nowOverride ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final freq = config.frequency ?? GoalFrequency.monthly;
    final sod = prefs?.startOfDayTime ?? const TimeOfDay(hour: 0, minute: 0);
    final primaryFormula = config.effectiveMetrics.first.formula;
    final isCount = primaryFormula.trim().toUpperCase() == 'COUNT';
    final selectedLower =
        config.selectedTags.map((e) => e.trim().toLowerCase()).toSet();
    final excludeLower =
        config.excludeTags.map((e) => e.trim().toLowerCase()).toSet();

    final filtered = scheduledLogs.where((s) {
      if (!config.matchesTemplate(s.templateId)) {
        return false;
      }
      final sTags = extractNonSystemTagsFromScheduled(s);
      if (excludeLower.isNotEmpty &&
          sTags.any((t) => excludeLower.contains(t.toLowerCase()))) {
        return false;
      }
      if (selectedLower.isNotEmpty &&
          !sTags.any((t) => selectedLower.contains(t.toLowerCase()))) {
        return false;
      }
      return true;
    }).toList();

    final metricInfo = DashboardMetricInfo(
      metricId: 'upcoming_${config.id}',
      name: config.title,
      formula: primaryFormula,
      condition: GoalCondition.atLeast,
    );

    final buckets = <HistoricPeriodBucket>[];
    for (int offset = 0; offset < futurePeriods; offset++) {
      final resolved = resolvePeriodWindow(
        frequency: freq,
        periodOffset: offset,
        allowFuture: true,
        prefs: prefs,
        nowOverride: now,
      );
      final win = resolved.window!;
      double sum = 0;
      int count = 0;

      for (final s in filtered) {
        final isOverdue = s.scheduledDate.isBefore(todayStart);
        final inWindow = !s.scheduledDate.isBefore(win.start) &&
            !s.scheduledDate.isAfter(win.end);

        // Overdue items are attributed solely to the current (first) period.
        final includeInBucket =
            offset == 0 ? (inWindow || (config.includeOverdue && isOverdue)) : inWindow;
        if (!includeInBucket) continue;

        final template = templateMap[s.templateId];
        sum += isCount ? 1.0 : _evaluateScheduledNumeric(s, template, primaryFormula);
        count++;
      }

      buckets.add(
        HistoricPeriodBucket(
          period: win,
          metricValues: {metricInfo.metricId: count > 0 ? sum : 0.0},
          metricTargets: {metricInfo.metricId: null},
          metricStatuses: {
            metricInfo.metricId: count == 0
                ? PeriodEvaluationStatus.noData
                : PeriodEvaluationStatus.inProgress,
          },
          logCount: count,
          daysInPeriod: GoalPeriodCalculator.daysElapsedInWindow(
            windowStart: win.start,
            windowEnd: win.end,
            referenceNow: win.end,
            startOfDay: sod,
          ),
        ),
      );
    }

    return HistoricSeriesData(
      metrics: [metricInfo],
      buckets: buckets,
      versionMarkers: const [],
    );
  }

  /// Evaluates all metrics for [CustomDashboardVariant.summary].
  static ({
    List<SummaryMetricValue> values,
    int logCount,
    String periodLabel,
  }) computeSummaryValues({
    required CustomDashboardConfig config,
    required Map<String, Template> templateMap,
    required List<Log> allLogs,
    PreferencesState? prefs,
    DateTime? nowOverride,
  }) {
    final resolved = resolvePeriodWindow(
      frequency: config.frequency,
      periodOffset: 0,
      prefs: prefs,
      nowOverride: nowOverride,
    );
    final logs = getContributingLogs(
      config: config,
      allLogs: allLogs,
      windowStart: resolved.window?.start,
      windowEnd: resolved.window?.end,
    );
    final results = <SummaryMetricValue>[];
    final singleTid = config.effectiveTemplateIds.length == 1
        ? config.effectiveTemplateIds.first
        : null;
    for (final m in config.effectiveMetrics) {
      final v = _evaluateFormulaForLogs(
        formula: m.formula,
        templateId: singleTid,
        templateMap: templateMap,
        logs: logs,
      );
      results.add(SummaryMetricValue(metric: m, value: v ?? 0.0));
    }
    return (
      values: results,
      logCount: logs.length,
      periodLabel: resolved.label,
    );
  }

  /// Computes period-by-period series for [CustomDashboardVariant.summary] History.
  static HistoricSeriesData computeSummaryHistory({
    required CustomDashboardConfig config,
    required Map<String, Template> templateMap,
    required List<Log> allLogs,
    PreferencesState? prefs,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final effectiveFreq = _resolveEffectiveFrequency(config);
    final logs = getContributingLogs(
      config: config,
      allLogs: allLogs,
      windowEnd: now,
    );

    DateTime start = now;
    for (final l in logs) {
      if (l.logTime.isBefore(start)) start = l.logTime;
    }
    if (logs.isEmpty) start = config.createdAt;

    final sod = prefs?.startOfDayTime ?? const TimeOfDay(hour: 0, minute: 0);
    final fdow = prefs?.firstDayOfWeek.isoWeekday ?? DateTime.monday;
    final som = prefs?.startOfMonthDay ?? 1;
    final soy = prefs?.startOfYearMonth ?? 1;

    // computePeriodWindows returns newest-first; reverse for chronological ASC left-to-right.
    final windows = GoalPeriodCalculator.computePeriodWindows(
      frequency: effectiveFreq,
      startDate: start,
      endDate: now,
      referenceNow: now,
      startOfDay: sod,
      firstDayOfWeek: fdow,
      startOfMonthDay: som,
      startOfYearMonth: soy,
      maxPeriods: 240,
    ).reversed.toList();

    final metrics = [
      for (final m in config.effectiveMetrics)
        DashboardMetricInfo(
          metricId: m.id,
          name: m.name.isNotEmpty ? m.name : config.title,
          formula: m.formula,
          condition: m.targetCondition,
        ),
    ];

    final buckets = <HistoricPeriodBucket>[];
    for (final win in windows) {
      final periodLogs = logs
          .where((l) => !l.logTime.isBefore(win.start) && !l.logTime.isAfter(win.end))
          .toList();
      final metricValues = <String, double?>{};
      final metricTargets = <String, double?>{};
      final metricStatuses = <String, PeriodEvaluationStatus>{};

      final singleTid = config.effectiveTemplateIds.length == 1
          ? config.effectiveTemplateIds.first
          : null;
      for (final m in metrics) {
        metricValues[m.metricId] = _evaluateFormulaForLogs(
          formula: m.formula,
          templateId: singleTid,
          templateMap: templateMap,
          logs: periodLogs,
        );
        metricTargets[m.metricId] = null;
        metricStatuses[m.metricId] = periodLogs.isEmpty
            ? PeriodEvaluationStatus.noData
            : PeriodEvaluationStatus.inProgress;
      }

      buckets.add(
        HistoricPeriodBucket(
          period: win,
          metricValues: metricValues,
          metricTargets: metricTargets,
          metricStatuses: metricStatuses,
          logCount: periodLogs.length,
          daysInPeriod: GoalPeriodCalculator.daysElapsedInWindow(
            windowStart: win.start,
            windowEnd: win.end,
            referenceNow: win.end,
            startOfDay: sod,
          ),
        ),
      );
    }

    return HistoricSeriesData(
      metrics: metrics,
      buckets: buckets,
      versionMarkers: const [],
    );
  }

  static GoalFrequency _resolveEffectiveFrequency(CustomDashboardConfig config) {
    final nativeFreq = config.frequency ?? GoalFrequency.monthly;
    return switch (config.aggregation) {
      DashboardAggregation.auto => nativeFreq,
      DashboardAggregation.daily => GoalFrequency.daily,
      DashboardAggregation.weekly => GoalFrequency.weekly,
      DashboardAggregation.monthly => GoalFrequency.monthly,
      DashboardAggregation.yearly => GoalFrequency.yearly,
    };
  }

  static double? _evaluateFormulaForLogs({
    required String formula,
    required String? templateId,
    required Map<String, Template> templateMap,
    required List<Log> logs,
  }) {
    if (logs.isEmpty) {
      return formula.trim().toUpperCase() == 'COUNT' ? 0.0 : null;
    }
    if (formula.trim().toUpperCase() == 'COUNT') {
      return logs.length.toDouble();
    }
    if (templateId != null && templateMap[templateId] != null) {
      final res = GoalEvaluator.evaluateFormula(
        formula: formula,
        logs: logs,
        fieldLabels: GoalEvaluator.extractFieldLabels(templateMap[templateId]!),
      );
      return res.result;
    }
    double total = 0;
    bool hasAny = false;
    final byTemplate = <String, List<Log>>{};
    for (final l in logs) {
      byTemplate.putIfAbsent(l.templateId, () => []).add(l);
    }
    for (final entry in byTemplate.entries) {
      final t = templateMap[entry.key];
      if (t == null) continue;
      final res = GoalEvaluator.evaluateFormula(
        formula: formula,
        logs: entry.value,
        fieldLabels: GoalEvaluator.extractFieldLabels(t),
      );
      if (res.result != null) {
        total += res.result!;
        hasAny = true;
      }
    }
    return hasAny ? total : null;
  }

  static double _evaluateScheduledNumeric(
    ScheduledLog s,
    Template? template,
    String formula,
  ) {
    final labels = template != null
        ? GoalEvaluator.extractFieldLabels(template)
        : const <int, String>{};
    final syntheticLog = Log(
      id: s.id,
      templateId: s.templateId,
      logTime: s.scheduledDate,
      numeric1: s.numeric1,
      numeric2: s.numeric2,
      numeric3: s.numeric3,
      numeric4: s.numeric4,
      numeric5: s.numeric5,
      numeric6: s.numeric6,
      numeric7: s.numeric7,
      numeric8: s.numeric8,
      numeric9: s.numeric9,
      numeric10: s.numeric10,
      createdAt: s.createdAt,
      updatedAt: s.updatedAt,
    );
    final res = GoalEvaluator.evaluateFormula(
      formula: formula,
      logs: [syntheticLog],
      fieldLabels: labels,
    );
    return res.result ?? (s.numeric1 ?? 0.0);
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
