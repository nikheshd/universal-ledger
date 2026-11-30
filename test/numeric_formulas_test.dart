import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/edit_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/screens/templates/widgets/formula_editor_bottom_sheet.dart';
import 'package:universal_ledger/services/import/compact_import_export_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  TemplatesEvent? lastAddedEvent;
  @override
  final TemplatesState state = const TemplatesState();
  @override
  Stream<TemplatesState> get stream => const Stream.empty();

  @override
  void add(TemplatesEvent event) {
    lastAddedEvent = event;
  }
}

class FakeLogsBloc extends Fake implements LogsBloc {
  LogsEvent? lastAddedEvent;
  @override
  final LogsState state = const LogsState();
  @override
  Stream<LogsState> get stream => const Stream.empty();

  @override
  void add(LogsEvent event) {
    lastAddedEvent = event;
  }
}

void main() {
  late FakeTemplatesBloc fakeTemplatesBloc;
  late FakeLogsBloc fakeLogsBloc;

  setUp(() {
    fakeTemplatesBloc = FakeTemplatesBloc();
    fakeLogsBloc = FakeLogsBloc();
  });

  group('Template Creation with Formulas Tests', () {
    testWidgets('User can open formula editor, insert tokens, and save template with formula', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: BlocProvider<TemplatesBloc>.value(
              value: fakeTemplatesBloc,
              child: const CreateTemplateScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter category name
      final nameField = find.widgetWithText(TextField, 'Category Name (e.g. Weight)');
      await tester.enterText(nameField, 'Workout');
      await tester.pumpAndSettle();

      // Add numeric field 1: Weight (kg)
      await tester.tap(find.byKey(const Key('add_numeric_field_button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Numeric 1 Label'), 'Weight');
      await tester.enterText(find.widgetWithText(TextField, 'Unit').first, 'kg');
      await tester.tap(find.byKey(const Key('save_numeric_modal_button')));
      await tester.pumpAndSettle();

      // Add numeric field 2: Reps
      await tester.tap(find.byKey(const Key('add_numeric_field_button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Numeric 2 Label'), 'Reps');
      await tester.tap(find.byKey(const Key('save_numeric_modal_button')));
      await tester.pumpAndSettle();

      // Add numeric field 3: Volume
      await tester.tap(find.byKey(const Key('add_numeric_field_button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Numeric 3 Label'), 'Volume');
      await tester.pumpAndSettle();

      // Toggle "Editable Field" to false so calculation function appears
      await tester.tap(find.widgetWithText(SwitchListTile, 'Editable Field'));
      await tester.pumpAndSettle();

      // In the modal, tap "Add Function / Formula"
      final addFormulaBtn = find.widgetWithText(OutlinedButton, 'Add Function / Formula');
      expect(addFormulaBtn, findsOneWidget);
      await tester.tap(addFormulaBtn);
      await tester.pumpAndSettle();

      // Formula editor bottom sheet appears
      expect(find.text('Formula for Volume'), findsOneWidget);

      // Tap token chip 'Weight' in Available Fields tray
      final weightChip = find.widgetWithText(ActionChip, 'Weight');
      expect(weightChip, findsOneWidget);
      await tester.tap(weightChip);
      await tester.pumpAndSettle();

      // Tap keypad operator '×'
      final multiplyBtn = find.widgetWithText(InkWell, '×');
      expect(multiplyBtn, findsOneWidget);
      await tester.tap(multiplyBtn);
      await tester.pumpAndSettle();

      // Tap token chip 'Reps' in Available Fields tray
      final repsChip = find.widgetWithText(ActionChip, 'Reps');
      expect(repsChip, findsOneWidget);
      await tester.tap(repsChip);
      await tester.pumpAndSettle();

      // Verify live preview shows calculation with labels
      expect(find.text('Test (Weight=10, Reps=20) ➔ 200'), findsOneWidget);

      // Tap "Save Formula"
      final saveFormulaBtn = find.widgetWithText(ElevatedButton, 'Save Formula');
      await tester.tap(saveFormulaBtn);
      await tester.pumpAndSettle();

      // Now back in the field modal, save the field
      await tester.tap(find.byKey(const Key('save_numeric_modal_button')));
      await tester.pumpAndSettle();

      // Now on the main form, verify the formula badge shows '= Weight * Reps' and 'fx'
      expect(find.text('= Weight * Reps'), findsOneWidget);
      expect(find.text('fx'), findsWidgets);

      // Tap "Save Category"
      final saveBtn = find.widgetWithText(ElevatedButton, 'Save Category');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Verify SaveTemplateRequested was dispatched with fieldsConfigJson containing numeric3Formula
      expect(fakeTemplatesBloc.lastAddedEvent, isA<SaveTemplateRequested>());
      final event = fakeTemplatesBloc.lastAddedEvent as SaveTemplateRequested;
      expect(event.name, 'Workout');
      expect(event.fieldsConfigJson, isNotNull);
      final decodedFormulas = FormulaEvaluator.parseFormulasFromConfig(event.fieldsConfigJson);
      expect(decodedFormulas[3], 'num1 * num2');
    });
  });

  group('QuickLogBottomSheet Auto-Calculation & Manual Override Tests', () {
    final workoutTemplate = Template(
      id: 't-workout',
      name: 'Workout',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '🏋️',
      colorSeed: 0xFF2196F3,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      numeric2Label: 'Reps',
      unit2Label: 'reps',
      numeric3Label: 'Volume',
      unit3Label: 'kg',
      displayFormat: '[Weight] [kg] • [Reps] [reps] • [Volume] [kg]',
      fieldsConfigJson: FormulaEvaluator.encodeFormulasToConfig(formulas: {
        3: 'num1 * num2',
      }),
      isPinnedToDashboard: false,
    );

    testWidgets('Entering num1 and num2 automatically calculates num3 formula', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: BlocProvider<LogsBloc>.value(
              value: fakeLogsBloc,
              child: QuickLogBottomSheet(template: workoutTemplate),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap numeric display to open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Active field is num1 (Weight). Enter '8', '0'
      await tester.tap(find.widgetWithText(InkWell, '8').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();

      // Switch to num2 (Reps) tab
      final repsTab = find.widgetWithText(ChoiceChip, 'Reps');
      await tester.tap(repsTab);
      await tester.pumpAndSettle();

      // Enter '1', '0'
      await tester.tap(find.widgetWithText(InkWell, '1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();

      // Now check Volume tab: It should show auto tag and calculated value 800!
      // 80 * 10 = 800
      expect(find.widgetWithText(ChoiceChip, 'Volume [fx] (800)'), findsOneWidget);

      // Tap Confirm
      final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Verify SaveLogRequested had numeric1 = 80, numeric2 = 10, numeric3 = 800
      expect(fakeLogsBloc.lastAddedEvent, isA<SaveLogRequested>());
      final event = fakeLogsBloc.lastAddedEvent as SaveLogRequested;
      expect(event.numeric1, 80.0);
      expect(event.numeric2, 10.0);
      expect(event.numeric3, 800.0);
    });

    testWidgets('User can manually override auto-calculated numeric field', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: BlocProvider<LogsBloc>.value(
              value: fakeLogsBloc,
              child: QuickLogBottomSheet(template: workoutTemplate),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap numeric display to open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Enter 80 for Weight
      await tester.tap(find.widgetWithText(InkWell, '8').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();

      // Switch to Reps and enter 10
      await tester.tap(find.widgetWithText(ChoiceChip, 'Reps'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();

      // Switch to Volume tab
      final volumeTab = find.widgetWithText(ChoiceChip, 'Volume [fx] (800)');
      await tester.tap(volumeTab);
      await tester.pumpAndSettle();

      // Type manual value on Volume: tap '9', '0', '0'
      await tester.tap(find.widgetWithText(InkWell, '9').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();

      // Tab should show manual override
      expect(find.widgetWithText(ChoiceChip, 'Volume [fx*] (900)'), findsOneWidget);

      // Confirm
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm'));
      await tester.pumpAndSettle();

      final event = fakeLogsBloc.lastAddedEvent as SaveLogRequested;
      expect(event.numeric1, 80.0);
      expect(event.numeric2, 10.0);
      expect(event.numeric3, 900.0); // manual override respected!
    });
  });

  group('EditLogBottomSheet Auto-Calculation Tests', () {
    final workoutTemplate = Template(
      id: 't-workout',
      name: 'Workout',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '🏋️',
      colorSeed: 0xFF2196F3,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      numeric2Label: 'Reps',
      unit2Label: 'reps',
      numeric3Label: 'Volume',
      unit3Label: 'kg',
      displayFormat: '[Weight] [kg] • [Reps] [reps] • [Volume] [kg]',
      fieldsConfigJson: FormulaEvaluator.encodeFormulasToConfig(formulas: {
        3: 'num1 * num2',
      }),
      isPinnedToDashboard: false,
    );

    final existingLog = Log(
      id: 'log-101',
      templateId: 't-workout',
      name: 'Squats',
      numeric1: 100.0,
      numeric2: 5.0,
      numeric3: 500.0,
      logTime: DateTime(2026, 10, 15, 10, 0),
      createdAt: DateTime(2026, 10, 15, 10, 0),
      updatedAt: DateTime(2026, 10, 15, 10, 0),
    );

    testWidgets('Editing num1 recalculates num3 live', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: BlocProvider<LogsBloc>.value(
              value: fakeLogsBloc,
              child: EditLogBottomSheet(
                log: existingLog,
                template: workoutTemplate,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial tabs with pre-populated values and formula tag
      expect(find.text('Weight (100)'), findsOneWidget);
      expect(find.text('Reps (5)'), findsOneWidget);
      expect(find.text('Volume [fx] (500)'), findsOneWidget);

      // Tap numeric display to open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Active field is Weight (100). Use keypad to change 100 -> 120
      // Backspace 3 times
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pumpAndSettle();

      // Enter '1', '2', '0'
      await tester.tap(find.widgetWithText(InkWell, '1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '2').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();

      // Volume should automatically recalculate to 120 * 5 = 600
      expect(find.text('Volume [fx] (600)'), findsOneWidget);

      // Switch to Volume tab to inspect display and formula badge
      await tester.tap(find.text('Volume [fx] (600)'));
      await tester.pumpAndSettle();

      expect(find.text('Auto: Weight * Reps'), findsOneWidget);
      expect(find.text('600'), findsOneWidget);

      // Tap Save Changes
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
      await tester.pumpAndSettle();

      expect(fakeLogsBloc.lastAddedEvent, isA<UpdateLogRequested>());
      final event = fakeLogsBloc.lastAddedEvent as UpdateLogRequested;
      expect(event.numeric1, 120.0);
      expect(event.numeric2, 5.0);
      expect(event.numeric3, 600.0);
    });
  });

  group('Historical Smart Functions (LAST, MAX, MIN, AVG, SUM)', () {
    test('FormulaEvaluator validates and evaluates LAST, MAX, MIN, AVG, SUM with 0 fallback on first log', () {
      const labels = {1: 'Odo', 2: 'Distance', 3: 'Fuel'};

      expect(
        FormulaEvaluator.validateFormula(
          formula: 'num1 - LAST(num1)',
          targetIndex: 2,
          availableIndices: [1, 3],
          fieldLabels: labels,
        ),
        isNull,
      );

      expect(
        FormulaEvaluator.validateFormula(
          formula: 'num3 / (num1 - LAST(num1))',
          targetIndex: 4,
          availableIndices: [1, 3],
          fieldLabels: {...labels, 4: 'Cost per km'},
        ),
        isNull,
      );

      expect(
        FormulaEvaluator.formatFormulaForDisplay('num1 - LAST(num1)', labels),
        'Odo - LAST(Odo)',
      );

      // No previous logs -> LAST/MAX/MIN/AVG/SUM all return 0
      expect(
        FormulaEvaluator.evaluate(
          formula: 'num1 - LAST(num1)',
          numericValues: {1: 1200.0},
          fieldLabels: labels,
          previousLogs: const [],
        ),
        1200.0,
      );
      expect(
        FormulaEvaluator.evaluate(
          formula: 'MAX(Odo) + MIN(Odo) + AVG(Odo) + SUM(Odo)',
          numericValues: const {},
          fieldLabels: labels,
          previousLogs: const [],
        ),
        0.0,
      );

      final t1 = DateTime(2026, 11, 20, 10, 0);
      final t2 = DateTime(2026, 11, 25, 10, 0);
      final prevLogs = [
        Log(
          id: 'l1',
          templateId: 'fuel',
          logTime: t1,
          numeric1: 1000.0,
          createdAt: t1,
          updatedAt: t1,
        ),
        Log(
          id: 'l2',
          templateId: 'fuel',
          logTime: t2,
          numeric1: 1400.0,
          createdAt: t2,
          updatedAt: t2,
        ),
      ];

      // odo - LAST(odo) = 1650 - 1400 = 250
      expect(
        FormulaEvaluator.evaluate(
          formula: 'num1 - LAST(num1)',
          numericValues: {1: 1650.0},
          fieldLabels: labels,
          previousLogs: prevLogs,
        ),
        250.0,
      );
      expect(
        FormulaEvaluator.evaluate(
          formula: 'MAX(num1)',
          numericValues: const {},
          fieldLabels: labels,
          previousLogs: prevLogs,
        ),
        1400.0,
      );
      expect(
        FormulaEvaluator.evaluate(
          formula: 'MIN(num1)',
          numericValues: const {},
          fieldLabels: labels,
          previousLogs: prevLogs,
        ),
        1000.0,
      );
      expect(
        FormulaEvaluator.evaluate(
          formula: 'AVG(num1)',
          numericValues: const {},
          fieldLabels: labels,
          previousLogs: prevLogs,
        ),
        1200.0,
      );
      expect(
        FormulaEvaluator.evaluate(
          formula: 'SUM(num1)',
          numericValues: const {},
          fieldLabels: labels,
          previousLogs: prevLogs,
        ),
        2400.0,
      );
    });

    test('FormulaEditorBottomSheet parses historical functions as single smart tokens', () {
      final tokens = FormulaEditorBottomSheet.parseFormulaStringToTokens(
        formula: 'num1 - LAST(num1)',
        fieldLabels: const {1: 'Odo', 2: 'Distance'},
      );
      expect(tokens.length, 3);
      expect(tokens[0].displayText, 'Odo');
      expect(tokens[1].displayText, '−');
      expect(tokens[2].displayText, 'LAST(Odo)');
      expect(tokens[2].rawText, 'LAST(num1)');
      expect(FormulaEditorBottomSheet.tokensToRawFormula(tokens), 'num1 - LAST(num1)');
    });

    test('CompactImportExportService evaluates odo - LAST(odo) chronologically on import', () {
      final fuelTemplate = Template(
        id: 'fuel-cat',
        name: 'Fuel',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Odo',
        numeric2Label: 'Distance',
        numeric3Label: 'Amount',
        numeric4Label: 'Cost per km',
        fieldsConfigJson: FormulaEvaluator.encodeEditableToConfig(
          editable: {1: true, 2: false, 3: true, 4: false},
          existingJson: FormulaEvaluator.encodeFormulasToConfig(
            formulas: {
              2: 'num1 - LAST(num1)',
              4: 'num3 / (num1 - LAST(num1))',
            },
          ),
        ),
      );

      // Import two logs in reverse chronological order (Nov 25 then Nov 20)
      const rawImport = '''
2026-11-25 10:00 | 1250 | 0 | 500 | 0 | Fuel
2026-11-20 10:00 | 1000 | 0 | 400 | 0 | Fuel
''';

      final result = CompactImportExportService.parseCompressedFormat(
        rawText: rawImport,
        template: fuelTemplate,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs.length, 2);

      // First staged (Nov 25): closest past is Nov 20 (odo=1000), so distance = 1250 - 1000 = 250, cost/km = 500 / 250 = 2.0
      final nov25 = result.stagedLogs[0];
      expect(nov25.numeric1, 1250.0);
      expect(nov25.numeric2, 250.0);
      expect(nov25.numeric4, 2.0);

      // Second staged (Nov 20): no prior logs, so LAST(odo) = 0, distance = 1000, cost/km = 400 / 1000 = 0.4
      final nov20 = result.stagedLogs[1];
      expect(nov20.numeric1, 1000.0);
      expect(nov20.numeric2, 1000.0);
      expect(nov20.numeric4, 0.4);
    });
  });
}

