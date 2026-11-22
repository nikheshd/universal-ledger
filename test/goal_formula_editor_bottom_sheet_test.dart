import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/templates/widgets/goal_formula_editor_bottom_sheet.dart';

void main() {
  testWidgets('GoalFormulaEditorBottomSheet allows picking aggregation and field in simple mode', (tester) async {
    const template = Template(
      id: 'cat-nutrition',
      name: 'Nutrition',
      numeric1Label: 'Calories',
      unit1Label: 'kcal',
      numeric2Label: 'Protein',
      unit2Label: 'g',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    String? returnedFormula;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                returnedFormula = await GoalFormulaEditorBottomSheet.show(
                  context: context,
                  template: template,
                  initialFormula: 'SUM(Calories)',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    // Tap to open sheet
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Verify header and simple mode
    expect(find.text('Metric Query Builder'), findsOneWidget);
    expect(find.text('Simple Mode'), findsWidgets);
    expect(find.text('Calories'), findsOneWidget);
    expect(find.text('Protein'), findsOneWidget);

    // Switch aggregation to AVG
    await tester.tap(find.text('AVG'));
    await tester.pumpAndSettle();

    // Pick Protein field
    await tester.tap(find.text('Protein'));
    await tester.pumpAndSettle();

    // Tap Apply Query button
    expect(find.text('Apply Query (AVG(Protein))'), findsOneWidget);
    await tester.tap(find.text('Apply Query (AVG(Protein))'));
    await tester.pumpAndSettle();

    expect(returnedFormula, equals('AVG(Protein)'));
  });

  testWidgets('GoalFormulaEditorBottomSheet switches to Formula Mode and validates tokens', (tester) async {
    const template = Template(
      id: 'cat-nutrition',
      name: 'Nutrition',
      numeric1Label: 'Calories',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                GoalFormulaEditorBottomSheet.show(
                  context: context,
                  template: template,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Tap "Build Formula" to toggle formula mode
    await tester.tap(find.text('Build Formula'));
    await tester.pumpAndSettle();

    expect(find.text('Formula Mode (Derived Ratios)'), findsOneWidget);
    expect(find.text('+ Metric'), findsOneWidget);
    expect(find.text('Valid Expression'), findsOneWidget);
  });
}
