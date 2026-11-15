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
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/planned_log_helper.dart';

class FakeLogsBloc extends Fake implements LogsBloc {
  LogsEvent? lastAddedEvent;
  final List<LogsEvent> allEvents = [];
  @override
  LogsState state;
  @override
  Stream<LogsState> get stream => const Stream.empty();

  FakeLogsBloc({this.state = const LogsState()});

  @override
  void add(LogsEvent event) {
    lastAddedEvent = event;
    allEvents.add(event);
  }
}

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  TemplatesState state;
  @override
  Stream<TemplatesState> get stream => const Stream.empty();

  FakeTemplatesBloc({this.state = const TemplatesState()});
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state = const TagsState();
  @override
  Stream<TagsState> get stream => const Stream.empty();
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
  group('PlannedLogHelper Unit Tests', () {
    test('isPlanned identifies planned logs from metadataJson', () {
      final now = DateTime.now();
      final logWithPlanned = Log(
        id: '1',
        templateId: 't1',
        logTime: now,
        metadataJson: '{"isPlanned": true, "extra": "data"}',
        createdAt: now,
        updatedAt: now,
      );
      final logNotPlanned = Log(
        id: '2',
        templateId: 't1',
        logTime: now,
        metadataJson: '{"isPlanned": false}',
        createdAt: now,
        updatedAt: now,
      );
      final logEmptyMeta = Log(
        id: '3',
        templateId: 't1',
        logTime: now,
        metadataJson: null,
        createdAt: now,
        updatedAt: now,
      );

      expect(PlannedLogHelper.isPlanned(logWithPlanned), isTrue);
      expect(PlannedLogHelper.isPlanned(logNotPlanned), isFalse);
      expect(PlannedLogHelper.isPlanned(logEmptyMeta), isFalse);
    });

    test('setPlanned adds and updates isPlanned while preserving existing keys', () {
      final updated = PlannedLogHelper.setPlanned('{"notes": "test"}', true);
      expect(updated, contains('"isPlanned":true'));
      expect(updated, contains('"notes":"test"'));

      final cleared = PlannedLogHelper.setPlanned(updated, false);
      expect(cleared, contains('"isPlanned":false'));
      expect(cleared, contains('"notes":"test"'));

      final fresh = PlannedLogHelper.setPlanned(null, true);
      expect(fresh, '{"isPlanned":true}');
    });

    test('isUpcoming returns true only for future dates (after today)', () {
      final now = DateTime.now();
      final tomorrow = now.add(const Duration(days: 1));
      final yesterday = now.subtract(const Duration(days: 1));

      final futureLog = Log(
        id: '1',
        templateId: 't1',
        logTime: tomorrow,
        createdAt: now,
        updatedAt: now,
      );
      final todayLog = Log(
        id: '2',
        templateId: 't1',
        logTime: now,
        createdAt: now,
        updatedAt: now,
      );
      final pastLog = Log(
        id: '3',
        templateId: 't1',
        logTime: yesterday,
        createdAt: now,
        updatedAt: now,
      );

      expect(PlannedLogHelper.isUpcoming(futureLog, now: now), isTrue);
      expect(PlannedLogHelper.isUpcoming(todayLog, now: now), isFalse);
      expect(PlannedLogHelper.isUpcoming(pastLog, now: now), isFalse);
    });

    test('isDue returns true when planned log date is today or overdue', () {
      final now = DateTime.now();
      final todayLog = Log(
        id: '1',
        templateId: 't1',
        logTime: now,
        metadataJson: '{"isPlanned": true}',
        createdAt: now,
        updatedAt: now,
      );
      final futurePlannedLog = Log(
        id: '2',
        templateId: 't1',
        logTime: now.add(const Duration(days: 2)),
        metadataJson: '{"isPlanned": true}',
        createdAt: now,
        updatedAt: now,
      );
      final regularTodayLog = Log(
        id: '3',
        templateId: 't1',
        logTime: now,
        metadataJson: null,
        createdAt: now,
        updatedAt: now,
      );

      expect(PlannedLogHelper.isDue(todayLog, now: now), isTrue);
      expect(PlannedLogHelper.isDue(futurePlannedLog, now: now), isFalse);
      expect(PlannedLogHelper.isDue(regularTodayLog, now: now), isFalse);
    });
  });

  group('Upcoming and Due Stacking LogsScreen Tests', () {
    late FakeLogsBloc fakeLogsBloc;
    late FakeTemplatesBloc fakeTemplatesBloc;
    late FakeRepetitiveLogsBloc fakeRepetitiveLogsBloc;

    final testTemplate = Template(
      id: 'tpl-bills',
      name: 'Bills',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '💡',
      colorSeed: 0xFFFF9800,
      numeric1Label: 'Amount',
      unit1Label: 'usd',
      isPinnedToDashboard: false,
    );

    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1, hours: 2));
    final pastDate = now.subtract(const Duration(days: 2));

    final completedLog = Log(
      id: 'hist-1',
      templateId: 'tpl-bills',
      name: 'Past Electricity Bill',
      numeric1: 45.0,
      logTime: pastDate,
      createdAt: pastDate,
      updatedAt: pastDate,
    );

    final upcomingFutureLog = Log(
      id: 'plan-upcoming-1',
      templateId: 'tpl-bills',
      name: 'Internet Bill Upcoming',
      numeric1: 60.0,
      metadataJson: '{"isPlanned": true}',
      logTime: tomorrow,
      createdAt: now,
      updatedAt: now,
    );

    final dueTodayPlannedLog = Log(
      id: 'plan-due-1',
      templateId: 'tpl-bills',
      name: 'Water Bill Due Today',
      numeric1: 30.0,
      metadataJson: '{"isPlanned": true}',
      logTime: now,
      createdAt: now,
      updatedAt: now,
    );

    setUp(() {
      LogsScreen.resetSessionFilters();
      fakeTemplatesBloc = FakeTemplatesBloc(
        state: TemplatesState(templates: [testTemplate]),
      );
      fakeRepetitiveLogsBloc = FakeRepetitiveLogsBloc(
        state: const RepetitiveLogsState(
          status: RepetitiveLogsStatus.success,
          repetitiveLogs: [],
        ),
      );
    });

    Widget buildApp(Widget child) {
      return MaterialApp(
        theme: AppTheme.darkTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
            BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepetitiveLogsBloc),
          ],
          child: Scaffold(body: child),
        ),
      );
    }

    testWidgets('Upcoming future log appears in Upcoming tab and not in historical logs', (tester) async {
      fakeLogsBloc = FakeLogsBloc(
        state: LogsState(
          status: LogsStatus.success,
          logs: [completedLog, upcomingFutureLog],
        ),
      );

      await tester.pumpWidget(buildApp(const LogsScreen()));
      await tester.pumpAndSettle();

      // On Logs tab: only completed log is visible, upcoming future log is excluded
      expect(find.text('Past Electricity Bill'), findsOneWidget);
      expect(find.text('Internet Bill Upcoming'), findsNothing);

      // Upcoming tab is present
      expect(find.text('Upcoming'), findsOneWidget);

      // Switch to Upcoming tab
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();

      // In Upcoming tab: upcoming future log appears without edit icon and without Scheduled chip
      expect(find.text('Internet Bill Upcoming'), findsOneWidget);
      expect(find.text('Scheduled'), findsNothing);
      expect(find.byKey(const Key('edit_upcoming_log_button_plan-upcoming-1')), findsNothing);
      expect(find.byKey(const Key('confirm_upcoming_log_plan-upcoming-1')), findsOneWidget);

      // Active date filter chip shows Next 7 Days
      expect(find.text('Next 7 Days'), findsOneWidget);

      // Tapping on upcoming log opens edit view
      await tester.tap(find.text('Internet Bill Upcoming'));
      await tester.pumpAndSettle();
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('Upcoming repetitive log has no edit icon and opens schedule editor on tap', (tester) async {
      final repLog = RepetitiveLog(
        id: 'rep-gym-1',
        templateId: 'tpl-bills',
        name: 'Gym Membership',
        frequency: 'monthly',
        startDate: now.subtract(const Duration(days: 30)),
        completedCount: 1,
        totalCount: 12,
        nextDueDate: now.add(const Duration(days: 2)),
        numeric1: 50.0,
        tag1: 'Repetitive',
        isActive: true,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now.subtract(const Duration(days: 30)),
      );

      fakeLogsBloc = FakeLogsBloc(
        state: const LogsState(
          status: LogsStatus.success,
          logs: [],
        ),
      );
      fakeRepetitiveLogsBloc = FakeRepetitiveLogsBloc(
        state: RepetitiveLogsState(
          status: RepetitiveLogsStatus.success,
          repetitiveLogs: [repLog],
        ),
      );

      await tester.pumpWidget(buildApp(const LogsScreen()));
      await tester.pumpAndSettle();

      // Switch to Upcoming tab
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();

      // Repetitive log is present, without separate edit icon button
      expect(find.text('Gym Membership'), findsOneWidget);
      expect(find.byKey(const Key('edit_upcoming_rep-gym-1')), findsNothing);

      // Tapping on repetitive log opens schedule editor bottom sheet
      await tester.tap(find.text('Gym Membership'));
      await tester.pumpAndSettle();
      expect(find.text('Update Schedule'), findsOneWidget);
    });

    testWidgets('Upcoming tab filters to Next 7 Days and expands with View More button', (tester) async {
      final nearRepLog = RepetitiveLog(
        id: 'rep-near-1',
        templateId: 'tpl-bills',
        name: 'Near Bill Schedule',
        frequency: 'monthly',
        startDate: now.subtract(const Duration(days: 30)),
        completedCount: 1,
        totalCount: 12,
        nextDueDate: now.add(const Duration(days: 2)),
        numeric1: 20.0,
        tag1: 'Repetitive',
        isActive: true,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now.subtract(const Duration(days: 30)),
      );

      final farRepLog = RepetitiveLog(
        id: 'rep-far-1',
        templateId: 'tpl-bills',
        name: 'Far Bill Schedule',
        frequency: 'monthly',
        startDate: now.subtract(const Duration(days: 30)),
        completedCount: 1,
        totalCount: 12,
        nextDueDate: now.add(const Duration(days: 15)),
        numeric1: 80.0,
        tag1: 'Repetitive',
        isActive: true,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now.subtract(const Duration(days: 30)),
      );

      fakeLogsBloc = FakeLogsBloc(
        state: const LogsState(
          status: LogsStatus.success,
          logs: [],
        ),
      );
      fakeRepetitiveLogsBloc = FakeRepetitiveLogsBloc(
        state: RepetitiveLogsState(
          status: RepetitiveLogsStatus.success,
          repetitiveLogs: [nearRepLog, farRepLog],
        ),
      );

      await tester.pumpWidget(buildApp(const LogsScreen()));
      await tester.pumpAndSettle();

      // Switch to Upcoming tab
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();

      // Near log is in Next 7 Days window, far log is not
      expect(find.text('Near Bill Schedule'), findsOneWidget);
      expect(find.text('Far Bill Schedule'), findsNothing);

      // View More button is visible
      expect(find.byKey(const Key('upcoming_view_more_button')), findsOneWidget);

      // Tap View More to expand window
      await tester.tap(find.byKey(const Key('upcoming_view_more_button')));
      await tester.pumpAndSettle();

      // Far log is now visible
      expect(find.text('Far Bill Schedule'), findsOneWidget);
    });

    testWidgets('Due planned log stacks under Due Today with confirm and discard buttons', (tester) async {
      fakeLogsBloc = FakeLogsBloc(
        state: LogsState(
          status: LogsStatus.success,
          logs: [completedLog, dueTodayPlannedLog],
        ),
      );

      await tester.pumpWidget(buildApp(const LogsScreen()));
      await tester.pumpAndSettle();

      // "Due Today" header should be displayed for the due planned log
      expect(find.text('Due Today'), findsAtLeastNWidgets(1));
      expect(find.text('Water Bill Due Today'), findsOneWidget);

      // Confirm button (check) and discard button (delete) must be present
      expect(find.byKey(const Key('confirm_due_log_plan-due-1')), findsOneWidget);
      expect(find.byKey(const Key('discard_due_log_plan-due-1')), findsOneWidget);

      // Tap confirm button -> dispatches UpdateLogRequested with isPlanned: false
      await tester.tap(find.byKey(const Key('confirm_due_log_plan-due-1')));
      await tester.pumpAndSettle();

      expect(fakeLogsBloc.allEvents.whereType<UpdateLogRequested>(), isNotEmpty);
      final updateEvent = fakeLogsBloc.allEvents.whereType<UpdateLogRequested>().first;
      expect(updateEvent.id, equals('plan-due-1'));
      expect(updateEvent.metadataJson, contains('"isPlanned":false'));
    });
  });

  group('Numpad Dismissibility in QuickLogBottomSheet Tests', () {
    late FakeLogsBloc fakeLogsBloc;
    late FakeTemplatesBloc fakeTemplatesBloc;
    late FakeTagsBloc fakeTagsBloc;

    final testTemplate = Template(
      id: 't-food',
      name: 'Dining',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '🍔',
      colorSeed: 0xFFE91E63,
      numeric1Label: 'Cost',
      unit1Label: 'usd',
      isPinnedToDashboard: false,
    );

    setUp(() {
      fakeLogsBloc = FakeLogsBloc();
      fakeTemplatesBloc = FakeTemplatesBloc();
      fakeTagsBloc = FakeTagsBloc();
    });

    Widget buildBottomSheetApp() {
      return MaterialApp(
        theme: AppTheme.darkTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
            BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            BlocProvider<TagsBloc>.value(value: fakeTagsBloc),
          ],
          child: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(ctx, template: testTemplate),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('Clicking numeric opens numpad, clicking tick closes numpad', (tester) async {
      await tester.pumpWidget(buildBottomSheetApp());
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Initially numpad is not shown
      expect(find.byKey(const Key('numpad_tick_button')), findsNothing);

      // Tap the numeric display block
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Numpad is now visible with tick mark button (Icons.check)
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('numpad_tick_button')),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );

      // Tapping tick mark dismisses the numpad
      await tester.tap(find.byKey(const Key('numpad_tick_button')));
      await tester.pumpAndSettle();

      // Numpad is dismissed
      expect(find.byKey(const Key('numpad_tick_button')), findsNothing);
    });

    testWidgets('Clicking outside numeric block closes numpad', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildBottomSheetApp());
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);

      // Tap outside numeric block (on the category title area)
      await tester.tap(find.text('Dining'));
      await tester.pumpAndSettle();

      // Numpad is dismissed immediately
      expect(find.byKey(const Key('numpad_tick_button')), findsNothing);
    });

    testWidgets('Android back press closes numpad without closing the bottom sheet', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildBottomSheetApp());
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);

      // System back press
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Numpad is dismissed, but bottom sheet remains open!
      expect(find.byKey(const Key('numpad_tick_button')), findsNothing);
      expect(find.text('Dining'), findsOneWidget);
    });
  });
}
