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
    test('Self-grouping aggregates child values (SUM, AVG, MAX) and sets child count on numeric6', () async {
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
      expect(parent.numeric6, equals(2.0));   // Count: 2 child logs
    });

    test('Mixed-category grouping preserves parent numerics and only updates numeric6 count', () async {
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
      // numeric6 increments to 2
      expect(parent.numeric6, equals(2.0));
    });

    test('Detaching a child recalculates parent group values', () async {
      // Seed parent + 2 children
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('parent-w2'),
          templateId: 't-workout',
          numeric1: const Value(170.0),
          numeric6: const Value(2.0),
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
      expect(parent.numeric6, equals(1.0));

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
      expect(parent.numeric6, equals(0.0));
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
        numeric6: 5.0, // 5 children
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

    testWidgets('LogCard does not render layers badge for regular logs without children', (tester) async {
      final workoutTemplate = await (database.select(database.templates)..where((t) => t.id.equals('t-workout'))).getSingle();

      final normalLog = Log(
        id: 'normal-log-test',
        templateId: 't-workout',
        name: 'Single Set',
        numeric1: 80.0,
        numeric6: 0.0, // No children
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
        numeric6: 3.0, // is grouped parent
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
          numeric6: const Value(1.0),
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

      // Should show 'Part of Groups (1)'
      expect(find.textContaining('Part of Groups'), findsOneWidget);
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
          numeric6: const Value(0.0),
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

      expect(find.text('Create New Log'), findsOneWidget);
      expect(find.text('Add Existing Logs'), findsOneWidget);
    });
  });
}
