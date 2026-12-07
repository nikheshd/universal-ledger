import 'package:equatable/equatable.dart';

import 'goal_dashboard_models.dart';
import 'goal_models.dart';

/// The 3 goal-free Custom Dashboard card types.
enum CustomDashboardVariant {
  composition(
    'Composition',
    'Donut breakdown of tag contributions over a selected period.',
  ),
  upcoming(
    'Upcoming',
    'Overdue, due today, and scheduled logs with period totals.',
  ),
  summary(
    'Summary',
    'Compact metric summary card without a goal target.',
  );

  final String label;
  final String description;
  const CustomDashboardVariant(this.label, this.description);

  /// Parses a persisted string name into a [CustomDashboardVariant].
  static CustomDashboardVariant fromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return CustomDashboardVariant.composition;
    }
    final normalized = raw.trim().toLowerCase();
    // Backward compatibility with earlier prototype names.
    if (normalized == 'tagpie') return CustomDashboardVariant.composition;
    if (normalized == 'upcominglogs') return CustomDashboardVariant.upcoming;
    if (normalized == 'kpisummary' || normalized == 'historicseries') {
      return CustomDashboardVariant.summary;
    }
    return CustomDashboardVariant.values.firstWhere(
      (v) => v.name.toLowerCase() == normalized,
      orElse: () => CustomDashboardVariant.composition,
    );
  }
}

/// Multi-tag attribution mode for [CustomDashboardVariant.composition].
enum TagMultiMode {
  primaryOnly('Primary Tag', 'Count each log once on its first non-system tag.'),
  eachTag('Each Tag', 'Count each log in every selected tag attached to it.');

  final String label;
  final String description;
  const TagMultiMode(this.label, this.description);

  /// Parses a persisted string name into a [TagMultiMode].
  static TagMultiMode fromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return TagMultiMode.primaryOnly;
    }
    final normalized = raw.trim().toLowerCase();
    return TagMultiMode.values.firstWhere(
      (v) => v.name.toLowerCase() == normalized,
      orElse: () => TagMultiMode.primaryOnly,
    );
  }
}

/// Persistent configuration for a user-created goal-free [CustomDashboardConfig].
class CustomDashboardConfig extends Equatable {
  final String id;
  final String title;
  final String? templateId;
  final List<String> templateIds;
  final CustomDashboardVariant variant;
  final String formula;
  final String? unitLabel;
  final List<GoalMetricDefinition> metrics;
  final GoalFrequency? frequency;
  final TagMultiMode tagMultiMode;
  final List<String> selectedTags;
  final List<String> excludeTags;
  final bool includeOverdue;
  final DashboardAggregation aggregation;
  final DateTime createdAt;

  const CustomDashboardConfig({
    required this.id,
    required this.title,
    this.templateId,
    this.templateIds = const [],
    required this.variant,
    this.formula = 'COUNT',
    this.unitLabel,
    this.metrics = const [],
    this.frequency = GoalFrequency.monthly,
    this.tagMultiMode = TagMultiMode.primaryOnly,
    this.selectedTags = const [],
    this.excludeTags = const [],
    this.includeOverdue = true,
    this.aggregation = DashboardAggregation.auto,
    required this.createdAt,
  });

  /// Effective list of category template IDs (supports single & multi-category).
  List<String> get effectiveTemplateIds {
    if (templateIds.isNotEmpty) return templateIds;
    if (templateId != null && templateId!.isNotEmpty) return [templateId!];
    return const [];
  }

  /// Whether this dashboard spans multiple categories.
  bool get isMultiCategory => effectiveTemplateIds.length > 1;

  /// Returns true if this dashboard includes [tid].
  bool matchesTemplate(String tid) {
    final ids = effectiveTemplateIds;
    return ids.isEmpty || ids.contains(tid);
  }

  /// Resolves the effective list of metrics, falling back to [formula] if [metrics] is empty.
  List<GoalMetricDefinition> get effectiveMetrics {
    if (metrics.isNotEmpty) return metrics;
    return [
      GoalMetricDefinition(
        id: 'm1',
        name: '',
        formula: formula,
        targetCondition: GoalCondition.atLeast,
        displayFormat: unitLabel,
      ),
    ];
  }

  /// Returns a copy with updated fields.
  CustomDashboardConfig copyWith({
    String? id,
    String? title,
    String? templateId,
    bool clearTemplateId = false,
    List<String>? templateIds,
    CustomDashboardVariant? variant,
    String? formula,
    String? unitLabel,
    bool clearUnitLabel = false,
    List<GoalMetricDefinition>? metrics,
    GoalFrequency? frequency,
    bool clearFrequency = false,
    TagMultiMode? tagMultiMode,
    List<String>? selectedTags,
    List<String>? excludeTags,
    bool? includeOverdue,
    DashboardAggregation? aggregation,
    DateTime? createdAt,
  }) {
    return CustomDashboardConfig(
      id: id ?? this.id,
      title: title ?? this.title,
      templateId: clearTemplateId ? null : (templateId ?? this.templateId),
      templateIds: templateIds ?? this.templateIds,
      variant: variant ?? this.variant,
      formula: formula ?? this.formula,
      unitLabel: clearUnitLabel ? null : (unitLabel ?? this.unitLabel),
      metrics: metrics ?? this.metrics,
      frequency: clearFrequency ? null : (frequency ?? this.frequency),
      tagMultiMode: tagMultiMode ?? this.tagMultiMode,
      selectedTags: selectedTags ?? this.selectedTags,
      excludeTags: excludeTags ?? this.excludeTags,
      includeOverdue: includeOverdue ?? this.includeOverdue,
      aggregation: aggregation ?? this.aggregation,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Serializes this configuration to JSON.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      if (templateId != null) 'templateId': templateId,
      if (templateIds.isNotEmpty) 'templateIds': templateIds,
      'variant': variant.name,
      'formula': formula,
      if (unitLabel != null) 'unitLabel': unitLabel,
      if (metrics.isNotEmpty)
        'metrics': metrics.map((m) => m.toJson()).toList(),
      if (frequency != null) 'frequency': frequency!.name,
      'tagMultiMode': tagMultiMode.name,
      'selectedTags': selectedTags,
      'excludeTags': excludeTags,
      'includeOverdue': includeOverdue,
      'aggregation': aggregation.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Deserializes a [CustomDashboardConfig] from JSON.
  factory CustomDashboardConfig.fromJson(Map<String, dynamic> json) {
    final rawFreq = json['frequency'] as String?;
    final rawMetrics = json['metrics'] as List<dynamic>?;
    final parsedMetrics = rawMetrics != null
        ? rawMetrics
            .whereType<Map<String, dynamic>>()
            .map(GoalMetricDefinition.fromJson)
            .toList()
        : const <GoalMetricDefinition>[];
    final selectedRaw = (json['selectedTags'] ?? json['includeTags'])
        as List<dynamic>?;

    return CustomDashboardConfig(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Custom Dashboard',
      templateId: json['templateId'] as String?,
      templateIds: (json['templateIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      variant: CustomDashboardVariant.fromString(json['variant'] as String?),
      formula: (json['formula'] as String?) ?? 'COUNT',
      unitLabel: json['unitLabel'] as String?,
      metrics: parsedMetrics,
      frequency: rawFreq == null ? null : GoalFrequency.fromString(rawFreq),
      tagMultiMode: TagMultiMode.fromString(json['tagMultiMode'] as String?),
      selectedTags: selectedRaw?.map((e) => e.toString()).toList() ?? const [],
      excludeTags: (json['excludeTags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      includeOverdue: (json['includeOverdue'] as bool?) ?? true,
      aggregation:
          DashboardAggregation.fromString(json['aggregation'] as String?),
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        templateId,
        templateIds,
        variant,
        formula,
        unitLabel,
        metrics,
        frequency,
        tagMultiMode,
        selectedTags,
        excludeTags,
        includeOverdue,
        aggregation,
        createdAt,
      ];
}
