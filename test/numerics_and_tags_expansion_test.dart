import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_event.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/log_card.dart';
import 'package:universal_ledger/screens/tags/tag_manager_modal.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/display_format_helper.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';
import 'package:universal_ledger/utils/repetition_calculator.dart';

class _FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state = const TagsState(status: TagsStatus.success);
  _FakeTagsBloc();
  @override
  Stream<TagsState> get stream => const Stream.empty();
}

class _FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  _FakeTemplatesBloc([this.state = const TemplatesState()]);
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

class _FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;
  _FakeLogsBloc([this.state = const LogsState()]);
  @override
  Stream<LogsState> get stream => const Stream.empty();
}

void main() {
  group('FormulaEvaluator 10 Numerics Support Tests', () {
    test('evaluateFormula supports variables up to num10 and numeric10', () {
      final values = <int, double>{
        1: 10.0,
        2: 20.0,
        6: 5.0,
        7: 15.0,
        10: 2.0,
      };

      final labels = <int, String>{
        6: 'Sets',
        7: 'Reps',
        10: 'RestSec',
      };

      // Direct num6 / numeric7
      final result1 = FormulaEvaluator.evaluate(
        formula: 'num6 * numeric7 + num10',
        numericValues: values,
        fieldLabels: labels,
      );
      expect(result1, equals(77.0)); // 5 * 15 + 2 = 77

      // Using user label names
      final result2 = FormulaEvaluator.evaluate(
        formula: 'Sets * Reps',
        numericValues: values,
        fieldLabels: labels,
      );
      expect(result2, equals(75.0)); // 5 * 15 = 75
    });

    test('validateFormula validates expressions referencing fields 6..10', () {
      final labels = <int, String>{
        6: 'Sets',
        7: 'Reps',
        8: 'Weight',
      };

      final error = FormulaEvaluator.validateFormula(
        formula: 'Sets * Reps + Weight',
        targetIndex: 9,
        fieldLabels: labels,
      );
      expect(error, isNull);

      final circularError = FormulaEvaluator.validateFormula(
        formula: 'Sets + num6',
        targetIndex: 6,
        fieldLabels: labels,
      );
      expect(circularError, contains('Circular reference'));
    });

    test('formatFormulaForDisplay replaces num6..num10 with labels', () {
      final labels = <int, String>{
        6: 'Sets',
        7: 'Reps',
        10: 'Intensity',
      };

      final display = FormulaEvaluator.formatFormulaForDisplay(
        'num6 * numeric7 + num10',
        labels,
      );
      expect(display, equals('Sets * Reps + Intensity'));
    });

    test('encodeFormulasToConfig and parseFormulasFromConfig support indices up to 10', () {
      final formulas = <int, String?>{
        3: 'num1 + num2',
        6: 'num4 * 2',
        8: 'num6 + num7',
        10: 'num8 / num9',
      };

      final encoded = FormulaEvaluator.encodeFormulasToConfig(formulas: formulas);
      expect(encoded, isNotNull);

      final parsed = FormulaEvaluator.parseFormulasFromConfig(encoded);
      expect(parsed[3], equals('num1 + num2'));
      expect(parsed[6], equals('num4 * 2'));
      expect(parsed[8], equals('num6 + num7'));
      expect(parsed[10], equals('num8 / num9'));
    });

    test('encodeAggregationsToConfig and parseAggregationsFromConfig support indices up to 10', () {
      final aggs = <int, String?>{
        1: 'SUM',
        6: 'AVG',
        7: 'MAX',
        10: 'LAST',
      };

      final encoded = FormulaEvaluator.encodeAggregationsToConfig(aggregations: aggs);
      expect(encoded, isNotNull);

      final parsed = FormulaEvaluator.parseAggregationsFromConfig(encoded);
      expect(parsed[1], equals('SUM'));
      expect(parsed[6], equals('AVG'));
      expect(parsed[7], equals('MAX'));
      expect(parsed[10], equals('LAST'));
    });
  });

  group('DisplayFormatHelper 10 Numerics Support Tests', () {
    test('parseFormatChips parses tokens up to numeric 10', () {
      final numLabels = List.generate(10, (i) => 'Field${i + 1}');
      final unitLabels = List.generate(10, (i) => 'Unit${i + 1}');

      final chips = DisplayFormatHelper.parseFormatChips(
        format: '[Field6] [Unit6] • [Field10] [Unit10]',
        numericLabels: numLabels,
        unitLabels: unitLabels,
      );

      expect(chips.length, equals(5));
      expect(chips[0].type, equals(FormatChipType.numeric));
      expect(chips[0].label, equals('Field6'));
      expect(chips[1].type, equals(FormatChipType.unit));
      expect(chips[1].label, equals('Unit6'));
      expect(chips[2].type, equals(FormatChipType.text));
      expect(chips[3].type, equals(FormatChipType.numeric));
      expect(chips[3].label, equals('Field10'));
      expect(chips[4].type, equals(FormatChipType.unit));
      expect(chips[4].label, equals('Unit10'));
    });

    test('formatLogValue formats 8 active numerics correctly', () {
      final template = Template(
        id: 't-multi',
        name: 'MultiField',
        icon: '📊',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'N1', unit1Label: 'kg',
        numeric2Label: 'N2', unit2Label: 'reps',
        numeric3Label: 'N3',
        numeric4Label: 'N4',
        numeric5Label: 'N5',
        numeric6Label: 'N6', unit6Label: 'km',
        numeric7Label: 'N7',
        numeric8Label: 'N8', unit8Label: 'pts',
      );

      final log = Log(
        id: 'l1',
        templateId: 't-multi',
        numeric1: 50.0,
        numeric2: 12.0,
        numeric6: 5.5,
        numeric8: 100.0,
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final formatted = DisplayFormatHelper.formatLogValue(log: log, template: template);
      expect(formatted, equals('50 kg • 12 reps • 5.5 km • 100 pts'));
    });
  });

  group('TemplateDetailScreen > 5 Numerics Schema Tests', () {
    testWidgets('TemplateDetailScreen renders fields up to numeric 10 in Configured Fields', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final template = Template(
        id: 't-ten',
        name: 'TenFields',
        icon: '🔢',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Field1',
        numeric2Label: 'Field2',
        numeric3Label: 'Field3',
        numeric4Label: 'Field4',
        numeric5Label: 'Field5',
        numeric6Label: 'Field6',
        numeric7Label: 'Field7',
        numeric8Label: 'Field8',
        numeric9Label: 'Field9',
        numeric10Label: 'Field10',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: _FakeTemplatesBloc(TemplatesState(templates: [template]))),
              BlocProvider<LogsBloc>.value(value: _FakeLogsBloc(const LogsState())),
              BlocProvider<TagsBloc>.value(value: _FakeTagsBloc()),
            ],
            child: TemplateDetailScreen(template: template),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final viewMoreBtn = find.byKey(const Key('category_view_more_button'));
      await tester.ensureVisible(viewMoreBtn);
      await tester.tap(viewMoreBtn);
      await tester.pumpAndSettle();

      expect(find.text('Field1'), findsOneWidget);
      expect(find.text('Field5'), findsOneWidget);
      expect(find.text('Field6'), findsOneWidget);
      expect(find.text('Field7'), findsOneWidget);
      expect(find.text('Field8'), findsOneWidget);
      expect(find.text('Field9'), findsOneWidget);
      expect(find.text('Field10'), findsOneWidget);
    });
  });

  group('TagManagerModal More Than 5 In-Memory Tags Tests', () {
    testWidgets('TagManagerModal allows adding more than 5 in-memory tags smoothly', (tester) async {
      final addedTags = <PresetTag>[];
      final inMemoryNames = ['tag1', 'tag2', 'tag3', 'tag4', 'tag5'];
      final fakeTagsBloc = _FakeTagsBloc();

      await tester.pumpWidget(
        BlocProvider<TagsBloc>.value(
          value: fakeTagsBloc,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () {
                    TagManagerModal.show(
                      ctx,
                      templateId: 'new-temp',
                      templateName: 'New Category',
                      inMemoryTagNames: inMemoryNames,
                      onInMemoryTagAdded: (preset) {
                        addedTags.add(preset);
                      },
                    );
                  },
                  child: const Text('Open Tags'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Tags'));
      await tester.pumpAndSettle();

      expect(find.byType(TagManagerModal), findsOneWidget);

      // Add 6th tag
      await tester.tap(find.text('Add New Tag'));
      await tester.pumpAndSettle();
      final input = find.byType(TextField).last;
      await tester.enterText(input, 'Tag6');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Tag'));
      await tester.pumpAndSettle();

      // Add 7th tag
      await tester.tap(find.text('Add New Tag'));
      await tester.pumpAndSettle();
      final input2 = find.byType(TextField).last;
      await tester.enterText(input2, 'Tag7');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Tag'));
      await tester.pumpAndSettle();

      // Save staged changes
      await tester.tap(find.byKey(const Key('save_tag_changes_button')));
      await tester.pumpAndSettle();

      expect(addedTags.length, 2);
      expect(addedTags[0].name, 'Tag6');
      expect(addedTags[1].name, 'Tag7');
    });
  });

  group('LogCard childCount and numeric6 Separation Tests', () {
    testWidgets('LogCard renders layered icon with count badge using childCount directly', (tester) async {
      final template = Template(
        id: 't-test',
        name: 'Test Cat',
        icon: '📁',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        numeric1Label: 'Weight',
        numeric6Label: 'Sets',
      );

      final log = Log(
        id: 'l1',
        templateId: 't-test',
        numeric1: 80.0,
        numeric6: 12.0, // 12 sets!
        childCount: 4, // 4 sub-logs
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogCard.fromLog(
              log: log,
              template: template,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.layers_rounded), findsOneWidget);
      expect(find.text('4'), findsOneWidget); // renders childCount 4, NOT 12!
    });

    testWidgets('LogCard does not render layers badge when childCount is 0 even if numeric6 has value', (tester) async {
      final template = Template(
        id: 't-test',
        name: 'Test Cat',
        icon: '📁',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        numeric1Label: 'Weight',
        numeric6Label: 'Sets',
      );

      final log = Log(
        id: 'l2',
        templateId: 't-test',
        numeric1: 80.0,
        numeric6: 5.0, // 5 sets
        childCount: 0, // No children
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogCard.fromLog(
              log: log,
              template: template,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.layers_rounded), findsNothing);
      expect(find.text('5'), findsNothing);
    });
  });

  group('Database Migration Schema Version 8 Tests', () {
    test('Migration from schema version 7 creates child_count, migrates numeric6, and clears legacy numeric6', () async {
      final executor = NativeDatabase.memory();
      final db = AppDatabase(executor);

      // Trigger schema creation at version 8
      await db.customSelect('SELECT 1').get();

      // Insert a template without numeric6Label (legacy) and one with numeric6Label
      await db.customStatement('''
        INSERT INTO templates (id, name, template_type, is_pinned_to_dashboard, allows_self_grouping)
        VALUES ('t-legacy', 'Legacy Category', 'standard', 0, 1);
      ''');
      await db.customStatement('''
        INSERT INTO templates (id, name, template_type, is_pinned_to_dashboard, allows_self_grouping, numeric6_label)
        VALUES ('t-with-num6', 'Category with 6th Num', 'standard', 0, 1, 'Sets');
      ''');

      // Insert legacy parent log with numeric6 = 3.0 (stored as child count previously)
      await db.customStatement('''
        INSERT INTO logs (id, template_id, log_time, created_at, updated_at, numeric1, numeric6)
        VALUES ('legacy-parent', 't-legacy', 1732096800, 1732096800, 1732096800, 50.0, 3.0);
      ''');

      // Insert log with actual numeric6 user value under t-with-num6
      await db.customStatement('''
        INSERT INTO logs (id, template_id, log_time, created_at, updated_at, numeric1, numeric6)
        VALUES ('user-log-num6', 't-with-num6', 1732096800, 1732096800, 1732096800, 100.0, 5.0);
      ''');

      // Insert relations for legacy parent
      await db.customStatement('''
        INSERT INTO log_relations (id, parent_log_id, child_log_id, created_at)
        VALUES ('rel-1', 'legacy-parent', 'c1', 1732096800),
               ('rel-2', 'legacy-parent', 'c2', 1732096800),
               ('rel-3', 'legacy-parent', 'c3', 1732096800);
      ''');

      // Execute migration steps
      await db.ensureLatestSchema();

      // Verify legacy parent log:
      final legacyRow = await (db.select(db.logs)..where((l) => l.id.equals('legacy-parent'))).getSingle();
      expect(legacyRow.childCount, equals(3));
      expect(legacyRow.numeric6, isNull);

      // Verify user log with configured numeric6:
      final userRow = await (db.select(db.logs)..where((l) => l.id.equals('user-log-num6'))).getSingle();
      expect(userRow.numeric6, equals(5.0));
      expect(userRow.childCount, isNull);

      await db.close();
    });

    test('ensureLatestSchema clears legacy numeric6 for parent logs where numeric6 equals child_count even when category has numeric6_label', () async {
      final executor = NativeDatabase.memory();
      final db = AppDatabase(executor);

      // Initialize
      await db.customSelect('SELECT 1').get();

      // Category with numeric6_label updated later (like Fuel with Cost per kilometre)
      await db.customStatement('''
        INSERT INTO templates (id, name, template_type, is_pinned_to_dashboard, allows_self_grouping, numeric6_label)
        VALUES ('fuel-cat', 'Fuel', 'standard', 0, 0, 'Cost per kilometre');
      ''');

      // Existing parent log where numeric6 was holding 1.0 (1 child from before category had 6 numerics)
      await db.customStatement('''
        INSERT INTO logs (id, template_id, log_time, created_at, updated_at, numeric1, numeric6, child_count)
        VALUES ('fuel-parent', 'fuel-cat', 1732096800, 1732096800, 1732096800, 258.0, 1.0, 1);
      ''');

      // Relations record establishing it as parent
      await db.customStatement('''
        INSERT INTO log_relations (id, parent_log_id, child_log_id, created_at)
        VALUES ('rel-1', 'fuel-parent', 'finance-child', 1732096800);
      ''');

      // Run ensureLatestSchema
      await db.ensureLatestSchema();

      final fuelRow = await (db.select(db.logs)..where((l) => l.id.equals('fuel-parent'))).getSingle();
      expect(fuelRow.childCount, equals(1));
      // numeric6 must be cleared so user can update or formula calculate it
      expect(fuelRow.numeric6, isNull);

      await db.close();
    });
  });

  group('Corner Cases: 6th Metric (e.g. 1000) vs childCount across Create, Edit, Copy, Repetitive, Scheduled', () {
    late AppDatabase db;
    late LogsBloc logsBloc;
    late RepetitiveLogsBloc repBloc;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      logsBloc = LogsBloc(database: db);
      repBloc = RepetitiveLogsBloc(database: db);

      // Create a test template with 6 numerics (like "Test with big name")
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('test-cat'),
          name: 'Test with big name',
          numeric1Label: const Value('units'),
          numeric6Label: const Value('6'),
        ),
      );
    });

    tearDown(() async {
      await logsBloc.close();
      await repBloc.close();
      await db.close();
    });

    test('1. Create Log: creating a log with numeric6 = 1000 has childCount = null (not 1000)', () async {
      logsBloc.add(
        SaveLogRequested(
          templateId: 'test-cat',
          logTime: DateTime.now(),
          numeric1: 200.0,
          numeric6: 1000.0,
        ),
      );

      await expectLater(
        logsBloc.stream,
        emitsThrough(predicate<LogsState>((s) => s.status == LogsStatus.success && s.logs.isNotEmpty)),
      );

      final log = logsBloc.state.logs.firstWhere((l) => l.templateId == 'test-cat');
      expect(log.numeric6, equals(1000.0));
      expect(log.childCount, isNull);
    });

    test('2. Edit Log: editing a normal log to set numeric6 = 1000 preserves childCount = null', () async {
      const logId = 'test-log-1';
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value(logId),
          templateId: 'test-cat',
          logTime: DateTime.now(),
          numeric1: const Value(50.0),
        ),
      );

      logsBloc.add(
        UpdateLogRequested(
          id: logId,
          templateId: 'test-cat',
          logTime: DateTime.now(),
          numeric1: 50.0,
          numeric6: 1000.0,
        ),
      );

      await expectLater(
        logsBloc.stream,
        emitsThrough(predicate<LogsState>((s) => s.status == LogsStatus.success && s.logs.any((l) => l.id == logId && l.numeric6 == 1000.0))),
      );

      final updatedLog = logsBloc.state.logs.firstWhere((l) => l.id == logId);
      expect(updatedLog.numeric6, equals(1000.0));
      expect(updatedLog.childCount, isNull);
    });

    test('3. Edit Grouped Parent Log: updating numeric6 = 1000 on a parent keeps childCount intact', () async {
      const parentId = 'parent-log-1';
      const child1Id = 'child-log-1';
      const child2Id = 'child-log-2';

      // Mixed group (children from different category or category with independent numerics)
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('mixed-cat'),
          name: 'Mixed Category',
          allowsSelfGrouping: const Value(false),
          numeric1Label: const Value('units'),
          numeric6Label: const Value('6'),
        ),
      );

      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value(parentId),
          templateId: 'mixed-cat',
          logTime: DateTime.now(),
          numeric1: const Value(100.0),
        ),
      );
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value(child1Id),
          templateId: 'test-cat',
          parentLogId: const Value(parentId),
          logTime: DateTime.now(),
          numeric1: const Value(50.0),
        ),
      );
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value(child2Id),
          templateId: 'test-cat',
          parentLogId: const Value(parentId),
          logTime: DateTime.now(),
          numeric1: const Value(50.0),
        ),
      );
      await db.into(db.logRelations).insert(
        LogRelationsCompanion.insert(
          id: const Value('rel-1'),
          parentLogId: parentId,
          childLogId: child1Id,
        ),
      );
      await db.into(db.logRelations).insert(
        LogRelationsCompanion.insert(
          id: const Value('rel-2'),
          parentLogId: parentId,
          childLogId: child2Id,
        ),
      );

      // Update the parent log with numeric6 = 1000.0
      logsBloc.add(
        UpdateLogRequested(
          id: parentId,
          templateId: 'mixed-cat',
          logTime: DateTime.now(),
          numeric1: 100.0,
          numeric6: 1000.0,
          childCount: 2,
        ),
      );

      await expectLater(
        logsBloc.stream,
        emitsThrough(predicate<LogsState>((s) => s.status == LogsStatus.success && s.logs.any((l) => l.id == parentId))),
      );

      final parent = (await (db.select(db.logs)..where((l) => l.id.equals(parentId))).getSingle());
      expect(parent.childCount, equals(2));
      expect(parent.numeric6, equals(1000.0));
    });

    test('4. Copy Log: copying a log with numeric6 = 1000 creates a new log with numeric6 = 1000 and childCount = null', () async {
      final originalLog = Log(
        id: 'orig-log',
        templateId: 'test-cat',
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        numeric6: 1000.0,
        childCount: null,
      );

      logsBloc.add(
        SaveLogRequested(
          templateId: originalLog.templateId,
          logTime: DateTime.now(),
          name: 'Copied Log',
          numeric6: originalLog.numeric6,
          childCount: null,
        ),
      );

      await expectLater(
        logsBloc.stream,
        emitsThrough(predicate<LogsState>((s) => s.status == LogsStatus.success && s.logs.any((l) => l.name == 'Copied Log'))),
      );

      final copied = logsBloc.state.logs.firstWhere((l) => l.name == 'Copied Log');
      expect(copied.numeric6, equals(1000.0));
      expect(copied.childCount, isNull);
    });

    test('5. Repetitive Log: creating & editing repetitive log with numeric6 = 1000, generating installment, and logging', () async {
      repBloc.add(
        CreateRepetitiveLogRequested(
          templateId: 'test-cat',
          frequency: RepetitionFrequency.daily.name,
          startDate: DateTime.now(),
          numeric6: 1000.0,
        ),
      );

      await expectLater(
        repBloc.stream,
        emitsThrough(predicate<RepetitiveLogsState>((s) => s.status == RepetitiveLogsStatus.success && s.activeRepetitiveLogs.isNotEmpty)),
      );

      final createdRep = repBloc.state.activeRepetitiveLogs.first;
      expect(createdRep.numeric6, equals(1000.0));

      // Generated scheduled installment has numeric6 = 1000 and childCount = null
      final scheduled = await db.select(db.scheduledLogs).get();
      expect(scheduled, isNotEmpty);
      expect(scheduled.first.numeric6, equals(1000.0));
      expect(scheduled.first.childCount, isNull);

      // Confirm installment into logs table
      final confirmed = await db.confirmScheduledLog(scheduled.first.id);
      expect(confirmed.numeric6, equals(1000.0));
      expect(confirmed.childCount, isNull);

      // Update repetitive schedule with numeric6 = 1200.0
      repBloc.add(
        UpdateRepetitiveLogRequested(
          id: createdRep.id,
          templateId: 'test-cat',
          frequency: RepetitionFrequency.daily.name,
          startDate: createdRep.startDate,
          nextDueDate: createdRep.nextDueDate,
          numeric6: 1200.0,
        ),
      );

      await expectLater(
        repBloc.stream,
        emitsThrough(predicate<RepetitiveLogsState>((s) => s.status == RepetitiveLogsStatus.success && s.activeRepetitiveLogs.first.numeric6 == 1200.0)),
      );

      final updatedRep = repBloc.state.activeRepetitiveLogs.first;
      expect(updatedRep.numeric6, equals(1200.0));
    });

    test('6. Scheduled Log: create, update, and confirm scheduled log with numeric6 = 1000', () async {
      final schedDate = DateTime.now().add(const Duration(days: 2));
      logsBloc.add(
        SaveScheduledLogRequested(
          templateId: 'test-cat',
          scheduledDate: schedDate,
          name: 'Future Scheduled',
          numeric6: 1000.0,
        ),
      );

      await expectLater(
        logsBloc.stream,
        emitsThrough(predicate<LogsState>((s) => s.status == LogsStatus.success && s.scheduledLogs.any((s) => s.name == 'Future Scheduled'))),
      );

      final sched = logsBloc.state.scheduledLogs.firstWhere((s) => s.name == 'Future Scheduled');
      expect(sched.numeric6, equals(1000.0));
      expect(sched.childCount, isNull);

      // Update scheduled log
      logsBloc.add(
        UpdateScheduledLogRequested(
          id: sched.id,
          templateId: 'test-cat',
          scheduledDate: schedDate,
          name: 'Future Scheduled Updated',
          numeric6: 2000.0,
        ),
      );

      await expectLater(
        logsBloc.stream,
        emitsThrough(predicate<LogsState>((s) => s.status == LogsStatus.success && s.scheduledLogs.any((s) => s.name == 'Future Scheduled Updated'))),
      );

      final updatedSched = logsBloc.state.scheduledLogs.firstWhere((s) => s.name == 'Future Scheduled Updated');
      expect(updatedSched.numeric6, equals(2000.0));
      expect(updatedSched.childCount, isNull);

      // Confirm scheduled log
      logsBloc.add(ConfirmScheduledLogRequested(updatedSched.id));
      await expectLater(
        logsBloc.stream,
        emitsThrough(predicate<LogsState>((s) => s.status == LogsStatus.success && s.logs.any((l) => l.name == 'Future Scheduled Updated'))),
      );

      final confirmedLog = logsBloc.state.logs.firstWhere((l) => l.name == 'Future Scheduled Updated');
      expect(confirmedLog.numeric6, equals(2000.0));
      expect(confirmedLog.childCount, isNull);
    });

    testWidgets('7. LogCard Widget: LogCard renders no layer badge for log with numeric6 = 1000 and childCount = null', (tester) async {
      final log = Log(
        id: 'no-children-log',
        templateId: 'test-cat',
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        numeric6: 1000.0,
        childCount: null,
      );

      final template = (await (db.select(db.templates)..where((t) => t.id.equals('test-cat'))).getSingle());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogCard.fromLog(
              log: log,
              template: template,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No layers badge should be rendered
      expect(find.byIcon(Icons.layers_rounded), findsNothing);
      // '1000' is rendered as the numeric value of the 6th field, NOT as a child badge
      expect(find.text('1000'), findsOneWidget);
    });
  });
}
