import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class FakeLogsBloc extends Fake implements LogsBloc {
  LogsEvent? lastAddedEvent;
  @override
  final LogsState state;
  FakeLogsBloc(this.state);

  @override
  Stream<LogsState> get stream => const Stream.empty();

  @override
  void add(LogsEvent event) {
    lastAddedEvent = event;
  }
}

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  FakeTemplatesBloc(this.state);

  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

void main() {
  late FakeLogsBloc fakeLogsBloc;
  late FakeTemplatesBloc fakeTemplatesBloc;

  final foodTemplate = Template(
    id: 't-food',
    name: 'Food & Dining',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🍔',
    colorSeed: 0xFFFF9800,
    numeric1Label: 'Cost',
    unit1Label: '\$',
    isPinnedToDashboard: false,
  );

  final gymTemplate = Template(
    id: 't-gym',
    name: 'Gym Workout',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🏋️',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
    isPinnedToDashboard: false,
  );

  final now = DateTime.now();

  final log1 = Log(
    id: 'log-f1',
    templateId: 't-food',
    name: 'Burger King',
    numeric1: 12.5,
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  final log2 = Log(
    id: 'log-f2',
    templateId: 't-food',
    name: 'Pizza Dinner',
    numeric1: 25.0,
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  final log3 = Log(
    id: 'log-g1',
    templateId: 't-gym',
    name: 'Bench Press',
    numeric1: 80.0,
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  setUp(() {
    fakeTemplatesBloc = FakeTemplatesBloc(
      TemplatesState(templates: [foodTemplate, gymTemplate]),
    );
    fakeLogsBloc = FakeLogsBloc(
      LogsState(
        logs: [log1, log2, log3],
        status: LogsStatus.success,
      ),
    );
  });

  Widget buildTestLogsScreen() {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
          BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
        ],
        child: const LogsScreen(),
      ),
    );
  }

  group('LogsScreen Multi-Select & Batch Delete Tests', () {
    testWidgets('Tapping multi-select action button enters multi-select mode and displays selection controls', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      // Normal mode has checklist_rtl icon
      final multiSelectButton = find.byTooltip('Select multiple logs');
      expect(multiSelectButton, findsOneWidget);

      await tester.tap(multiSelectButton);
      await tester.pumpAndSettle();

      // Multi-select mode is now active
      expect(find.text('0 selected'), findsOneWidget);
      expect(find.text('Select All'), findsOneWidget);
      expect(find.byType(Checkbox), findsNWidgets(3));

      // Close button exits multi-select mode
      await tester.tap(find.byTooltip('Exit selection'));
      await tester.pumpAndSettle();

      expect(find.text('0 selected'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('Long-pressing a log card enters multi-select mode and selects that card', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      // Long press 'Burger King'
      await tester.longPress(find.text('Burger King'));
      await tester.pumpAndSettle();

      expect(find.text('1 selected'), findsOneWidget);
      expect(find.byType(Checkbox), findsNWidgets(3));
    });

    testWidgets('"Select All" selects only currently filtered logs', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      // Filter by Food & Dining only
      await tester.tap(find.byTooltip('Filter logs'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilterChip, 'Food & Dining'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // Should show 2 entries (Burger King & Pizza Dinner), Gym is filtered out
      expect(find.text('2 entries'), findsOneWidget);

      // Enter multi-select mode
      await tester.tap(find.byTooltip('Select multiple logs'));
      await tester.pumpAndSettle();

      expect(find.text('0 selected'), findsOneWidget);
      expect(find.text('Select All'), findsOneWidget);

      // Tap Select All
      await tester.tap(find.text('Select All'));
      await tester.pumpAndSettle();

      // Only the 2 filtered logs are selected!
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('Deselect All'), findsOneWidget);

      // Tap Deselect All
      await tester.tap(find.text('Deselect All'));
      await tester.pumpAndSettle();

      expect(find.text('0 selected'), findsOneWidget);
      expect(find.text('Select All'), findsOneWidget);
    });

    testWidgets('Batch delete confirmation shows category breakdown and dispatches event', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      // Enter multi-select mode
      await tester.tap(find.byTooltip('Select multiple logs'));
      await tester.pumpAndSettle();

      // Select all 3 logs (2 Food & 1 Gym)
      await tester.tap(find.text('Select All'));
      await tester.pumpAndSettle();

      expect(find.text('3 selected'), findsOneWidget);

      // Tap delete button
      await tester.tap(find.byTooltip('Delete selected'));
      await tester.pumpAndSettle();

      // Dialog is open with category breakdown
      expect(find.text('Delete 3 Logs?'), findsOneWidget);
      expect(find.text('Breakdown by category:'), findsOneWidget);
      expect(find.text('Food & Dining'), findsOneWidget);
      expect(find.text('2 logs'), findsOneWidget);
      expect(find.text('Gym Workout'), findsOneWidget);
      expect(find.text('1 log'), findsOneWidget);

      // Tap Cancel first: verify dialog dismisses and selection is kept
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Delete 3 Logs?'), findsNothing);
      expect(find.text('3 selected'), findsOneWidget);

      // Tap delete again and confirm
      await tester.tap(find.byTooltip('Delete selected'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      // Event is dispatched to BLoC with all 3 log IDs
      expect(fakeLogsBloc.lastAddedEvent, isA<BatchDeleteLogsRequested>());
      final event = fakeLogsBloc.lastAddedEvent as BatchDeleteLogsRequested;
      expect(event.logIds, containsAll(['log-f1', 'log-f2', 'log-g1']));
    });

    test('BatchDeleteLogsRequested in LogsBloc removes logs and relations from SQLite database', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final realLogsBloc = LogsBloc(database: db);

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-food'),
          name: 'Food',
        ),
      );

      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('l1'),
          templateId: 't-food',
          logTime: DateTime.now(),
        ),
      );

      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('l2'),
          templateId: 't-food',
          logTime: DateTime.now(),
        ),
      );

      // Dispatch BatchDeleteLogsRequested
      realLogsBloc.add(const BatchDeleteLogsRequested(logIds: ['l1', 'l2']));

      await Future.delayed(const Duration(milliseconds: 200));

      final remaining = await db.select(db.logs).get();
      expect(remaining, isEmpty);

      await realLogsBloc.close();
      await db.close();
    });
  });
}

