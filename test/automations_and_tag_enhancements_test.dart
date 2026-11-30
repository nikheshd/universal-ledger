import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide Column, isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/automation_rule.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/services/import/category_import_prompt_helper.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';
import 'package:universal_ledger/widgets/icon_picker_modal.dart';
import 'package:universal_ledger/widgets/tag_box.dart';
import 'package:universal_ledger/screens/templates/templates_screen.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/services/category_order_service.dart';

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final AppDatabase database;
  LogsEvent? lastAddedEvent;
  final List<LogsEvent> eventsDispatched = [];

  FakeLogsBloc(this.database);

  @override
  final LogsState state = const LogsState();
  @override
  Stream<LogsState> get stream => const Stream.empty();

  @override
  void add(LogsEvent event) {
    lastAddedEvent = event;
    eventsDispatched.add(event);
  }
}

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  FakeTemplatesBloc(this.state);
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state;
  FakeTagsBloc(this.state);
  @override
  Stream<TagsState> get stream => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FormulaEvaluator Automations, Allowed Categories & Tag Descriptions', () {
    test('Automations serialization and deserialization works seamlessly', () {
      final rule1 = const AutomationRule(
        id: 'rule_1',
        name: 'Auto Tax Log',
        targetTemplateId: 'finance',
        tags: ['Tax', 'Auto'],
        numericFormulas: {1: 'p1 * 0.15', 2: '5.0'},
        note: 'Auto calculated tax',
        isEnabled: true,
      );

      final jsonStr = FormulaEvaluator.encodeAutomationsToConfig(automations: [rule1]);
      expect(jsonStr, isNotNull);

      final decoded = FormulaEvaluator.parseAutomationsFromConfig(jsonStr);
      expect(decoded.length, 1);
      expect(decoded.first.id, 'rule_1');
      expect(decoded.first.name, 'Auto Tax Log');
      expect(decoded.first.targetTemplateId, 'finance');
      expect(decoded.first.tags, ['Tax', 'Auto']);
      expect(decoded.first.numericFormulas[1], 'p1 * 0.15');
      expect(decoded.first.numericFormulas[2], '5.0');
      expect(decoded.first.note, 'Auto calculated tax');
      expect(decoded.first.isEnabled, isTrue);
    });

    test('Allowed child categories serialization works (unrestricted vs restricted)', () {
      // Unrestricted (null)
      final jsonNull = FormulaEvaluator.encodeAllowedChildCategoriesToConfig(allowedCategoryIds: null);
      expect(FormulaEvaluator.parseAllowedChildCategoriesFromConfig(jsonNull), isNull);

      // Restricted list
      final jsonRestricted = FormulaEvaluator.encodeAllowedChildCategoriesToConfig(
        allowedCategoryIds: ['cat_a', 'cat_b'],
      );
      final decoded = FormulaEvaluator.parseAllowedChildCategoriesFromConfig(jsonRestricted);
      expect(decoded, ['cat_a', 'cat_b']);
    });

    test('Tag descriptions (1..5) serialization works', () {
      final descriptions = {
        1: 'Meal type (breakfast, lunch, etc.)',
        2: 'Major nutrition (protein meal, etc.)',
      };
      final jsonStr = FormulaEvaluator.encodeTagDescriptionsToConfig(tagDescriptions: descriptions);
      final decoded = FormulaEvaluator.parseTagDescriptionsFromConfig(jsonStr);
      expect(decoded[1], 'Meal type (breakfast, lunch, etc.)');
      expect(decoded[2], 'Major nutrition (protein meal, etc.)');
      expect(decoded[3], isNull);
    });

    test('Evaluates child formula derived from parent identifiers (p1, parent1, [Weight])', () {
      final parentValues = <int, double?>{
        1: 100.0,
        2: 20.0,
      };
      final parentLabels = <int, String>{
        1: 'Weight',
        2: 'Reps',
      };

      // p1 * 0.5
      expect(
        FormulaEvaluator.evaluate(
          formula: 'p1 * 0.5',
          numericValues: parentValues,
          fieldLabels: parentLabels,
        ),
        50.0,
      );

      // parent1 + parent2
      expect(
        FormulaEvaluator.evaluate(
          formula: 'parent1 + parent2',
          numericValues: parentValues,
          fieldLabels: parentLabels,
        ),
        120.0,
      );

      // [Weight] / 4
      expect(
        FormulaEvaluator.evaluate(
          formula: '[Weight] / 4',
          numericValues: parentValues,
          fieldLabels: parentLabels,
        ),
        25.0,
      );
    });

    test('Validates child formula with parent identifiers without error', () {
      final parentLabels = {1: 'Weight', 2: 'Reps'};
      final err = FormulaEvaluator.validateFormula(
        formula: 'p1 * 0.15 + p2',
        fieldLabels: parentLabels,
      );
      expect(err, isNull);
    });
  });

  group('CategoryImportPromptHelper Tag Slot Guidelines', () {
    test('Includes tag slot guidelines in prompt when defined in category config', () {
      final fieldsConfig = FormulaEvaluator.encodeTagDescriptionsToConfig(
        tagDescriptions: {
          1: 'Meal type (breakfast, lunch, etc.)',
          2: 'Major nutrition (protein, carb, etc.)',
        },
      );

      final template = Template(
        id: 'diet',
        name: 'Diet',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        icon: '🥗',
        numeric1Label: 'Calories',
        fieldsConfigJson: fieldsConfig,
      );

      final prompt = CategoryImportPromptHelper.generatePrompt(
        template: template,
        categoryTags: [
          const Tag(id: 't1', templateId: 'diet', name: 'Breakfast', icon: '🍳'),
        ],
      );

      expect(prompt, contains('### Tag Slot Guidelines:'));
      expect(prompt, contains('- Tag 1: Meal type (breakfast, lunch, etc.)'));
      expect(prompt, contains('- Tag 2: Major nutrition (protein, carb, etc.)'));

      // Multi-category prompt
      final multiPrompt = CategoryImportPromptHelper.generateMultiCategoryPrompt(
        templates: [template],
      );
      expect(multiPrompt, contains('- **Tag Slot Guidelines**:'));
      expect(multiPrompt, contains('- Tag 1: Meal type (breakfast, lunch, etc.)'));
      expect(multiPrompt, contains('8. **Tag Slot Guidelines**'));
    });
  });

  group('Database Child Log Filtering & Detachment Helpers', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('getDisallowedChildLogs returns only child logs whose category is not allowed', () async {
      // Create templates
      await db.into(db.templates).insert(
        const TemplatesCompanion(
          id: Value('parent_cat'),
          name: Value('Parent Cat'),
          templateType: Value('standard'),
          allowsSelfGrouping: Value(false),
          isPinnedToDashboard: Value(false),
        ),
      );
      await db.into(db.templates).insert(
        const TemplatesCompanion(
          id: Value('allowed_cat'),
          name: Value('Allowed Cat'),
          templateType: Value('standard'),
          allowsSelfGrouping: Value(false),
          isPinnedToDashboard: Value(false),
        ),
      );
      await db.into(db.templates).insert(
        const TemplatesCompanion(
          id: Value('disallowed_cat'),
          name: Value('Disallowed Cat'),
          templateType: Value('standard'),
          allowsSelfGrouping: Value(false),
          isPinnedToDashboard: Value(false),
        ),
      );

      // Create parent log
      await db.into(db.logs).insert(
        LogsCompanion(
          id: const Value('parent_1'),
          templateId: const Value('parent_cat'),
          logTime: Value(DateTime.now()),
        ),
      );

      // Create allowed child log
      await db.into(db.logs).insert(
        LogsCompanion(
          id: const Value('child_allowed'),
          templateId: const Value('allowed_cat'),
          logTime: Value(DateTime.now()),
          parentLogId: const Value('parent_1'),
        ),
      );
      await db.into(db.logRelations).insert(
        const LogRelationsCompanion(
          parentLogId: Value('parent_1'),
          childLogId: Value('child_allowed'),
        ),
      );

      // Create disallowed child log
      await db.into(db.logs).insert(
        LogsCompanion(
          id: const Value('child_disallowed'),
          templateId: const Value('disallowed_cat'),
          logTime: Value(DateTime.now()),
          parentLogId: const Value('parent_1'),
        ),
      );
      await db.into(db.logRelations).insert(
        const LogRelationsCompanion(
          parentLogId: Value('parent_1'),
          childLogId: Value('child_disallowed'),
        ),
      );

      // Check disallowed
      final disallowed = await db.getDisallowedChildLogs('parent_cat', ['allowed_cat']);
      expect(disallowed.length, 1);
      expect(disallowed.first.id, 'child_disallowed');
    });

    test('detachSpecificChildLogs detaches logs safely to standalone entries without data loss', () async {
      await db.into(db.templates).insert(
        const TemplatesCompanion(
          id: Value('parent_cat'),
          name: Value('Parent Cat'),
          templateType: Value('standard'),
          allowsSelfGrouping: Value(false),
          isPinnedToDashboard: Value(false),
        ),
      );
      await db.into(db.templates).insert(
        const TemplatesCompanion(
          id: Value('child_cat'),
          name: Value('Child Cat'),
          templateType: Value('standard'),
          allowsSelfGrouping: Value(false),
          isPinnedToDashboard: Value(false),
        ),
      );

      await db.into(db.logs).insert(
        LogsCompanion(
          id: const Value('p1'),
          templateId: const Value('parent_cat'),
          logTime: Value(DateTime.now()),
        ),
      );
      await db.into(db.logs).insert(
        LogsCompanion(
          id: const Value('c1'),
          templateId: const Value('child_cat'),
          logTime: Value(DateTime.now()),
          parentLogId: const Value('p1'),
          numeric1: const Value(42.0),
        ),
      );
      await db.into(db.logRelations).insert(
        const LogRelationsCompanion(
          parentLogId: Value('p1'),
          childLogId: Value('c1'),
        ),
      );

      // Detach c1
      await db.detachSpecificChildLogs(['c1']);

      // c1 should still exist in db, but parentLogId is null
      final updatedChild = await (db.select(db.logs)..where((l) => l.id.equals('c1'))).getSingle();
      expect(updatedChild.parentLogId, isNull);
      expect(updatedChild.numeric1, 42.0);

      // logRelations row for c1 should be gone
      final relations = await (db.select(db.logRelations)..where((r) => r.childLogId.equals('c1'))).get();
      expect(relations, isEmpty);
    });
  });

  group('TagBox & UniformTagGrid UI Tests', () {
    testWidgets('TagBox renders uniform height, icon, and text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: TagBox(
              name: 'High Protein',
              icon: '🥩',
              isSelected: true,
            ),
          ),
        ),
      );

      expect(find.text('🥩'), findsOneWidget);
      expect(find.text('High Protein'), findsOneWidget);
    });

    testWidgets('UniformTagGrid renders child TagBoxes with equal widths', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SizedBox(
              width: 400,
              child: UniformTagGrid(
                minItemWidth: 100,
                itemHeight: 36,
                spacing: 8,
                children: [
                  TagBox(name: 'Short'),
                  TagBox(name: 'Very Long Tag Name Here'),
                  TagBox(name: 'Medium Tag'),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Short'), findsOneWidget);
      expect(find.text('Very Long Tag Name Here'), findsOneWidget);
      expect(find.text('Medium Tag'), findsOneWidget);

      final boxes = tester.widgetList<SizedBox>(find.byType(SizedBox));
      final itemBoxes = boxes.where((b) => b.height == 36.0 && b.width != null && b.width! > 0).toList();
      expect(itemBoxes.isNotEmpty, isTrue);
      final firstWidth = itemBoxes.first.width;
      for (final b in itemBoxes) {
        expect(b.width, closeTo(firstWidth!, 0.1));
      }
    });
  });

  group('IconPickerModal Enhancements', () {
    testWidgets('Live keyword search filters emoji catalog correctly', (tester) async {
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => IconPickerModal.show(
                  ctx,
                  initialIcon: '📁',
                  onSelected: (i) => selected = i,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Enter search query
      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'pizza');
      await tester.pumpAndSettle();

      expect(find.text('🍕'), findsOneWidget);
      await tester.tap(find.text('🍕'));
      await tester.pumpAndSettle();

      expect(selected, '🍕');
    });

    testWidgets('+ Add emoji action allows direct keyboard emoji input and auto-selects', (tester) async {
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => IconPickerModal.show(
                  ctx,
                  initialIcon: '📁',
                  onSelected: (i) => selected = i,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Tap "+ Add emoji"
      await tester.tap(find.text('+ Add emoji'));
      await tester.pumpAndSettle();

      // Enter emoji in the dialog
      final emojiInput = find.byType(TextField).last;
      await tester.enterText(emojiInput, '🚀');
      await tester.pumpAndSettle();

      expect(selected, '🚀');
    });
  });

  group('Automations End-to-End Log Creation', () {
    late AppDatabase db;
    late FakeLogsBloc fakeLogsBloc;
    late TemplatesBloc templatesBloc;
    late TagsBloc tagsBloc;
    late PreferencesBloc preferencesBloc;
    late Template orderTemplate;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      fakeLogsBloc = FakeLogsBloc(db);
      templatesBloc = TemplatesBloc(database: db);
      tagsBloc = TagsBloc(database: db);
      preferencesBloc = PreferencesBloc();

      // Setup Parent and Child Templates
      final autoRule = const AutomationRule(
        id: 'auto_shipping',
        name: 'Shipping Cost',
        targetTemplateId: 'shipping_cat',
        tags: ['Auto', 'Express'],
        numericFormulas: {1: 'p1 * 0.1'},
        note: 'Derived shipping fee',
        isEnabled: true,
      );
      final fieldsConfig = FormulaEvaluator.encodeAutomationsToConfig(automations: [autoRule]);

      await db.into(db.templates).insert(
        TemplatesCompanion(
          id: const Value('orders_cat'),
          name: const Value('Orders'),
          templateType: const Value('standard'),
          allowsSelfGrouping: const Value(false),
          isPinnedToDashboard: const Value(false),
          numeric1Label: const Value('Order Value'),
          fieldsConfigJson: Value(fieldsConfig),
        ),
      );

      await db.into(db.templates).insert(
        const TemplatesCompanion(
          id: Value('shipping_cat'),
          name: Value('Shipping'),
          templateType: Value('standard'),
          allowsSelfGrouping: Value(false),
          isPinnedToDashboard: Value(false),
          numeric1Label: Value('Fee'),
        ),
      );

      orderTemplate = await (db.select(db.templates)..where((t) => t.id.equals('orders_cat'))).getSingle();
    });

    tearDown(() async {
      await templatesBloc.close();
      await tagsBloc.close();
      await preferencesBloc.close();
      await db.close();
    });

    testWidgets('QuickLogBottomSheet automatically calculates automation rules and dispatches SaveLogWithStagedChildrenRequested on confirm', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<TemplatesBloc>.value(value: templatesBloc),
            BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            BlocProvider<TagsBloc>.value(value: tagsBloc),
            BlocProvider<PreferencesBloc>.value(value: preferencesBloc),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(
                    ctx,
                    template: orderTemplate,
                  ),
                  child: const Text('Open Order Log'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Order Log'));
      await tester.pumpAndSettle();

      // Tap numeric display block to open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Enter parent numeric value (100) via keypad
      await tester.tap(find.widgetWithText(InkWell, '1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();

      // Confirm log
      final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Verify SaveLogWithStagedChildrenRequested was dispatched
      expect(fakeLogsBloc.lastAddedEvent, isA<SaveLogWithStagedChildrenRequested>());
      final event = fakeLogsBloc.lastAddedEvent as SaveLogWithStagedChildrenRequested;

      // Parent log verified
      expect(event.parentLog.templateId, 'orders_cat');
      expect(event.parentLog.numeric1, 100.0);

      // Automated child log verified
      expect(event.stagedChildren.length, 1);
      final child = event.stagedChildren.first;
      expect(child.templateId, 'shipping_cat');
      expect(child.name, 'Shipping Cost');
      // 100 * 0.1 = 10.0
      expect(child.numeric1, 10.0);
      expect(child.string1, 'Derived shipping fee');
      expect(child.tag1, 'Auto');
      expect(child.tag2, 'Express');
    });

    test('LogsBloc saves parent log and staged child logs atomically into database', () async {
      final realLogsBloc = LogsBloc(database: db);
      final parentEvent = SaveLogRequested(
        templateId: 'orders_cat',
        logTime: DateTime(2026, 11, 21, 10, 0),
        numeric1: 250.0,
      );
      final childEvent = SaveLogRequested(
        templateId: 'shipping_cat',
        logTime: DateTime(2026, 11, 21, 10, 0),
        name: 'Auto Shipping',
        numeric1: 25.0,
        string1: '10% delivery fee',
        tag1: 'Auto',
      );

      realLogsBloc.add(
        SaveLogWithStagedChildrenRequested(
          parentLog: parentEvent,
          stagedChildren: [childEvent],
        ),
      );

      // Wait for bloc event handling to settle
      await Future.delayed(const Duration(milliseconds: 150));

      final allLogs = await db.select(db.logs).get();
      expect(allLogs.length, 2);

      final parent = allLogs.firstWhere((l) => l.templateId == 'orders_cat');
      expect(parent.numeric1, 250.0);
      expect(parent.childCount, 1);

      final child = allLogs.firstWhere((l) => l.templateId == 'shipping_cat');
      expect(child.parentLogId, parent.id);
      expect(child.name, 'Auto Shipping');
      expect(child.numeric1, 25.0);
      expect(child.string1, '10% delivery fee');
      expect(child.tag1, 'Auto');

      final relations = await db.select(db.logRelations).get();
      expect(relations.length, 1);
      expect(relations.first.parentLogId, parent.id);
      expect(relations.first.childLogId, child.id);

      await realLogsBloc.close();
    });

    test('populateFormulasForTemplateLogs auto-populates existing logs and scheduled logs with formula result', () async {
      await db.into(db.templates).insert(
        const TemplatesCompanion(
          id: Value('gym_cat'),
          name: Value('Gym'),
          templateType: Value('standard'),
          numeric1Label: Value('Weight'),
          numeric2Label: Value('Reps'),
          numeric3Label: Value('Volume'),
        ),
      );

      await db.into(db.logs).insert(
        LogsCompanion(
          id: const Value('log_1'),
          templateId: const Value('gym_cat'),
          logTime: Value(DateTime(2026, 11, 21, 10, 0)),
          numeric1: const Value(100.0),
          numeric2: const Value(5.0),
          numeric3: const Value(null),
          createdAt: Value(DateTime(2026, 11, 21, 10, 0)),
          updatedAt: Value(DateTime(2026, 11, 21, 10, 0)),
        ),
      );

      await db.populateFormulasForTemplateLogs(
        templateId: 'gym_cat',
        formulas: {3: 'num1 * num2'},
        fieldLabels: {1: 'Weight', 2: 'Reps', 3: 'Volume'},
      );

      final updatedLog = await (db.select(db.logs)..where((l) => l.id.equals('log_1'))).getSingle();
      expect(updatedLog.numeric3, 500.0);
    });

    testWidgets('TemplatesScreen header has + button positioned at far top right', (tester) async {
      final templatesBloc = FakeTemplatesBloc(const TemplatesState());
      final logsBloc = FakeLogsBloc(db);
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

      final addBtnFinder = find.byKey(const Key('add_category_button'));
      final reorderBtnFinder = find.byKey(const Key('reorder_categories_button'));

      expect(addBtnFinder, findsOneWidget);
      expect(reorderBtnFinder, findsOneWidget);

      final addBtnX = tester.getTopLeft(addBtnFinder).dx;
      final reorderBtnX = tester.getTopLeft(reorderBtnFinder).dx;
      expect(addBtnX, greaterThan(reorderBtnX));
    });

    testWidgets('TemplateDetailScreen displays read-only allowed sub-log categories sorted by CategoryOrderService', (tester) async {
      final allowedConfig = FormulaEvaluator.encodeAllowedChildCategoriesToConfig(
        allowedCategoryIds: ['cat_b', 'cat_a'],
      );

      final tParent = Template(
        id: 'cat_parent',
        name: 'Parent Category',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        icon: '📁',
        colorSeed: 0xFFFFFFFF,
        fieldsConfigJson: allowedConfig,
      );

      final tChildA = Template(
        id: 'cat_a',
        name: 'Alpha Sublog',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        icon: '🅰️',
        colorSeed: 0xFFFFFFFF,
      );
      final tChildB = Template(
        id: 'cat_b',
        name: 'Beta Sublog',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        icon: '🅱️',
        colorSeed: 0xFFFFFFFF,
      );

      CategoryOrderService.setCacheForTesting(['cat_a', 'cat_b']);

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tParent, tChildA, tChildB]));
      final logsBloc = FakeLogsBloc(db);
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
            child: TemplateDetailScreen(template: tParent),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      expect(find.text('Allowed Sub-Log Categories'), findsOneWidget);
      expect(find.text('Alpha Sublog'), findsOneWidget);
      expect(find.text('Beta Sublog'), findsOneWidget);

      final alphaX = tester.getTopLeft(find.text('Alpha Sublog')).dx;
      final betaX = tester.getTopLeft(find.text('Beta Sublog')).dx;
      expect(alphaX, lessThan(betaX));
    });

    testWidgets('Tag Slot Guidelines is configured on TemplateDetailScreen and removed from CreateTemplateScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final t = Template(
        id: 'cat_notes',
        name: 'Notes Category',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        icon: '📝',
        colorSeed: 0xFFFFFFFF,
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [t]));
      final logsBloc = FakeLogsBloc(db);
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
            child: TemplateDetailScreen(template: t),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      // Tag Slot Guidelines exists on category view
      expect(find.text('Tag Slot Guidelines'), findsOneWidget);
      expect(find.byTooltip('Configure Tag Guidelines'), findsOneWidget);

      // Now pump CreateTemplateScreen
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: const CreateTemplateScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tag slot guidelines should NOT be on CreateTemplateScreen
      expect(find.text('Tag Slot Guidelines (for AI Prompt)'), findsNothing);
    });

    testWidgets('Automation card contains strictly child icon, child name, title, enable switch, edit icon, and red delete icon', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final rule = const AutomationRule(
        id: 'rule_shipping',
        name: 'Auto Shipping',
        targetTemplateId: 'shipping_cat',
        isEnabled: true,
      );

      final autoConfig = FormulaEvaluator.encodeAutomationsToConfig(automations: [rule]);

      final tParent = Template(
        id: 'orders_cat_2',
        name: 'Orders 2',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        icon: '📦',
        colorSeed: 0xFFFFFFFF,
        fieldsConfigJson: autoConfig,
      );

      final tShipping = Template(
        id: 'shipping_cat',
        name: 'Shipping',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        icon: '🚚',
        colorSeed: 0xFFFFFFFF,
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tParent, tShipping]));
      final logsBloc = FakeLogsBloc(db);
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
            child: TemplateDetailScreen(template: tParent),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      // Verify card elements
      expect(find.text('🚚'), findsWidgets);
      expect(find.text('Shipping'), findsWidgets);
      expect(find.text('Auto Shipping'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsWidgets);
      final deleteIconFinder = find.byIcon(Icons.delete_outline);
      expect(deleteIconFinder, findsOneWidget);

      final iconWidget = tester.widget<Icon>(deleteIconFinder);
      expect(iconWidget.color, AppTheme.darkTheme.colorScheme.error);

      // Verify no extra chips or target category label
      expect(find.textContaining('Target Category:'), findsNothing);
    });

    testWidgets('QuickLogBottomSheet has 16.0 top padding and does not trigger automation when creating child log', (tester) async {
      final rule = const AutomationRule(
        id: 'rule_shipping',
        name: 'Auto Shipping',
        targetTemplateId: 'shipping_cat',
        isEnabled: true,
      );

      final autoConfig = FormulaEvaluator.encodeAutomationsToConfig(automations: [rule]);

      final tParent = Template(
        id: 'orders_cat_3',
        name: 'Orders 3',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        icon: '📦',
        colorSeed: 0xFFFFFFFF,
        numeric1Label: 'Amount',
        fieldsConfigJson: autoConfig,
      );

      final fakeLogsBloc = FakeLogsBloc(db);
      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tParent]));
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: Scaffold(
              body: QuickLogBottomSheet(
                template: tParent,
                parentLogId: 'parent_123', // child log creation!
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check top padding of container is 16.0
      final paddingContainerFinder = find.byWidgetPredicate((widget) {
        if (widget is Padding) {
          final p = widget.padding;
          if (p is EdgeInsets) {
            return p.top >= 16.0 && p.left == 16.0 && p.right == 16.0;
          }
        }
        return false;
      });
      expect(paddingContainerFinder, findsWidgets);

      // Enter value and confirm
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '5').first);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm'));
      await tester.pumpAndSettle();

      // Automations must NOT trigger because parentLogId is present
      expect(fakeLogsBloc.lastAddedEvent, isA<SaveLogRequested>());
      expect(fakeLogsBloc.lastAddedEvent, isNot(isA<SaveLogWithStagedChildrenRequested>()));
    });
  });
}
