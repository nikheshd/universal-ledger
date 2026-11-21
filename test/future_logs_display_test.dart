import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class _FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;
  final List<LogsEvent> eventsDispatched = [];

  _FakeLogsBloc({required this.state});

  @override
  Stream<LogsState> get stream => const Stream.empty();

  @override
  void add(LogsEvent event) {
    eventsDispatched.add(event);
  }
}

class _FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  _FakeTemplatesBloc({required this.state});
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

class _FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  @override
  final RepetitiveLogsState state;
  _FakeRepetitiveLogsBloc({required this.state});
  @override
  Stream<RepetitiveLogsState> get stream => const Stream.empty();
  @override
  void add(RepetitiveLogsEvent event) {}
}

class _FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state;
  _FakeTagsBloc({required this.state});
  @override
  Stream<TagsState> get stream => const Stream.empty();
}

void main() {
  group('Future Logs and Scheduled Logs Flow Tests', () {
    final testTemplate = Template(
      id: 'tpl-food',
      name: 'Food & Dining',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '🍔',
      colorSeed: 0xFFFF5722,
      numeric1Label: 'Price',
      unit1Label: 'usd',
      isPinnedToDashboard: false,
    );

    late _FakeTemplatesBloc fakeTemplatesBloc;
    late _FakeRepetitiveLogsBloc fakeRepetitiveLogsBloc;
    late _FakeTagsBloc fakeTagsBloc;

    setUp(() {
      LogsScreen.resetSessionFilters();
      fakeTemplatesBloc = _FakeTemplatesBloc(
        state: TemplatesState(templates: [testTemplate]),
      );
      fakeRepetitiveLogsBloc = _FakeRepetitiveLogsBloc(
        state: const RepetitiveLogsState(
          status: RepetitiveLogsStatus.success,
          repetitiveLogs: [],
        ),
      );
      fakeTagsBloc = _FakeTagsBloc(
        state: const TagsState(tags: []),
      );
    });

    Widget buildApp(Widget child, _FakeLogsBloc logsBloc) {
      return MaterialApp(
        theme: AppTheme.darkTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
            BlocProvider<LogsBloc>.value(value: logsBloc),
            BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepetitiveLogsBloc),
            BlocProvider<TagsBloc>.value(value: fakeTagsBloc),
          ],
          child: Scaffold(body: child),
        ),
      );
    }

    testWidgets('Scheduled log for later today appears in Logs tab under Due with tick button', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final laterToday = DateTime(now.year, now.month, now.day, 23, 0);

      final scheduledToday = ScheduledLog(
        id: 'sched-today-1',
        templateId: 'tpl-food',
        scheduledDate: laterToday,
        name: 'Late Dinner Reservation',
        numeric1: 50.0,
        createdAt: now,
        updatedAt: now,
      );

      final fakeLogsBloc = _FakeLogsBloc(
        state: LogsState(
          status: LogsStatus.success,
          logs: const [],
          scheduledLogs: [scheduledToday],
        ),
      );

      await tester.pumpWidget(buildApp(const LogsScreen(), fakeLogsBloc));
      await tester.pumpAndSettle();

      // Logs tab has the due scheduled log
      expect(find.text('Late Dinner Reservation'), findsOneWidget);
      expect(find.text('Due'), findsOneWidget);

      // Tab badge shows 1
      expect(find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('1')), findsOneWidget);

      // Tick button exists to log now
      final tickBtn = find.byKey(const Key('confirm_due_log_sched-today-1'));
      expect(tickBtn, findsOneWidget);

      // Tapping tick dispatches ConfirmScheduledLogRequested
      await tester.tap(tickBtn);
      await tester.pumpAndSettle();

      expect(fakeLogsBloc.eventsDispatched.whereType<ConfirmScheduledLogRequested>().length, 1);
      final event = fakeLogsBloc.eventsDispatched.whereType<ConfirmScheduledLogRequested>().first;
      expect(event.scheduledLogId, 'sched-today-1');
    });

    testWidgets('Scheduled log for tomorrow appears in Upcoming tab with tick button', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final tomorrow = now.add(const Duration(days: 1));

      final scheduledTomorrow = ScheduledLog(
        id: 'sched-tomorrow-1',
        templateId: 'tpl-food',
        scheduledDate: tomorrow,
        name: 'Tomorrow Grocery Order',
        numeric1: 30.0,
        createdAt: now,
        updatedAt: now,
      );

      final fakeLogsBloc = _FakeLogsBloc(
        state: LogsState(
          status: LogsStatus.success,
          logs: const [],
          scheduledLogs: [scheduledTomorrow],
        ),
      );

      await tester.pumpWidget(buildApp(const LogsScreen(), fakeLogsBloc));
      await tester.pumpAndSettle();

      // On Logs tab, it is not shown
      expect(find.text('Tomorrow Grocery Order'), findsNothing);

      // Upcoming tab badge shows 1
      expect(find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('1')), findsOneWidget);

      // Switch to Upcoming tab
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();

      // On Upcoming tab, it is shown
      expect(find.text('Tomorrow Grocery Order'), findsOneWidget);

      // Tick button exists to log now
      final tickBtn = find.byKey(const Key('confirm_upcoming_log_sched-tomorrow-1'));
      expect(tickBtn, findsOneWidget);

      // Tapping tick dispatches ConfirmScheduledLogRequested
      await tester.tap(tickBtn);
      await tester.pumpAndSettle();

      expect(fakeLogsBloc.eventsDispatched.whereType<ConfirmScheduledLogRequested>().length, 1);
      final event = fakeLogsBloc.eventsDispatched.whereType<ConfirmScheduledLogRequested>().first;
      expect(event.scheduledLogId, 'sched-tomorrow-1');
    });

    testWidgets('TemplateDetailScreen shows scheduled logs with tick button', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final scheduledEntry = ScheduledLog(
        id: 'sched-cat-1',
        templateId: 'tpl-food',
        scheduledDate: DateTime(now.year, now.month, now.day, 22, 0),
        name: 'Buffet Booking',
        numeric1: 40.0,
        createdAt: now,
        updatedAt: now,
      );

      final fakeLogsBloc = _FakeLogsBloc(
        state: LogsState(
          status: LogsStatus.success,
          logs: const [],
          scheduledLogs: [scheduledEntry],
        ),
      );

      await tester.pumpWidget(buildApp(TemplateDetailScreen(template: testTemplate), fakeLogsBloc));
      await tester.pumpAndSettle();

      // Scheduled log appears in Recent Activity
      expect(find.text('Buffet Booking'), findsOneWidget);
      expect(find.text('View All (1)'), findsOneWidget);

      // Tick button logs it
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();

      expect(fakeLogsBloc.eventsDispatched.whereType<ConfirmScheduledLogRequested>().length, 1);
      final event = fakeLogsBloc.eventsDispatched.whereType<ConfirmScheduledLogRequested>().first;
      expect(event.scheduledLogId, 'sched-cat-1');
    });
  });
}
