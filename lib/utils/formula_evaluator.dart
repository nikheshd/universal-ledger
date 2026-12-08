import 'dart:convert';
import 'dart:math' as math;
import '../models/automation_rule.dart';

/// Token types recognized by [_tokenize] during arithmetic formula expression parsing.
enum _TokenType {
  /// Numeric literal (e.g., `42`, `3.14`).
  number,

  /// Variable or identifier reference (e.g., `num1`, `numeric2`, `Weight`).
  identifier,

  /// Addition operator (`+`).
  plus,

  /// Subtraction or negation operator (`-`, `−`).
  minus,

  /// Multiplication operator (`*`, `×`).
  multiply,

  /// Division operator (`/`, `÷`).
  divide,

  /// Exponentiation operator (`^`).
  power,

  /// Left parenthesis (`(`).
  lparen,

  /// Right parenthesis (`)`).
  rparen,

  /// End-of-file sentinel indicating no more tokens remain.
  eof,
}

/// A lexical token produced from a mathematical expression string.
class _Token {
  /// The classification of this token.
  final _TokenType type;

  /// The raw lexeme string captured from the input.
  final String text;

  /// The parsed numeric value if [type] is [_TokenType.number]; otherwise `null`.
  final double? value;

  /// Creates a token with the given [type], lexeme [text], and optional numeric [value].
  const _Token(this.type, this.text, [this.value]);

  @override
  String toString() => '_Token($type, "$text", $value)';
}

/// Exception thrown during parsing when an identifier cannot be resolved to a known numeric value.
class _VariableMissingException implements Exception {
  /// The missing or undefined variable name.
  final String variable;

  /// Creates an exception recording the missing [variable].
  const _VariableMissingException(this.variable);
}

/// Helper and evaluator for intra-numeric and aggregation formulas in templates.
///
/// Supports standard arithmetic: `+`, `-`, `*` (or `×`), `/` (or `÷`), `^`, `(`, `)`.
/// Supports variable references such as `num1`, `num2`, `num3`, `num4`, `numeric1`, etc.,
/// as well as field label names.
class FormulaEvaluator {
  /// Matches historical smart functions like `LAST(odo)`, `MAX(num1)`, `MIN(Fuel)`, `AVG(num2)`, `SUM(num1)`.
  static final RegExp historicalFunctionRegex = RegExp(
    r'\b(LAST|LATEST|MAX|MIN|AVG|SUM)\s*\(\s*([^)]+?)\s*\)',
    caseSensitive: false,
  );

  /// Returns `true` if [formula] uses any historical smart function (`LAST`, `MAX`, `MIN`, `AVG`, `SUM`).
  static bool hasHistoricalFunctions(String formula) {
    return historicalFunctionRegex.hasMatch(formula);
  }

  /// Resolves a field reference (`num1`, `numeric1`, `Odo`, `[Odo]`) to its 1-based slot index (1..10).
  static int? resolveFieldIndex(String fieldRef, Map<int, String>? fieldLabels) {
    var clean = fieldRef.trim();
    if (clean.startsWith('[') && clean.endsWith(']') && clean.length >= 2) {
      clean = clean.substring(1, clean.length - 1).trim();
    }
    if (clean.isEmpty) return null;

    final numMatch = RegExp(r'^(?:num(?:eric)?|p(?:arent)?(?:num(?:eric)?)?)([1-9]|10)$', caseSensitive: false)
        .firstMatch(clean);
    if (numMatch != null) {
      return int.tryParse(numMatch.group(1)!);
    }

    if (fieldLabels != null) {
      final lower = clean.toLowerCase();
      for (final entry in fieldLabels.entries) {
        if (entry.value.trim().toLowerCase() == lower) {
          return entry.key;
        }
      }
    }
    return null;
  }

  static double? _getLogNumeric(dynamic log, int fieldIndex) {
    switch (fieldIndex) {
      case 1: return (log.numeric1 as num?)?.toDouble();
      case 2: return (log.numeric2 as num?)?.toDouble();
      case 3: return (log.numeric3 as num?)?.toDouble();
      case 4: return (log.numeric4 as num?)?.toDouble();
      case 5: return (log.numeric5 as num?)?.toDouble();
      case 6: return (log.numeric6 as num?)?.toDouble();
      case 7: return (log.numeric7 as num?)?.toDouble();
      case 8: return (log.numeric8 as num?)?.toDouble();
      case 9: return (log.numeric9 as num?)?.toDouble();
      case 10: return (log.numeric10 as num?)?.toDouble();
      default: return null;
    }
  }

  /// Computes a smart historical function (`LAST`, `LATEST`, `MAX`, `MIN`, `AVG`, `SUM`) over [previousLogs].
  /// Returns `0.0` if [previousLogs] is null/empty or contains no non-null values for [fieldIndex].
  static double _computeHistoricalAggregate(
    String funcName,
    int fieldIndex,
    List<dynamic>? previousLogs,
  ) {
    if (previousLogs == null || previousLogs.isEmpty) return 0.0;

    final upper = funcName.trim().toUpperCase();
    if (upper == 'LAST' || upper == 'LATEST') {
      final sorted = List<dynamic>.from(previousLogs)
        ..sort((a, b) {
          final cmp = (b.logTime as DateTime).compareTo(a.logTime as DateTime);
          if (cmp != 0) return cmp;
          try {
            return (b.createdAt as DateTime).compareTo(a.createdAt as DateTime);
          } catch (_) {
            return 0;
          }
        });
      for (final log in sorted) {
        final v = _getLogNumeric(log, fieldIndex);
        if (v != null && !v.isNaN && !v.isInfinite) {
          return v;
        }
      }
      return 0.0;
    }

    final values = <double>[];
    for (final log in previousLogs) {
      final v = _getLogNumeric(log, fieldIndex);
      if (v != null && !v.isNaN && !v.isInfinite) {
        values.add(v);
      }
    }
    if (values.isEmpty) return 0.0;

    switch (upper) {
      case 'MAX':
        return values.reduce(math.max);
      case 'MIN':
        return values.reduce(math.min);
      case 'AVG':
        return values.reduce((a, b) => a + b) / values.length;
      case 'SUM':
        return values.reduce((a, b) => a + b);
      default:
        return 0.0;
    }
  }

  /// Evaluates a formula string with the provided numeric values map.
  ///
  /// [numericValues] can map index (1..10) to numeric values, e.g. `{1: 80.0, 2: 10.0}`.
  /// [fieldLabels] can map index (1..10) to field labels, e.g. `{1: 'Weight', 2: 'Reps'}`.
  /// Optional [previousLogs] enables smart historical functions (`LAST`, `MAX`, `MIN`, `AVG`, `SUM`),
  /// returning `0.0` when no previous logs exist.
  ///
  /// Returns `null` if any referenced variable has a `null` value or cannot be found,
  /// or if there is a division by zero or syntax error.
  static double? evaluate({
    required String formula,
    required Map<int, double?> numericValues,
    Map<int, String>? fieldLabels,
    List<dynamic>? previousLogs,
  }) {
    final trimmed = formula.trim();
    if (trimmed.isEmpty) return null;

    var resolvedFormula = trimmed;
    if (historicalFunctionRegex.hasMatch(resolvedFormula)) {
      bool unknownField = false;
      resolvedFormula = resolvedFormula.replaceAllMapped(historicalFunctionRegex, (m) {
        final func = m.group(1)!;
        final inner = m.group(2)!;
        final idx = resolveFieldIndex(inner, fieldLabels);
        if (idx == null) {
          unknownField = true;
          return '0';
        }
        final val = _computeHistoricalAggregate(func, idx, previousLogs);
        return val < 0 ? '($val)' : '$val';
      });
      if (unknownField) return null;
    }

    // Build case-insensitive variable lookup dictionary
    final vars = <String, double?>{};
    for (int i = 1; i <= 10; i++) {
      final val = numericValues[i];
      vars['num$i'] = val;
      vars['numeric$i'] = val;
      vars['p$i'] = val;
      vars['parent$i'] = val;
      vars['parentnum$i'] = val;
      vars['parentnumeric$i'] = val;
      if (fieldLabels != null && fieldLabels.containsKey(i)) {
        final label = fieldLabels[i]?.trim();
        if (label != null && label.isNotEmpty) {
          final lower = label.toLowerCase();
          vars[lower] = val;
          vars['parent $lower'] = val;
          vars['parent.$lower'] = val;
          vars['p.$lower'] = val;
        }
      }
    }

    try {
      final tokens = _tokenize(resolvedFormula);
      final parser = _Parser(tokens, vars);
      final result = parser.parse();
      if (result.isNaN || result.isInfinite) return null;
      return result;
    } catch (_) {
      return null;
    }
  }

  /// Extracts all variable identifiers referenced in a [formula] string.
  ///
  /// For example, `"(num2 * num1) / 100"` returns `['num2', 'num1']`.
  static List<String> extractVariables(String formula) {
    try {
      // Replace historical functions with their inner variable so function names aren't treated as variables
      final stripped = formula.replaceAllMapped(historicalFunctionRegex, (m) => m.group(2)!);
      final tokens = _tokenize(stripped);
      final result = <String>[];
      for (final t in tokens) {
        if (t.type == _TokenType.identifier) {
          if (!result.contains(t.text.toLowerCase())) {
            result.add(t.text.toLowerCase());
          }
        }
      }
      return result;
    } catch (_) {
      return [];
    }
  }

  /// Validates a formula string.
  ///
  /// Checks syntax, parentheses matching, circular dependencies, and that only editable
  /// fields ([availableIndices]) are referenced if provided.
  /// Optional [fieldLabels] allows validating field label identifiers against the formula.
  /// Returns `null` if valid, or a descriptive user error string if invalid.
  static String? validateFormula({
    required String formula,
    int? targetIndex,
    List<int>? availableIndices,
    Map<int, String>? fieldLabels,
  }) {
    final trimmed = formula.trim();
    if (trimmed.isEmpty) return 'Formula cannot be empty.';

    var exprToValidate = trimmed;
    if (historicalFunctionRegex.hasMatch(exprToValidate)) {
      String? funcError;
      exprToValidate = exprToValidate.replaceAllMapped(historicalFunctionRegex, (m) {
        final funcName = m.group(1)!.toUpperCase();
        final inner = m.group(2)!.trim();
        final idx = resolveFieldIndex(inner, fieldLabels);
        if (idx == null) {
          funcError ??= 'Unknown field "$inner" in $funcName().';
          return '3.0';
        }
        // Use a mock value distinct from mockVars (10.0) and 0.0 so both
        // `x / (x - LAST(x))` and `x / LAST(x)` validate without false div-by-zero.
        return '3.0';
      });
      if (funcError != null) return funcError;
    }

    // Check circular references (only for current-log field references outside historical functions)
    if (targetIndex != null) {
      final selfNum = 'num$targetIndex';
      final selfNumeric = 'numeric$targetIndex';
      final selfLabel = fieldLabels?[targetIndex]?.trim().toLowerCase();

      final usedVars = extractVariables(exprToValidate);
      for (final v in usedVars) {
        if (v == selfNum || v == selfNumeric || (selfLabel != null && v == selfLabel)) {
          final displayName = (selfLabel != null && selfLabel.isNotEmpty)
              ? fieldLabels![targetIndex]!
              : 'Numeric $targetIndex';
          return 'Circular reference: $displayName cannot reference itself.';
        }
      }
    }

    // Verify all referenced variables exist in availableIndices if provided
    if (availableIndices != null) {
      final usedVars = extractVariables(exprToValidate);
      for (final v in usedVars) {
        int? resolvedIndex;
        for (int i = 1; i <= 10; i++) {
          if (v == 'num$i' || v == 'numeric$i' || v == 'p$i' || v == 'parent$i' || v == 'parentnum$i' || v == 'parentnumeric$i') {
            resolvedIndex = i;
            break;
          }
          final label = fieldLabels?[i]?.trim().toLowerCase();
          if (label != null && label.isNotEmpty && (v == label || v == 'parent $label' || v == 'parent.$label' || v == 'p.$label')) {
            resolvedIndex = i;
            break;
          }
        }
        if (resolvedIndex != null && !availableIndices.contains(resolvedIndex)) {
          final displayName = (fieldLabels != null && fieldLabels.containsKey(resolvedIndex) && fieldLabels[resolvedIndex]!.trim().isNotEmpty)
              ? fieldLabels[resolvedIndex]!.trim()
              : 'Numeric $resolvedIndex';
          return 'Field "$displayName" is not editable. Calculation functions can only be derived from editable fields.';
        }
      }
    }

    // Try parsing with mock values
    final mockVars = <String, double?>{};
    for (int i = 1; i <= 10; i++) {
      mockVars['num$i'] = 10.0;
      mockVars['numeric$i'] = 10.0;
      mockVars['p$i'] = 10.0;
      mockVars['parent$i'] = 10.0;
      mockVars['parentnum$i'] = 10.0;
      mockVars['parentnumeric$i'] = 10.0;
      if (fieldLabels != null && fieldLabels.containsKey(i)) {
        final label = fieldLabels[i]?.trim();
        if (label != null && label.isNotEmpty) {
          final lower = label.toLowerCase();
          mockVars[lower] = 10.0;
          mockVars['parent $lower'] = 10.0;
          mockVars['parent.$lower'] = 10.0;
          mockVars['p.$lower'] = 10.0;
        }
      }
    }

    try {
      final tokens = _tokenize(exprToValidate);
      final parser = _Parser(tokens, mockVars);
      final result = parser.parse();
      if (result.isNaN || result.isInfinite) {
        return 'Formula resulted in an undefined math error.';
      }
      return null;
    } on _VariableMissingException catch (e) {
      return 'Unknown field "${e.variable}".';
    } on FormatException catch (e) {
      return e.message;
    } catch (_) {
      return 'Invalid mathematical expression.';
    }
  }

  /// Formats a [formula] string for user display by replacing generic identifiers
  /// (`num1`..`num10`, `numeric1`..`numeric10`) with user-defined field labels if available.
  static String formatFormulaForDisplay(String formula, Map<int, String>? fieldLabels) {
    if (formula.trim().isEmpty) return '';
    if (fieldLabels == null || fieldLabels.isEmpty) return formula;

    String result = formula;
    for (int i = 1; i <= 10; i++) {
      final label = fieldLabels[i]?.trim();
      if (label != null && label.isNotEmpty) {
        result = result.replaceAll(RegExp('\\bnum$i\\b', caseSensitive: false), label);
        result = result.replaceAll(RegExp('\\bnumeric$i\\b', caseSensitive: false), label);
        result = result.replaceAll(RegExp('\\bp$i\\b', caseSensitive: false), label);
        result = result.replaceAll(RegExp('\\bparent$i\\b', caseSensitive: false), label);
      }
    }
    return result;
  }

  /// Parses all numeric formulas stored in [fieldsConfigJson].
  ///
  /// Returns a map of numeric index (1..10) to formula string.
  /// For example: `{3: "num2 + num1", 4: "(num2*num1)/100"}`.
  static Map<int, String> parseFormulasFromConfig(String? fieldsConfigJson) {
    if (fieldsConfigJson == null || fieldsConfigJson.trim().isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(fieldsConfigJson);
      if (decoded is! Map<String, dynamic>) return {};

      final result = <int, String>{};
      for (int i = 1; i <= 10; i++) {
        final key = 'numeric${i}Formula';
        final val = decoded[key];
        if (val is String && val.trim().isNotEmpty) {
          result[i] = val.trim();
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Encodes numeric [formulas] into a JSON string suitable for `fieldsConfigJson`.
  ///
  /// Preserves any existing keys in [existingJson].
  static String? encodeFormulasToConfig({
    required Map<int, String?> formulas,
    String? existingJson,
  }) {
    Map<String, dynamic> map = {};
    if (existingJson != null && existingJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    for (int i = 1; i <= 10; i++) {
      final key = 'numeric${i}Formula';
      final formula = formulas[i]?.trim();
      if (formula != null && formula.isNotEmpty) {
        map[key] = formula;
      } else {
        map.remove(key);
      }
    }

    if (map.isEmpty) return null;
    return jsonEncode(map);
  }

  /// Parses self-grouping aggregation configurations from [fieldsConfigJson].
  /// Returns a map of numeric index (1..10) to aggregation rule string (e.g. `{1: 'SUM', 2: 'AVG'}`).
  static Map<int, String> parseAggregationsFromConfig(String? fieldsConfigJson) {
    if (fieldsConfigJson == null || fieldsConfigJson.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(fieldsConfigJson);
      if (decoded is! Map<String, dynamic>) return {};
      final raw = decoded['aggregations'];
      if (raw is! Map) return {};
      final result = <int, String>{};
      for (int i = 1; i <= 10; i++) {
        final val = raw['numeric$i'];
        if (val is String && val.trim().isNotEmpty) {
          result[i] = val.trim().toUpperCase();
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Encodes self-grouping aggregations into JSON string for [fieldsConfigJson].
  static String? encodeAggregationsToConfig({
    required Map<int, String?> aggregations,
    String? existingJson,
  }) {
    Map<String, dynamic> map = {};
    if (existingJson != null && existingJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    final aggMap = <String, String>{};
    for (int i = 1; i <= 10; i++) {
      final agg = aggregations[i]?.trim();
      if (agg != null && agg.isNotEmpty) {
        aggMap['numeric$i'] = agg.toUpperCase();
      }
    }
    if (aggMap.isNotEmpty) {
      map['aggregations'] = aggMap;
    } else {
      map.remove('aggregations');
    }

    if (map.isEmpty) return null;
    return jsonEncode(map);
  }

  /// Parses editable status configuration for numeric fields from [fieldsConfigJson].
  /// Returns a map of numeric index (1..10) to bool (e.g. `{1: true, 2: false}`).
  /// If not explicitly specified, fields are considered editable by default.
  static Map<int, bool> parseEditableFromConfig(String? fieldsConfigJson) {
    if (fieldsConfigJson == null || fieldsConfigJson.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(fieldsConfigJson);
      if (decoded is! Map<String, dynamic>) return {};
      final raw = decoded['editable'];
      if (raw is! Map) return {};
      final result = <int, bool>{};
      for (int i = 1; i <= 10; i++) {
        final val = raw['numeric$i'];
        if (val is bool) {
          result[i] = val;
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Encodes editable status configuration for numeric fields into JSON string for [fieldsConfigJson].
  static String? encodeEditableToConfig({
    required Map<int, bool?> editable,
    String? existingJson,
  }) {
    Map<String, dynamic> map = {};
    if (existingJson != null && existingJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    final editMap = <String, bool>{};
    for (int i = 1; i <= 10; i++) {
      final val = editable[i];
      if (val != null) {
        editMap['numeric$i'] = val;
      }
    }
    if (editMap.isNotEmpty) {
      map['editable'] = editMap;
    } else {
      map.remove('editable');
    }

    if (map.isEmpty) return null;
    return jsonEncode(map);
  }

  /// Parses duration-mode configuration for numeric fields (1..10) from [fieldsConfigJson].
  static Map<int, bool> parseDurationNumericsFromConfig(String? fieldsConfigJson) {
    if (fieldsConfigJson == null || fieldsConfigJson.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(fieldsConfigJson);
      if (decoded is! Map<String, dynamic>) return {};
      final raw = decoded['durationNumerics'];
      if (raw is! Map) return {};
      final result = <int, bool>{};
      for (int i = 1; i <= 10; i++) {
        final val = raw['numeric$i'];
        if (val is bool && val) {
          result[i] = true;
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Encodes duration-mode configuration for numeric fields into [fieldsConfigJson].
  static String? encodeDurationNumericsToConfig({
    required Map<int, bool> durationNumerics,
    String? existingJson,
  }) {
    Map<String, dynamic> map = {};
    if (existingJson != null && existingJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    final durMap = <String, bool>{};
    for (int i = 1; i <= 10; i++) {
      if (durationNumerics[i] == true) {
        durMap['numeric$i'] = true;
      }
    }
    if (durMap.isNotEmpty) {
      map['durationNumerics'] = durMap;
    } else {
      map.remove('durationNumerics');
    }

    if (map.isEmpty) return null;
    return jsonEncode(map);
  }

  /// Parses all automation rules stored in [fieldsConfigJson].
  static List<AutomationRule> parseAutomationsFromConfig(String? fieldsConfigJson) {
    if (fieldsConfigJson == null || fieldsConfigJson.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(fieldsConfigJson);
      if (decoded is! Map<String, dynamic>) return [];
      final list = decoded['automations'];
      if (list is! List) return [];
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => AutomationRule.fromJson(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Evaluates [rule.numericFormulas] against [parentNumerics], [parentLabels],
  /// and optional [previousLogs] (for `LAST()` and other historical functions).
  static Map<int, double?> evaluateAutomationRuleNumerics({
    required AutomationRule rule,
    required Map<int, double?> parentNumerics,
    required Map<int, String> parentLabels,
    List<dynamic>? previousLogs,
  }) {
    final result = <int, double?>{};
    rule.numericFormulas.forEach((idx, formula) {
      result[idx] = evaluate(
        formula: formula,
        numericValues: parentNumerics,
        fieldLabels: parentLabels,
        previousLogs: previousLogs,
      );
    });
    return result;
  }

  /// Encodes [automations] rules list into JSON string for [fieldsConfigJson].
  static String? encodeAutomationsToConfig({
    required List<AutomationRule> automations,
    String? existingJson,
  }) {
    Map<String, dynamic> map = {};
    if (existingJson != null && existingJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    if (automations.isNotEmpty) {
      map['automations'] = automations.map((a) => a.toJson()).toList();
    } else {
      map.remove('automations');
    }

    if (map.isEmpty) return null;
    return jsonEncode(map);
  }

  /// Returns null if all child categories are allowed (unrestricted),
  /// or a list of allowed category template IDs if restricted.
  static List<String>? parseAllowedChildCategoriesFromConfig(String? fieldsConfigJson) {
    if (fieldsConfigJson == null || fieldsConfigJson.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(fieldsConfigJson);
      if (decoded is! Map<String, dynamic>) return null;
      if (!decoded.containsKey('allowedChildCategories')) return null;
      final raw = decoded['allowedChildCategories'];
      if (raw == null) return null;
      if (raw is List) {
        return raw.map((e) => e.toString()).toList();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Encodes allowed child category IDs into JSON string for [fieldsConfigJson].
  /// Passing null for [allowedCategoryIds] represents unrestricted (all categories allowed).
  static String? encodeAllowedChildCategoriesToConfig({
    required List<String>? allowedCategoryIds,
    String? existingJson,
  }) {
    Map<String, dynamic> map = {};
    if (existingJson != null && existingJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    if (allowedCategoryIds != null) {
      map['allowedChildCategories'] = allowedCategoryIds;
    } else {
      map.remove('allowedChildCategories');
    }

    if (map.isEmpty) return null;
    return jsonEncode(map);
  }

  /// Parses tag slot descriptions (1..5) from [fieldsConfigJson].
  /// Returns a map of slot index (1..5) to description (e.g. `{1: 'Meal type', 2: 'Major nutrition'}`).
  static Map<int, String> parseTagDescriptionsFromConfig(String? fieldsConfigJson) {
    if (fieldsConfigJson == null || fieldsConfigJson.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(fieldsConfigJson);
      if (decoded is! Map<String, dynamic>) return {};
      final raw = decoded['tagDescriptions'];
      if (raw is! Map) return {};
      final result = <int, String>{};
      for (int i = 1; i <= 5; i++) {
        final val = raw['tag$i'] ?? raw[i.toString()];
        if (val is String && val.trim().isNotEmpty) {
          result[i] = val.trim();
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Encodes tag slot descriptions into JSON string for [fieldsConfigJson].
  static String? encodeTagDescriptionsToConfig({
    required Map<int, String?> tagDescriptions,
    String? existingJson,
  }) {
    Map<String, dynamic> map = {};
    if (existingJson != null && existingJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    final descMap = <String, String>{};
    for (int i = 1; i <= 5; i++) {
      final val = tagDescriptions[i]?.trim();
      if (val != null && val.isNotEmpty) {
        descMap['tag$i'] = val;
      }
    }
    if (descMap.isNotEmpty) {
      map['tagDescriptions'] = descMap;
    } else {
      map.remove('tagDescriptions');
    }

    if (map.isEmpty) return null;
    return jsonEncode(map);
  }

  // --- Lexer & Parser Implementation ---

  /// Tokenizes a mathematical formula [input] string into a linear sequence of [_Token]s.
  ///
  /// Supports numbers (integers and decimals), single-character operators,
  /// standard math symbols (`×`, `÷`, `−`), and alphanumeric variable identifiers.
  /// Throws a [FormatException] if an unrecognized character or malformed number is encountered.
  static List<_Token> _tokenize(String input) {
    final tokens = <_Token>[];
    int i = 0;

    while (i < input.length) {
      final char = input[i];

      // Whitespace
      if (char == ' ' || char == '\t' || char == '\n' || char == '\r') {
        i++;
        continue;
      }

      // Single-character tokens
      if (char == '+') {
        tokens.add(const _Token(_TokenType.plus, '+'));
        i++;
      } else if (char == '-' || char == '−') {
        tokens.add(const _Token(_TokenType.minus, '-'));
        i++;
      } else if (char == '*' || char == '×') {
        tokens.add(const _Token(_TokenType.multiply, '*'));
        i++;
      } else if (char == '/' || char == '÷') {
        tokens.add(const _Token(_TokenType.divide, '/'));
        i++;
      } else if (char == '^') {
        tokens.add(const _Token(_TokenType.power, '^'));
        i++;
      } else if (char == '(') {
        tokens.add(const _Token(_TokenType.lparen, '('));
        i++;
      } else if (char == ')') {
        tokens.add(const _Token(_TokenType.rparen, ')'));
        i++;
      }
      // Numbers
      else if (_isDigit(char) || (char == '.' && i + 1 < input.length && _isDigit(input[i + 1]))) {
        final start = i;
        bool hasDot = char == '.';
        i++;
        while (i < input.length) {
          final c = input[i];
          if (_isDigit(c)) {
            i++;
          } else if (c == '.' && !hasDot) {
            hasDot = true;
            i++;
          } else {
            break;
          }
        }
        final numStr = input.substring(start, i);
        final val = double.tryParse(numStr);
        if (val == null) {
          throw FormatException('Invalid number "$numStr"');
        }
        tokens.add(_Token(_TokenType.number, numStr, val));
      }
      // Identifiers / variable names (e.g. num1, numeric2, Weight, [Bench Press])
      else if (char == '[') {
        final closing = input.indexOf(']', i + 1);
        if (closing != -1) {
          final name = input.substring(i + 1, closing).trim();
          if (name.isEmpty) {
            throw const FormatException('Empty identifier brackets "[]"');
          }
          tokens.add(_Token(_TokenType.identifier, name));
          i = closing + 1;
        } else {
          throw const FormatException('Missing closing bracket "]"');
        }
      } else if (_isLetterOrUnderscore(char)) {
        final start = i;
        i++;
        while (i < input.length && (_isLetterOrUnderscore(input[i]) || _isDigit(input[i]))) {
          i++;
        }
        final name = input.substring(start, i);
        tokens.add(_Token(_TokenType.identifier, name));
      } else {
        throw FormatException('Unexpected character "$char"');
      }
    }

    tokens.add(const _Token(_TokenType.eof, ''));
    return tokens;
  }

  /// Whether the single character in [s] is an ASCII digit ('0'..'9').
  static bool _isDigit(String s) {
    if (s.isEmpty) return false;
    final code = s.codeUnitAt(0);
    return code >= 48 && code <= 57; // '0'..'9'
  }

  /// Whether the single character in [s] is an ASCII letter ('a'..'z', 'A'..'Z') or underscore ('_').
  static bool _isLetterOrUnderscore(String s) {
    if (s.isEmpty) return false;
    final code = s.codeUnitAt(0);
    return (code >= 65 && code <= 90) || // 'A'..'Z'
        (code >= 97 && code <= 122) || // 'a'..'z'
        code == 95; // '_'
  }
}

/// A recursive-descent arithmetic parser with operator precedence.
///
/// Grammar hierarchy:
/// ```
/// expression     -> additive
/// additive       -> multiplicative ( ( "+" | "-" ) multiplicative )*
/// multiplicative -> power ( ( "*" | "/" ) power )*
/// power          -> unary ( "^" power )?   (right-associative)
/// unary          -> ( "-" | "+" ) unary | primary
/// primary        -> NUMBER | IDENTIFIER | "(" expression ")"
/// ```
class _Parser {
  final List<_Token> _tokens;
  final Map<String, double?> _vars;
  int _current = 0;

  _Parser(this._tokens, this._vars);

  _Token get _peek => _tokens[_current];
  bool get _isAtEnd => _peek.type == _TokenType.eof;

  _Token _advance() {
    if (!_isAtEnd) _current++;
    return _tokens[_current - 1];
  }

  bool _match(_TokenType type) {
    if (_peek.type == type) {
      _advance();
      return true;
    }
    return false;
  }

  _Token _consume(_TokenType type, String message) {
    if (_peek.type == type) return _advance();
    throw FormatException(message);
  }

  /// Parses the full token stream and returns the computed numeric result.
  ///
  /// Throws a [FormatException] if trailing unparsed tokens remain or on syntax error.
  double parse() {
    final value = _expression();
    if (!_isAtEnd) {
      throw FormatException('Unexpected token "${_peek.text}" after expression');
    }
    return value;
  }

  /// Parses an expression node at the lowest precedence level.
  double _expression() {
    return _additive();
  }

  /// Parses addition and subtraction expressions (left-associative).
  double _additive() {
    double left = _multiplicative();

    while (true) {
      if (_match(_TokenType.plus)) {
        final right = _multiplicative();
        left = left + right;
      } else if (_match(_TokenType.minus)) {
        final right = _multiplicative();
        left = left - right;
      } else {
        break;
      }
    }

    return left;
  }

  /// Parses multiplication and division expressions (left-associative).
  ///
  /// Throws a [FormatException] on division by zero.
  double _multiplicative() {
    double left = _power();

    while (true) {
      if (_match(_TokenType.multiply)) {
        final right = _power();
        left = left * right;
      } else if (_match(_TokenType.divide)) {
        final right = _power();
        if (right == 0) {
          throw const FormatException('Division by zero');
        }
        left = left / right;
      } else {
        break;
      }
    }

    return left;
  }

  /// Parses exponentiation expressions (right-associative: `2 ^ 3 ^ 2` == `2 ^ 9`).
  double _power() {
    double left = _unary();

    if (_match(_TokenType.power)) {
      final right = _power(); // Right-associative recursion
      left = math.pow(left, right).toDouble();
    }

    return left;
  }

  /// Parses unary prefix operations (`+` or `-`).
  double _unary() {
    if (_match(_TokenType.minus)) {
      return -_unary();
    }
    if (_match(_TokenType.plus)) {
      return _unary();
    }
    return _primary();
  }

  /// Parses primary expressions: numeric constants, variable references, or parenthesized expressions.
  double _primary() {
    final token = _peek;

    if (_match(_TokenType.number)) {
      return token.value!;
    }

    if (_match(_TokenType.identifier)) {
      final key = token.text.toLowerCase();
      if (!_vars.containsKey(key)) {
        throw _VariableMissingException(token.text);
      }
      final val = _vars[key];
      if (val == null) {
        throw _VariableMissingException(token.text);
      }
      return val;
    }

    if (_match(_TokenType.lparen)) {
      final val = _expression();
      _consume(_TokenType.rparen, 'Missing closing parenthesis ")"');
      return val;
    }

    if (token.type == _TokenType.eof) {
      throw const FormatException('Unexpected end of formula');
    }

    throw FormatException('Unexpected token "${token.text}"');
  }
}

