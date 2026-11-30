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
import 'package:universal_ledger/screens/logs/log_detail_screen.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/screens/templates/templates_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState> implements TemplatesBloc {}
class MockLogsBloc extends MockBloc<LogsEvent, LogsState> implements LogsBloc {}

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

void main() {
  late MockTemplatesBloc mockTemplatesBloc;
  late MockLogsBloc mockLogsBloc;

  final gymTemplate = Template(
    id: 't-gym',
    name: 'Gym',
    description: 'Weightlifting and workouts',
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
    fieldsConfigJson: FormulaEvaluator.encodeFormulasToConfig(formulas: {
      3: 'Weight * Reps',
    }),
    displayFormat: '[Weight] [kg] • [Reps] [reps]',
    isPinnedToDashboard: true,
  );

  final testLog = Log(
    id: 'log-100',
    templateId: 't-gym',
    name: 'Bench Press',
    numeric1: 100.0,
    numeric2: 8.0,
    numeric3: 800.0,
    string1: 'Great session today, felt very strong!',
    logTime: DateTime(2026, 10, 18, 17, 30),
    createdAt: DateTime(2026, 10, 18, 17, 30),
    updatedAt: DateTime(2026, 10, 18, 17, 30),
  );

  setUp(() {
    mockTemplatesBloc = MockTemplatesBloc();
    mockLogsBloc = MockLogsBloc();

    whenListen(
      mockTemplatesBloc,
      Stream.fromIterable([TemplatesState(templates: [gymTemplate])]),
      initialState: TemplatesState(templates: [gymTemplate]),
    );

    whenListen(
      mockLogsBloc,
      Stream.fromIterable([LogsState(logs: [testLog], status: LogsStatus.success)]),
      initialState: LogsState(logs: [testLog], status: LogsStatus.success),
    );
  });

  group('TemplatesScreen to TemplateDetailScreen Navigation Tests', () {
    testWidgets('Tapping a template card opens TemplateDetailScreen (view page)', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: const TemplatesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the template card
      expect(find.text('Gym'), findsOneWidget);

      // Tap template card
      await tester.tap(find.text('Gym'));
      await tester.pumpAndSettle();

      // Should open TemplateDetailScreen
      expect(find.byType(TemplateDetailScreen), findsOneWidget);
      // Verify category hero details
      expect(find.text('Weightlifting and workouts'), findsOneWidget);
      expect(find.text('Pinned'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Log Entry'), findsOneWidget);

      // Verify Recent Activity is shown upfront
      expect(find.text('Recent Activity'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);

      // Expand View More to verify Configured Fields
      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      // Verify Configured Fields
      expect(find.text('Configured Fields'), findsOneWidget);
      expect(find.text('Weight'), findsWidgets);
      expect(find.text('Reps'), findsWidgets);
      expect(find.text('Volume'), findsWidgets);
      expect(find.text('= Weight * Reps'), findsOneWidget);
      expect(find.text('Display Format Pattern'), findsOneWidget);
    });

    testWidgets('Tapping Log Entry on TemplateDetailScreen opens QuickLogBottomSheet', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: TemplateDetailScreen(template: gymTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the + Log Entry button
      final logEntryBtn = find.widgetWithText(FilledButton, 'Log Entry');
      expect(logEntryBtn, findsOneWidget);
      await tester.tap(logEntryBtn);
      await tester.pumpAndSettle();

      // QuickLogBottomSheet should open
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
    });

    testWidgets('Tapping a recent log on TemplateDetailScreen opens EditLogBottomSheet', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: TemplateDetailScreen(template: gymTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the recent log card
      final recentLogCard = find.text('Bench Press');
      expect(recentLogCard, findsOneWidget);
      await tester.tap(recentLogCard);
      await tester.pumpAndSettle();

      // QuickLogBottomSheet in edit mode should open
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
      expect(find.text('Edit Log Entry'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });

    testWidgets('Tapping Edit Category icon opens CreateTemplateScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: TemplateDetailScreen(template: gymTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap edit category icon button in AppBar
      final editIcon = find.byTooltip('Edit Category');
      expect(editIcon, findsOneWidget);
      await tester.tap(editIcon);
      await tester.pumpAndSettle();

      // CreateTemplateScreen should open
      expect(find.byType(CreateTemplateScreen), findsOneWidget);
      expect(find.text('Edit Category'), findsOneWidget);
    });

    testWidgets('Tapping Delete Category in menu opens confirmation dialog and dispatches DeleteTemplateRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeTemplatesBloc = FakeTemplatesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: TemplateDetailScreen(template: gymTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open more menu
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      // Tap Delete Category
      await tester.tap(find.text('Delete Category'));
      await tester.pumpAndSettle();

      // Dialog appears
      expect(find.text('Delete "Gym"?'), findsOneWidget);

      // Confirm delete
      await tester.tap(find.widgetWithText(FilledButton, 'Delete Category'));
      await tester.pumpAndSettle();

      // Verify event dispatched
      expect(fakeTemplatesBloc.lastAddedEvent, isA<DeleteTemplateRequested>());
      final event = fakeTemplatesBloc.lastAddedEvent as DeleteTemplateRequested;
      expect(event.id, 't-gym');
    });
  });

  group('LogDetailScreen Tests', () {
    testWidgets('Renders all log details: formatted hero, field breakdown, notes, timestamps', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: LogDetailScreen(log: testLog, template: gymTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hero banner
      expect(find.text('Log Entry'), findsOneWidget);
      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('100 kg • 8 reps'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);

      // Field breakdown
      expect(find.text('Recorded Values'), findsOneWidget);
      expect(find.text('Weight'), findsOneWidget);
      expect(find.text('100'), findsOneWidget);
      expect(find.text('Reps'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('Volume'), findsOneWidget);
      expect(find.text('800'), findsOneWidget);
      expect(find.text('fx'), findsOneWidget); // formula badge

      // Notes
      expect(find.text('Notes'), findsOneWidget);
      expect(find.text('Great session today, felt very strong!'), findsOneWidget);

      // Metadata
      expect(find.text('Entry Details'), findsOneWidget);

      // Action buttons
      expect(find.widgetWithText(FilledButton, 'Edit Entry'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Delete'), findsOneWidget);
    });

    testWidgets('Tapping Edit Entry opens EditLogBottomSheet', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: LogDetailScreen(log: testLog, template: gymTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Edit Entry
      await tester.tap(find.widgetWithText(FilledButton, 'Edit Entry'));
      await tester.pumpAndSettle();

      // EditLogBottomSheet opens
      expect(find.text('Edit Log Entry'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Save Changes'), findsOneWidget);
    });

    testWidgets('Tapping Delete on LogDetailScreen opens confirmation dialog and dispatches DeleteLogRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: LogDetailScreen(log: testLog, template: gymTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Delete in action bar
      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Delete Log Entry?'), findsOneWidget);

      // Confirm delete
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      // DeleteLogRequested dispatched
      expect(fakeLogsBloc.lastAddedEvent, isA<DeleteLogRequested>());
      final event = fakeLogsBloc.lastAddedEvent as DeleteLogRequested;
      expect(event.logId, 'log-100');
    });

    testWidgets('Tapping category pill on LogDetailScreen opens TemplateDetailScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: LogDetailScreen(log: testLog, template: gymTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the category pill
      await tester.tap(find.text('Gym'));
      await tester.pumpAndSettle();

      // TemplateDetailScreen should open
      expect(find.byType(TemplateDetailScreen), findsOneWidget);
    });
  });
}

