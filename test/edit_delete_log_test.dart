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
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';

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

class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState> implements TemplatesBloc {}
class MockLogsBloc extends MockBloc<LogsEvent, LogsState> implements LogsBloc {}

void main() {
  late FakeLogsBloc fakeLogsBloc;
  late MockTemplatesBloc mockTemplatesBloc;

  final gymTemplate = Template(
    id: 't-gym',
    name: 'Gym',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🏋️',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
    numeric2Label: 'Reps',
    unit2Label: 'reps',
    displayFormat: '[Weight] [kg] • [Reps] [reps]',
    isPinnedToDashboard: false,
  );

  final existingLog = Log(
    id: 'log-123',
    templateId: 't-gym',
    name: 'Bench Press',
    numeric1: 80.0,
    numeric2: 10.0,
    string1: 'Felt strong',
    logTime: DateTime.now().subtract(const Duration(days: 1)),
    createdAt: DateTime.now().subtract(const Duration(days: 1)),
    updatedAt: DateTime.now().subtract(const Duration(days: 1)),
  );

  setUp(() {
    fakeLogsBloc = FakeLogsBloc();
    mockTemplatesBloc = MockTemplatesBloc();

    whenListen(
      mockTemplatesBloc,
      Stream.fromIterable([TemplatesState(templates: [gymTemplate])]),
      initialState: TemplatesState(templates: [gymTemplate]),
    );
  });

  group('EditLogBottomSheet Tests', () {
    testWidgets('Renders pre-populated log details, labels, and units', (tester) async {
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
                template: gymTemplate,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify category name and title
      expect(find.text('Gym'), findsWidgets);
      expect(find.text('Edit Log Entry'), findsOneWidget);

      // Verify prefilled name and notes
      expect(find.text('Bench Press'), findsWidgets);
      expect(find.text('Felt strong'), findsOneWidget);

      // Verify field tabs with pre-populated values
      expect(find.text('Weight (80)'), findsOneWidget);
      expect(find.text('Reps (10)'), findsOneWidget);

      // Verify active field centered display
      expect(find.text('80'), findsOneWidget);
      expect(find.text('kg'), findsOneWidget);

      // Verify Action buttons (Delete icon in header & Save Changes button)
      expect(find.byTooltip('Delete Entry'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Save Changes'), findsOneWidget);
    });

    testWidgets('Modifying values and tapping Save Changes dispatches UpdateLogRequested', (tester) async {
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
                template: gymTemplate,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap numeric display to open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Modify active field ('Weight' starting with 80) using keypad:
      // Tap backspace (80 -> 8), then '5' (-> 85), then '.' (-> 85.), then '5' (-> 85.5)
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '5').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '.').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '5').first);
      await tester.pumpAndSettle();

      // Find name field ('Bench Press') and change to 'Incline Press'
      final nameField = find.widgetWithText(TextField, 'Bench Press');
      expect(nameField, findsOneWidget);
      await tester.enterText(nameField, 'Incline Press');
      await tester.pumpAndSettle();

      // Tap Save Changes
      final saveBtn = find.widgetWithText(ElevatedButton, 'Save Changes');
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Verify UpdateLogRequested event
      expect(fakeLogsBloc.lastAddedEvent, isA<UpdateLogRequested>());
      final event = fakeLogsBloc.lastAddedEvent as UpdateLogRequested;
      expect(event.id, 'log-123');
      expect(event.templateId, 't-gym');
      expect(event.name, 'Incline Press');
      expect(event.numeric1, 85.5);
      expect(event.numeric2, 10.0);
      expect(event.string1, 'Felt strong');
    });

    testWidgets('Tapping delete button shows confirmation dialog, cancelling does not delete', (tester) async {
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
                template: gymTemplate,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Delete Entry icon in header
      final deleteBtn = find.byTooltip('Delete Entry');
      expect(deleteBtn, findsOneWidget);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      // Confirmation dialog should appear
      expect(find.text('Delete Log Entry?'), findsOneWidget);
      expect(find.text('Are you sure you want to delete this log? This action cannot be undone.'), findsOneWidget);

      // Tap Cancel
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();

      // Dialog is dismissed and no delete event dispatched
      expect(find.text('Delete Log Entry?'), findsNothing);
      expect(fakeLogsBloc.lastAddedEvent, isNull);
    });

    testWidgets('Confirming delete in dialog dispatches DeleteLogRequested', (tester) async {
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
                template: gymTemplate,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap header delete icon
      final headerTrash = find.byTooltip('Delete Entry');
      expect(headerTrash, findsOneWidget);
      await tester.tap(headerTrash);
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Delete Log Entry?'), findsOneWidget);

      // Tap Delete
      final confirmDeleteBtn = find.widgetWithText(FilledButton, 'Delete');
      await tester.tap(confirmDeleteBtn);
      await tester.pumpAndSettle();

      // DeleteLogRequested should be dispatched
      expect(fakeLogsBloc.lastAddedEvent, isA<DeleteLogRequested>());
      final event = fakeLogsBloc.lastAddedEvent as DeleteLogRequested;
      expect(event.logId, 'log-123');
    });
  });

  group('LogsScreen Edit Log Integration Tests', () {
    testWidgets('Tapping a LogCard on LogsScreen opens EditLogBottomSheet directly', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockLogsBloc = MockLogsBloc();
      final logsState = LogsState(logs: [existingLog], status: LogsStatus.success);

      whenListen(
        mockLogsBloc,
        Stream.fromIterable([logsState]),
        initialState: logsState,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: const LogsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the log card exists
      expect(find.text('Bench Press'), findsOneWidget);

      // Tap on the LogCard -> opens EditLogBottomSheet
      await tester.tap(find.text('Bench Press'));
      await tester.pumpAndSettle();

      // EditLogBottomSheet should open with 'Edit Log Entry' and 'Save Changes'
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
      expect(find.text('Edit Log Entry'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Save Changes'), findsOneWidget);
    });
  });

  group('LogsBloc Database Operations Tests', () {
    late AppDatabase database;
    late LogsBloc logsBloc;

    setUp(() async {
      database = AppDatabase(NativeDatabase.memory());
      // Seed template
      await database.into(database.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-gym'),
          name: 'Gym',
          templateType: const Value('standard'),
          numeric1Label: const Value('Weight'),
          unit1Label: const Value('kg'),
        ),
      );

      // Seed initial log
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-1'),
          templateId: 't-gym',
          logTime: DateTime(2026, 10, 15, 12, 0),
          name: const Value('Old Name'),
          numeric1: const Value(50.0),
        ),
      );

      logsBloc = LogsBloc(database: database);
    });

    tearDown(() async {
      await logsBloc.close();
      await database.close();
    });

    test('UpdateLogRequested updates log in database and reloads logs', () async {
      logsBloc.add(
        UpdateLogRequested(
          id: 'log-1',
          templateId: 't-gym',
          logTime: DateTime(2026, 10, 15, 14, 0),
          name: 'Updated Workout',
          numeric1: 65.5,
          string1: 'Great session',
        ),
      );

      await expectLater(
        logsBloc.stream,
        emitsInOrder([
          predicate<LogsState>((s) => s.status == LogsStatus.loading),
          predicate<LogsState>((s) => s.status == LogsStatus.success),
          predicate<LogsState>((s) => s.status == LogsStatus.loading),
          predicate<LogsState>((s) =>
              s.status == LogsStatus.success &&
              s.logs.length == 1 &&
              s.logs.first.name == 'Updated Workout' &&
              s.logs.first.numeric1 == 65.5),
        ]),
      );

      // Also verify database directly
      final dbLogs = await database.select(database.logs).get();
      expect(dbLogs.length, 1);
      expect(dbLogs.first.name, 'Updated Workout');
      expect(dbLogs.first.numeric1, 65.5);
      expect(dbLogs.first.string1, 'Great session');
    });

    test('DeleteLogRequested removes log from database and reloads logs', () async {
      logsBloc.add(const DeleteLogRequested(logId: 'log-1'));

      await expectLater(
        logsBloc.stream,
        emitsInOrder([
          predicate<LogsState>((s) => s.status == LogsStatus.loading),
          predicate<LogsState>((s) => s.status == LogsStatus.success),
          predicate<LogsState>((s) => s.status == LogsStatus.loading),
          predicate<LogsState>((s) => s.status == LogsStatus.success && s.logs.isEmpty),
        ]),
      );

      // Verify database directly
      final dbLogs = await database.select(database.logs).get();
      expect(dbLogs, isEmpty);
    });
  });
}
