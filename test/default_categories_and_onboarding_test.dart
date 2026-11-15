import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/default_templates.dart';
import 'package:universal_ledger/services/category_order_service.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/screens/templates/import_logs_modal.dart';
import 'package:universal_ledger/screens/templates/templates_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/display_format_helper.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  FakeTemplatesBloc(this.state);
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
  @override
  void add(TemplatesEvent event) {}
  @override
  Future<void> close() async {}
}

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;
  FakeLogsBloc(this.state);
  @override
  Stream<LogsState> get stream => const Stream.empty();
  @override
  void add(LogsEvent event) {}
  @override
  Future<void> close() async {}
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state;
  FakeTagsBloc(this.state);
  @override
  Stream<TagsState> get stream => const Stream.empty();
  @override
  void add(TagsEvent event) {}
  @override
  Future<void> close() async {}
}

void main() {
  setUp(() {
    CategoryOrderService.setOrderForTest([]);
  });

  group('Default Categories & Onboarding Tests', () {
    test('New database does NOT auto-seed Weight; starts with 0 categories for new user', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final templates = await db.select(db.templates).get();
      expect(templates, isEmpty);
      await db.close();
    });

    test('DefaultTemplatePreset contains official starter presets: Finance, Weight, Nutrition, Mileage, Runs', () {
      final presets = DefaultTemplatePreset.presets;
      final names = presets.map((p) => p.name).toList();

      expect(names, containsAll(['Finance', 'Weight', 'Nutrition', 'Mileage', 'Runs']));

      final finance = presets.firstWhere((p) => p.name == 'Finance');
      expect(finance.icon, '💰');
      expect(finance.numeric1Label, 'Amount');
      expect(finance.unit1Label, '₹');
      expect(finance.displayFormat, '[₹] [Amount]');
      expect(finance.defaultTags.map((t) => t.name), contains('Food'));

      final weight = presets.firstWhere((p) => p.name == 'Weight');
      expect(weight.icon, '⚖️');
      expect(weight.numeric1Label, 'Weight');
      expect(weight.unit1Label, 'kg');
      expect(weight.numeric2Label, isNull);
      expect(weight.unit2Label, isNull);
      expect(weight.displayFormat, '[Weight] [kg]');

      final nutrition = presets.firstWhere((p) => p.name == 'Nutrition');
      expect(nutrition.icon, '🥗');
      expect(nutrition.numeric1Label, 'Calories');
      expect(nutrition.unit1Label, 'kcal');
      expect(nutrition.numeric2Label, 'Protein');
      expect(nutrition.unit2Label, 'g');
      expect(nutrition.numeric3Label, 'Carbs');
      expect(nutrition.unit3Label, 'g');
      expect(nutrition.numeric4Label, 'Fats');
      expect(nutrition.unit4Label, 'g');
      expect(nutrition.numeric5Label, 'Fibre');
      expect(nutrition.unit5Label, 'g');
      expect(
        nutrition.displayFormat,
        '[Calories][kcal] . [Protein][g] Protein . [Carbs][g] Carbs . [Fats][g] Fats . [Fibre][g] Fibre',
      );

      final mileage = presets.firstWhere((p) => p.name == 'Mileage');
      expect(mileage.icon, '🚗');
      expect(mileage.numeric1Label, 'Distance');
      expect(mileage.unit1Label, 'km');
      expect(mileage.numeric2Label, 'Fuel');
      expect(mileage.unit2Label, 'L');
      expect(mileage.numeric3Label, 'kmpl');
      expect(mileage.unit3Label, 'kmpl');
      expect(mileage.formulas?[3], 'num1 / num2');

      final runs = presets.firstWhere((p) => p.name == 'Runs');
      expect(runs.icon, '🏃');
      expect(runs.numeric1Label, 'Distance');
      expect(runs.unit1Label, 'km');
      expect(runs.numeric2Label, 'Duration');
      expect(runs.unit2Label, 'min');
      expect(runs.numeric3Label, 'Pace');
      expect(runs.unit3Label, 'min/km');
      expect(runs.formulas?[3], 'num2 / num1');
    });

    test('Finance display format evaluates to rupee symbol [space] numeric', () {
      final finance = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Finance');
      expect(finance.displayFormat, '[₹] [Amount]');

      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: finance.displayFormat,
        numericValues: ['250'],
        numericLabels: [finance.numeric1Label],
        unitLabels: [finance.unit1Label],
      );
      expect(evaluated, '₹ 250');
    });

    test('Nutrition display format evaluates correctly to xkcal . yg Protein . Zg Carbs ...', () {
      final nutrition = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Nutrition');
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: nutrition.displayFormat,
        numericValues: ['2100', '150', '200', '65', '30'],
        numericLabels: [
          nutrition.numeric1Label,
          nutrition.numeric2Label,
          nutrition.numeric3Label,
          nutrition.numeric4Label,
          nutrition.numeric5Label,
        ],
        unitLabels: [
          nutrition.unit1Label,
          nutrition.unit2Label,
          nutrition.unit3Label,
          nutrition.unit4Label,
          nutrition.unit5Label,
        ],
      );
      expect(evaluated, '2100kcal . 150g Protein . 200g Carbs . 65g Fats . 30g Fibre');
    });

    test('Mileage displays Distance, Fuel, and kmpl correctly', () {
      final mileage = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Mileage');
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: mileage.displayFormat,
        numericValues: ['350', '20', '17.5'],
        numericLabels: [
          mileage.numeric1Label,
          mileage.numeric2Label,
          mileage.numeric3Label,
        ],
        unitLabels: [
          mileage.unit1Label,
          mileage.unit2Label,
          mileage.unit3Label,
        ],
      );
      expect(evaluated, '350 km • 20 L • 17.5 kmpl');
    });

    test('Mileage kmpl formula auto-calculates from distance and fuel', () {
      final mileage = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Mileage');
      final formula = mileage.formulas![3]!;
      expect(formula, 'num1 / num2');

      final kmpl = FormulaEvaluator.evaluate(
        formula: formula,
        numericValues: {1: 350.0, 2: 20.0},
        fieldLabels: {1: 'Distance', 2: 'Fuel', 3: 'kmpl'},
      );
      expect(kmpl, 17.5);
    });

    test('Runs Pace formula auto-calculates from duration and distance', () {
      final runs = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Runs');
      final formula = runs.formulas![3]!;
      expect(formula, 'num2 / num1');

      final pace = FormulaEvaluator.evaluate(
        formula: formula,
        numericValues: {1: 10.0, 2: 50.0},
        fieldLabels: {1: 'Distance', 2: 'Duration', 3: 'Pace'},
      );
      expect(pace, 5.0);
    });

    testWidgets('TemplatesScreen empty state displays onboarding text and starter category cards', (tester) async {
      final templatesBloc = FakeTemplatesBloc(const TemplatesState(status: TemplatesStatus.success, templates: []));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: const TemplatesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Onboarding text shown
      expect(find.text('Select Default Categories'), findsOneWidget);
      expect(find.text('Starter Categories'), findsOneWidget);
      expect(find.text('Choose from our starter categories below or create a custom one to begin tracking.'), findsOneWidget);

      // Starter preset cards exist
      expect(find.byKey(const Key('starter_category_card_finance')), findsOneWidget);
      expect(find.byKey(const Key('starter_category_card_weight')), findsOneWidget);
      expect(find.byKey(const Key('starter_category_card_nutrition')), findsOneWidget);
      expect(find.byKey(const Key('starter_category_card_mileage')), findsOneWidget);
      expect(find.byKey(const Key('starter_category_card_runs')), findsOneWidget);

      // Create Custom Category button exists
      expect(find.byKey(const Key('create_custom_category_button')), findsOneWidget);
    });

    testWidgets('Tapping Add on Finance starter card opens CreateTemplateScreen prefilled with Finance preset', (tester) async {
      final templatesBloc = FakeTemplatesBloc(const TemplatesState(status: TemplatesStatus.success, templates: []));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: const TemplatesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Add button on Finance card
      await tester.tap(find.byKey(const Key('add_preset_button_finance')));
      await tester.pumpAndSettle();

      // CreateTemplateScreen is shown
      expect(find.byType(CreateTemplateScreen), findsOneWidget);

      // Prefilled fields
      final nameField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Category Name (e.g. Weight)'),
      );
      expect(nameField.controller?.text, 'Finance');

      // Pre-filled tags
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Groceries'), findsOneWidget);
    });

    testWidgets('CreateTemplateScreen allows tapping starter preset chips to switch schema anytime', (tester) async {
      tester.view.physicalSize = const Size(800, 2500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final templatesBloc = FakeTemplatesBloc(const TemplatesState(status: TemplatesStatus.success, templates: []));
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: const CreateTemplateScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default category chips row exists
      expect(find.byKey(const Key('starter_presets_section')), findsOneWidget);
      expect(find.byKey(const Key('preset_chip_weight')), findsOneWidget);
      expect(find.byKey(const Key('preset_chip_runs')), findsOneWidget);

      // Tap Weight preset chip
      await tester.tap(find.byKey(const Key('preset_chip_weight')));
      await tester.pumpAndSettle();

      final nameField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Category Name (e.g. Weight)'),
      );
      expect(nameField.controller?.text, 'Weight');
      expect(find.text('Morning'), findsOneWidget);

      // Tap Runs preset chip
      await tester.tap(find.byKey(const Key('preset_chip_runs')));
      await tester.pumpAndSettle();

      final nameFieldRuns = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Category Name (e.g. Weight)'),
      );
      expect(nameFieldRuns.controller?.text, 'Runs');
      expect(find.text('Easy Run'), findsOneWidget);

      // Tap Nutrition preset chip
      await tester.tap(find.byKey(const Key('preset_chip_nutrition')));
      await tester.pumpAndSettle();

      final nameFieldNutrition = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Category Name (e.g. Weight)'),
      );
      expect(nameFieldNutrition.controller?.text, 'Nutrition');
      expect(find.text('Calories'), findsOneWidget);
      expect(find.text('Protein'), findsOneWidget);
      expect(find.text('Carbs'), findsOneWidget);
      expect(find.text('Fats'), findsOneWidget);
      expect(find.text('Fibre'), findsOneWidget);

      // Tap Mileage preset chip
      await tester.tap(find.byKey(const Key('preset_chip_mileage')));
      await tester.pumpAndSettle();

      final nameFieldMileage = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Category Name (e.g. Weight)'),
      );
      expect(nameFieldMileage.controller?.text, 'Mileage');
      expect(find.text('Distance'), findsOneWidget);
      expect(find.text('Fuel'), findsOneWidget);
      expect(find.text('kmpl'), findsWidgets);
    });

    testWidgets('Duplicate category name validation triggers when attempting to add an existing default category', (tester) async {
      final existingFinance = Template(
        id: 't-fin',
        name: 'Finance',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(
        status: TemplatesStatus.success,
        templates: [existingFinance],
      ));
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: const CreateTemplateScreen(
              initialPreset: DefaultTemplatePreset(
                id: 'finance',
                name: 'Finance',
                icon: '💰',
                colorSeed: 0xFF2E7D32,
                description: 'Expenses',
                numeric1Label: 'Amount',
                unit1Label: '₹',
                displayFormat: '[₹] [Amount]',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Save button without changing name
      final saveBtn = find.widgetWithText(ElevatedButton, 'Save Category');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Validation error shown
      expect(find.text('A category named "Finance" already exists.'), findsOneWidget);
    });

    testWidgets('Cashew DB import tab appears exclusively for Finance and is hidden for other categories', (tester) async {
      final financeTemplate = Template(
        id: 't-fin',
        name: 'Finance',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final weightTemplate = Template(
        id: 't-wt',
        name: 'Weight',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(const TagsState());

      // Test with Finance: Cashew DB tab is present
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: ImportLogsModal(template: financeTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(Tab, 'Cashew DB'), findsOneWidget);

      // Test with Weight: Cashew DB tab is absent
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: ImportLogsModal(template: weightTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(Tab, 'Cashew DB'), findsNothing);
    });
  });
}
