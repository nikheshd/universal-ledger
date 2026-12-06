import 'package:equatable/equatable.dart';

import '../database/database.dart';
import '../utils/goal_evaluator.dart';
import 'goal_models.dart';

/// Supported visualization variants for Goal Dashboards.
enum GoalDashboardVariant {
  ultraCompact(
    'Compact Summary',
    'Minimal goal card showing title, value, and status without a progress bar.',
  ),
  currentProgress(
    'Current Progress',
    'Live progress bar or segmented blocks for the active period.',
  ),
  pacingBurnUp(
    'Pacing / Burn-Up',
    'Cumulative progress curve against the period target line.',
  ),
  historicSeries(
    'Historic Series',
    'Period-by-period line or bar chart against stepped target versions.',
  ),
  milestoneTrajectory(
    'Milestone Trajectory',
    'Baseline-to-target slope compared against actual log trend.',
  );

  final String label;
  final String description;
  const GoalDashboardVariant(this.label, this.description);

  static GoalDashboardVariant fromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return GoalDashboardVariant.currentProgress;
    }
    final normalized = raw.trim().toLowerCase();
    return GoalDashboardVariant.values.firstWhere(
      (v) => v.name.toLowerCase() == normalized,
      orElse: () => GoalDashboardVariant.currentProgress,
    );
  }
}

/// How rolled-up averages are computed across a period.
enum AverageMode {
  perDay('Per Day'),
  perLog('Per Log');

  final String label;
  const AverageMode(this.label);

  static AverageMode fromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return AverageMode.perDay;
    final normalized = raw.trim().toLowerCase();
    return AverageMode.values.firstWhere(
      (m) => m.name.toLowerCase() == normalized,
      orElse: () => AverageMode.perDay,
    );
  }
}

/// Chart geometry for [GoalDashboardVariant.historicSeries].
enum HistoricChartStyle {
  line('Line'),
  bar('Bar');

  final String label;
  const HistoricChartStyle(this.label);

  static HistoricChartStyle fromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return HistoricChartStyle.line;
    final normalized = raw.trim().toLowerCase();
    return HistoricChartStyle.values.firstWhere(
      (s) => s.name.toLowerCase() == normalized,
      orElse: () => HistoricChartStyle.line,
    );
  }
}

/// Aggregation bucket granularity for chart series.
enum DashboardAggregation {
  auto('Goal Period'),
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly');

  final String label;
  const DashboardAggregation(this.label);

  static DashboardAggregation fromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return DashboardAggregation.auto;
    final normalized = raw.trim().toLowerCase();
    return DashboardAggregation.values.firstWhere(
      (a) => a.name.toLowerCase() == normalized,
      orElse: () => DashboardAggregation.auto,
    );
  }
}

/// Optional moving-average smoothing for [GoalDashboardVariant.milestoneTrajectory].
enum MilestoneSmoothing {
  none('Raw'),
  weekly('Weekly Avg'),
  monthly('Monthly Avg');

  final String label;
  const MilestoneSmoothing(this.label);

  static MilestoneSmoothing fromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return MilestoneSmoothing.none;
    final normalized = raw.trim().toLowerCase();
    return MilestoneSmoothing.values.firstWhere(
      (s) => s.name.toLowerCase() == normalized,
      orElse: () => MilestoneSmoothing.none,
    );
  }
}

/// Persisted configuration for a single Goal Dashboard instance.
class GoalDashboardConfig extends Equatable {
  static const String defaultCurrentId = 'default_current';

  final String id;
  final String goalId;
  final GoalDashboardVariant variant;
  final String? title;
  final String? selectedMetricId;
  final AverageMode averageMode;
  final HistoricChartStyle chartStyle;
  final DashboardAggregation aggregation;
  final MilestoneSmoothing smoothing;
  final int lookbackPeriods;
  final DateTime? customRangeStart;
  final DateTime? customRangeEnd;

  const GoalDashboardConfig({
    required this.id,
    required this.goalId,
    required this.variant,
    this.title,
    this.selectedMetricId,
    this.averageMode = AverageMode.perDay,
    this.chartStyle = HistoricChartStyle.bar,
    this.aggregation = DashboardAggregation.auto,
    this.smoothing = MilestoneSmoothing.none,
    this.lookbackPeriods = 12,
    this.customRangeStart,
    this.customRangeEnd,
  });

  /// Display title falling back to the variant's default label.
  String get effectiveTitle {
    final trimmed = title?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return variant.label;
  }

  /// Whether this is the built-in default Current Progress dashboard.
  bool get isDefaultCurrent =>
      id == defaultCurrentId &&
      variant == GoalDashboardVariant.currentProgress;

  GoalDashboardConfig copyWith({
    String? id,
    String? goalId,
    GoalDashboardVariant? variant,
    String? title,
    bool clearTitle = false,
    String? selectedMetricId,
    bool clearSelectedMetricId = false,
    AverageMode? averageMode,
    HistoricChartStyle? chartStyle,
    DashboardAggregation? aggregation,
    MilestoneSmoothing? smoothing,
    int? lookbackPeriods,
    DateTime? customRangeStart,
    DateTime? customRangeEnd,
    bool clearCustomRange = false,
  }) {
    return GoalDashboardConfig(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      variant: variant ?? this.variant,
      title: clearTitle ? null : (title ?? this.title),
      selectedMetricId: clearSelectedMetricId
          ? null
          : (selectedMetricId ?? this.selectedMetricId),
      averageMode: averageMode ?? this.averageMode,
      chartStyle: chartStyle ?? this.chartStyle,
      aggregation: aggregation ?? this.aggregation,
      smoothing: smoothing ?? this.smoothing,
      lookbackPeriods: (lookbackPeriods ?? this.lookbackPeriods).clamp(2, 365),
      customRangeStart:
          clearCustomRange ? null : (customRangeStart ?? this.customRangeStart),
      customRangeEnd:
          clearCustomRange ? null : (customRangeEnd ?? this.customRangeEnd),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'goalId': goalId,
        'variant': variant.name,
        if (title != null) 'title': title,
        if (selectedMetricId != null) 'selectedMetricId': selectedMetricId,
        'averageMode': averageMode.name,
        'chartStyle': chartStyle.name,
        'aggregation': aggregation.name,
        'smoothing': smoothing.name,
        'lookbackPeriods': lookbackPeriods,
        if (customRangeStart != null)
          'customRangeStart': customRangeStart!.toIso8601String(),
        if (customRangeEnd != null)
          'customRangeEnd': customRangeEnd!.toIso8601String(),
      };

  factory GoalDashboardConfig.fromJson(Map<String, dynamic> json) {
    return GoalDashboardConfig(
      id: json['id'] as String? ?? defaultCurrentId,
      goalId: json['goalId'] as String? ?? '',
      variant: GoalDashboardVariant.fromString(json['variant'] as String?),
      title: json['title'] as String?,
      selectedMetricId: json['selectedMetricId'] as String?,
      averageMode: AverageMode.fromString(json['averageMode'] as String?),
      chartStyle: json['chartStyle'] != null
          ? HistoricChartStyle.fromString(json['chartStyle'] as String?)
          : HistoricChartStyle.bar,
      aggregation:
          DashboardAggregation.fromString(json['aggregation'] as String?),
      smoothing: MilestoneSmoothing.fromString(json['smoothing'] as String?),
      lookbackPeriods:
          ((json['lookbackPeriods'] as num?)?.toInt() ?? 12).clamp(2, 365),
      customRangeStart: json['customRangeStart'] != null
          ? DateTime.tryParse(json['customRangeStart'] as String)
          : null,
      customRangeEnd: json['customRangeEnd'] != null
          ? DateTime.tryParse(json['customRangeEnd'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        goalId,
        variant,
        title,
        selectedMetricId,
        averageMode,
        chartStyle,
        aggregation,
        smoothing,
        lookbackPeriods,
        customRangeStart,
        customRangeEnd,
      ];
}

/// Determines which dashboard variants and defaults apply based on a Goal's shape.
class GoalDashboardEligibility {
  /// Returns the ordered list of [GoalDashboardVariant]s valid for [goal].
  static List<GoalDashboardVariant> eligibleVariants(Goal goal) {
    final variants = <GoalDashboardVariant>[
      GoalDashboardVariant.ultraCompact,
      GoalDashboardVariant.currentProgress,
    ];

    final isMilestone =
        GoalType.fromString(goal.goalType) == GoalType.milestone;
    if (isMilestone) {
      variants.add(GoalDashboardVariant.milestoneTrajectory);
      return variants;
    }

    final freq =
        GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
    final hasAdditiveOrCount = _hasAdditiveOrCountMetric(goal);

    if (freq != GoalFrequency.daily && hasAdditiveOrCount) {
      variants.add(GoalDashboardVariant.pacingBurnUp);
    }

    variants.add(GoalDashboardVariant.historicSeries);
    return variants;
  }

  /// Resolves the smart default [AverageMode] from the goal's metric formulas.
  ///
  /// Uses [AverageMode.perLog] when metrics rely on `LATEST` or `AVG` without
  /// `SUM`, and [AverageMode.perDay] otherwise.
  static AverageMode defaultAverageMode(Goal goal) {
    final tokens = _extractFormulaTokens(goal);
    final hasLatestOrAvg = tokens.any((t) => t == 'LATEST' || t == 'AVG');
    final hasSum = tokens.any((t) => t == 'SUM');
    if (hasLatestOrAvg && !hasSum) {
      return AverageMode.perLog;
    }
    return AverageMode.perDay;
  }

  /// Builds the default [GoalDashboardConfig] for [goal] (`Current Progress`).
  static GoalDashboardConfig defaultCurrentDashboard(Goal goal) {
    return GoalDashboardConfig(
      id: GoalDashboardConfig.defaultCurrentId,
      goalId: goal.id,
      variant: GoalDashboardVariant.currentProgress,
      averageMode: defaultAverageMode(goal),
    );
  }

  /// Builds a new [GoalDashboardConfig] with smart defaults for [variant].
  static GoalDashboardConfig createWithDefaults({
    required String id,
    required Goal goal,
    required GoalDashboardVariant variant,
    String? title,
  }) {
    return GoalDashboardConfig(
      id: id,
      goalId: goal.id,
      variant: variant,
      title: title,
      averageMode: defaultAverageMode(goal),
    );
  }

  static bool _hasAdditiveOrCountMetric(Goal goal) {
    final tokens = _extractFormulaTokens(goal);
    if (tokens.isEmpty) return true;
    return tokens.any((t) => t == 'SUM' || t == 'COUNT');
  }

  static List<String> _extractFormulaTokens(Goal goal) {
    final metrics = GoalMetricDefinition.parseList(
      goal.metricsJson,
      fallbackTitle: goal.title,
      fallbackFormula: goal.formula,
      fallbackUnit: goal.unitLabel,
      fallbackCondition: goal.targetCondition,
    );
    final tokens = <String>[];
    for (final metric in metrics) {
      for (final match in GoalEvaluator.metricTokenRegex.allMatches(metric.formula)) {
        final agg = (match.group(1) ?? match.group(3) ?? '').toUpperCase();
        if (agg.isNotEmpty) {
          tokens.add(agg);
        }
      }
    }
    return tokens;
  }
}
