import 'package:bloc_test/bloc_test.dart';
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
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:universal_ledger/services/import/compact_import_export_service.dart';
import 'package:universal_ledger/services/import/log_import_models.dart';
import 'package:universal_ledger/screens/templates/import_preview_screen.dart';

class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState> implements TemplatesBloc {}
class MockLogsBloc extends MockBloc<LogsEvent, LogsState> implements LogsBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late LogsBloc logsBloc;
  late TemplatesBloc templatesBloc;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());

    // Category with aggregation rules:
    // num1: SUM, num2: AVG, num3: MAX
    final aggConfigJson = FormulaEvaluator.encodeAggregationsToConfig(
      aggregations: {
        1: 'SUM',
        2: 'AVG',
        3: 'MAX',
      },
    );

    await database.into(database.templates).insert(
      TemplatesCompanion.insert(
        id: const Value('t-workout'),
        name: 'Workout',
        templateType: const Value('standard'),
        allowsSelfGrouping: const Value(true),
        fieldsConfigJson: Value(aggConfigJson),
        icon: const Value('🏋️'),
        numeric1Label: const Value('Weight'),
        unit1Label: const Value('kg'),
        numeric2Label: const Value('Reps'),
        unit2Label: const Value('reps'),
        numeric3Label: const Value('RPE'),
      ),
    );

    // Another category: Meals (mixed grouping)
    await database.into(database.templates).insert(
      TemplatesCompanion.insert(
        id: const Value('t-meal'),
        name: 'Meal',
        templateType: const Value('standard'),
        icon: const Value('🥗'),
        numeric1Label: const Value('Calories'),
        unit1Label: const Value('kcal'),
      ),
    );

    // Category for Session/Day parent
    await database.into(database.templates).insert(
      TemplatesCompanion.insert(
        id: const Value('t-session'),
        name: 'Daily Session',
        templateType: const Value('standard'),
        icon: const Value('📅'),
        numeric1Label: const Value('Score'),
      ),
    );

    logsBloc = LogsBloc(database: database);
    templatesBloc = TemplatesBloc(database: database);

    // Initial load
    logsBloc.add(const LoadLogsRequested());
    templatesBloc.add(LoadTemplatesRequested());
    await pumpEventQueue();
  });

  tearDown(() async {
    await logsBloc.close();
    await templatesBloc.close();
    await database.close();
  });

  group('Grouped Logs - Database and Aggregation Engine', () {
    test('Self-grouping aggregates child values (SUM, AVG, MAX) and sets child count on childCount column', () async {
      // 1. Insert parent workout log
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('parent-workout-1'),
          templateId: 't-workout',
          name: const Value('Chest Day Routine'),
          logTime: DateTime(2026, 10, 21, 10, 0),
        ),
      );

      // 2. Insert two child sets in the same category
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('child-set-1'),
          templateId: 't-workout',
          name: const Value('Set 1'),
          numeric1: const Value(80.0), // weight
          numeric2: const Value(10.0), // reps
          numeric3: const Value(7.0),  // RPE
          logTime: DateTime(2026, 10, 21, 10, 5),
        ),
      );

      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('child-set-2'),
          templateId: 't-workout',
          name: const Value('Set 2'),
          numeric1: const Value(90.0), // weight
          numeric2: const Value(8.0),  // reps
          numeric3: const Value(9.0),  // RPE
          logTime: DateTime(2026, 10, 21, 10, 10),
        ),
      );

      // 3. Attach children to parent
      logsBloc.add(
        const AttachChildLogsRequested(
          parentLogId: 'parent-workout-1',
          childLogIds: ['child-set-1', 'child-set-2'],
        ),
      );
      await pumpEventQueue();
      await Future.delayed(const Duration(milliseconds: 100));

      // 4. Verify parent log recalculation in DB
      final parent = await (database.select(database.logs)..where((l) => l.id.equals('parent-workout-1'))).getSingle();

      expect(parent.numeric1, equals(170.0)); // SUM: 80 + 90
      expect(parent.numeric2, equals(9.0));   // AVG: (10 + 8) / 2
      expect(parent.numeric3, equals(9.0));   // MAX: max(7, 9)
      expect(parent.childCount, equals(2));   // Count: 2 child logs
      expect(parent.numeric6, isNull);        // numeric6 is pristine and not overloaded
    });

    test('Mixed-category grouping preserves parent numerics and only updates childCount', () async {
      // 1. Insert Daily Session parent log with its own manual score = 95
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('parent-session-1'),
          templateId: 't-session',
          name: const Value('Thursday Focus'),
          numeric1: const Value(95.0), // custom score
          logTime: DateTime(2026, 10, 21, 8, 0),
        ),
      );

      // 2. Insert a child log from Workout and a child log from Meal
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('child-workout-ext'),
          templateId: 't-workout',
          name: const Value('Morning Workout'),
          numeric1: const Value(120.0),
          logTime: DateTime(2026, 10, 21, 9, 0),
        ),
      );

      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('child-meal-ext'),
          templateId: 't-meal',
          name: const Value('Lunch Bowl'),
          numeric1: const Value(650.0),
          logTime: DateTime(2026, 10, 21, 13, 0),
        ),
      );

      // 3. Attach mixed children
      logsBloc.add(
        const AttachChildLogsRequested(
          parentLogId: 'parent-session-1',
          childLogIds: ['child-workout-ext', 'child-meal-ext'],
        ),
      );
      await pumpEventQueue();
      await Future.delayed(const Duration(milliseconds: 100));

      final parent = await (database.select(database.logs)..where((l) => l.id.equals('parent-session-1'))).getSingle();

      // Parent's own numeric1 must NOT be overwritten by child's 120 or 650
      expect(parent.numeric1, equals(95.0));
      // childCount increments to 2
      expect(parent.childCount, equals(2));
      expect(parent.numeric6, isNull);
    });

    test('Detaching a child recalculates parent group values', () async {
      // Seed parent + 2 children
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('parent-w2'),
          templateId: 't-workout',
          numeric1: const Value(170.0),
          childCount: const Value(2),
          logTime: DateTime(2026, 10, 21, 10, 0),
        ),
      );
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('c1'),
          templateId: 't-workout',
          numeric1: const Value(80.0),
          numeric2: const Value(10.0),
          numeric3: const Value(7.0),
          logTime: DateTime(2026, 10, 21, 10, 5),
        ),
      );
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('c2'),
          templateId: 't-workout',
          numeric1: const Value(90.0),
          numeric2: const Value(8.0),
          numeric3: const Value(9.0),
          logTime: DateTime(2026, 10, 21, 10, 10),
        ),
      );
      await database.attachChildLogs(parentLogId: 'parent-w2', childLogIds: ['c1', 'c2']);

      // Detach c2
      logsBloc.add(const DetachChildLogRequested(parentLogId: 'parent-w2', childLogId: 'c2'));
      await pumpEventQueue();
      await Future.delayed(const Duration(milliseconds: 100));

      final parent = await (database.select(database.logs)..where((l) => l.id.equals('parent-w2'))).getSingle();
      expect(parent.numeric1, equals(80.0));
      expect(parent.numeric2, equals(10.0));
      expect(parent.numeric3, equals(7.0));
      expect(parent.childCount, equals(1));

      final remainingChildren = await database.getChildLogsForParent('parent-w2');
      expect(remainingChildren.length, equals(1));
      expect(remainingChildren.first.id, equals('c1'));
    });

    test('Deleting child via DeleteChildLogInParentRequested removes child from database and recalculates parent', () async {
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('parent-w3'),
          templateId: 't-workout',
          logTime: DateTime(2026, 10, 21, 10, 0),
        ),
      );
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('c-del'),
          templateId: 't-workout',
          numeric1: const Value(100.0),
          logTime: DateTime(2026, 10, 21, 10, 5),
        ),
      );
      await database.attachChildLogs(parentLogId: 'parent-w3', childLogIds: ['c-del']);

      logsBloc.add(const DeleteChildLogInParentRequested(parentLogId: 'parent-w3', childLogId: 'c-del'));
      await pumpEventQueue();
      await Future.delayed(const Duration(milliseconds: 100));

      // c-del must be deleted from logs table
      final deleted = await (database.select(database.logs)..where((l) => l.id.equals('c-del'))).getSingleOrNull();
      expect(deleted, isNull);

      final parent = await (database.select(database.logs)..where((l) => l.id.equals('parent-w3'))).getSingle();
      expect(parent.childCount, equals(0));
    });
  });

  group('LogCard & Timeline UI Tests', () {
    testWidgets('LogCard renders layered icon with count badge when childCount > 0', (tester) async {
      final workoutTemplate = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      final groupedParentLog = Log(
        id: 'parent-badge-test',
        templateId: 't-workout',
        name: 'Heavy Leg Routine',
        numeric1: 150.0,
        childCount: 5, // 5 children
        logTime: DateTime(2026, 10, 21, 11, 0),
        createdAt: DateTime(2026, 10, 21, 11, 0),
        updatedAt: DateTime(2026, 10, 21, 11, 0),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogCard.fromLog(
              log: groupedParentLog,
              template: workoutTemplate,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verifies the layers badge and child count
      expect(find.byIcon(Icons.layers_rounded), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('LogCard renders BOTH file_download_outlined (Imported) AND layers count badge in tag row when log is imported and has children', (tester) async {
      final workoutTemplate = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      final importedParentLog = Log(
        id: 'imported-parent-badge-test',
        templateId: 't-workout',
        name: 'Imported Routine',
        numeric1: 120.0,
        childCount: 3, // 3 children
        tag1: 'Imported',
        tag2: 'Strength',
        logTime: DateTime(2026, 10, 21, 11, 0),
        createdAt: DateTime(2026, 10, 21, 11, 0),
        updatedAt: DateTime(2026, 10, 21, 11, 0),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogCard.fromLog(
              log: importedParentLog,
              template: workoutTemplate,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verifies BOTH the download/imported icon AND the layers badge with count '3' are rendered
      expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
      expect(find.byIcon(Icons.layers_rounded), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Strength'), findsOneWidget);
    });

    testWidgets('LogCard does not render layers badge for regular logs without children', (tester) async {
      final workoutTemplate = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      final normalLog = Log(
        id: 'normal-log-test',
        templateId: 't-workout',
        name: 'Single Set',
        numeric1: 80.0,
        childCount: 0, // No children
        logTime: DateTime(2026, 10, 21, 11, 0),
        createdAt: DateTime(2026, 10, 21, 11, 0),
        updatedAt: DateTime(2026, 10, 21, 11, 0),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogCard.fromLog(
              log: normalLog,
              template: workoutTemplate,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.layers_rounded), findsNothing);
    });
  });

  group('LogsScreen Add Existing Picker Tests', () {
    testWidgets('LogsScreen.showPicker filters out grouped logs and allows multi-selection', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final workoutTemplate = Template(
        id: 't-workout',
        name: 'Workout',
        templateType: 'standard',
        allowsSelfGrouping: true,
        icon: '🏋️',
        numeric1Label: 'Weight',
        unit1Label: 'kg',
        isPinnedToDashboard: false,
      );

      final now = DateTime(2026, 10, 21, 10, 0);
      final logA = Log(
        id: 'log-a',
        templateId: 't-workout',
        name: 'Candidate Log A',
        numeric1: 50.0,
        logTime: DateTime(2026, 10, 21, 9, 0),
        createdAt: now,
        updatedAt: now,
      );
      final logB = Log(
        id: 'log-b',
        templateId: 't-workout',
        name: 'Already Attached Log B',
        numeric1: 60.0,
        logTime: DateTime(2026, 10, 21, 9, 30),
        createdAt: now,
        updatedAt: now,
      );
      final logCGrouped = Log(
        id: 'log-c-grouped',
        templateId: 't-workout',
        name: 'Another Grouped Parent Log',
        numeric1: 100.0,
        childCount: 3, // is grouped parent
        logTime: DateTime(2026, 10, 21, 10, 0),
        createdAt: now,
        updatedAt: now,
      );
      final logCurrentParent = Log(
        id: 'log-current-parent',
        templateId: 't-workout',
        name: 'Current Parent Log',
        logTime: DateTime(2026, 10, 21, 10, 30),
        createdAt: now,
        updatedAt: now,
      );

      final mockLogsBloc = MockLogsBloc();
      final mockTemplatesBloc = MockTemplatesBloc();
      final logsState = LogsState(
        logs: [logCurrentParent, logCGrouped, logB, logA],
        status: LogsStatus.success,
      );
      final templatesState = TemplatesState(
        templates: [workoutTemplate],
        status: TemplatesStatus.success,
      );

      whenListen(
        mockLogsBloc,
        Stream.value(logsState),
        initialState: logsState,
      );
      whenListen(
        mockTemplatesBloc,
        Stream.value(templatesState),
        initialState: templatesState,
      );

      Set<String>? pickedResult;

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    pickedResult = await LogsScreen.showPicker(
                      ctx,
                      parentLogId: 'log-current-parent',
                      initialSelectedLogIds: {'log-b'},
                    );
                  },
                  child: const Text('Open Picker'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open picker
      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();

      // Check title
      expect(find.textContaining('Select Logs'), findsOneWidget);

      // Verify Candidate Log A is present
      expect(find.text('Candidate Log A'), findsOneWidget);

      // Verify Already Attached Log B is present
      expect(find.text('Already Attached Log B'), findsOneWidget);

      // Verify Another Grouped Parent Log is FILTERED OUT
      expect(find.text('Another Grouped Parent Log'), findsNothing);

      // Verify Current Parent Log is FILTERED OUT
      expect(find.text('Current Parent Log'), findsNothing);

      // Tap Candidate Log A to select it as well
      await tester.tap(find.text('Candidate Log A'));
      await tester.pumpAndSettle();

      // Tap Attach in header
      await tester.tap(find.text('Attach'));
      await tester.pumpAndSettle();

      // The returned result should include both log-b (pre-selected) and log-a (newly selected)
      expect(pickedResult, isNotNull);
      expect(pickedResult, containsAll({'log-a', 'log-b'}));
    });
  });

  group('QuickLogBottomSheet Parent Groups and Child Logs UI Tests', () {
    testWidgets('Child log shows "Part of Groups" section and only "Detach" action', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1. Create parent and child in database
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('parent-g1'),
          templateId: 't-session',
          name: const Value('Main Session Group'),
          childCount: const Value(1),
          logTime: DateTime(2026, 10, 21, 8, 0),
        ),
      );
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('child-g1'),
          templateId: 't-workout',
          name: const Value('Warmup Jog'),
          numeric1: const Value(15.0),
          logTime: DateTime(2026, 10, 21, 8, 15),
        ),
      );
      await database.attachChildLogs(parentLogId: 'parent-g1', childLogIds: ['child-g1']);

      final childLog = await (database.select(database.logs)..where((l) => l.id.equals('child-g1'))).getSingle();
      final workoutTemplate = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: logsBloc),
            BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: QuickLogBottomSheet(
                template: workoutTemplate,
                existingLog: childLog,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should show 'Group'
      expect(find.text('Group'), findsOneWidget);
      expect(find.text('Main Session Group'), findsOneWidget);

      // Should have a Detach button
      expect(find.text('Detach'), findsOneWidget);
    });

    testWidgets('Parent log shows Child Logs section with Add Sub-Log button', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('parent-view-1'),
          templateId: 't-workout',
          name: const Value('Parent Workout Log'),
          childCount: const Value(0),
          logTime: DateTime(2026, 10, 21, 10, 0),
        ),
      );

      final parentLog = await (database.select(database.logs)..where((l) => l.id.equals('parent-view-1'))).getSingle();
      final workoutTemplate = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: logsBloc),
            BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: QuickLogBottomSheet(
                template: workoutTemplate,
                existingLog: parentLog,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Side-by-side row shows "Add Sub-Log"
      expect(find.text('Add Sub-Log'), findsOneWidget);

      // Tap "Add Sub-Log" in side-by-side row to reveal child logs section
      await tester.tap(find.text('Add Sub-Log'));
      await tester.pumpAndSettle();

      // Child Logs section must now be displayed
      expect(find.textContaining('Child Logs'), findsOneWidget);
      expect(find.text('Add Sub-Log'), findsOneWidget);

      // Tap "Add Sub-Log" inside section to verify options
      await tester.tap(find.text('Add Sub-Log'));
      await tester.pumpAndSettle();

      expect(find.text('Create New'), findsOneWidget);
      expect(find.text('Add Existing'), findsOneWidget);
    });

    test('Batch import with nested child logs and existing ID updates database and logRelations correctly', () async {
      // 1. Create template matching the import header
      await database.into(database.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-big-name'),
          name: 'Test with big name',
          templateType: const Value('standard'),
          numeric1Label: const Value('Value'),
        ),
      );

      // 2. Insert existing log that will be modified by the import
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('7b16276c-254d-4333-90ed-0ed5a15680bc'),
          templateId: 't-big-name',
          name: const Value('Old Name'),
          numeric1: const Value(5.0),
          logTime: DateTime(2026, 11, 17, 12, 0),
        ),
      );

      final template = await (database.select(database.templates)..where((t) => t.id.equals('t-big-name'))).getSingle();

      const importText = '''
# Universal Ledger: Test with big name
@tags: Parent Log 👨‍👧,Child Log 🧒,Nested 🔗
---
2026-11-17 17:20|New Parent Log|100|Parent Log,Nested|New parent with one existing and one new child
  -> 2026-11-17 17:02|custom1|15 #id:7b16276c-254d-4333-90ed-0ed5a15680bc
  -> 2026-11-17 17:21|New Child Log|25|Child Log,Nested|New child under new parent
''';

      final parsed = CompactImportExportService.parseCompressedFormat(
        rawText: importText,
        template: template,
      );

      expect(parsed.isValid, isTrue);
      expect(parsed.stagedLogs.length, equals(3));
      expect(parsed.stagedLogs[0].isChild, isFalse);
      expect(parsed.stagedLogs[0].childCount, equals(2)); // child count set to 2
      expect(parsed.stagedLogs[1].isChild, isTrue);
      expect(parsed.stagedLogs[1].parentCandidateId, equals(parsed.stagedLogs[0].id));
      expect(parsed.stagedLogs[1].existingLogId, equals('7b16276c-254d-4333-90ed-0ed5a15680bc'));
      expect(parsed.stagedLogs[2].isChild, isTrue);
      expect(parsed.stagedLogs[2].parentCandidateId, equals(parsed.stagedLogs[0].id));

      // 3. Dispatch BatchImportLogsRequested
      logsBloc.add(
        BatchImportLogsRequested(
          templateId: template.id,
          candidates: parsed.stagedLogs,
          newTags: parsed.newTagsToCreate,
        ),
      );
      await pumpEventQueue();

      // 4. Verify parent log in database
      final allLogs = await (database.select(database.logs)..where((l) => l.templateId.equals('t-big-name'))).get();
      expect(allLogs.length, equals(3));

      final parentLog = allLogs.firstWhere((l) => l.name == 'New Parent Log');
      expect(parentLog.numeric1, equals(40.0)); // Aggregated sum from children: 15 + 25 = 40
      expect(parentLog.childCount, equals(2)); // group child count is 2
      expect(parentLog.tag1, equals('Imported'));
      expect(parentLog.tag2, equals('Parent Log'));
      expect(parentLog.tag3, equals('Nested'));

      // 5. Verify modified existing log
      final updatedChild1 = allLogs.firstWhere((l) => l.id == '7b16276c-254d-4333-90ed-0ed5a15680bc');
      expect(updatedChild1.name, equals('custom1'));
      expect(updatedChild1.numeric1, equals(15.0));
      expect(updatedChild1.parentLogId, equals(parentLog.id));

      // 6. Verify newly inserted child log
      final newChild2 = allLogs.firstWhere((l) => l.name == 'New Child Log');
      expect(newChild2.numeric1, equals(25.0));
      expect(newChild2.parentLogId, equals(parentLog.id));

      // 7. Verify log_relations table links
      final relations = await (database.select(database.logRelations)..where((r) => r.parentLogId.equals(parentLog.id))).get();
      expect(relations.length, equals(2));
      final childIds = relations.map((r) => r.childLogId).toSet();
      expect(childIds.contains('7b16276c-254d-4333-90ed-0ed5a15680bc'), isTrue);
      expect(childIds.contains(newChild2.id), isTrue);

      // 8. Verify getChildLogsForParent returns both
      final children = await database.getChildLogsForParent(parentLog.id);
      expect(children.length, equals(2));
    });

    testWidgets('ImportPreviewScreen renders normal log cards without arrow icons for nested child logs', (tester) async {
      final template = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();
      final parentCandidate = LogImportCandidate(
        id: 'p-cand-1',
        name: 'Parent Workout',
        logTime: DateTime(2026, 11, 17, 10, 0),
        numeric1: 100,
        childCount: 1,
      );
      final childCandidate = LogImportCandidate(
        id: 'c-cand-1',
        name: 'Child Set',
        logTime: DateTime(2026, 11, 17, 10, 5),
        numeric1: 50,
        isChild: true,
        parentCandidateId: 'p-cand-1',
      );

      final validationResult = LogImportValidationResult(
        isValid: true,
        stagedLogs: [parentCandidate, childCandidate],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
            ],
            child: ImportPreviewScreen(
              template: template,
              validationResult: validationResult,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Normal log cards should be rendered
      expect(find.text('Parent Workout'), findsOneWidget);
      expect(find.text('Child Set'), findsOneWidget);

      // Verify no subdirectory arrow icon exists
      expect(find.byIcon(Icons.subdirectory_arrow_right_rounded), findsNothing);
    });

    test('Batch import with old parent, 1 old child, and 1 new child updates and inserts correctly', () async {
      // 1. Insert existing parent log in Workout category
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('p-old'),
          templateId: 't-workout',
          logTime: DateTime(2026, 11, 17, 12, 0),
          name: const Value('Old Parent'),
          numeric1: const Value(10.0),
        ),
      );

      // 2. Insert existing child log in Workout category
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('c-old'),
          templateId: 't-workout',
          logTime: DateTime(2026, 11, 17, 12, 5),
          name: const Value('Old Child'),
          numeric1: const Value(5.0),
        ),
      );

      final template = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      // 3. Import text updating Old Parent, updating Old Child, and creating New Child
      final rawImport = '''
# Universal Ledger: Workout
---
2026-11-17 12:00|Old Parent|10 #id:p-old
  -> 2026-11-17 12:05|Old Child|15 #id:c-old
  -> 2026-11-17 12:10|Brand New Child|20
''';

      final parsed = CompactImportExportService.parseCompressedFormat(
        rawText: rawImport,
        template: template,
      );

      expect(parsed.isValid, isTrue);
      expect(parsed.stagedLogs.length, equals(3));

      // 4. Dispatch BatchImportLogsRequested
      logsBloc.add(
        BatchImportLogsRequested(
          templateId: template.id,
          candidates: parsed.stagedLogs,
          newTags: parsed.newTagsToCreate,
        ),
      );
      await pumpEventQueue();

      // 5. Verify parent log updated
      final parentLog = await (database.select(database.logs)..where((l) => l.id.equals('p-old'))).getSingle();
      expect(parentLog.numeric1, equals(35.0)); // SUM: 15 + 20 = 35
      expect(parentLog.childCount, equals(2)); // 2 children

      // 6. Verify old child updated
      final oldChild = await (database.select(database.logs)..where((l) => l.id.equals('c-old'))).getSingle();
      expect(oldChild.numeric1, equals(15.0));
      expect(oldChild.parentLogId, equals('p-old'));

      // 7. Verify new child inserted
      final newChild = await (database.select(database.logs)..where((l) => l.name.equals('Brand New Child'))).getSingle();
      expect(newChild.numeric1, equals(20.0));
      expect(newChild.parentLogId, equals('p-old'));

      // 8. Verify database child query
      final children = await database.getChildLogsForParent('p-old');
      expect(children.length, equals(2));
    });

    test('Moving an existing child from Parent A to Parent B detaches from A and links to B', () async {
      // 1. Insert Parent A with Child X
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('p-a'),
          templateId: 't-workout',
          logTime: DateTime(2026, 11, 17, 10, 0),
          name: const Value('Parent A'),
          numeric1: const Value(50.0),
          childCount: const Value(1),
        ),
      );
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('c-x'),
          templateId: 't-workout',
          logTime: DateTime(2026, 11, 17, 10, 5),
          name: const Value('Child X'),
          numeric1: const Value(50.0),
          parentLogId: const Value('p-a'),
        ),
      );
      await database.into(database.logRelations).insert(
        LogRelationsCompanion.insert(
          parentLogId: 'p-a',
          childLogId: 'c-x',
        ),
      );

      final template = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      // 2. Import text creating Parent B and attaching Child X to Parent B
      final rawImport = '''
# Universal Ledger: Workout
---
2026-11-17 11:00|Parent B|0
  -> 2026-11-17 10:05|Child X|50 #id:c-x
''';

      final parsed = CompactImportExportService.parseCompressedFormat(
        rawText: rawImport,
        template: template,
      );

      logsBloc.add(
        BatchImportLogsRequested(
          templateId: template.id,
          candidates: parsed.stagedLogs,
          newTags: parsed.newTagsToCreate,
        ),
      );
      await pumpEventQueue();

      // 3. Parent A should now have 0 children
      final parentA = await (database.select(database.logs)..where((l) => l.id.equals('p-a'))).getSingle();
      expect(parentA.childCount, equals(0));
      final childrenA = await database.getChildLogsForParent('p-a');
      expect(childrenA.isEmpty, isTrue);

      // 4. Parent B should now have Child X
      final parentB = await (database.select(database.logs)..where((l) => l.name.equals('Parent B'))).getSingle();
      expect(parentB.childCount, equals(1));
      final childrenB = await database.getChildLogsForParent(parentB.id);
      expect(childrenB.length, equals(1));
      expect(childrenB.first.id, equals('c-x'));
      expect(childrenB.first.parentLogId, equals(parentB.id));
    });

    test('parseCompressedFormat preserves existing log tags and notes if omitted in compact update line', () async {
      final template = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();
      final existingDbLog = Log(
        id: 'old-log-uuid',
        templateId: 't-workout',
        logTime: DateTime(2026, 11, 17, 9, 0),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        name: 'Bench Press',
        numeric1: 80.0,
        tag1: 'Chest',
        tag2: 'Upper Body',
        string1: 'Felt very smooth',
      );

      // Line updates amount to 85 but omits tags and notes
      const rawText = '''
# Universal Ledger: Workout
---
2026-11-17 09:00|Bench Press|85 #id:old-log-uuid
''';

      final parsed = CompactImportExportService.parseCompressedFormat(
        rawText: rawText,
        template: template,
        existingLogs: [existingDbLog],
      );

      expect(parsed.isValid, isTrue);
      expect(parsed.stagedLogs.length, equals(1));
      final candidate = parsed.stagedLogs.first;
      expect(candidate.numeric1, equals(85.0)); // updated
      expect(candidate.tags.contains('Chest'), isTrue); // preserved from DB
      expect(candidate.tags.contains('Upper Body'), isTrue); // preserved from DB
      expect(candidate.tags.contains('Imported'), isTrue); // system tag added
      expect(candidate.notes, equals('Felt very smooth')); // preserved from DB
    });

    test('Batch import completely replaces existing parent log: pasting parent without child logs detaches all children and makes it a normal log', () async {
      // 1. Insert parent with 2 children in DB
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('p-orig'),
          templateId: 't-workout',
          logTime: DateTime(2026, 11, 17, 10, 0),
          name: const Value('Original Parent'),
          numeric1: const Value(100.0),
          childCount: const Value(2),
        ),
      );
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('c-orig-1'),
          templateId: 't-workout',
          logTime: DateTime(2026, 11, 17, 10, 5),
          name: const Value('Child 1'),
          numeric1: const Value(50.0),
          parentLogId: const Value('p-orig'),
        ),
      );
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('c-orig-2'),
          templateId: 't-workout',
          logTime: DateTime(2026, 11, 17, 10, 10),
          name: const Value('Child 2'),
          numeric1: const Value(50.0),
          parentLogId: const Value('p-orig'),
        ),
      );
      await database.into(database.logRelations).insert(
        LogRelationsCompanion.insert(parentLogId: 'p-orig', childLogId: 'c-orig-1'),
      );
      await database.into(database.logRelations).insert(
        LogRelationsCompanion.insert(parentLogId: 'p-orig', childLogId: 'c-orig-2'),
      );

      final template = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      // 2. Import pastes ONLY the parent log without its child logs
      final rawImport = '''
# Universal Ledger: Workout
---
2026-11-17 10:00|Original Parent|120 #id:p-orig
''';

      final parsed = CompactImportExportService.parseCompressedFormat(
        rawText: rawImport,
        template: template,
      );

      logsBloc.add(
        BatchImportLogsRequested(
          templateId: template.id,
          candidates: parsed.stagedLogs,
          newTags: parsed.newTagsToCreate,
        ),
      );
      await pumpEventQueue();

      // 3. Parent should now be a normal standalone log (childCount == 0, numeric6 == null, 0 child relations)
      final parent = await (database.select(database.logs)..where((l) => l.id.equals('p-orig'))).getSingle();
      expect(parent.childCount, equals(0));
      expect(parent.numeric6, isNull);
      final childrenOfParent = await database.getChildLogsForParent('p-orig');
      expect(childrenOfParent.isEmpty, isTrue);

      // 4. Previous children should now be standalone (parentLogId == null)
      final child1 = await (database.select(database.logs)..where((l) => l.id.equals('c-orig-1'))).getSingle();
      expect(child1.parentLogId, isNull);
      final child2 = await (database.select(database.logs)..where((l) => l.id.equals('c-orig-2'))).getSingle();
      expect(child2.parentLogId, isNull);
    });

    testWidgets('Tapping candidate parent or child in ImportPreviewScreen displays Child Logs box and Group box in review sheet', (tester) async {
      final template = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();
      final parentCandidate = LogImportCandidate(
        id: 'cand-parent',
        name: 'Review Parent',
        logTime: DateTime(2026, 11, 17, 10, 0),
        numeric1: 100,
        childCount: 1,
      );
      final childCandidate = LogImportCandidate(
        id: 'cand-child',
        name: 'Review Child',
        logTime: DateTime(2026, 11, 17, 10, 5),
        numeric1: 50,
        isChild: true,
        parentCandidateId: 'cand-parent',
      );

      final validationResult = LogImportValidationResult(
        isValid: true,
        stagedLogs: [parentCandidate, childCandidate],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
            ],
            child: ImportPreviewScreen(
              template: template,
              validationResult: validationResult,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap parent card to review
      await tester.tap(find.text('Review Parent'));
      await tester.pumpAndSettle();

      // Child Logs box should be visible with child candidate listed
      expect(find.textContaining('Child Logs (1)'), findsOneWidget);
      expect(find.descendant(of: find.byType(QuickLogBottomSheet), matching: find.text('Review Child')), findsOneWidget);

      // Close bottom sheet
      Navigator.of(tester.element(find.byType(QuickLogBottomSheet))).pop();
      await tester.pumpAndSettle();

      // Tap child card to review
      await tester.tap(find.text('Review Child'));
      await tester.pumpAndSettle();

      // Group box should be visible with parent candidate listed
      expect(find.text('Group'), findsOneWidget);
      expect(find.descendant(of: find.byType(QuickLogBottomSheet), matching: find.text('Review Parent')), findsOneWidget);
    });

    testWidgets('Copying an old parent log creates a new child log with current logTime', (tester) async {
      final oldTime = DateTime.now().subtract(const Duration(days: 30));
      late Template nutritionTpl;
      late Log oldParent;

      await tester.runAsync(() async {
        nutritionTpl = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

        await database.into(database.logs).insert(
          LogsCompanion.insert(
            id: const Value('old-parent'),
            templateId: nutritionTpl.id,
            name: const Value('Old Meal'),
            logTime: oldTime,
            numeric1: const Value(500.0),
            childCount: const Value(1),
          ),
        );
        await database.into(database.logs).insert(
          LogsCompanion.insert(
            id: const Value('old-child'),
            templateId: 't-set',
            name: const Value('Old Finance Child'),
            parentLogId: const Value('old-parent'),
            logTime: oldTime,
            numeric1: const Value(250.0),
          ),
        );
        await database.into(database.logRelations).insert(
          LogRelationsCompanion.insert(parentLogId: 'old-parent', childLogId: 'old-child'),
        );

        oldParent = await (database.select(database.logs)..where((l) => l.id.equals('old-parent'))).getSingle();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
            ],
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    QuickLogBottomSheet.show(
                      context,
                      template: nutritionTpl,
                      copiedFromLog: oldParent,
                    );
                  },
                  child: const Text('Copy Old'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Copy Old'));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Confirm saving the copied log
      await tester.tap(find.text('Confirm'));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      await tester.pump();

      final allLogs = await tester.runAsync(
        () => database.select(database.logs).get(),
      );
      final newChildren = allLogs!.where((l) => l.name == 'Old Finance Child' && l.id != 'old-child').toList();
      expect(newChildren.length, equals(1));
      final newChild = newChildren.first;
      expect(newChild.parentLogId, isNot('old-parent'));
      // New child logTime must be recent (not 30 days ago)
      expect(newChild.logTime.difference(oldTime).inDays, greaterThan(20));
    });
  });
}
