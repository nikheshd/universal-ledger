import 'package:bloc_test/bloc_test.dart';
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
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/utils/planned_log_helper.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState> implements TemplatesBloc {}

class FakeLogsBloc extends Fake implements LogsBloc {
  LogsEvent? lastAddedEvent;
  @override
  LogsState state;
  @override
  Stream<LogsState> get stream => Stream.value(state);
  @override
  final AppDatabase database;

  FakeLogsBloc({required this.state, AppDatabase? db})
      : database = db ?? AppDatabase(NativeDatabase.memory());

  @override
  void add(LogsEvent event) {
    lastAddedEvent = event;
  }
}

class FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  RepetitiveLogsEvent? lastAddedEvent;
  @override
  RepetitiveLogsState state;
  @override
  Stream<RepetitiveLogsState> get stream => const Stream.empty();

  FakeRepetitiveLogsBloc({required this.state});

  @override
  void add(RepetitiveLogsEvent event) {
    lastAddedEvent = event;
  }
}

void main() {
  late FakeLogsBloc fakeLogsBloc;
  late MockTemplatesBloc mockTemplatesBloc;
  late FakeRepetitiveLogsBloc fakeRepetitiveLogsBloc;

  final testTemplate = Template(
    id: 'tpl-subs',
    name: 'Subscriptions',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '💳',
    colorSeed: 0xFF4CAF50,
    numeric1Label: 'Price',
    unit1Label: 'usd',
    isPinnedToDashboard: false,
  );

  final now = DateTime.now();
  final pastDate = now.subtract(const Duration(days: 2));

  final historicalLog = Log(
    id: 'log-1',
    templateId: 'tpl-subs',
    name: 'Netflix 1st Installment',
    numeric1: 15.99,
    tag1: 'Repetitive',
    logTime: pastDate,
    createdAt: pastDate,
    updatedAt: pastDate,
  );

  final dueSchedule = RepetitiveLog(
    id: 'rep-due-1',
    templateId: 'tpl-subs',
    name: 'Spotify Due Today',
    frequency: 'monthly',
    startDate: pastDate,
    completedCount: 1,
    totalCount: 12,
    nextDueDate: now,
    numeric1: 9.99,
    tag1: 'Repetitive',
    isActive: true,
    createdAt: pastDate,
    updatedAt: pastDate,
  );

  final futureSchedule = RepetitiveLog(
    id: 'rep-future-1',
    templateId: 'tpl-subs',
    name: 'Netflix Future',
    frequency: 'monthly',
    startDate: pastDate,
    completedCount: 1,
    totalCount: 12,
    nextDueDate: now.add(const Duration(days: 4)),
    numeric1: 15.99,
    tag1: 'Repetitive',
    isActive: true,
    createdAt: pastDate,
    updatedAt: pastDate,
  );

  final dueScheduledInstallment = ScheduledLog(
    id: 'sched-due-1',
    templateId: 'tpl-subs',
    name: 'Spotify Due Today',
    scheduledDate: now,
    numeric1: 9.99,
    tag1: 'Repetitive',
    repetitiveLogId: 'rep-due-1',
    installmentIndex: 2,
    createdAt: pastDate,
    updatedAt: pastDate,
  );

  late AppDatabase sharedTestDb;

  setUp(() async {
    LogsScreen.resetSessionFilters();
    sharedTestDb = AppDatabase(NativeDatabase.memory());
    await sharedTestDb.into(sharedTestDb.templates).insert(
      TemplatesCompanion.insert(
        id: Value(testTemplate.id),
        name: testTemplate.name,
      ),
    );
    await sharedTestDb.into(sharedTestDb.repetitiveLogs).insert(
      dueSchedule.toCompanion(true),
    );
    await sharedTestDb.into(sharedTestDb.repetitiveLogs).insert(
      futureSchedule.toCompanion(true),
    );

    fakeLogsBloc = FakeLogsBloc(
      state: LogsState(
        status: LogsStatus.success,
        logs: [historicalLog],
        scheduledLogs: [dueScheduledInstallment],
      ),
      db: sharedTestDb,
    );
    mockTemplatesBloc = MockTemplatesBloc();
    fakeRepetitiveLogsBloc = FakeRepetitiveLogsBloc(
      state: RepetitiveLogsState(
        status: RepetitiveLogsStatus.success,
        repetitiveLogs: [dueSchedule, futureSchedule],
      ),
    );

    whenListen(
      mockTemplatesBloc,
      Stream.value(TemplatesState(templates: [testTemplate])),
      initialState: TemplatesState(templates: [testTemplate]),
    );
  });

  Widget buildApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
          BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
          BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepetitiveLogsBloc),
        ],
        child: Scaffold(body: child),
      ),
    );
  }

  group('Repetitive Logs Workflow Tests', () {
    testWidgets('LogsScreen renders Logs and Upcoming tabs with count badge', (tester) async {
      await tester.pumpWidget(buildApp(const LogsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Logs'), findsWidgets);
      expect(find.text('Upcoming'), findsWidgets);
      // Upcoming tab displays badge with total active schedules count (2)
      expect(find.text('2'), findsWidgets);
    });

    testWidgets('Logs tab stacks due scheduled installment at the top with tick button and Repetitive tag', (tester) async {
      await tester.pumpWidget(buildApp(const LogsScreen()));
      await tester.pumpAndSettle();

      // Stacked "Due Today" section is rendered
      expect(find.text('Due Today • Installment #2'), findsOneWidget);
      expect(find.text('Spotify Due Today'), findsOneWidget);

      // The historical log is also rendered below
      expect(find.text('Netflix 1st Installment'), findsOneWidget);

      // Tick button is rendered to the left of the due log card
      final tickBtn = find.byKey(const Key('confirm_due_log_sched-due-1'));
      expect(tickBtn, findsOneWidget);

      // Tapping tick button dispatches ConfirmScheduledLogRequested
      await tester.tap(tickBtn);
      await tester.pumpAndSettle();

      expect(fakeLogsBloc.lastAddedEvent, isA<ConfirmScheduledLogRequested>());
      final event = fakeLogsBloc.lastAddedEvent as ConfirmScheduledLogRequested;
      expect(event.scheduledLogId, 'sched-due-1');
    });

    testWidgets('Switching to Upcoming tab displays all upcoming schedules with progress badge and reload button', (tester) async {
      await tester.pumpWidget(buildApp(const LogsScreen()));
      await tester.pumpAndSettle();

      // Switch to Upcoming tab
      await tester.tap(find.text('Upcoming').first);
      await tester.pumpAndSettle();

      // In Upcoming tab, both schedules are visible
      expect(find.text('Spotify Due Today'), findsOneWidget);
      expect(find.text('Netflix Future'), findsOneWidget);

      // Progress badges: #1/12 (completed 1 of 12)
      expect(find.text('#1/12'), findsWidgets);

      // Upcoming reload button
      final upcomingReload = find.byKey(const Key('upcoming_reload_button_rep-future-1'));
      expect(upcomingReload, findsOneWidget);

      // Tapping upcoming reload directly logs the installment and opens edit view in normal logs tab
      await tester.tap(upcomingReload);
      await tester.pumpAndSettle();

      expect(fakeRepetitiveLogsBloc.lastAddedEvent, isA<LoadRepetitiveLogsRequested>());
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
    });

    testWidgets('Tapping scheduled installment card opens unified QuickLogBottomSheet with scheduled details', (tester) async {
      await tester.pumpWidget(buildApp(const LogsScreen()));
      await tester.pumpAndSettle();

      // Tap on Spotify Due Today card
      await tester.tap(find.text('Spotify Due Today'));
      await tester.pumpAndSettle();

      // Unified edit view (QuickLogBottomSheet)
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
      expect(find.text('Spotify Due Today'), findsWidgets);
      expect(find.byKey(const Key('delete_log_button')), findsOneWidget);
    });

    testWidgets('QuickLogBottomSheet allows toggling Repetitive Log and dispatches CreateRepetitiveLogRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          QuickLogBottomSheet(template: testTemplate),
        ),
      );
      await tester.pumpAndSettle();

      // Enter Log Name
      final nameField = find.widgetWithText(TextField, 'Log Name (e.g. Dining, Lunch)');
      expect(nameField, findsOneWidget);
      await tester.enterText(nameField, 'Gym Membership');
      await tester.pumpAndSettle();

      // Toggle Repetitive Log
      await tester.tap(find.text('Repetitive Log').first);
      await tester.pumpAndSettle();

      expect(find.text('Frequency'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);

      // Enter Count
      final countField = find.widgetWithText(TextField, 'Count *');
      expect(countField, findsOneWidget);
      await tester.enterText(countField, '12');
      await tester.pumpAndSettle();

      // Tap Confirm
      final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm');
      expect(confirmBtn, findsOneWidget);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Verify CreateRepetitiveLogRequested was dispatched with 12 repetitions and frequency monthly
      expect(fakeRepetitiveLogsBloc.lastAddedEvent, isA<CreateRepetitiveLogRequested>());
      final event = fakeRepetitiveLogsBloc.lastAddedEvent as CreateRepetitiveLogRequested;
      expect(event.name, 'Gym Membership');
      expect(event.frequency, 'monthly');
      expect(event.totalCount, 12);
    });

    testWidgets('Monthly repetition has numbers 1-28 calendar popup and Yearly has Month and Date popup', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          QuickLogBottomSheet(template: testTemplate),
        ),
      );
      await tester.pumpAndSettle();

      // Toggle Repetitive Log
      await tester.tap(find.text('Repetitive Log').first);
      await tester.pumpAndSettle();

      // Default is Monthly: verifies frequency dropdown and schedule selector in same row
      expect(find.byKey(const ValueKey('freq_RepetitionFrequency.monthly')), findsOneWidget);
      expect(find.byKey(const Key('repetitive_schedule_selector_button')), findsOneWidget);

      // Tap schedule selector to open 1-28 calendar grid dialog
      await tester.tap(find.byKey(const Key('repetitive_schedule_selector_button')));
      await tester.pumpAndSettle();

      expect(find.text('Repeat on Day of Month'), findsOneWidget);
      expect(find.byKey(const Key('repetitive_dom_1')), findsOneWidget);
      expect(find.byKey(const Key('repetitive_dom_28')), findsOneWidget);

      // Select day 15
      await tester.tap(find.byKey(const Key('repetitive_dom_15')));
      await tester.pumpAndSettle();

      // Dialog dismissed and day 15 is selected
      expect(find.text('Repeat on Day of Month'), findsNothing);
      expect(find.text('15th'), findsOneWidget);

      // Switch Frequency to Yearly via dropdown
      await tester.tap(find.byKey(const ValueKey('freq_RepetitionFrequency.monthly')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yearly').last);
      await tester.pumpAndSettle();

      // Yearly displays schedule selector in same row, tap to open yearly picker
      expect(find.byKey(const Key('repetitive_schedule_selector_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('repetitive_schedule_selector_button')));
      await tester.pumpAndSettle();

      expect(find.text('Repeat Every Year On'), findsOneWidget);
      expect(find.text('November'), findsWidgets); // current month
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('Upcoming log can be edited and dispatches UpdateRepetitiveLogRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          QuickLogBottomSheet(
            template: testTemplate,
            existingRepetitiveLog: futureSchedule,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header indicates editing repetitive schedule
      expect(find.text('Edit Repetitive Schedule'), findsOneWidget);
      // Pre-populated log name
      expect(find.text('Netflix Future'), findsOneWidget);

      // Modify log name
      final nameField = find.widgetWithText(TextField, 'Log Name (e.g. Dining, Lunch)');
      await tester.enterText(nameField, 'Netflix Premium 4K');
      await tester.pumpAndSettle();

      // Confirm update
      final updateBtn = find.widgetWithText(ElevatedButton, 'Update Schedule');
      expect(updateBtn, findsOneWidget);
      await tester.tap(updateBtn);
      await tester.pumpAndSettle();

      expect(fakeRepetitiveLogsBloc.lastAddedEvent, isA<UpdateRepetitiveLogRequested>());
      final event = fakeRepetitiveLogsBloc.lastAddedEvent as UpdateRepetitiveLogRequested;
      expect(event.id, 'rep-future-1');
      expect(event.name, 'Netflix Premium 4K');
      expect(event.nextDueDate, isNotNull);
    });

    test('RepetitiveLogsBloc correctly updates repetitive schedule and emits updated state', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final bloc = RepetitiveLogsBloc(database: db);

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-subs'),
          name: 'Subscriptions',
        ),
      );

      bloc.add(
        CreateRepetitiveLogRequested(
          templateId: 't-subs',
          name: 'Gym',
          frequency: 'monthly',
          dayOfMonth: 15,
          startDate: DateTime(2026, 11, 1),
          numeric1: 50.0,
        ),
      );
      await pumpEventQueue();

      expect(bloc.state.activeRepetitiveLogs.length, equals(1));
      final rep = bloc.state.activeRepetitiveLogs.first;
      expect(rep.name, equals('Gym'));
      expect(rep.numeric1, equals(50.0));

      final newDue = DateTime(2026, 12, 20);
      bloc.add(
        UpdateRepetitiveLogRequested(
          id: rep.id,
          templateId: rep.templateId,
          name: 'Premium Gym',
          frequency: 'monthly',
          dayOfMonth: 20,
          startDate: rep.startDate,
          nextDueDate: newDue,
          numeric1: 75.0,
        ),
      );
      await pumpEventQueue();

      expect(bloc.state.activeRepetitiveLogs.length, equals(1));
      final updated = bloc.state.activeRepetitiveLogs.first;
      expect(updated.name, equals('Premium Gym'));
      expect(updated.numeric1, equals(75.0));
      expect(updated.dayOfMonth, equals(20));
      expect(updated.nextDueDate, equals(newDue));

      await bloc.close();
      await db.close();
    });

    test('RepetitiveLogsBloc ensures Repetitive tag is always placed first before any custom tags', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final bloc = RepetitiveLogsBloc(database: db);

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-subs'),
          name: 'Subscriptions',
        ),
      );

      final todayDay = DateTime.now().day <= 28 ? DateTime.now().day : 28;
      // Create with custom tags where 'Fitness' is tag1 and 'Cardio' is tag2
      bloc.add(
        CreateRepetitiveLogRequested(
          templateId: 't-subs',
          name: 'Gym',
          frequency: 'monthly',
          dayOfMonth: todayDay,
          startDate: DateTime.now(),
          numeric1: 50.0,
          tag1: 'Fitness',
          tag2: 'Cardio',
        ),
      );
      await pumpEventQueue();

      // Verify schedule has 'Repetitive' as tag1
      final rep = bloc.state.activeRepetitiveLogs.first;
      expect(rep.tag1, equals('Repetitive'));
      expect(rep.tag2, equals('Fitness'));
      expect(rep.tag3, equals('Cardio'));

      // Verify 1st installment in scheduledLogs has 'Repetitive' as tag1
      final scheduled = await db.select(db.scheduledLogs).get();
      expect(scheduled.length, equals(1));
      expect(scheduled.first.tag1, equals('Repetitive'));
      expect(scheduled.first.tag2, equals('Fitness'));
      expect(scheduled.first.tag3, equals('Cardio'));

      // Log next installment
      bloc.add(LogInstallmentRequested(repetitiveLogId: rep.id));
      await pumpEventQueue();

      final updatedScheduled = await db.select(db.scheduledLogs).get();
      expect(updatedScheduled.length, equals(2));
      expect(updatedScheduled.last.tag1, equals('Repetitive'));
      expect(updatedScheduled.last.tag2, equals('Fitness'));
      expect(updatedScheduled.last.tag3, equals('Cardio'));

      await bloc.close();
      await db.close();
    });

    test('Logging repetitive installment creates normal log with current datetime as logTime', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final bloc = RepetitiveLogsBloc(database: db);

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-subs'),
          name: 'Subscriptions',
        ),
      );

      final futureInstallmentDate = DateTime(2027, 1, 15, 10, 0);
      await db.into(db.repetitiveLogs).insert(
        RepetitiveLogsCompanion.insert(
          id: const Value('rep-test-now'),
          templateId: 't-subs',
          name: const Value('Internet'),
          frequency: 'monthly',
          startDate: DateTime(2026, 11, 1),
          nextDueDate: futureInstallmentDate,
          numeric1: const Value(60.0),
        ),
      );

      final before = DateTime.now().subtract(const Duration(seconds: 2));
      bloc.add(const LogInstallmentRequested(repetitiveLogId: 'rep-test-now'));
      await pumpEventQueue();
      final after = DateTime.now().add(const Duration(seconds: 2));

      // Verify installment created in database.scheduledLogs and confirmed with current datetime as logTime
      final scheduled = await db.select(db.scheduledLogs).get();
      expect(scheduled.length, equals(1));
      final logged = await db.confirmScheduledLog(scheduled.first.id);
      expect(logged.name, equals('Internet'));
      expect(logged.numeric1, equals(60.0));
      // logTime must be current datetime (between before and after), NOT futureInstallmentDate (2027)
      expect(logged.logTime.isAfter(before), isTrue);
      expect(logged.logTime.isBefore(after), isTrue);
      expect(logged.logTime.year, isNot(equals(2027)));

      await bloc.close();
      await db.close();
    });

    testWidgets('Discard confirmation dialog shows when user makes input, but pops silently when clean', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1. Without input: tapping close pops silently without dialog
      bool wasPopped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepetitiveLogsBloc),
            ],
            child: Navigator(
              onDidRemovePage: (page) {
                wasPopped = true;
              },
              pages: [
                MaterialPage(child: Scaffold(body: QuickLogBottomSheet(template: testTemplate))),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Close button
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(wasPopped, isTrue);
      expect(find.text('Discard log?'), findsNothing);

      // 2. With input: tapping close prompts confirmation dialog
      wasPopped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepetitiveLogsBloc),
            ],
            child: Navigator(
              onDidRemovePage: (page) {
                wasPopped = true;
              },
              pages: [
                MaterialPage(child: Scaffold(body: QuickLogBottomSheet(template: testTemplate))),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Make an input
      final nameField = find.widgetWithText(TextField, 'Log Name (e.g. Dining, Lunch)');
      await tester.enterText(nameField, 'Unsaved Entry');
      await tester.pumpAndSettle();

      // Tap close
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Discard confirmation dialog is shown
      expect(find.text('Discard log?'), findsOneWidget);
      expect(find.text('You have unsaved changes. Discard entry?'), findsOneWidget);
      expect(find.text('Keep Editing'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);

      // Tap Keep Editing: dialog closes, sheet stays
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();
      expect(find.text('Discard log?'), findsNothing);
      expect(find.text('Unsaved Entry'), findsOneWidget);
      expect(wasPopped, isFalse);

      // Tap close again and tap Discard: sheet pops
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(wasPopped, isTrue);
    });

    testWidgets('Repetitive schedule and child logs are mutually exclusive', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          QuickLogBottomSheet(template: testTemplate),
        ),
      );
      await tester.pumpAndSettle();

      // Initially, clean log shows Child Logs with Add Sub-Log, but no repetitive body
      expect(find.text('Add Sub-Log'), findsOneWidget);
      expect(find.text('Repetitive Schedule'), findsNothing);

      // Toggle Repetitive Log
      await tester.tap(find.text('Repetitive Log').first);
      await tester.pumpAndSettle();

      // Repetitive Schedule is now visible, and Child Logs section is hidden
      expect(find.text('Repetitive Schedule'), findsOneWidget);
      expect(find.text('Add Sub-Log'), findsNothing);

      // Turn Off repetitive schedule via simple X button
      expect(find.byKey(const Key('cancel_repetitive_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('cancel_repetitive_button')));
      await tester.pumpAndSettle();

      // Child Logs section returns, repetitive schedule is hidden
      expect(find.text('Add Sub-Log'), findsOneWidget);
      expect(find.text('Repetitive Schedule'), findsNothing);
    });

    testWidgets('Sub-log (child) cannot be toggled to repetitive log', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          QuickLogBottomSheet(
            template: testTemplate,
            parentLogId: 'parent-123',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // When log is a sub-log (parentLogId != null), repetition button is disabled entirely
      expect(find.text('Repetitive Log'), findsNothing);
      expect(find.text('Repetitive Schedule'), findsNothing);
    });

    testWidgets('Repetitive log creation is blocked when required fields (count or end date) are missing', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      fakeRepetitiveLogsBloc.lastAddedEvent = null;

      await tester.pumpWidget(
        buildApp(
          QuickLogBottomSheet(template: testTemplate),
        ),
      );
      await tester.pumpAndSettle();

      // Enter Log Name
      final nameField = find.widgetWithText(TextField, 'Log Name (e.g. Dining, Lunch)');
      await tester.enterText(nameField, 'Cloud Storage');
      await tester.pumpAndSettle();

      // Toggle Repetitive Log
      await tester.tap(find.text('Repetitive Log').first);
      await tester.pumpAndSettle();

      expect(find.text('Repetitive Schedule'), findsOneWidget);

      // Tap Confirm without entering count or end date
      final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Validation fails: event is not dispatched, error toast is displayed
      expect(fakeRepetitiveLogsBloc.lastAddedEvent, isNull);
      expect(find.text('Please specify repetition count or end date'), findsWidgets);

      // Now enter valid count
      final countField = find.widgetWithText(TextField, 'Count *');
      await tester.enterText(countField, '6');
      await tester.pumpAndSettle();

      // Tap Confirm again
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Now successfully dispatched
      expect(fakeRepetitiveLogsBloc.lastAddedEvent, isA<CreateRepetitiveLogRequested>());
      final event = fakeRepetitiveLogsBloc.lastAddedEvent as CreateRepetitiveLogRequested;
      expect(event.name, 'Cloud Storage');
      expect(event.totalCount, 6);
    });

    test('RepetitiveLogsBloc does NOT insert first installment if first due date is in the future', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final bloc = RepetitiveLogsBloc(database: db);

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-subs'),
          name: 'Subscriptions',
        ),
      );

      final now = DateTime.now();
      // Target a day of month that has passed this month (e.g. day 1 if today > 1)
      final passedDay = now.day > 1 ? 1 : 28;
      bloc.add(
        CreateRepetitiveLogRequested(
          templateId: 't-subs',
          name: 'Future Subscription',
          frequency: 'monthly',
          dayOfMonth: passedDay,
          startDate: now,
          numeric1: 20.0,
        ),
      );
      await pumpEventQueue();

      // RepetitiveLog should be created with completedCount = 0 and nextDueDate in the upcoming month
      final repList = bloc.state.activeRepetitiveLogs;
      expect(repList.length, equals(1));
      final rep = repList.first;
      expect(rep.completedCount, equals(0));
      expect(rep.nextDueDate.isAfter(now), isTrue);

      // database.logs should NOT have any log inserted!
      final logs = await db.select(db.logs).get();
      expect(logs, isEmpty);

      await bloc.close();
      await db.close();
    });

    test('RepetitiveLogsBloc inserts first installment if first due date is today for monthly repetition', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final bloc = RepetitiveLogsBloc(database: db);

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-subs'),
          name: 'Subscriptions',
        ),
      );

      final now = DateTime.now();
      final todayDay = now.day <= 28 ? now.day : 28;
      bloc.add(
        CreateRepetitiveLogRequested(
          templateId: 't-subs',
          name: 'Today Subscription',
          frequency: 'monthly',
          dayOfMonth: todayDay,
          startDate: now,
          numeric1: 30.0,
        ),
      );
      await pumpEventQueue();

      // RepetitiveLog created with completedCount = 0 and nextDueDate at firstDueDate
      final repList = bloc.state.activeRepetitiveLogs;
      expect(repList.length, equals(1));
      final rep = repList.first;
      expect(rep.completedCount, equals(0));
      expect(rep.nextDueDate.day, equals(now.day));

      // database.scheduledLogs MUST have 1 row inserted for today
      final scheduled = await db.select(db.scheduledLogs).get();
      expect(scheduled.length, equals(1));
      expect(scheduled.first.name, equals('Today Subscription'));
      expect(scheduled.first.numeric1, equals(30.0));

      await bloc.close();
      await db.close();
    });

    test('Scheduled log for later today is saved as planned and stacks in duePlannedLogs', () {
      final now = DateTime(2026, 11, 16, 12, 0);
      final laterToday = now.add(const Duration(hours: 2));
      final plannedJson = PlannedLogHelper.setPlanned(null, true);

      final scheduledLog = Log(
        id: 'scheduled-later-today',
        templateId: 'tpl-subs',
        name: 'Movie Ticket',
        numeric1: 12.0,
        logTime: laterToday,
        createdAt: now,
        updatedAt: now,
        metadataJson: plannedJson,
      );

      expect(PlannedLogHelper.isPlanned(scheduledLog), isTrue);
      expect(PlannedLogHelper.isDue(scheduledLog, now: now), isTrue);
      expect(PlannedLogHelper.isUpcoming(scheduledLog, now: now), isFalse);
    });
  });
}
