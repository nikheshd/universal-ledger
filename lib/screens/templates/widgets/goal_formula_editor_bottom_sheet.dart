import 'package:flutter/material.dart';
import '../../../database/database.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/goal_evaluator.dart';
import '../../../utils/formula_evaluator.dart';

/// Represents a token within a goal metric expression (either an aggregation chip, operator, or constant).
class GoalFormulaToken {
  final String id;
  final String displayText;
  final String rawText;
  final bool isMetric;
  final String? aggType;
  final int? fieldIndex;

  const GoalFormulaToken({
    required this.id,
    required this.displayText,
    required this.rawText,
    this.isMetric = false,
    this.aggType,
    this.fieldIndex,
  });
}

/// Modal bottom sheet allowing users to configure a goal metric query in either
/// Simple Mode (single aggregation + field) or Formula Mode (custom multi-metric expression).
class GoalFormulaEditorBottomSheet extends StatefulWidget {
  final Template template;
  final String? initialFormula;
  final Color? accentColor;

  const GoalFormulaEditorBottomSheet({
    super.key,
    required this.template,
    this.initialFormula,
    this.accentColor,
  });

  /// Displays the bottom sheet and returns the compiled formula string, or null if dismissed.
  static Future<String?> show({
    required BuildContext context,
    required Template template,
    String? initialFormula,
    Color? accentColor,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GoalFormulaEditorBottomSheet(
        template: template,
        initialFormula: initialFormula,
        accentColor: accentColor,
      ),
    );
  }

  @override
  State<GoalFormulaEditorBottomSheet> createState() => _GoalFormulaEditorBottomSheetState();
}

class _GoalFormulaEditorBottomSheetState extends State<GoalFormulaEditorBottomSheet> {
  bool _isFormulaMode = false;

  // --- Simple Mode State ---
  String _simpleAgg = 'SUM';
  int _simpleFieldIndex = 1;

  // --- Formula Mode State ---
  final List<GoalFormulaToken> _tokens = [];

  // Available numeric fields in this template
  late final Map<int, String> _numericFields;

  @override
  void initState() {
    super.initState();
    _numericFields = _resolveNumericFields(widget.template);

    final initial = widget.initialFormula?.trim();
    if (initial != null && initial.isNotEmpty) {
      _parseInitialFormula(initial);
    } else {
      // Default: SUM of first available numeric, or COUNT
      if (_numericFields.isNotEmpty) {
        _simpleAgg = 'SUM';
        _simpleFieldIndex = _numericFields.keys.first;
      } else {
        _simpleAgg = 'COUNT';
      }
    }
  }

  Map<int, String> _resolveNumericFields(Template t) {
    final fields = <int, String>{};
    final labels = [
      t.numeric1Label, t.numeric2Label, t.numeric3Label, t.numeric4Label, t.numeric5Label,
      t.numeric6Label, t.numeric7Label, t.numeric8Label, t.numeric9Label, t.numeric10Label,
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
    // If formula is a single metric, stay in simple mode
    if (matches.length == 1 && matches.first.group(0)?.trim() == formula) {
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
      _isFormulaMode = false;
    } else {
      // Multi-metric or arithmetic formula -> open in Formula Mode
      _isFormulaMode = true;
      _parseFormulaTokens(formula);
    }
  }

  void _parseFormulaTokens(String formula) {
    _tokens.clear();
    final regExp = RegExp(r'(SUM|AVG|MIN|MAX|LATEST)\s*\(\s*([^)]+)\s*\)|(COUNT)|([+\-*/×÷−^()])|(\d+\.?\d*|\.\d+)');
    final matches = regExp.allMatches(formula);

    for (final m in matches) {
      final full = m.group(0)!;
      if (m.group(1) != null || m.group(3) != null) {
        final isCount = m.group(3) != null;
        final agg = isCount ? 'COUNT' : m.group(1)!.toUpperCase();
        final fieldRef = isCount ? null : m.group(2);
        final idx = fieldRef != null ? GoalEvaluator.resolveFieldIndex(fieldRef, _numericFields) : null;
        final label = idx != null ? (_numericFields[idx] ?? 'num$idx') : '';
        final display = isCount ? 'COUNT' : '$agg($label)';

        _tokens.add(GoalFormulaToken(
          id: 'token_${DateTime.now().microsecondsSinceEpoch}_${_tokens.length}',
          displayText: display,
          rawText: full,
          isMetric: true,
          aggType: agg,
          fieldIndex: idx,
        ));
      } else if (m.group(4) != null) {
        // Operator
        var op = m.group(4)!;
        if (op == '*') op = '×';
        if (op == '/') op = '÷';
        if (op == '-') op = '−';
        _tokens.add(GoalFormulaToken(
          id: 'op_${DateTime.now().microsecondsSinceEpoch}_${_tokens.length}',
          displayText: op,
          rawText: op == '×' ? '*' : (op == '÷' ? '/' : (op == '−' ? '-' : op)),
        ));
      } else if (m.group(5) != null) {
        // Number
        _tokens.add(GoalFormulaToken(
          id: 'num_${DateTime.now().microsecondsSinceEpoch}_${_tokens.length}',
          displayText: m.group(5)!,
          rawText: m.group(5)!,
        ));
      }
    }
  }

  String _compileFormula() {
    if (!_isFormulaMode) {
      if (_simpleAgg == 'COUNT') {
        return 'COUNT';
      }
      final fieldName = _numericFields[_simpleFieldIndex] ?? 'num$_simpleFieldIndex';
      return '$_simpleAgg($fieldName)';
    }

    return _tokens.map((t) => t.rawText).join(' ');
  }

  String? _validateCurrentFormula() {
    if (!_isFormulaMode) {
      if (_simpleAgg != 'COUNT' && !_numericFields.containsKey(_simpleFieldIndex)) {
        return 'Please select a valid numeric field.';
      }
      return null;
    }

    if (_tokens.isEmpty) {
      return 'Formula cannot be empty.';
    }

    final raw = _compileFormula();
    // Verify each metric and replace with mock var for FormulaEvaluator
    final matches = GoalEvaluator.metricTokenRegex.allMatches(raw);
    if (matches.isEmpty) {
      return 'Formula must contain at least one metric.';
    }

    String testExpr = raw;
    final mockVars = <int, double?>{};
    int v = 1;
    for (final m in matches) {
      testExpr = testExpr.replaceAll(m.group(0)!, 'num$v');
      mockVars[v] = 10.0;
      v++;
    }

    final err = FormulaEvaluator.validateFormula(formula: testExpr);
    return err;
  }

  void _addMetricToken(String agg, int? fieldIndex) {
    final isCount = agg == 'COUNT';
    final label = fieldIndex != null ? (_numericFields[fieldIndex] ?? 'num$fieldIndex') : '';
    final display = isCount ? 'COUNT' : '$agg($label)';
    final raw = isCount ? 'COUNT' : '$agg($label)';

    setState(() {
      _tokens.add(GoalFormulaToken(
        id: 'metric_${DateTime.now().microsecondsSinceEpoch}',
        displayText: display,
        rawText: raw,
        isMetric: true,
        aggType: agg,
        fieldIndex: fieldIndex,
      ));
    });
  }

  void _onKeypadTap(String key) {
    if (key == 'CLEAR') {
      setState(() => _tokens.clear());
      return;
    }
    if (key == 'BACK') {
      if (_tokens.isNotEmpty) {
        setState(() => _tokens.removeLast());
      }
      return;
    }

    if (key == '+' || key == '−' || key == '×' || key == '÷' || key == '(' || key == ')') {
      final rawOp = key == '×' ? '*' : (key == '÷' ? '/' : (key == '−' ? '-' : key));
      setState(() {
        _tokens.add(GoalFormulaToken(
          id: 'op_${DateTime.now().microsecondsSinceEpoch}',
          displayText: key,
          rawText: rawOp,
        ));
      });
      return;
    }

    // Numbers / Dot
    setState(() {
      if (_tokens.isNotEmpty && !_tokens.last.isMetric && double.tryParse(_tokens.last.rawText) != null) {
        final last = _tokens.last;
        final newText = '${last.rawText}$key';
        _tokens[_tokens.length - 1] = GoalFormulaToken(
          id: last.id,
          displayText: newText,
          rawText: newText,
        );
      } else {
        _tokens.add(GoalFormulaToken(
          id: 'num_${DateTime.now().microsecondsSinceEpoch}',
          displayText: key,
          rawText: key,
        ));
      }
    });
  }

  void _showAddMetricDialog(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = widget.accentColor ?? colorScheme.primary;

    String selectedAgg = 'SUM';
    int? selectedField = _numericFields.isNotEmpty ? _numericFields.keys.first : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Add Metric',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Aggregation Function', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['SUM', 'AVG', 'MIN', 'MAX', 'LATEST', 'COUNT'].map((agg) {
                      final isSelected = selectedAgg == agg;
                      return ChoiceChip(
                        label: Text(agg),
                        selected: isSelected,
                        selectedColor: accent.withValues(alpha: 0.25),
                        onSelected: (val) {
                          if (val) setDialogState(() => selectedAgg = agg);
                        },
                      );
                    }).toList(),
                  ),
                  if (selectedAgg != 'COUNT' && _numericFields.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('Numeric Field', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _numericFields.entries.map((entry) {
                        final isSelected = selectedField == entry.key;
                        return ChoiceChip(
                          label: Text(entry.value),
                          selected: isSelected,
                          selectedColor: accent.withValues(alpha: 0.25),
                          onSelected: (val) {
                            if (val) setDialogState(() => selectedField = entry.key);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        _addMetricToken(selectedAgg, selectedAgg == 'COUNT' ? null : selectedField);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Insert Metric Chip'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = widget.accentColor ?? colorScheme.primary;

    final validationError = _validateCurrentFormula();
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Metric Query Builder',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _isFormulaMode ? 'Formula Mode (Derived Ratios)' : 'Simple Mode',
                        style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    icon: Icon(_isFormulaMode ? Icons.tune : Icons.functions, size: 18),
                    label: Text(_isFormulaMode ? 'Simple Mode' : 'Build Formula'),
                    onPressed: () {
                      setState(() {
                        if (!_isFormulaMode && _tokens.isEmpty) {
                          final currentSimple = _compileFormula();
                          _parseFormulaTokens(currentSimple);
                        }
                        _isFormulaMode = !_isFormulaMode;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (!_isFormulaMode) ...[
                // --- Simple Mode UI ---
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Aggregation', style: theme.textTheme.labelMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['SUM', 'AVG', 'MIN', 'MAX', 'LATEST', 'COUNT'].map((agg) {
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
                        Text('Field to Aggregate', style: theme.textTheme.labelMedium),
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
                                if (val) setState(() => _simpleFieldIndex = entry.key);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                // --- Formula Mode UI ---
                // Formula Token Bar
                Container(
                  width: double.infinity,
                  constraints: const Duration(milliseconds: 300) > Duration.zero
                      ? const BoxConstraints(minHeight: 52)
                      : null,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                    border: Border.all(
                      color: isValid ? accent.withValues(alpha: 0.6) : colorScheme.error.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                  ),
                  child: _tokens.isEmpty
                      ? Center(
                          child: Text(
                            'Tap "+ Add Metric" or operators below',
                            style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        )
                      : Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: _tokens.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final tok = entry.value;
                            return _buildTokenChip(context, tok, () {
                              setState(() => _tokens.removeAt(idx));
                            });
                          }).toList(),
                        ),
                ),
                const SizedBox(height: 8),

                // Status Indicator
                Row(
                  children: [
                    Icon(
                      isValid ? Icons.check_circle_outline : Icons.error_outline,
                      size: 16,
                      color: isValid ? colorScheme.primary : colorScheme.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isValid ? 'Valid Expression' : validationError,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isValid ? colorScheme.primary : colorScheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: accent,
                      ),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('+ Metric'),
                      onPressed: () => _showAddMetricDialog(context),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Keypad
                _buildKeypad(context),
              ],

              const SizedBox(height: 20),

              // Save Action
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isValid ? accent : colorScheme.surfaceContainerHighest,
                    foregroundColor: isValid ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: isValid
                      ? () {
                          final compiled = _compileFormula();
                          Navigator.pop(context, compiled);
                        }
                      : null,
                  child: Text(
                    'Apply Query (${_compileFormula()})',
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

  Widget _buildTokenChip(BuildContext context, GoalFormulaToken token, VoidCallback onRemove) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = widget.accentColor ?? colorScheme.primary;

    if (token.isMetric) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
          border: Border.all(color: accent.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.functions, size: 13, color: accent),
            const SizedBox(width: 4),
            Text(
              token.displayText,
              style: theme.textTheme.labelMedium?.copyWith(
                color: accent,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(10),
              child: Icon(Icons.close, size: 13, color: accent),
            ),
          ],
        ),
      );
    }

    // Operator or constant number
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 8.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            token.displayText,
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 3),
          InkWell(
            onTap: onRemove,
            child: Icon(Icons.close, size: 12, color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildKeypad(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Widget buildKey(String label, {String? value, Color? bg, Color? fg}) {
      final text = value ?? label;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(2.5),
          child: InkWell(
            onTap: () => _onKeypadTap(text),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg ?? colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: fg ?? colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            buildKey('('),
            buildKey(')'),
            buildKey('÷'),
            buildKey('×'),
            buildKey('⌫', value: 'BACK', bg: colorScheme.errorContainer.withValues(alpha: 0.25), fg: colorScheme.error),
          ],
        ),
        Row(
          children: [
            buildKey('7'),
            buildKey('8'),
            buildKey('9'),
            buildKey('−'),
            buildKey('C', value: 'CLEAR', bg: colorScheme.errorContainer.withValues(alpha: 0.25), fg: colorScheme.error),
          ],
        ),
        Row(
          children: [
            buildKey('4'),
            buildKey('5'),
            buildKey('6'),
            buildKey('+'),
            buildKey('0'),
          ],
        ),
        Row(
          children: [
            buildKey('1'),
            buildKey('2'),
            buildKey('3'),
            buildKey('.'),
            buildKey('00'),
          ],
        ),
      ],
    );
  }
}
