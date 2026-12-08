import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/screens/templates/widgets/formula_editor_bottom_sheet.dart';
import 'package:universal_ledger/theme/app_theme.dart';

void main() {
  group('Unified FormulaEditorBottomSheet Tests', () {
    testWidgets('Category mode: displays available fields, keypad, live test preview and returns raw formula', (tester) async {
      String? savedFormula;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  savedFormula = await FormulaEditorBottomSheet.show(
                    context: context,
                    fieldLabel: 'Total Volume',
                    subtitle: 'Auto-calculates from other fields',
                    fieldLabels: {
                      1: 'Weight',
                      2: 'Reps',
                      3: 'Sets',
                    },
                    availableIndices: [1, 2, 3],
                    targetIndex: 4,
                    accentColor: Colors.deepPurple,
                    isAutomation: false,
                  );
                },
                child: const Text('Open Formula Editor'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Formula Editor'));
      await tester.pumpAndSettle();

      // Verify title & subtitle
      expect(find.text('Formula for Total Volume'), findsOneWidget);
      expect(find.text('Auto-calculates from other fields'), findsOneWidget);

      // Verify available fields are rendered as ActionChips
      expect(find.widgetWithText(ActionChip, 'Weight'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Reps'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Sets'), findsOneWidget);

      // Initial state: formula is empty, Save Formula button should be disabled
      final saveBtnFinder = find.byKey(const Key('save_formula_button'));
      expect(saveBtnFinder, findsOneWidget);
      final saveBtnWidgetBefore = tester.widget<ElevatedButton>(saveBtnFinder);
      expect(saveBtnWidgetBefore.onPressed, isNull);

      // Tap Weight chip, ×, Reps chip, ×, Sets chip
      await tester.tap(find.widgetWithText(ActionChip, 'Weight'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('×').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ActionChip, 'Reps'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('×').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ActionChip, 'Sets'));
      await tester.pumpAndSettle();

      // In Category mode, the formula should be: num1 * num2 * num3
      // With mock values (Weight=10, Reps=20, Sets=30), test preview should show 6000
      expect(find.textContaining('Test'), findsOneWidget);
      expect(find.textContaining('6000'), findsOneWidget);

      // Save button is now enabled
      final saveBtnWidgetAfter = tester.widget<ElevatedButton>(saveBtnFinder);
      expect(saveBtnWidgetAfter.onPressed, isNotNull);

      // Tap Save Formula
      await tester.ensureVisible(saveBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveBtnFinder);
      await tester.pumpAndSettle();

      // Verify returned formula
      expect(savedFormula, equals('num1 * num2 * num3'));
    });

    testWidgets('Automation mode: renders parent tokens with parent accents and bracketed labels', (tester) async {
      String? savedFormula;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  savedFormula = await FormulaEditorBottomSheet.show(
                    context: context,
                    fieldLabel: 'Dose',
                    subtitle: 'Auto-calculates from Parent Metrics',
                    fieldLabels: {
                      1: 'BodyWeight',
                      2: 'Duration',
                    },
                    availableIndices: [1, 2],
                    fieldAccents: {
                      1: Colors.blue,
                      2: Colors.blue,
                    },
                    accentColor: Colors.orange,
                    isAutomation: true,
                  );
                },
                child: const Text('Open Automation Formula'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Automation Formula'));
      await tester.pumpAndSettle();

      expect(find.text('Formula for Dose'), findsOneWidget);
      expect(find.text('Auto-calculates from Parent Metrics'), findsOneWidget);

      // Available fields: BodyWeight, Duration
      expect(find.widgetWithText(ActionChip, 'BodyWeight'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Duration'), findsOneWidget);

      // Tap BodyWeight, ÷, 2
      await tester.tap(find.widgetWithText(ActionChip, 'BodyWeight'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('÷'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();

      // In Automation mode, formula is [BodyWeight] / 2
      // Mock BodyWeight = 10 -> 10 / 2 = 5
      expect(find.text('Test (BodyWeight=10) ➔ 5'), findsOneWidget);

      // Tap Save Formula
      await tester.tap(find.byKey(const Key('save_formula_button')));
      await tester.pumpAndSettle();

      expect(savedFormula, equals('[BodyWeight] / 2'));
    });

    testWidgets('Validation error disables Save Formula and shows error text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  await FormulaEditorBottomSheet.show(
                    context: context,
                    fieldLabel: 'Result',
                    fieldLabels: {1: 'Value'},
                    availableIndices: [1],
                    isAutomation: false,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Tap Value, then tap + (hanging operator)
      await tester.tap(find.widgetWithText(ActionChip, 'Value'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+').last);
      await tester.pumpAndSettle();

      // Live card displays syntax error
      expect(find.text('Unexpected end of formula'), findsOneWidget);

      // Save button disabled
      final saveBtn = tester.widget<ElevatedButton>(find.byKey(const Key('save_formula_button')));
      expect(saveBtn.onPressed, isNull);

      // Tap ⌫ on keypad to remove hanging +
      await tester.tap(find.byIcon(Icons.backspace_outlined).last);
      await tester.pumpAndSettle();

      // Now valid: Value=10
      expect(find.textContaining('Test (Value=10) ➔ 10'), findsOneWidget);
      final saveBtnValid = tester.widget<ElevatedButton>(find.byKey(const Key('save_formula_button')));
      expect(saveBtnValid.onPressed, isNotNull);
    });
  });
}
