import 'dart:convert';
import 'dart:math' as math;

/// Token types for arithmetic formula expression parsing.
enum _TokenType {
  number,
  identifier,
  plus,
  minus,
  multiply,
  divide,
  power,
  lparen,
  rparen,
  eof,
}

class _Token {
  final _TokenType type;
  final String text;
  final double? value;

  const _Token(this.type, this.text, [this.value]);

  @override
  String toString() => '_Token($type, "$text", $value)';
}

class _VariableMissingException implements Exception {
  final String variable;
  const _VariableMissingException(this.variable);
}

/// Helper and evaluator for intra-numeric and aggregation formulas in templates.
///
/// Supports standard arithmetic: `+`, `-`, `*` (or `×`), `/` (or `÷`), `^`, `(`, `)`.
/// Supports variable references such as `num1`, `num2`, `num3`, `num4`, `numeric1`, etc.,
/// as well as field label names.
class FormulaEvaluator {
  /// Evaluates a formula string with the provided numeric values map.
  ///
  /// [numericValues] can map index (1..4) to numeric values, e.g. `{1: 80.0, 2: 10.0}`.
  /// [fieldLabels] can map index (1..4) to field labels, e.g. `{1: 'Weight', 2: 'Reps'}`.
  ///
  /// Returns `null` if any referenced variable has a `null` value or cannot be found,
  /// or if there is a division by zero or syntax error.
  static double? evaluate({
    required String formula,
    required Map<int, double?> numericValues,
    Map<int, String>? fieldLabels,
  }) {
    final trimmed = formula.trim();
    if (trimmed.isEmpty) return null;

    // Build case-insensitive variable lookup dictionary
    final vars = <String, double?>{};
    for (int i = 1; i <= 4; i++) {
      final val = numericValues[i];
      vars['num$i'] = val;
      vars['numeric$i'] = val;
      if (fieldLabels != null && fieldLabels.containsKey(i)) {
        final label = fieldLabels[i]?.trim();
        if (label != null && label.isNotEmpty) {
          vars[label.toLowerCase()] = val;
        }
      }
    }

    try {
      final tokens = _tokenize(trimmed);
      final parser = _Parser(tokens, vars);
      final result = parser.parse();
      if (result.isNaN || result.isInfinite) return null;
      return result;
    } catch (_) {
      return null;
    }
  }

  /// Extracts all variable identifiers referenced in a formula string.
  /// E.g. `"(num2 * num1) / 100"` -> `['num2', 'num1']`.
  static List<String> extractVariables(String formula) {
    try {
      final tokens = _tokenize(formula);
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
  /// Checks syntax, parentheses matching, and circular dependencies if [targetIndex] is provided.
  /// Returns `null` if valid, or a descriptive user error string if invalid.
  static String? validateFormula({
    required String formula,
    int? targetIndex,
    List<int>? availableIndices,
    Map<int, String>? fieldLabels,
  }) {
    final trimmed = formula.trim();
    if (trimmed.isEmpty) return 'Formula cannot be empty.';

    // Check circular references
    if (targetIndex != null) {
      final selfNum = 'num$targetIndex';
      final selfNumeric = 'numeric$targetIndex';
      final selfLabel = fieldLabels?[targetIndex]?.trim().toLowerCase();

      final usedVars = extractVariables(trimmed);
      for (final v in usedVars) {
        if (v == selfNum || v == selfNumeric || (selfLabel != null && v == selfLabel)) {
          return 'Circular reference: Numeric $targetIndex cannot reference itself.';
        }
      }
    }

    // Try parsing with mock values
    final mockVars = <String, double?>{};
    for (int i = 1; i <= 4; i++) {
      mockVars['num$i'] = 10.0;
      mockVars['numeric$i'] = 10.0;
      if (fieldLabels != null && fieldLabels.containsKey(i)) {
        final label = fieldLabels[i]?.trim();
        if (label != null && label.isNotEmpty) {
          mockVars[label.toLowerCase()] = 10.0;
        }
      }
    }

    try {
      final tokens = _tokenize(trimmed);
      final parser = _Parser(tokens, mockVars);
      final result = parser.parse();
      if (result.isNaN || result.isInfinite) {
        return 'Formula resulted in an undefined math error.';
      }
      return null;
    } on _VariableMissingException catch (e) {
      return 'Unknown field "${e.variable}". Use num1..num4 or field labels.';
    } on FormatException catch (e) {
      return e.message;
    } catch (_) {
      return 'Invalid mathematical expression.';
    }
  }

  /// Parses all numeric formulas stored in `fieldsConfigJson`.
  ///
  /// Returns a map of numeric index (1..4) to formula string.
  /// E.g. `{3: "num2 + num1", 4: "(num2*num1)/100"}`.
  static Map<int, String> parseFormulasFromConfig(String? fieldsConfigJson) {
    if (fieldsConfigJson == null || fieldsConfigJson.trim().isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(fieldsConfigJson);
      if (decoded is! Map<String, dynamic>) return {};

      final result = <int, String>{};
      for (int i = 1; i <= 4; i++) {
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

  /// Encodes numeric formulas into `fieldsConfigJson`.
  ///
  /// Preserves any existing keys in `existingJson`.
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

    for (int i = 1; i <= 4; i++) {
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

  // --- Lexer & Parser Implementation ---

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
      // Identifiers / variable names (e.g. num1, numeric2, Weight)
      else if (_isLetterOrUnderscore(char)) {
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

  static bool _isDigit(String s) {
    if (s.isEmpty) return false;
    final code = s.codeUnitAt(0);
    return code >= 48 && code <= 57; // '0'..'9'
  }

  static bool _isLetterOrUnderscore(String s) {
    if (s.isEmpty) return false;
    final code = s.codeUnitAt(0);
    return (code >= 65 && code <= 90) || // 'A'..'Z'
        (code >= 97 && code <= 122) || // 'a'..'z'
        code == 95; // '_'
  }
}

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

  double parse() {
    final value = _expression();
    if (!_isAtEnd) {
      throw FormatException('Unexpected token "${_peek.text}" after expression');
    }
    return value;
  }

  double _expression() {
    return _additive();
  }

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

  double _power() {
    double left = _unary();

    if (_match(_TokenType.power)) {
      final right = _power(); // Right-associative
      left = math.pow(left, right).toDouble();
    }

    return left;
  }

  double _unary() {
    if (_match(_TokenType.minus)) {
      return -_unary();
    }
    if (_match(_TokenType.plus)) {
      return _unary();
    }
    return _primary();
  }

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
