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
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/display_format_helper.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  final List<TemplatesEvent> events = [];
  FakeTemplatesBloc(this.state);
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
  @override
  void add(TemplatesEvent event) {
    events.add(event);
  }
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

    test('TemplatesBloc handles SaveDefaultPresetsRequested by persisting multiple templates and their starter tags', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final bloc = TemplatesBloc(database: db);

      final financePreset = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Finance');
      final weightPreset = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Weight');

      bloc.add(SaveDefaultPresetsRequested([financePreset, weightPreset]));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<TemplatesState>().having((s) => s.status, 'status', TemplatesStatus.loading),
          isA<TemplatesState>()
              .having((s) => s.status, 'status', TemplatesStatus.success)
              .having((s) => s.templates.length, 'templates.length', 2),
        ]),
      );

      final savedTemplates = await db.select(db.templates).get();
      expect(savedTemplates.map((t) => t.name), containsAll(['Finance', 'Weight']));

      final savedTags = await db.select(db.tags).get();
      expect(savedTags.any((t) => t.name == 'Food'), isTrue);
      expect(savedTags.any((t) => t.name == 'Morning'), isTrue);

      await bloc.close();
      await db.close();
    });

    test('DefaultTemplatePreset contains official starter presets: Nutrition, Weight, Workout, Gym, Runs, Finance, Gaming, Fuel, Dairy', () {
      final presets = DefaultTemplatePreset.presets;
      final names = presets.map((p) => p.name).toList();

      expect(names, containsAll(['Nutrition', 'Weight', 'Workout', 'Gym', 'Runs', 'Finance', 'Gaming', 'Fuel', 'Dairy']));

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
        '[Calories][kcal] • [Protein][g] Protein • [Carbs][g] Carbs • [Fats][g] Fats • [Fibre][g] Fibre',
      );

      final fuel = presets.firstWhere((p) => p.name == 'Fuel');
      expect(fuel.icon, '⛽');
      expect(fuel.numeric1Label, 'Distance');
      expect(fuel.unit1Label, 'km');
      expect(fuel.numeric2Label, 'Fuel');
      expect(fuel.unit2Label, 'L');
      expect(fuel.numeric3Label, 'kmpl');
      expect(fuel.unit3Label, 'km/L');
      expect(fuel.numeric4Label, 'Amount paid');
      expect(fuel.unit4Label, '₹');
      expect(fuel.numeric5Label, 'Cost per litre');
      expect(fuel.unit5Label, '₹/L');
      expect(fuel.numeric6Label, 'Cost per kilometre');
      expect(fuel.unit6Label, '₹/km');
      expect(fuel.displayFormat, '[kmpl][km/L] • [Cost per kilometre][₹/km]');

      final runs = presets.firstWhere((p) => p.name == 'Runs');
      expect(runs.icon, '🏃');
      expect(runs.numeric1Label, 'Distance');
      expect(runs.unit1Label, 'km');
      expect(runs.numeric2Label, 'Duration');
      expect(runs.unit2Label, 'min');
      expect(runs.numeric3Label, 'Pace');
      expect(runs.unit3Label, 'min/km');
    });

    test('Finance display format evaluates to rupee symbol [space] numeric', () {
      final finance = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Finance');
      expect(finance.displayFormat, '[₹] [Amount]');

      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: finance.displayFormat!,
        numericValues: ['250'],
        numericLabels: [finance.numeric1Label],
        unitLabels: [finance.unit1Label],
      );
      expect(evaluated, '₹ 250');
    });

    test('Nutrition display format evaluates correctly to xkcal • yg Protein • Zg Carbs ...', () {
      final nutrition = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Nutrition');
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: nutrition.displayFormat!,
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
      expect(evaluated, '2100kcal • 150g Protein • 200g Carbs • 65g Fats • 30g Fibre');
    });

    test('Fuel displays kmpl and Cost per kilometre correctly', () {
      final fuel = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Fuel');
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: fuel.displayFormat!,
        numericValues: ['350', '20', '17.5', '2000', '100', '5.71'],
        numericLabels: [
          fuel.numeric1Label,
          fuel.numeric2Label,
          fuel.numeric3Label,
          fuel.numeric4Label,
          fuel.numeric5Label,
          fuel.numeric6Label,
        ],
        unitLabels: [
          fuel.unit1Label,
          fuel.unit2Label,
          fuel.unit3Label,
          fuel.unit4Label,
          fuel.unit5Label,
          fuel.unit6Label,
        ],
      );
      expect(evaluated, '17.5km/L • 5.71₹/km');
    });

    test('Fuel kmpl formula auto-calculates from distance and fuel', () {
      final fuel = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Fuel');
      final formulas = FormulaEvaluator.parseFormulasFromConfig(fuel.fieldsConfigJson);
      final formula = formulas[3]!;
      expect(formula, 'num1 / num2');

      final kmpl = FormulaEvaluator.evaluate(
        formula: formula,
        numericValues: {1: 350.0, 2: 20.0},
        fieldLabels: {1: 'Distance', 2: 'Fuel', 3: 'kmpl'},
      );
      expect(kmpl, 17.5);
    });

    test('Runs Pace format displays correctly', () {
      final runs = DefaultTemplatePreset.presets.firstWhere((p) => p.name == 'Runs');
      final evaluated = DisplayFormatHelper.evaluateFormat(
        format: runs.displayFormat!,
        numericValues: ['10', '50', '5.0', '145', '165'],
        numericLabels: [
          runs.numeric1Label,
          runs.numeric2Label,
          runs.numeric3Label,
          runs.numeric4Label,
          runs.numeric5Label,
        ],
        unitLabels: [
          runs.unit1Label,
          runs.unit2Label,
          runs.unit3Label,
          runs.unit4Label,
          runs.unit5Label,
        ],
      );
      expect(evaluated, '10km • 50min • 5.0min/km • Avg 145bpm • Max 165bpm');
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
      expect(find.byKey(const Key('starter_category_card_fuel')), findsOneWidget);
      expect(find.byKey(const Key('starter_category_card_runs')), findsOneWidget);

      // Create Custom Category button exists
      expect(find.byKey(const Key('create_custom_category_button')), findsOneWidget);
    });

    testWidgets('Tapping Add on starter categories multiple selects, updates button to Added with checkmark, and shows bottom Add button', (tester) async {
      tester.view.physicalSize = const Size(800, 1500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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

      // Initially no bottom add button is shown
      expect(find.byKey(const Key('add_selected_categories_button')), findsNothing);

      // Tap Add button on Finance card
      await tester.tap(find.byKey(const Key('add_preset_button_finance')));
      await tester.pumpAndSettle();

      // Finance button now says "Added" and has check icon
      expect(find.text('Added'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);

      // Bottom button appears with "Add Category"
      expect(find.byKey(const Key('add_selected_categories_button')), findsOneWidget);
      expect(find.text('Add Category'), findsOneWidget);

      // Tap Add button on Weight card to multiple select
      await tester.tap(find.byKey(const Key('add_preset_button_weight')));
      await tester.pumpAndSettle();

      // Both Finance and Weight are selected ("Added")
      expect(find.text('Added'), findsNWidgets(2));
      expect(find.text('Add Categories (2)'), findsOneWidget);

      // Tap bottom Add button to actually add them
      await tester.tap(find.byKey(const Key('add_selected_categories_button')));
      await tester.pumpAndSettle();

      // Verify SaveDefaultPresetsRequested was dispatched with both presets
      expect(templatesBloc.events, isNotEmpty);
      final saveEvent = templatesBloc.events.whereType<SaveDefaultPresetsRequested>().first;
      expect(saveEvent.presets.map((p) => p.name).toList(), containsAll(['Finance', 'Weight']));
    });

    testWidgets('Tapping card body opens TemplateDetailScreen in read-only preview mode without edit or log entry buttons', (tester) async {
      tester.view.physicalSize = const Size(800, 1500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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

      // Tap the Finance starter category card itself (outside the Add button)
      await tester.tap(find.byKey(const Key('starter_category_card_finance')));
      await tester.pumpAndSettle();

      // TemplateDetailScreen is opened for preview
      expect(find.byType(TemplateDetailScreen), findsOneWidget);
      expect(find.text('Finance'), findsWidgets);
      expect(find.text('Amount'), findsWidgets);
      expect(find.text('₹'), findsWidgets);

      // Default tags are displayed in preview
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Groceries'), findsOneWidget);

      // Edit Category icon in AppBar is NOT present (user cannot edit default categories)
      expect(find.byTooltip('Edit Category'), findsNothing);

      // Log Entry button is NOT present in preview mode
      expect(find.text('Log Entry'), findsNothing);

      // Add Tag button is NOT present in preview mode
      expect(find.text('Add Tag'), findsNothing);
    });

    testWidgets('Tapping Added button on a card toggles it off and unselects it', (tester) async {
      tester.view.physicalSize = const Size(800, 1500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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

      // Tap Add on Finance
      await tester.tap(find.byKey(const Key('add_preset_button_finance')));
      await tester.pumpAndSettle();
      expect(find.text('Added'), findsOneWidget);
      expect(find.byKey(const Key('add_selected_categories_button')), findsOneWidget);

      // Tap Added on Finance to toggle off
      await tester.tap(find.byKey(const Key('add_preset_button_finance')));
      await tester.pumpAndSettle();
      expect(find.text('Added'), findsNothing);
      expect(find.byKey(const Key('add_selected_categories_button')), findsNothing);
    });

    testWidgets('CreateTemplateScreen allows tapping starter preset chips to switch schema anytime', (tester) async {
      tester.view.physicalSize = const Size(1400, 2500);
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
      expect(find.text('Configured Fields'), findsOneWidget);

      // Tap Runs preset chip
      await tester.tap(find.byKey(const Key('preset_chip_runs')));
      await tester.pumpAndSettle();

      final nameFieldRuns = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Category Name (e.g. Weight)'),
      );
      expect(nameFieldRuns.controller?.text, 'Runs');
      expect(find.text('Configured Fields'), findsOneWidget);

      // Tap Nutrition preset chip
      await tester.tap(find.byKey(const Key('preset_chip_nutrition')));
      await tester.pumpAndSettle();

      final nameFieldNutrition = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Category Name (e.g. Weight)'),
      );
      expect(nameFieldNutrition.controller?.text, 'Nutrition');
      expect(find.text('Calories'), findsWidgets);
      expect(find.text('Protein'), findsWidgets);
      expect(find.text('Carbs'), findsWidgets);
      expect(find.text('Fats'), findsWidgets);
      expect(find.text('Fibre'), findsWidgets);

      // Tap Fuel preset chip
      await tester.tap(find.byKey(const Key('preset_chip_fuel')));
      await tester.pumpAndSettle();

      final nameFieldFuel = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Category Name (e.g. Weight)'),
      );
      expect(nameFieldFuel.controller?.text, 'Fuel');
      expect(find.text('Distance'), findsWidgets);
      expect(find.text('Fuel'), findsWidgets);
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
      expect(find.text('Name already exists'), findsOneWidget);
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

    testWidgets('Add category options bottom sheet scrolls and does not overflow on small viewports', (tester) async {
      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final existingTemplate = Template(
        id: 't-1',
        name: 'Existing Category',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(
        status: TemplatesStatus.success,
        templates: [existingTemplate],
      ));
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

      // Tap + button in AppBar
      await tester.tap(find.byKey(const Key('add_category_button')));
      await tester.pumpAndSettle();

      // Bottom sheet is shown without overflow
      expect(find.text('Add Category'), findsOneWidget);
      expect(find.text('Choose a starter category or build a custom one:'), findsOneWidget);
      expect(find.text('Nutrition'), findsOneWidget);
      expect(find.text('Custom Category'), findsOneWidget);

      // Custom Category is positioned at the top (before starter categories)
      final customCategoryY = tester.getTopLeft(find.text('Custom Category')).dy;
      final nutritionY = tester.getTopLeft(find.text('Nutrition')).dy;
      expect(customCategoryY, lessThan(nutritionY));
    });
  });
}
