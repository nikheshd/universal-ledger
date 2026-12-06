import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/goal_models.dart';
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

    // Verify header and simple aggregation mode
    expect(find.text('Metric Query Builder'), findsOneWidget);
    expect(find.text('Simple Aggregation'), findsNothing);
    expect(find.text('Build Formula'), findsNothing);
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

  testWidgets('GoalFormulaEditorBottomSheet does not expose formula mode', (tester) async {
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

    expect(find.text('Build Formula'), findsNothing);
    expect(find.text('Formula Mode (Derived Ratios)'), findsNothing);
    expect(find.text('Simple Aggregation'), findsNothing);
    expect(find.text('Metric Query Builder'), findsOneWidget);
    expect(find.text('DAILY_AVG'), findsOneWidget);
    expect(find.text('WEEKLY_AVG'), findsOneWidget);
    expect(find.text('MONTHLY_AVG'), findsOneWidget);
  });

  testWidgets('GoalFormulaEditorBottomSheet scopes aggregations by goalType and frequency', (tester) async {
    const template = Template(
      id: 'cat-nutrition',
      name: 'Nutrition',
      numeric1Label: 'Calories',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    // 1. Weekly recurring -> shows DAILY_AVG, hides WEEKLY_AVG/MONTHLY_AVG
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GoalFormulaEditorBottomSheet(
            template: template,
            goalType: GoalType.recurring,
            frequency: GoalFrequency.weekly,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DAILY_AVG'), findsOneWidget);
    expect(find.text('WEEKLY_AVG'), findsNothing);
    expect(find.text('MONTHLY_AVG'), findsNothing);

    // 2. Daily recurring -> hides DAILY_AVG, WEEKLY_AVG, MONTHLY_AVG
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GoalFormulaEditorBottomSheet(
            template: template,
            goalType: GoalType.recurring,
            frequency: GoalFrequency.daily,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DAILY_AVG'), findsNothing);
    expect(find.text('WEEKLY_AVG'), findsNothing);
    expect(find.text('MONTHLY_AVG'), findsNothing);

    // 3. Milestone -> shows WEEKLY_AVG and MONTHLY_AVG, hides DAILY_AVG
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GoalFormulaEditorBottomSheet(
            template: template,
            goalType: GoalType.milestone,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DAILY_AVG'), findsNothing);
    expect(find.text('WEEKLY_AVG'), findsOneWidget);
    expect(find.text('MONTHLY_AVG'), findsOneWidget);
  });
}
