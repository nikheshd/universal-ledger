import 'dart:convert';
import 'package:flutter/material.dart' show TimeOfDay;
import '../database/database.dart';
import '../services/preferences/preferences_service.dart';
import '../utils/duration_utils.dart';
import 'app_preferences.dart';

/// The core type of goal: recurring over a frequency or reaching a milestone deadline.
enum GoalType {
  recurring('Recurring', 'Resets every period against an aggregated target'),
  milestone('Milestone', 'Reaches a target value by a deadline from a baseline');

  final String label;
  final String description;
  const GoalType(this.label, this.description);

  static GoalType fromString(String? val) {
    if (val == null) return GoalType.recurring;
    return GoalType.values.firstWhere(
      (t) => t.name.toLowerCase() == val.trim().toLowerCase(),
      orElse: () => GoalType.recurring,
    );
  }
}

/// The evaluation condition required to meet the goal.
enum GoalCondition {
  atLeast('At least', '≥', 'Target minimum threshold'),
  atMost('At most', '≤', 'Target maximum ceiling');

  final String label;
  final String symbol;
  final String description;
  const GoalCondition(this.label, this.symbol, this.description);

  static GoalCondition fromString(String? val) {
    if (val == null) return GoalCondition.atLeast;
    final raw = val.trim();
    if (raw == '<=' || raw == '≤') return GoalCondition.atMost;
    if (raw == '>=' || raw == '≥') return GoalCondition.atLeast;
    final normalized = raw.replaceAll('_', '').replaceAll('-', '').toLowerCase();
    return GoalCondition.values.firstWhere(
      (c) => c.name.toLowerCase() == normalized,
      orElse: () => GoalCondition.atLeast,
    );
  }
}

/// Repeating evaluation frequencies for recurring goals.
enum GoalFrequency {
  daily('Daily', 'Every day'),
  weekly('Weekly', 'Every week'),
  monthly('Monthly', 'Every month'),
  yearly('Yearly', 'Every year');

  final String label;
  final String description;
  const GoalFrequency(this.label, this.description);

  static GoalFrequency? fromString(String? val) {
    if (val == null || val.trim().isEmpty) return null;
    return GoalFrequency.values.firstWhere(
      (f) => f.name.toLowerCase() == val.trim().toLowerCase(),
      orElse: () => GoalFrequency.daily,
    );
  }
}

/// Tag filtering strategy for goal calculation.
enum TagFilterMode {
  none('All Logs'),
  include('Include Tags'),
  exclude('Exclude Tags'),
  both('Include & Exclude');

  final String label;
  const TagFilterMode(this.label);

  static TagFilterMode fromString(String? val) {
    if (val == null) return TagFilterMode.none;
    return TagFilterMode.values.firstWhere(
      (m) => m.name.toLowerCase() == val.trim().toLowerCase(),
      orElse: () => TagFilterMode.none,
    );
  }
}

/// Parsed include and exclude tag filter lists for a goal.
class GoalTagFilters {
  final List<String> includeTags;
  final List<String> excludeTags;

  const GoalTagFilters({
    this.includeTags = const [],
    this.excludeTags = const [],
  });

  bool get isEmpty => includeTags.isEmpty && excludeTags.isEmpty;

  /// Parses both legacy JSON list format (`["Tag1"]`) and combined map format
  /// (`{"include": ["Dining"], "exclude": ["Office"]}`).
  static GoalTagFilters parse(String? modeStr, String? jsonStr) {
    final mode = TagFilterMode.fromString(modeStr);
    if (mode == TagFilterMode.none ||
        jsonStr == null ||
        jsonStr.trim().isEmpty) {
      return const GoalTagFilters();
    }

    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is Map) {
        final inc = (decoded['include'] as List?)
                ?.map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList() ??
            const <String>[];
        final exc = (decoded['exclude'] as List?)
                ?.map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList() ??
            const <String>[];
        return GoalTagFilters(includeTags: inc, excludeTags: exc);
      }
      if (decoded is List) {
        final list = decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (mode == TagFilterMode.include) {
          return GoalTagFilters(includeTags: list);
        } else if (mode == TagFilterMode.exclude) {
          return GoalTagFilters(excludeTags: list);
        }
      }
    } catch (_) {}
    return const GoalTagFilters();
  }

  /// Resolves the canonical [TagFilterMode] from populated include/exclude sets.
  static TagFilterMode resolveMode(
    Iterable<String> includeTags,
    Iterable<String> excludeTags,
  ) {
    final hasInc = includeTags.isNotEmpty;
    final hasExc = excludeTags.isNotEmpty;
    if (hasInc && hasExc) return TagFilterMode.both;
    if (hasInc) return TagFilterMode.include;
    if (hasExc) return TagFilterMode.exclude;
    return TagFilterMode.none;
  }

  /// Encodes include/exclude tags into JSON matching [mode].
  static String? encodeJson(
    TagFilterMode mode,
    Iterable<String> includeTags,
    Iterable<String> excludeTags,
  ) {
    final inc = includeTags.toList();
    final exc = excludeTags.toList();
    switch (mode) {
      case TagFilterMode.none:
        return null;
      case TagFilterMode.include:
        return inc.isEmpty ? null : jsonEncode(inc);
      case TagFilterMode.exclude:
        return exc.isEmpty ? null : jsonEncode(exc);
      case TagFilterMode.both:
        if (inc.isEmpty && exc.isEmpty) return null;
        return jsonEncode({'include': inc, 'exclude': exc});
    }
  }

  /// Returns true if [logTags] satisfies [includeLower] (if non-empty) and
  /// contains none of [excludeLower].
  static bool matchesTags(
    List<String> logTags,
    Set<String> includeLower,
    Set<String> excludeLower,
  ) {
    final lowerTags = logTags.map((t) => t.trim().toLowerCase()).toList();
    if (includeLower.isNotEmpty && !lowerTags.any(includeLower.contains)) {
      return false;
    }
    if (excludeLower.isNotEmpty && lowerTags.any(excludeLower.contains)) {
      return false;
    }
    return true;
  }
}

/// Evaluation result status for a recurring frequency period.
enum PeriodEvaluationStatus {
  met('Met'),
  missed('Missed'),
  inProgress('In Progress'),
  exceeded('Exceeded'),
  paused('Paused'),
  noData('No Data');

  final String label;
  const PeriodEvaluationStatus(this.label);
}

/// Represents a discrete time window for evaluating a recurring frequency period.
class GoalPeriodWindow {
  /// Start datetime of this period (inclusive).
  final DateTime start;

  /// End datetime of this period (inclusive).
  final DateTime end;

  /// User-friendly label (e.g. "Today · Nov 21", "Nov 20", "Nov 14 – Nov 20").
  final String label;

  /// Whether this window represents the current live period.
  final bool isCurrent;

  /// Whether this window has already ended.
  final bool isPast;

  /// Whether this window lies in the future.
  final bool isFuture;

  const GoalPeriodWindow({
    required this.start,
    required this.end,
    required this.label,
    required this.isCurrent,
    required this.isPast,
    required this.isFuture,
  });

  @override
  String toString() => 'GoalPeriodWindow($label: $start - $end)';
}

/// Represents a metric query configuration under a goal.
class GoalMetricDefinition {
  final String id;
  final String name;
  final String formula;
  final String? displayFormat;
  final GoalCondition targetCondition;
  final int sortOrder;

  const GoalMetricDefinition({
    required this.id,
    required this.name,
    required this.formula,
    this.displayFormat,
    this.targetCondition = GoalCondition.atLeast,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'formula': formula,
    'displayFormat': displayFormat,
    'targetCondition': targetCondition.name,
    'sortOrder': sortOrder,
  };

  factory GoalMetricDefinition.fromJson(Map<String, dynamic> json) => GoalMetricDefinition(
    id: json['id'] as String? ?? 'metric_0',
    name: json['name'] as String? ?? '',
    formula: json['formula'] as String? ?? '',
    displayFormat: json['displayFormat'] as String?,
    targetCondition: GoalCondition.fromString(json['targetCondition'] as String?),
    sortOrder: json['sortOrder'] as int? ?? 0,
  );

  /// Formats numbers compactly (e.g. 10K, 30L / 100K, 3M) or as readable duration when [isDuration] is true.
  static String formatNumber(num? val, {NumberFormatSystem? system, bool isDuration = false}) {
    if (val == null) return '-';
    if (isDuration) {
      return DurationUtils.formatAggregatedMinutes(val.toDouble());
    }
    final sys = system ?? PreferencesService.currentNumberFormatSystem;
    return sys.formatCompact(val);
  }

  /// Formats a delta value, rounding large values (100..999) to whole numbers for cleaner display.
  static String _formatDeltaNumber(double val, {NumberFormatSystem? system, bool isDuration = false}) {
    if (isDuration) {
      return DurationUtils.formatAggregatedMinutes(val);
    }
    if (val >= 100 && val < 1000) {
      final rounded = val.round();
      if (rounded >= 1000) {
        return formatNumber(rounded, system: system);
      }
      return rounded.toString();
    }
    return formatNumber(val, system: system);
  }

  /// Computes actionable delta string (e.g. "270 over", "82.5 left", "2.6 to go").
  static String computeDelta({
    required double? evaluatedValue,
    required double? targetValue,
    required GoalCondition condition,
    double? minTarget,
    double? maxTarget,
    double? startValue,
    NumberFormatSystem? system,
    bool isDuration = false,
  }) {
    if (evaluatedValue == null) return '';
    switch (condition) {
      case GoalCondition.atMost:
        final limit = targetValue ?? maxTarget;
        if (limit == null) return '';
        if (evaluatedValue > limit) {
          final over = evaluatedValue - limit;
          return '${_formatDeltaNumber(over, system: system, isDuration: isDuration)} over';
        } else {
          final left = limit - evaluatedValue;
          return '${_formatDeltaNumber(left, system: system, isDuration: isDuration)} left';
        }
      case GoalCondition.atLeast:
        if (targetValue == null) return '';
        if (evaluatedValue >= targetValue) {
          final over = evaluatedValue - targetValue;
          return over > 0 ? '+${_formatDeltaNumber(over, system: system, isDuration: isDuration)} over' : 'Met';
        } else {
          final toGo = targetValue - evaluatedValue;
          return '${_formatDeltaNumber(toGo, system: system, isDuration: isDuration)} to go';
        }
    }
  }

  /// Formats remaining time for current period (e.g. "6d left", "5d left", "14h left", "Today").
  ///
  /// When [endOfDayTime] is provided for daily goals, remaining time is computed
  /// against the user's configured end-of-day time rather than midnight.
  static String formatTimeLeft({
    required Goal goal,
    required GoalPeriodWindow period,
    DateTime? nowOverride,
    TimeOfDay? endOfDayTime,
  }) {
    final now = nowOverride ?? DateTime.now();
    if (goal.goalType == 'milestone') {
      final diff = period.end.difference(now);
      if (diff.isNegative) {
        final days = diff.inDays.abs();
        return days == 0 ? 'Overdue today' : '${days}d overdue';
      } else if (diff.inDays > 0) {
        return '${diff.inDays}d left';
      } else if (diff.inHours > 0) {
        return '${diff.inHours}h left';
      } else {
        return 'Due today';
      }
    }

    final freq = GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
    DateTime effectiveEnd = period.end;
    if (freq == GoalFrequency.daily && endOfDayTime != null) {
      var candidate = DateTime(
        period.start.year,
        period.start.month,
        period.start.day,
        endOfDayTime.hour,
        endOfDayTime.minute,
      );
      if (!candidate.isAfter(period.start)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      if (!candidate.isAfter(period.end)) {
        effectiveEnd = candidate;
      }
    }
    final diff = effectiveEnd.difference(now);
    switch (freq) {
      case GoalFrequency.daily:
        if (diff.inHours > 0) {
          return '${diff.inHours}h left';
        } else if (diff.inMinutes > 0) {
          return '${diff.inMinutes}m left';
        }
        return 'Today';
      case GoalFrequency.weekly:
      case GoalFrequency.monthly:
      case GoalFrequency.yearly:
        if (diff.inDays > 0) {
          return '${diff.inDays}d left';
        } else if (diff.inHours > 0) {
          return '${diff.inHours}h left';
        }
        return 'Ends today';
    }
  }

  /// Formats metric value cleanly as `value / target` or `value / limit`.
  String formatValue(
    double? val, {
    double? target,
    double? minTarget,
    double? maxTarget,
    GoalCondition? condition,
    NumberFormatSystem? system,
    bool isDuration = false,
  }) {
    final formattedVal = formatNumber(val, system: system, isDuration: isDuration);
    final effectiveCond = condition ?? targetCondition;
    final targetVal = target ?? (effectiveCond == GoalCondition.atMost ? maxTarget ?? minTarget : minTarget ?? maxTarget);
    if (targetVal != null) {
      return '$formattedVal / ${formatNumber(targetVal, system: system, isDuration: isDuration)}';
    }
    return formattedVal;
  }

  /// Helper to parse a list of metric definitions from [metricsJson].
  /// If [metricsJson] is null/empty, falls back to a single metric synthesized from
  /// the goal's top-level [formula], [title], and [targetCondition].
  static List<GoalMetricDefinition> parseList(String? metricsJson, {
    String? fallbackTitle,
    String? fallbackFormula,
    String? fallbackUnit,
    String? fallbackCondition,
  }) {
    if (metricsJson != null && metricsJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(metricsJson);
        if (decoded is List) {
          final list = decoded
              .whereType<Map>()
              .map((e) => GoalMetricDefinition.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          if (list.isNotEmpty) return list;
        }
      } catch (_) {}
    }
    return [
      GoalMetricDefinition(
        id: 'default',
        name: fallbackTitle ?? 'Target',
        formula: fallbackFormula ?? '',
        targetCondition: GoalCondition.fromString(fallbackCondition),
      ),
    ];
  }
}

/// Represents the target thresholds for a metric in a specific version window.
class GoalMetricTarget {
  final double? targetValue;
  final double? minTarget;
  final double? maxTarget;
  final double? startValue; // Baseline measurement for milestone
  final GoalCondition? condition;

  const GoalMetricTarget({
    this.targetValue,
    this.minTarget,
    this.maxTarget,
    this.startValue,
    this.condition,
  });

  Map<String, dynamic> toJson() => {
    'targetValue': targetValue,
    'minTarget': minTarget,
    'maxTarget': maxTarget,
    'startValue': startValue,
    if (condition != null) 'condition': condition!.name,
  };

  factory GoalMetricTarget.fromJson(Map<String, dynamic> json) => GoalMetricTarget(
    targetValue: (json['targetValue'] as num?)?.toDouble(),
    minTarget: (json['minTarget'] as num?)?.toDouble(),
    maxTarget: (json['maxTarget'] as num?)?.toDouble(),
    startValue: (json['startValue'] as num?)?.toDouble(),
    condition: json['condition'] != null ? GoalCondition.fromString(json['condition'] as String?) : null,
  );

  /// Helper to parse version targets map from [metricsTargetsJson].
  /// If null/empty, falls back to a single default target entry from the version's top-level values.
  static Map<String, GoalMetricTarget> parseMap(String? metricsTargetsJson, {
    double? fallbackTarget,
    double? fallbackMin,
    double? fallbackMax,
    double? fallbackStart,
    GoalCondition? fallbackCondition,
  }) {
    if (metricsTargetsJson != null && metricsTargetsJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(metricsTargetsJson);
        if (decoded is Map) {
          return decoded.map(
            (k, v) => MapEntry(
              k.toString(),
              GoalMetricTarget.fromJson(Map<String, dynamic>.from(v as Map)),
            ),
          );
        }
      } catch (_) {}
    }
    return {
      'default': GoalMetricTarget(
        targetValue: fallbackTarget,
        minTarget: fallbackMin,
        maxTarget: fallbackMax,
        startValue: fallbackStart,
        condition: fallbackCondition,
      ),
    };
  }
}

/// Evaluation result for an individual metric within a period.
class GoalMetricEvaluation {
  final GoalMetricDefinition metric;
  final GoalMetricTarget target;
  final double? evaluatedValue;
  final PeriodEvaluationStatus status;
  final double progress; // 0.0 to 1.0+
  final Map<String, double> breakdown;

  const GoalMetricEvaluation({
    required this.metric,
    required this.target,
    this.evaluatedValue,
    required this.status,
    required this.progress,
    this.breakdown = const {},
  });
}

/// Holds the evaluated performance of a goal for a specific frequency period window.
class GoalPeriodEvaluation {
  /// The time window for this evaluation.
  final GoalPeriodWindow period;

  /// The active goal version during this period (null if goal was paused during this entire window).
  final GoalVersion? activeVersion;

  /// The evaluated numeric value of the metric formula (null if no logs or divide by zero).
  final double? evaluatedValue;

  /// Result status: met, missed, inProgress, paused, or noData.
  final PeriodEvaluationStatus status;

  /// Normalized progress from 0.0 to 1.0 (can exceed 1.0 if over target).
  final double progress;

  /// Breakdown of evaluated metric tokens in the formula (e.g. `{'SUM(Calories)': 2100.0, 'COUNT': 4.0}`).
  final Map<String, double> metricBreakdown;

  /// The exact list of ledger logs contributing to this evaluation.
  final List<Log> contributingLogs;

  /// Number of same-category child logs excluded to prevent double counting.
  final int excludedChildLogCount;

  /// Detailed evaluations for all individual metrics under this goal.
  final List<GoalMetricEvaluation> metricEvaluations;

  const GoalPeriodEvaluation({
    required this.period,
    this.activeVersion,
    this.evaluatedValue,
    required this.status,
    required this.progress,
    required this.metricBreakdown,
    required this.contributingLogs,
    this.excludedChildLogCount = 0,
    this.metricEvaluations = const [],
  });
}

/// Holds the progress and projection metrics for a milestone goal.
class MilestoneEvaluation {
  /// Initial baseline value at milestone start.
  final double startValue;

  /// Current evaluated value from the latest log.
  final double? currentValue;

  /// Target value to reach.
  final double targetValue;

  /// Baseline start date.
  final DateTime startDate;

  /// Target deadline date.
  final DateTime targetDate;

  /// Percentage completed (0% - 100%+).
  final double progressPercentage;

  /// Days remaining until the deadline.
  final int daysRemaining;

  /// Whether the target has been satisfied.
  final bool isCompleted;

  /// Whether the deadline has passed.
  final bool isPastDeadline;

  /// The latest contributing log providing [currentValue].
  final Log? latestLog;

  /// The logs considered during milestone evaluation.
  final List<Log> consideredLogs;

  /// Detailed evaluations for all individual metrics under this milestone goal.
  final List<GoalMetricEvaluation> metricEvaluations;

  const MilestoneEvaluation({
    required this.startValue,
    this.currentValue,
    required this.targetValue,
    required this.startDate,
    required this.targetDate,
    required this.progressPercentage,
    required this.daysRemaining,
    required this.isCompleted,
    required this.isPastDeadline,
    this.latestLog,
    this.consideredLogs = const [],
    this.metricEvaluations = const [],
  });
}
