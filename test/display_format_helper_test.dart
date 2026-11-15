import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/utils/display_format_helper.dart';
import 'package:universal_ledger/database/database.dart';

void main() {
  group('DisplayFormatHelper Tests', () {
    test('formatNumber formats integers and decimals correctly', () {
      expect(DisplayFormatHelper.formatNumber(12.0), '12');
      expect(DisplayFormatHelper.formatNumber(12.5), '12.5');
      expect(DisplayFormatHelper.formatNumber(12.75), '12.75');
      expect(DisplayFormatHelper.formatNumber(12.100), '12.1');
    });

    test('evaluateFormat resolves actual field labels correctly', () {
      const format = '[Weight] [kg] × [Reps] [reps]';
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: format,
        numericValues: ['80', '12', '', ''],
        numericLabels: ['Weight', 'Reps', null, null],
        unitLabels: ['kg', 'reps', null, null],
      );
      expect(evaluated, '80 kg × 12 reps');
    });

    test('evaluateFormat is case-insensitive for token matching', () {
      const format = '[weight] [KG] @ [reps]';
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: format,
        numericValues: ['100', '10', '', ''],
        numericLabels: ['Weight', 'Reps', null, null],
        unitLabels: ['kg', null, null, null],
      );
      expect(evaluated, '100 kg @ 10');
    });

    test('evaluateFormat resolves positional [Num 1] and [Unit 1] tokens', () {
      const format = '[Num 1] [Unit 1] / [Num 2] [Unit 2]';
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: format,
        numericValues: ['5', '30', '', ''],
        numericLabels: ['Distance', 'Time', null, null],
        unitLabels: ['km', 'mins', null, null],
      );
      expect(evaluated, '5 km / 30 mins');
    });

    test('generateDefaultFormat generates clean defaults', () {
      expect(
        DisplayFormatHelper.generateDefaultFormat(
          numericLabels: ['Weight', 'Reps'],
          unitLabels: ['kg', 'reps'],
          activeCount: 2,
        ),
        '[Weight][kg] • [Reps][reps]',
      );

      expect(
        DisplayFormatHelper.generateDefaultFormat(
          numericLabels: ['Distance'],
          unitLabels: ['km'],
          activeCount: 1,
        ),
        '[Distance][km]',
      );
    });

    test('generatePreview uses realistic sample values (80, 12, etc.)', () {
      final preview = DisplayFormatHelper.generatePreview(
        format: '[Weight] [kg] × [Reps] [reps]',
        numericLabels: ['Weight', 'Reps'],
        unitLabels: ['kg', 'reps'],
        activeCount: 2,
      );
      expect(preview, '80 kg × 12 reps');
    });

    test('formatLogValue falls back cleanly when displayFormat is null', () {
      final log = Log(
        id: '1',
        templateId: 't1',
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        numeric1: 85.0,
        numeric2: 10.0,
      );

      final template = Template(
        id: 't1',
        name: 'Bench Press',
        templateType: 'standard',
        allowsSelfGrouping: false,
        numeric1Label: 'Weight',
        unit1Label: 'kg',
        numeric2Label: 'Reps',
        unit2Label: 'reps',
        isPinnedToDashboard: false,
      );

      final result = DisplayFormatHelper.formatLogValue(log: log, template: template);
      expect(result, '85 kg • 10 reps');
    });

    test('evaluateFormat supports Nutrition macro display pattern with dots', () {
      const format = '[Calories][kcal] . [Protein][g] Protein . [Carbs][g] Carbs . [Fats][g] Fats . [Fibre][g] Fibre';
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: format,
        numericValues: ['1800', '120', '180', '50', '25'],
        numericLabels: ['Calories', 'Protein', 'Carbs', 'Fats', 'Fibre'],
        unitLabels: ['kcal', 'g', 'g', 'g', 'g'],
      );
      expect(evaluated, '1800kcal . 120g Protein . 180g Carbs . 50g Fats . 25g Fibre');
    });

    test('evaluateFormat handles identical numeric and unit labels like kmpl kmpl correctly', () {
      const format = '[Distance] [km] • [Fuel] [L] • [kmpl] [kmpl]';
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: format,
        numericValues: ['200', '10', '20'],
        numericLabels: ['Distance', 'Fuel', 'kmpl'],
        unitLabels: ['km', 'L', 'kmpl'],
      );
      expect(evaluated, '200 km • 10 L • 20 kmpl');
    });
  });
}
