import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../utils/app_haptics.dart';
import '../../../utils/formula_evaluator.dart';

/// Represents a single token within an arithmetic formula expression.
class FormulaToken {
  /// Unique identifier for this token instance.
  final String id;

  /// Human-readable label displayed in the token chip (e.g. `'Weight'`, `'×'`).
  final String displayText;

  /// Raw expression text used when compiling the formula (e.g. `'num1'`, `'[Weight]'`, `'*'`).
  final String rawText;

  /// Whether this token is an identifier/variable rather than an operator or constant number.
  final bool isVariable;

  /// If [isVariable] is true, the 1-based index (1..10) of the referenced numeric field.
  final int? fieldIndex;

  /// Custom accent color for variable tokens (e.g. parent category accent in automations).
  final Color? accentColor;

  /// Creates a [FormulaToken].
  const FormulaToken({
    required this.id,
    required this.displayText,
    required this.rawText,
    this.isVariable = false,
    this.fieldIndex,
    this.accentColor,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormulaToken &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          displayText == other.displayText &&
          rawText == other.rawText &&
          isVariable == other.isVariable &&
          fieldIndex == other.fieldIndex &&
          accentColor == other.accentColor;

  @override
  int get hashCode =>
      id.hashCode ^
      displayText.hashCode ^
      rawText.hashCode ^
      isVariable.hashCode ^
      fieldIndex.hashCode ^
      accentColor.hashCode;
}

/// Payload for dragging formula tokens either from the available fields tray or to reorder within the formula container.
class FormulaTokenDragPayload {
  /// The token being dragged.
  final FormulaToken token;

  /// The original index in the formula tokens list, or null if dragged from the available tray.
  final int? fromIndex;

  /// Creates a payload with the dragged [token] and optional [fromIndex].
  const FormulaTokenDragPayload({
    required this.token,
    this.fromIndex,
  });
}

/// The unified modal bottom sheet allowing users to author, test, and save an arithmetic formula.
///
/// Shared across both Category Create/Edit (`CreateTemplateScreen`) and Automations (`AutomationBottomSheet`).
class FormulaEditorBottomSheet extends StatefulWidget {
  /// The label of the numeric field being configured with a formula.
  final String fieldLabel;

  /// Optional subtitle explaining formula calculation.
  final String? subtitle;

  /// Initial formula string expression.
  final String? initialFormula;

  /// Map of field index (1..10) to field label.
  final Map<int, String> fieldLabels;

  /// List of 1-based field indices available for selection.
  final List<int>? availableIndices;

  /// Target field index (for intra-category circular dependency prevention).
  final int? targetIndex;

  /// Optional custom accents for available field tokens (e.g. parent category color in automations).
  final Map<int, Color>? fieldAccents;

  /// Accent color for the editor UI and actions.
  final Color? accentColor;

  /// Whether this editor is being used for child automation formulas (uses bracketed labels in raw formula).
  final bool isAutomation;

  const FormulaEditorBottomSheet({
    super.key,
    required this.fieldLabel,
    this.subtitle,
    this.initialFormula,
    required this.fieldLabels,
    this.availableIndices,
    this.targetIndex,
    this.fieldAccents,
    this.accentColor,
    this.isAutomation = false,
  });

  /// Opens the modal bottom sheet and returns the saved formula string, or null if canceled.
  static Future<String?> show({
    required BuildContext context,
    required String fieldLabel,
    String? subtitle,
    String? initialFormula,
    required Map<int, String> fieldLabels,
    List<int>? availableIndices,
    int? targetIndex,
    Map<int, Color>? fieldAccents,
    Color? accentColor,
    bool isAutomation = false,
  }) async {
    final theme = Theme.of(context);
    final styles = theme.extension<AppStyles>();

    return await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(styles?.radiusLarge ?? 28.0)),
      ),
      builder: (ctx) => FormulaEditorBottomSheet(
        fieldLabel: fieldLabel,
        subtitle: subtitle,
        initialFormula: initialFormula,
        fieldLabels: fieldLabels,
        availableIndices: availableIndices,
        targetIndex: targetIndex,
        fieldAccents: fieldAccents,
        accentColor: accentColor,
        isAutomation: isAutomation,
      ),
    );
  }

  /// Parses a stored raw formula string into interactive [FormulaToken]s.
  static List<FormulaToken> parseFormulaStringToTokens({
    required String formula,
    required Map<int, String> fieldLabels,
    Map<int, Color>? fieldAccents,
    bool isAutomation = false,
  }) {
    final tokens = <FormulaToken>[];
    if (formula.trim().isEmpty) return tokens;

    final regExp = RegExp(
      r'\b(?:LAST|LATEST|MAX|MIN|AVG|SUM)\s*\(\s*[^)]+\s*\)|(\d+\.?\d*|\.\d+)|([+\-*/×÷−^()])|(\[[^\]]+\])|([a-zA-Z0-9_]+)',
      caseSensitive: false,
    );
    final matches = regExp.allMatches(formula);
    int tokenId = 0;

    for (final m in matches) {
      final str = m.group(0)!;
      tokenId++;
      final id = 'ftoken_${tokenId}_${DateTime.now().microsecondsSinceEpoch}';

      final histMatch = FormulaEvaluator.historicalFunctionRegex.firstMatch(str);
      if (histMatch != null) {
        final func = histMatch.group(1)!.toUpperCase();
        final inner = histMatch.group(2)!.trim();
        final idx = FormulaEvaluator.resolveFieldIndex(inner, fieldLabels);
        if (idx != null) {
          final label = fieldLabels[idx]?.trim();
          final display = (label != null && label.isNotEmpty) ? label : 'Field $idx';
          tokens.add(FormulaToken(
            id: id,
            displayText: '$func($display)',
            rawText: '$func(num$idx)',
            isVariable: true,
            fieldIndex: idx,
            accentColor: fieldAccents?[idx],
          ));
          continue;
        }
      }

      if (str == '+' || str == '-' || str == '−' || str == '*' || str == '×' || str == '/' || str == '÷' || str == '^') {
        final opDisplay = str == '*' ? '×' : (str == '/' ? '÷' : (str == '-' ? '−' : str));
        final opRaw = str == '×' ? '*' : (str == '÷' ? '/' : (str == '−' ? '-' : str));
        tokens.add(FormulaToken(id: id, displayText: opDisplay, rawText: opRaw));
      } else if (str == '(' || str == ')') {
        tokens.add(FormulaToken(id: id, displayText: str, rawText: str));
      } else if (double.tryParse(str) != null) {
        tokens.add(FormulaToken(id: id, displayText: str, rawText: str));
      } else {
        String cleanName = str;
        if (cleanName.startsWith('[') && cleanName.endsWith(']')) {
          cleanName = cleanName.substring(1, cleanName.length - 1).trim();
        }

        // Match against numeric identifiers num1..num10, p1..p10, or custom labels
        final numMatch = RegExp(r'^(num(eric)?|p(arent)?)([1-9]|10)$', caseSensitive: false).firstMatch(cleanName);
        if (numMatch != null) {
          final idx = int.parse(numMatch.group(4)!);
          final label = fieldLabels[idx]?.trim();
          final display = (label != null && label.isNotEmpty) ? label : 'Field $idx';
          final rawText = isAutomation ? '[$display]' : 'num$idx';
          tokens.add(FormulaToken(
            id: id,
            displayText: display,
            rawText: rawText,
            isVariable: true,
            fieldIndex: idx,
            accentColor: fieldAccents?[idx],
          ));
        } else {
          int? matchedIdx;
          for (final entry in fieldLabels.entries) {
            if (entry.value.trim().toLowerCase() == cleanName.toLowerCase()) {
              matchedIdx = entry.key;
              break;
            }
          }

          if (matchedIdx != null) {
            final display = fieldLabels[matchedIdx]?.trim() ?? cleanName;
            final rawText = isAutomation ? '[$display]' : 'num$matchedIdx';
            tokens.add(FormulaToken(
              id: id,
              displayText: display,
              rawText: rawText,
              isVariable: true,
              fieldIndex: matchedIdx,
              accentColor: fieldAccents?[matchedIdx],
            ));
          } else {
            tokens.add(FormulaToken(id: id, displayText: cleanName, rawText: cleanName));
          }
        }
      }
    }

    return tokens;
  }

  /// Converts a sequence of [FormulaToken]s into a space-separated arithmetic formula string.
  static String tokensToRawFormula(List<FormulaToken> tokens) {
    return tokens.map((t) => t.rawText).join(' ');
  }

  @override
  State<FormulaEditorBottomSheet> createState() => _FormulaEditorBottomSheetState();
}

class _FormulaEditorBottomSheetState extends State<FormulaEditorBottomSheet> {
  late List<FormulaToken> _formulaTokens;

  static const keypadLayout = [
    ['(', ')', '^', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '−'],
    ['1', '2', '3', '+'],
    ['C', '0', '.', '⌫'],
  ];

  @override
  void initState() {
    super.initState();
    _formulaTokens = FormulaEditorBottomSheet.parseFormulaStringToTokens(
      formula: widget.initialFormula ?? '',
      fieldLabels: widget.fieldLabels,
      fieldAccents: widget.fieldAccents,
      isAutomation: widget.isAutomation,
    );
  }

  void _addFieldToken(int idx, {int? atIndex}) {
    AppHaptics.tap();
    final display = widget.fieldLabels[idx] ?? 'num$idx';
    final rawText = widget.isAutomation ? '[$display]' : 'num$idx';
    final token = FormulaToken(
      id: 'ftoken_${idx}_${DateTime.now().microsecondsSinceEpoch}',
      displayText: display,
      rawText: rawText,
      isVariable: true,
      fieldIndex: idx,
      accentColor: widget.fieldAccents?[idx],
    );

    setState(() {
      if (atIndex != null && atIndex >= 0 && atIndex <= _formulaTokens.length) {
        _formulaTokens.insert(atIndex, token);
      } else {
        _formulaTokens.add(token);
      }
    });
  }

  void _addHistoricalFunctionToken(String funcName, int idx) {
    AppHaptics.tap();
    final display = widget.fieldLabels[idx]?.trim();
    final fieldDisplay = (display != null && display.isNotEmpty) ? display : 'num$idx';
    final token = FormulaToken(
      id: 'fhist_${funcName}_${idx}_${DateTime.now().microsecondsSinceEpoch}',
      displayText: '$funcName($fieldDisplay)',
      rawText: '$funcName(num$idx)',
      isVariable: true,
      fieldIndex: idx,
      accentColor: widget.fieldAccents?[idx],
    );
    setState(() => _formulaTokens.add(token));
  }

  Future<void> _onHistoricalFunctionTap(String funcName) async {
    final candidateIndices = widget.fieldLabels.keys.toList()..sort();
    if (candidateIndices.isEmpty) return;
    if (candidateIndices.length == 1) {
      _addHistoricalFunctionToken(funcName, candidateIndices.first);
      return;
    }

    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colorScheme = theme.colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select field for $funcName(...)',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Evaluates across previous logs (returns 0 if none exist).',
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final idx in candidateIndices)
                      ActionChip(
                        avatar: Icon(Icons.history_rounded, size: 15, color: colorScheme.primary),
                        label: Text(widget.fieldLabels[idx]?.trim().isNotEmpty == true
                            ? widget.fieldLabels[idx]!
                            : 'num$idx'),
                        onPressed: () => Navigator.of(ctx).pop(idx),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null && mounted) {
      _addHistoricalFunctionToken(funcName, selected);
    }
  }

  void _onKeyPress(String key) {
    AppHaptics.tap();
    if (key == 'C') {
      setState(() => _formulaTokens.clear());
    } else if (key == '⌫') {
      if (_formulaTokens.isNotEmpty) {
        setState(() {
          final last = _formulaTokens.last;
          if (!last.isVariable && double.tryParse(last.rawText) != null && last.rawText.length > 1) {
            final newText = last.rawText.substring(0, last.rawText.length - 1);
            _formulaTokens[_formulaTokens.length - 1] = FormulaToken(
              id: last.id,
              displayText: newText,
              rawText: newText,
            );
          } else {
            _formulaTokens.removeLast();
          }
        });
      }
    } else if (key == '+' || key == '−' || key == '×' || key == '÷' || key == '^') {
      final rawOp = key == '×' ? '*' : (key == '÷' ? '/' : (key == '−' ? '-' : key));
      setState(() {
        if (_formulaTokens.isNotEmpty) {
          final last = _formulaTokens.last;
          final isLastOp = last.rawText == '+' ||
              last.rawText == '-' ||
              last.rawText == '*' ||
              last.rawText == '/' ||
              last.rawText == '^';
          if (isLastOp) {
            _formulaTokens[_formulaTokens.length - 1] = FormulaToken(
              id: last.id,
              displayText: key,
              rawText: rawOp,
            );
            return;
          }
        }
        _formulaTokens.add(FormulaToken(
          id: 'op_${DateTime.now().microsecondsSinceEpoch}',
          displayText: key,
          rawText: rawOp,
        ));
      });
    } else if (key == '(' || key == ')') {
      setState(() {
        _formulaTokens.add(FormulaToken(
          id: 'paren_${DateTime.now().microsecondsSinceEpoch}',
          displayText: key,
          rawText: key,
        ));
      });
    } else if (key == '.') {
      setState(() {
        if (_formulaTokens.isNotEmpty) {
          final last = _formulaTokens.last;
          if (!last.isVariable && double.tryParse(last.rawText) != null) {
            if (!last.rawText.contains('.')) {
              final newText = '${last.rawText}.';
              _formulaTokens[_formulaTokens.length - 1] = FormulaToken(
                id: last.id,
                displayText: newText,
                rawText: newText,
              );
            }
            return;
          }
        }
        _formulaTokens.add(FormulaToken(
          id: 'num_${DateTime.now().microsecondsSinceEpoch}',
          displayText: '0.',
          rawText: '0.',
        ));
      });
    } else {
      // Digit '0'..'9'
      setState(() {
        if (_formulaTokens.isNotEmpty) {
          final last = _formulaTokens.last;
          if (!last.isVariable && (double.tryParse(last.rawText) != null || last.rawText.endsWith('.'))) {
            final newText = last.rawText == '0' ? key : '${last.rawText}$key';
            _formulaTokens[_formulaTokens.length - 1] = FormulaToken(
              id: last.id,
              displayText: newText,
              rawText: newText,
            );
            return;
          }
        }
        _formulaTokens.add(FormulaToken(
          id: 'num_${DateTime.now().microsecondsSinceEpoch}',
          displayText: key,
          rawText: key,
        ));
      });
    }
  }

  String _formatPreviewNumber(double val) {
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  Widget _buildFormulaTokenChip({
    required BuildContext context,
    required FormulaToken token,
    required int index,
    required VoidCallback onRemove,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final effectiveAccent = token.accentColor ?? widget.accentColor ?? colorScheme.primary;

    if (token.isVariable) {
      final chipWidget = Container(
        padding: const EdgeInsets.only(left: 8, right: 4, top: 4, bottom: 4),
        decoration: BoxDecoration(
          color: effectiveAccent.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
          border: Border.all(color: effectiveAccent.withValues(alpha: 0.5), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tag, size: 13, color: effectiveAccent),
            const SizedBox(width: 4),
            Text(
              token.displayText,
              style: theme.textTheme.labelMedium?.copyWith(
                color: effectiveAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 2),
            InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.all(2.0),
                child: Icon(
                  Icons.close,
                  size: 13,
                  color: effectiveAccent.withValues(alpha: 0.8),
                ),
              ),
            ),
          ],
        ),
      );

      return LongPressDraggable<FormulaTokenDragPayload>(
        data: FormulaTokenDragPayload(token: token, fromIndex: index),
        feedback: Material(
          color: Colors.transparent,
          child: chipWidget,
        ),
        childWhenDragging: Opacity(
          opacity: 0.35,
          child: chipWidget,
        ),
        child: chipWidget,
      );
    }

    final isOp = token.rawText == '+' ||
        token.rawText == '-' ||
        token.rawText == '*' ||
        token.rawText == '/' ||
        token.rawText == '^';

    final isParen = token.rawText == '(' || token.rawText == ')';
    final opAccent = widget.accentColor ?? colorScheme.primary;

    return InkWell(
      onTap: onRemove,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isOp
              ? opAccent.withValues(alpha: 0.15)
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
        ),
        child: Text(
          token.displayText,
          style: TextStyle(
            color: isOp ? opAccent : colorScheme.onSurface,
            fontWeight: isOp || isParen ? FontWeight.bold : FontWeight.w600,
            fontSize: isOp || isParen ? 14 : 13,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final viewInsets = MediaQuery.of(context).viewInsets;

    final effectiveAccent = widget.accentColor ?? colorScheme.primary;
    final rawFormula = FormulaEditorBottomSheet.tokensToRawFormula(_formulaTokens);

    final effectiveAvailable = widget.availableIndices ?? widget.fieldLabels.keys.toList();

    final validationError = rawFormula.isNotEmpty
        ? FormulaEvaluator.validateFormula(
            formula: rawFormula,
            targetIndex: widget.targetIndex,
            availableIndices: effectiveAvailable,
            fieldLabels: widget.fieldLabels,
          )
        : null;

    double? previewResult;
    String testPreviewDescription = '';
    if (rawFormula.isNotEmpty && validationError == null) {
      final mockValues = <int, double?>{};
      for (final idx in effectiveAvailable) {
        mockValues[idx] = (idx * 10).toDouble(); // idx=1 => 10, idx=2 => 20
      }
      previewResult = FormulaEvaluator.evaluate(
        formula: rawFormula,
        numericValues: mockValues,
        fieldLabels: widget.fieldLabels,
      );

      if (previewResult != null) {
        final used = FormulaEvaluator.extractVariables(rawFormula);
        final parts = <String>[];
        for (final idx in effectiveAvailable) {
          final label = widget.fieldLabels[idx]?.trim();
          if (used.contains('num$idx') ||
              used.contains('numeric$idx') ||
              used.contains('p$idx') ||
              (label != null && used.contains(label.toLowerCase()))) {
            final displayVar = (label != null && label.isNotEmpty) ? label : 'num$idx';
            final val = idx * 10;
            parts.add('$displayVar=$val');
          }
        }
        final paramStr = parts.isNotEmpty ? parts.join(', ') : 'constants';
        testPreviewDescription = 'Test ($paramStr) ➔ ${_formatPreviewNumber(previewResult)}';
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            styles?.spacingMedium ?? 16.0,
            styles?.spacingSmall ?? 8.0,
            styles?.spacingMedium ?? 16.0,
            styles?.spacingMedium ?? 16.0,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Icon + Title + Subtitle + Close
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: effectiveAccent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
                      ),
                      child: Icon(Icons.functions, size: 20, color: effectiveAccent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Formula for ${widget.fieldLabel}',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            widget.subtitle ?? 'Auto-calculates from other fields',
                            style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Available Fields Tray Header
                Padding(
                  padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
                  child: Row(
                    children: [
                      Icon(Icons.touch_app_outlined, size: 14, color: effectiveAccent),
                      const SizedBox(width: 4),
                      Text(
                        'Available Fields (drag or tap to add):',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: effectiveAccent,
                        ),
                      ),
                    ],
                  ),
                ),

                // Available Fields Tray Chips
                if (effectiveAvailable.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Text(
                      'No editable fields available to derive from.',
                      style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final idx in effectiveAvailable) ...[
                        Builder(
                          builder: (context) {
                            final label = widget.fieldLabels[idx] ?? 'num$idx';
                            final chipAccent = widget.fieldAccents?[idx] ?? effectiveAccent;
                            final rawText = widget.isAutomation ? '[$label]' : 'num$idx';

                            final chipToken = FormulaToken(
                              id: 'ftoken_${idx}_${DateTime.now().microsecondsSinceEpoch}',
                              displayText: label,
                              rawText: rawText,
                              isVariable: true,
                              fieldIndex: idx,
                              accentColor: chipAccent,
                            );

                            final feedbackWidget = Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: chipAccent.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                border: Border.all(color: chipAccent.withValues(alpha: 0.5)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.15),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.tag, size: 14, color: chipAccent),
                                  const SizedBox(width: 4),
                                  Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: chipAccent,
                                    ),
                                  ),
                                ],
                              ),
                            );

                            return Draggable<FormulaTokenDragPayload>(
                              data: FormulaTokenDragPayload(token: chipToken, fromIndex: null),
                              feedback: Material(
                                color: Colors.transparent,
                                child: feedbackWidget,
                              ),
                              childWhenDragging: Opacity(
                                opacity: 0.35,
                                child: feedbackWidget,
                              ),
                              child: ActionChip(
                                avatar: Icon(Icons.tag, size: 14, color: chipAccent),
                                label: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: chipAccent,
                                  ),
                                ),
                                backgroundColor: chipAccent.withValues(alpha: 0.12),
                                side: BorderSide(color: chipAccent.withValues(alpha: 0.4)),
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _addFieldToken(idx),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),

                if (!widget.isAutomation && widget.fieldLabels.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
                    child: Row(
                      children: [
                        Icon(Icons.history_rounded, size: 14, color: effectiveAccent),
                        const SizedBox(width: 4),
                        Text(
                          'Previous Logs Functions (0 if first log):',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: effectiveAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final fn in const ['LAST', 'MAX', 'MIN', 'AVG', 'SUM'])
                        ActionChip(
                          label: Text(
                            '$fn( )',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.secondary,
                            ),
                          ),
                          backgroundColor: colorScheme.secondaryContainer.withValues(alpha: 0.45),
                          side: BorderSide(color: colorScheme.secondary.withValues(alpha: 0.35)),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _onHistoricalFunctionTap(fn),
                        ),
                    ],
                  ),
                ],

                const SizedBox(height: 12),

                // Formula Pattern Container (DragTarget)
                DragTarget<FormulaTokenDragPayload>(
                  onWillAcceptWithDetails: (details) => true,
                  onAcceptWithDetails: (details) {
                    final payload = details.data;
                    setState(() {
                      if (payload.fromIndex != null) {
                        final item = _formulaTokens.removeAt(payload.fromIndex!);
                        _formulaTokens.add(item);
                      } else {
                        _formulaTokens.add(payload.token);
                      }
                    });
                  },
                  builder: (context, candidateData, rejectedData) {
                    final isHovering = candidateData.isNotEmpty;
                    return Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isHovering
                            ? effectiveAccent.withValues(alpha: 0.12)
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                        border: Border.all(
                          color: isHovering ? effectiveAccent : colorScheme.outlineVariant,
                          width: isHovering ? 2.0 : 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    isHovering ? Icons.add_circle : Icons.functions,
                                    size: 16,
                                    color: isHovering ? effectiveAccent : colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isHovering ? 'Drop field here' : 'Formula Pattern',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: isHovering ? effectiveAccent : colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (_formulaTokens.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.backspace_outlined, size: 16),
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Delete last',
                                      onPressed: () => _onKeyPress('⌫'),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.clear, size: 16),
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Clear formula',
                                      onPressed: () => _onKeyPress('C'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (_formulaTokens.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'Tap or drag fields and use keypad below to build formula',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            )
                          else
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                for (int i = 0; i < _formulaTokens.length; i++)
                                  _buildFormulaTokenChip(
                                    context: context,
                                    token: _formulaTokens[i],
                                    index: i,
                                    onRemove: () {
                                      setState(() {
                                        _formulaTokens.removeAt(i);
                                      });
                                    },
                                  ),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 10),

                // Keypad Grid with Inbuilt Calculator
                Column(
                  children: keypadLayout.map((row) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Row(
                        children: row.map((key) {
                          final isOperator = key == '+' ||
                              key == '−' ||
                              key == '×' ||
                              key == '÷' ||
                              key == '^' ||
                              key == '(' ||
                              key == ')';
                          final isAction = key == '⌫' || key == 'C';

                          Color btnColor;
                          Color textColor;

                          if (isOperator) {
                            btnColor = effectiveAccent.withValues(alpha: 0.15);
                            textColor = effectiveAccent;
                          } else if (isAction) {
                            btnColor = colorScheme.surfaceContainerHighest;
                            textColor = colorScheme.error;
                          } else {
                            btnColor = colorScheme.surfaceContainerHighest;
                            textColor = colorScheme.onSurface;
                          }

                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3.0),
                              child: SizedBox(
                                height: 42,
                                child: Material(
                                  color: btnColor,
                                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                    onTap: () => _onKeyPress(key),
                                    child: Center(
                                      child: key == '⌫'
                                          ? Icon(Icons.backspace_outlined, size: 20, color: textColor)
                                          : Text(
                                              key,
                                              style: TextStyle(
                                                fontSize: isOperator ? 18 : 17,
                                                fontWeight: isOperator ? FontWeight.bold : FontWeight.w600,
                                                color: textColor,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 8),

                // Live Preview Card
                if (_formulaTokens.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          validationError == null ? Icons.check_circle_outline : Icons.info_outline,
                          size: 18,
                          color: validationError == null ? effectiveAccent : colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            validationError ?? testPreviewDescription,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: validationError == null ? colorScheme.onSurface : colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 12),

                // Action Button: Save Formula
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    key: const Key('save_formula_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: effectiveAccent,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 14.0),
                      ),
                    ),
                    onPressed: _formulaTokens.isEmpty || validationError != null
                        ? null
                        : () {
                            Navigator.of(context).pop(rawFormula);
                          },
                    child: const Text('Save Formula', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
