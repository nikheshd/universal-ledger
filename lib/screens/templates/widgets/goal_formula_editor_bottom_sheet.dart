import 'package:flutter/material.dart';

import '../../../database/database.dart';
import '../../../models/goal_models.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/goal_evaluator.dart';
import '../../../widgets/info_tooltip_icon.dart';

/// Modal bottom sheet allowing users to configure a goal metric query
/// using a simple aggregation (`SUM`, `AVG`, `MIN`, `MAX`, `LATEST`, `COUNT`)
/// and a target numeric field.
class GoalFormulaEditorBottomSheet extends StatefulWidget {
  final Template template;
  final String? initialFormula;
  final Color? accentColor;
  final GoalType? goalType;
  final GoalFrequency? frequency;

  const GoalFormulaEditorBottomSheet({
    super.key,
    required this.template,
    this.initialFormula,
    this.accentColor,
    this.goalType,
    this.frequency,
  });

  /// Displays the bottom sheet and returns the compiled query string, or null if dismissed.
  static Future<String?> show({
    required BuildContext context,
    required Template template,
    String? initialFormula,
    Color? accentColor,
    GoalType? goalType,
    GoalFrequency? frequency,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GoalFormulaEditorBottomSheet(
        template: template,
        initialFormula: initialFormula,
        accentColor: accentColor,
        goalType: goalType,
        frequency: frequency,
      ),
    );
  }

  @override
  State<GoalFormulaEditorBottomSheet> createState() =>
      _GoalFormulaEditorBottomSheetState();
}

class _GoalFormulaEditorBottomSheetState
    extends State<GoalFormulaEditorBottomSheet> {
  String _simpleAgg = 'SUM';
  int _simpleFieldIndex = 1;

  late final Map<int, String> _numericFields;

  @override
  void initState() {
    super.initState();
    _numericFields = _resolveNumericFields(widget.template);

    if (_numericFields.isNotEmpty) {
      _simpleAgg = 'SUM';
      _simpleFieldIndex = _numericFields.keys.first;
    } else {
      _simpleAgg = 'COUNT';
    }

    final initial = widget.initialFormula?.trim();
    if (initial != null && initial.isNotEmpty) {
      _parseInitialFormula(initial);
    }
  }

  Map<int, String> _resolveNumericFields(Template t) {
    final fields = <int, String>{};
    final labels = [
      t.numeric1Label,
      t.numeric2Label,
      t.numeric3Label,
      t.numeric4Label,
      t.numeric5Label,
      t.numeric6Label,
      t.numeric7Label,
      t.numeric8Label,
      t.numeric9Label,
      t.numeric10Label,
    ];
    for (int i = 0; i < labels.length; i++) {
      final label = labels[i]?.trim();
      if (label != null && label.isNotEmpty) {
        fields[i + 1] = label;
      }
    }
    return fields;
  }

  void _parseInitialFormula(String formula) {
    final matches = GoalEvaluator.metricTokenRegex.allMatches(formula);
    if (matches.isEmpty) return;

    final m = matches.first;
    final isCount = m.group(3) != null;
    if (isCount) {
      _simpleAgg = 'COUNT';
    } else {
      _simpleAgg = m.group(1)?.toUpperCase() ?? 'SUM';
      final fieldRef = m.group(2);
      if (fieldRef != null) {
        final idx = GoalEvaluator.resolveFieldIndex(fieldRef, _numericFields);
        if (idx != null) {
          _simpleFieldIndex = idx;
        }
      }
    }
  }

  String _compileQuery() {
    if (_simpleAgg == 'COUNT') {
      return 'COUNT';
    }
    final fieldName =
        _numericFields[_simpleFieldIndex] ?? 'num$_simpleFieldIndex';
    return '$_simpleAgg($fieldName)';
  }

  String? _validateCurrentQuery() {
    if (_simpleAgg != 'COUNT' && !_numericFields.containsKey(_simpleFieldIndex)) {
      return 'Please select a valid numeric field.';
    }
    return null;
  }

  List<String> get _availableAggregations {
    const base = ['SUM', 'AVG', 'MIN', 'MAX', 'LATEST', 'COUNT'];
    if (widget.goalType == GoalType.milestone) {
      return [...base, 'WEEKLY_AVG', 'MONTHLY_AVG'];
    }
    if (widget.goalType == GoalType.recurring) {
      if (widget.frequency != null && widget.frequency != GoalFrequency.daily) {
        return [...base, 'DAILY_AVG'];
      }
      return base;
    }
    return [...base, 'DAILY_AVG', 'WEEKLY_AVG', 'MONTHLY_AVG'];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = widget.accentColor ?? colorScheme.primary;

    final validationError = _validateCurrentQuery();
    final isValid = validationError == null;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: styles?.spacingMedium ?? 16,
        right: styles?.spacingMedium ?? 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Grab Handle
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
              const SizedBox(height: 14),

              // Header
              Text(
                'Metric Query Builder',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Simple Aggregation Picker
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                  border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Aggregation', style: theme.textTheme.labelMedium),
                        const SizedBox(width: 4),
                        const InfoTooltipIcon(
                          title: 'Aggregation Functions',
                          message:
                              'SUM / AVG / MIN / MAX / LATEST / COUNT: Computed directly across logs in the period.\n\n'
                              'DAILY_AVG: Period total divided by calendar days elapsed (great for weekly/monthly nutrition targets).\n\n'
                              'WEEKLY_AVG / MONTHLY_AVG: Average of logs in the current week or month (falls back to latest week/month with logs).',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableAggregations.map((agg) {
                        final isSelected = _simpleAgg == agg;
                        return ChoiceChip(
                          label: Text(agg),
                          selected: isSelected,
                          selectedColor: accent.withValues(alpha: 0.25),
                          onSelected: (val) {
                            if (val) setState(() => _simpleAgg = agg);
                          },
                        );
                      }).toList(),
                    ),
                    if (_simpleAgg != 'COUNT' && _numericFields.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text('Field to Aggregate',
                          style: theme.textTheme.labelMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _numericFields.entries.map((entry) {
                          final isSelected = _simpleFieldIndex == entry.key;
                          return ChoiceChip(
                            label: Text(entry.value),
                            selected: isSelected,
                            selectedColor: accent.withValues(alpha: 0.25),
                            onSelected: (val) {
                              if (val) {
                                setState(() => _simpleFieldIndex = entry.key);
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Save Action
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isValid ? accent : colorScheme.surfaceContainerHighest,
                    foregroundColor: isValid
                        ? colorScheme.onPrimary
                        : colorScheme.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: isValid
                      ? () {
                          final compiled = _compileQuery();
                          Navigator.pop(context, compiled);
                        }
                      : null,
                  child: Text(
                    'Apply Query (${_compileQuery()})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
