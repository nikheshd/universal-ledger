import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

void main() {
  group('FormulaEvaluator Unit Tests', () {
    test('Basic arithmetic evaluation with constants', () {
      expect(FormulaEvaluator.evaluate(formula: '2 + 3', numericValues: {}), 5.0);
      expect(FormulaEvaluator.evaluate(formula: '10 - 4', numericValues: {}), 6.0);
      expect(FormulaEvaluator.evaluate(formula: '3 * 7', numericValues: {}), 21.0);
      expect(FormulaEvaluator.evaluate(formula: '20 / 4', numericValues: {}), 5.0);
      expect(FormulaEvaluator.evaluate(formula: '2 ^ 3', numericValues: {}), 8.0);
    });

    test('Operator precedence and parentheses', () {
      expect(FormulaEvaluator.evaluate(formula: '2 + 3 * 4', numericValues: {}), 14.0);
      expect(FormulaEvaluator.evaluate(formula: '(2 + 3) * 4', numericValues: {}), 20.0);
      expect(FormulaEvaluator.evaluate(formula: '100 - 50 / 2', numericValues: {}), 75.0);
      expect(FormulaEvaluator.evaluate(formula: '(100 - 50) / 2', numericValues: {}), 25.0);
    });

    test('Division by zero returns null safely', () {
      expect(FormulaEvaluator.evaluate(formula: '10 / 0', numericValues: {}), isNull);
      expect(FormulaEvaluator.evaluate(formula: '10 / (5 - 5)', numericValues: {}), isNull);
    });

    test('Variable substitution with num1..num4', () {
      final values = {1: 100.0, 2: 25.0, 3: 5.0};
      // User request examples:
      // num3 = num2 + num1
      expect(FormulaEvaluator.evaluate(formula: 'num2 + num1', numericValues: values), 125.0);
      // num3 = (num2*num1)/100
      expect(FormulaEvaluator.evaluate(formula: '(num2 * num1) / 100', numericValues: values), 25.0);
      expect(FormulaEvaluator.evaluate(formula: '(num2*num1)/100', numericValues: values), 25.0);
      expect(FormulaEvaluator.evaluate(formula: 'numeric1 - numeric2', numericValues: values), 75.0);
    });

    test('Field label substitutions work (case-insensitive)', () {
      final values = {1: 80.0, 2: 10.0};
      final labels = {1: 'Weight', 2: 'Reps'};

      expect(
        FormulaEvaluator.evaluate(
          formula: 'Weight * Reps',
          numericValues: values,
          fieldLabels: labels,
        ),
        800.0,
      );

      expect(
        FormulaEvaluator.evaluate(
          formula: '(weight * reps) / 10',
          numericValues: values,
          fieldLabels: labels,
        ),
        80.0,
      );
    });

    test('Missing variable value returns null', () {
      final values = {1: 50.0}; // num2 is missing
      expect(FormulaEvaluator.evaluate(formula: 'num1 + num2', numericValues: values), isNull);
    });

    test('extractVariables extracts identifiers correctly', () {
      final vars = FormulaEvaluator.extractVariables('(num2 * num1) / 100 + weight');
      expect(vars, containsAll(['num2', 'num1', 'weight']));
    });

    test('validateFormula detects valid and invalid expressions', () {
      // Valid
      expect(FormulaEvaluator.validateFormula(formula: 'num1 + num2', targetIndex: 3), isNull);
      expect(FormulaEvaluator.validateFormula(formula: '(num2 * num1) / 100', targetIndex: 3), isNull);

      // Empty
      expect(FormulaEvaluator.validateFormula(formula: ''), isNotNull);

      // Unmatched parenthesis
      expect(FormulaEvaluator.validateFormula(formula: '(num1 + num2'), isNotNull);

      // Circular reference (num3 referencing num3)
      expect(
        FormulaEvaluator.validateFormula(formula: 'num3 + 5', targetIndex: 3),
        contains('Circular reference'),
      );
    });

    test('JSON serialization & deserialization', () {
      final formulas = {
        3: 'num2 + num1',
        4: '(num2 * num1) / 100',
      };

      final jsonStr = FormulaEvaluator.encodeFormulasToConfig(formulas: formulas);
      expect(jsonStr, isNotNull);
      expect(jsonStr, contains('"numeric3Formula":"num2 + num1"'));
      expect(jsonStr, contains('"numeric4Formula":"(num2 * num1) / 100"'));

      final decoded = FormulaEvaluator.parseFormulasFromConfig(jsonStr);
      expect(decoded[3], 'num2 + num1');
      expect(decoded[4], '(num2 * num1) / 100');
      expect(decoded[1], isNull);
    });

    test('Bracketed multi-word labels and formatFormulaForDisplay', () {
      final labels = {1: 'Bench Press', 2: 'Reps'};
      final values = {1: 100.0, 2: 5.0};

      final result = FormulaEvaluator.evaluate(
        formula: '([Bench Press] * Reps) / 10',
        numericValues: values,
        fieldLabels: labels,
      );
      expect(result, 50.0);

      // formatFormulaForDisplay replaces num1/num2 with field labels
      final displayed = FormulaEvaluator.formatFormulaForDisplay('num1 + num2', labels);
      expect(displayed, 'Bench Press + Reps');

      // Circular reference reports field label, not num1..num4
      final circError = FormulaEvaluator.validateFormula(
        formula: 'Reps + 1',
        targetIndex: 2,
        fieldLabels: labels,
      );
      expect(circError, contains('Circular reference: Reps cannot reference itself.'));
    });
  });
}

