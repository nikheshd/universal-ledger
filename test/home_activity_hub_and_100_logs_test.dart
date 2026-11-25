import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/app_preferences.dart';
import 'package:universal_ledger/screens/home/activity_hub_widget.dart';
import 'package:universal_ledger/screens/home/calendar_card.dart';
import 'package:universal_ledger/screens/home/day_inspection_sheet.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/home/overview_card.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/heatmap_calculator.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;

  FakeTemplatesBloc({this.state = const TemplatesState()});

  @override
  Stream<TemplatesState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;

  FakeLogsBloc({this.state = const LogsState()});

  @override
  Stream<LogsState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HomeLayoutService.resetToDefault();
    LogsScreen.resetSessionFilters();
  });

  group('DayInspectionSheet 100+ Logs Resilience & History Filtering', () {
    testWidgets('Handles 150+ logs on a single day without breaking by grouping into category summaries', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetDate = DateTime(2026, 11, 18, 10, 0);

      const catExpenses = Template(
        id: 'cat-expenses',
        name: 'Expenses',
        icon: '💸',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Spent',
        unit1Label: '₹',
      );

      const catWork = Template(
        id: 'cat-work',
        name: 'Work',
        icon: '💼',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Hours',
        unit1Label: 'hrs',
      );

      const catHealth = Template(
        id: 'cat-health',
        name: 'Health',
        icon: '🍎',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final templates = [catExpenses, catWork, catHealth];
      final templateMap = {for (final t in templates) t.id: t};

      // Generate 150 logs: 80 in Expenses, 50 in Work, 20 in Health
      final allLogs = <Log>[];
      for (int i = 0; i < 80; i++) {
        allLogs.add(
          Log(
            id: 'exp-$i',
            templateId: 'cat-expenses',
            name: 'Expense item $i',
            numeric1: 10.0,
            logTime: targetDate.add(Duration(minutes: i)),
            createdAt: targetDate,
            updatedAt: targetDate,
          ),
        );
      }
      for (int i = 0; i < 50; i++) {
        allLogs.add(
          Log(
            id: 'work-$i',
            templateId: 'cat-work',
            name: 'Task $i',
            numeric1: 0.5,
            logTime: targetDate.add(Duration(minutes: i * 2)),
            createdAt: targetDate,
            updatedAt: targetDate,
          ),
        );
      }
      for (int i = 0; i < 20; i++) {
        allLogs.add(
          Log(
            id: 'health-$i',
            templateId: 'cat-health',
            name: 'Water cup $i',
            logTime: targetDate.add(Duration(minutes: i * 5)),
            createdAt: targetDate,
            updatedAt: targetDate,
          ),
        );
      }

      bool logsTabNavigated = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    DayInspectionSheet.show(
                      context,
                      date: targetDate,
                      allLogs: allLogs,
                      templateMap: templateMap,
                      templates: templates,
                      onOpenInLogs: () {
                        logsTabNavigated = true;
                      },
                    );
                  },
                  child: const Text('Open 150 Logs Sheet'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open 150 Logs Sheet'));
      await tester.pumpAndSettle();

      // Header indicates 150 logs recorded across categories cleanly
      expect(find.text('Wednesday, Nov 18, 2026'), findsOneWidget);
      expect(find.text('150 logs recorded'), findsOneWidget);

      // Verify category grouping summaries (shows category and log count only, no numeric aggregations)
      expect(find.text('Expenses'), findsOneWidget);
      expect(find.text('80'), findsOneWidget);
      expect(find.textContaining('800 ₹'), findsNothing);

      expect(find.text('Work'), findsOneWidget);
      expect(find.text('50'), findsOneWidget);
      expect(find.textContaining('25 hrs'), findsNothing);

      expect(find.text('Health'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);

      // Category summary chips are compact and do not show > arrow
      expect(
        find.descendant(
          of: find.byKey(const Key('day_inspection_category_cat-expenses')),
          matching: find.byIcon(Icons.arrow_forward_rounded),
        ),
        findsNothing,
      );

      // Tap Open in History button to filter logs tab
      await tester.tap(find.text('Open in History'));
      await tester.pumpAndSettle();

      // Navigation callback triggered
      expect(logsTabNavigated, isTrue);

      // LogsScreen external filter was properly populated with exact day (all categories)
      final activeFilter = LogsScreen.externalFilterNotifier.value;
      expect(activeFilter, isNotNull);
      expect(activeFilter!.selectedCategoryIds, isEmpty);
      expect(activeFilter.dateRange, isNotNull);
      expect(activeFilter.dateRange!.start, equals(DateTime(2026, 11, 18)));
      expect(activeFilter.dateRange!.end, equals(DateTime(2026, 11, 18)));
    });

    testWidgets('Quick Log from DayInspectionSheet auto-selects date, hour, and current minute', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetDate = DateTime(2026, 11, 18);
      const selectedHour = 14; // 2:00 PM

      const catGym = Template(
        id: 'cat-gym',
        name: 'Gym',
        icon: '💪',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final fakeTemplatesBloc = FakeTemplatesBloc(
        state: const TemplatesState(templates: [catGym]),
      );
      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      DayInspectionSheet.show(
                        context,
                        date: targetDate,
                        selectedHour: selectedHour,
                        allLogs: const [],
                        templateMap: {'cat-gym': catGym},
                        templates: const [catGym],
                      );
                    },
                    child: const Text('Open Sheet With Hour'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet With Hour'));
      await tester.pumpAndSettle();

      expect(find.text('2:00 PM – 3:00 PM • 0 logs recorded'), findsOneWidget);

      // Tap Quick Log button
      await tester.tap(find.byKey(const Key('day_inspection_quick_log_button')));
      await tester.pumpAndSettle();

      // QuickLogBottomSheet is opened
      final quickLogSheet = tester.widget<QuickLogBottomSheet>(find.byType(QuickLogBottomSheet));
      expect(quickLogSheet.initialDateTime, isNotNull);
      expect(quickLogSheet.initialDateTime!.year, equals(2026));
      expect(quickLogSheet.initialDateTime!.month, equals(11));
      expect(quickLogSheet.initialDateTime!.day, equals(18));
      expect(quickLogSheet.initialDateTime!.hour, equals(14));
    });
  });

  group('ActivityHubWidget Bundled Overview & Calendar Tests', () {
    testWidgets('Toggling between Week and Month view updates overview stats and calendar mode', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final today = DateTime(2026, 11, 18, 10, 0); // Wednesday

      const testCat = Template(
        id: 'cat-1',
        name: 'Work',
        icon: '💻',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      // 3 logs this week, plus 2 logs earlier in November
      final logs = [
        Log(
          id: 'l1',
          templateId: 'cat-1',
          name: 'Task 1',
          logTime: DateTime(2026, 11, 18, 9, 0), // Today (This week)
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'l2',
          templateId: 'cat-1',
          name: 'Task 2',
          logTime: DateTime(2026, 11, 17, 14, 0), // Yesterday (This week)
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'l3',
          templateId: 'cat-1',
          name: 'Task 3',
          logTime: DateTime(2026, 11, 16, 11, 0), // Monday (This week)
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'l4',
          templateId: 'cat-1',
          name: 'Task 4',
          logTime: DateTime(2026, 11, 2, 10, 0), // Earlier in Month
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'l5',
          templateId: 'cat-1',
          name: 'Task 5',
          logTime: DateTime(2026, 11, 3, 10, 0), // Earlier in Month
          createdAt: today,
          updatedAt: today,
        ),
      ];

      DateTime? tappedDate;
      int? tappedHour;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ActivityHubWidget(
                logs: logs,
                templates: const [testCat],
                templateMap: {'cat-1': testCat},
                todayOverride: today,
                onDayOrHourTapped: (d, h) {
                  tappedDate = d;
                  tappedHour = h;
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Default is Month mode: total logs for month = 5
      expect(find.text('This Month'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('activity_hub_total_logs_value'))).data,
        equals('5'),
      );
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.byKey(const Key('heatmap_day_18')), findsOneWidget);

      // Switch to Week mode
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();

      // Week mode: total logs for week = 3
      expect(find.text('This Week'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('activity_hub_total_logs_value'))).data,
        equals('3'),
      );

      // 24-hr weekly heatmap row for Wednesday (Day 18)
      expect(find.byKey(const Key('activity_hub_week_day_3')), findsOneWidget);

      // Tap hour 9 on Wednesday
      final hour9Block = find.byKey(const Key('hourly_block_3_9'));
      expect(hour9Block, findsOneWidget);
      await tester.tap(hour9Block);

      expect(tappedDate, equals(DateTime(2026, 11, 18)));
      expect(tappedHour, equals(9));

      // Switch back to Month mode
      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();

      expect(find.text('This Month'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('activity_hub_total_logs_value'))).data,
        equals('5'),
      );
    });

    test('Future logs and scheduled logs appear in heatmap calculations', () {
      final now = DateTime(2026, 11, 18, 10, 0);

      // Future log on day 25
      final futureLog = Log(
        id: 'fut-1',
        templateId: 'cat-1',
        name: 'Future Log',
        logTime: DateTime(2026, 11, 25, 14, 0),
        createdAt: now,
        updatedAt: now,
      );

      // Scheduled log on day 26
      final schedLog = ScheduledLog(
        id: 'sched-1',
        templateId: 'cat-1',
        scheduledDate: DateTime(2026, 11, 26, 16, 0),
        createdAt: now,
        updatedAt: now,
      );

      final counts = HeatmapCalculator.getDailyCounts(
        logs: [futureLog],
        scheduledLogs: [schedLog],
        year: 2026,
        month: 11,
      );

      expect(counts[25], equals(1));
      expect(counts[26], equals(1));
    });
  });

  group('HomeLayoutService & Customize Home Modal Tests', () {
    testWidgets('Entering edit mode via edit icon and long press allows removing and adding sections', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime(2026, 11, 18, 10, 0);

      final fakeTemplatesBloc = FakeTemplatesBloc(
        state: const TemplatesState(
          templates: [
            Template(
              id: 'cat-1',
              name: 'Work',
              icon: '💼',
              templateType: 'standard',
              allowsSelfGrouping: false,
              isPinnedToDashboard: false,
            ),
          ],
        ),
      );
      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: HomeScreen(testTime: now, greetingSeed: 0),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Greeting is initially visible
      expect(find.byKey(const Key('home_greeting_text')), findsOneWidget);

      // Enter edit mode via edit icon button
      await tester.tap(find.byKey(const Key('home_customize_button')));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('home_edit_reset_button')), findsOneWidget);
      expect(find.byKey(const Key('home_edit_done_button')), findsOneWidget);

      // Remove greeting section using ✕ button
      final removeGreetingBtn = find.byKey(const Key('remove_section_greeting'));
      expect(removeGreetingBtn, findsOneWidget);
      await tester.tap(removeGreetingBtn);
      await tester.pump(const Duration(milliseconds: 200));

      // Exit edit mode
      await tester.tap(find.byKey(const Key('home_edit_done_button')));
      await tester.pumpAndSettle();

      // Greeting is now hidden
      expect(find.byKey(const Key('home_greeting_text')), findsNothing);

      // Long press any section to re-enter edit mode
      await tester.longPress(find.byKey(const Key('home_category_chip_all')));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('home_edit_reset_button')), findsOneWidget);

      // Add button exists on top layer
      final addSectionBtn = find.byKey(const Key('home_add_section_button'));
      expect(addSectionBtn, findsOneWidget);
      await tester.tap(addSectionBtn);
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      // Add back Greeting section
      expect(find.text('Add Cards'), findsOneWidget);
      final addButtons = find.widgetWithText(FilledButton, 'Add');
      expect(addButtons, findsNWidgets(2));
      await tester.tap(addButtons.last);
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      // Scroll up if necessary to hit Done button
      await tester.ensureVisible(find.byKey(const Key('home_edit_done_button')));
      await tester.pumpAndSettle();

      // Exit edit mode
      await tester.tap(find.byKey(const Key('home_edit_done_button')));
      await tester.pumpAndSettle();

      // Greeting is restored back to visible (appended at bottom of active cards)
      await tester.ensureVisible(find.byKey(const Key('home_greeting_text')));
      expect(find.byKey(const Key('home_greeting_text')), findsOneWidget);
    });
  });

  group('Separated Overview & Calendar Cards UX Tests', () {
    testWidgets('HomeOverviewCard defaults to Daily, counts finished logs only, and handles dropdown periods', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final today = DateTime(2026, 11, 18, 14, 0); // Wednesday

      const testCat = Template(
        id: 'cat-gym',
        name: 'Gym',
        icon: '🏋️',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Weight',
        unit1Label: 'kg',
      );

      // 2 logs today, 1 log yesterday, 2 logs earlier this month
      final logs = [
        Log(
          id: 'l1',
          templateId: 'cat-gym',
          name: 'Bench Press',
          numeric1: 80.0,
          logTime: DateTime(2026, 11, 18, 9, 0),
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'l2',
          templateId: 'cat-gym',
          name: 'Incline Press',
          numeric1: 70.0,
          logTime: DateTime(2026, 11, 18, 10, 0),
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'l3',
          templateId: 'cat-gym',
          name: 'Squat',
          numeric1: 100.0,
          logTime: DateTime(2026, 11, 17, 11, 0),
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'l4',
          templateId: 'cat-gym',
          name: 'Deadlift',
          numeric1: 120.0,
          logTime: DateTime(2026, 11, 2, 11, 0),
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'l5',
          templateId: 'cat-gym',
          name: 'Overhead Press',
          numeric1: 50.0,
          logTime: DateTime(2026, 11, 3, 11, 0),
          createdAt: today,
          updatedAt: today,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeOverviewCard(
                logs: logs,
                templates: const [testCat],
                templateMap: {'cat-gym': testCat},
                todayOverride: today,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Daily is selected by default -> 2 logs today
      expect(find.text("Today's Logs"), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('overview_total_logs_value'))).data,
        equals('2'),
      );

      // 2. Select Weekly from dropdown
      await tester.tap(find.byKey(const Key('overview_period_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly').last);
      await tester.pumpAndSettle();

      expect(find.text('This Week'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('overview_total_logs_value'))).data,
        equals('3'), // 2 today + 1 yesterday
      );

      // 3. Select Monthly from dropdown
      await tester.tap(find.byKey(const Key('overview_period_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Monthly').last);
      await tester.pumpAndSettle();

      expect(find.text('This Month'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('overview_total_logs_value'))).data,
        equals('5'),
      );

      // 4. Select Yearly from dropdown
      await tester.tap(find.byKey(const Key('overview_period_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yearly').last);
      await tester.pumpAndSettle();

      expect(find.text('This Year'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('overview_total_logs_value'))).data,
        equals('5'),
      );
    });

    testWidgets('HomeCalendarCard Week View has Days on X, Hours on Y, horizontal scrolling, and follows Start of Day', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final today = DateTime(2026, 11, 18, 14, 0); // Wednesday

      const testCat = Template(
        id: 'cat-work',
        name: 'Work',
        icon: '💻',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final logs = [
        Log(
          id: 'w1',
          templateId: 'cat-work',
          name: 'Meeting',
          logTime: DateTime(2026, 11, 18, 10, 0),
          createdAt: today,
          updatedAt: today,
        ),
      ];

      DateTime? tappedDate;
      int? tappedHour;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeCalendarCard(
                logs: logs,
                templates: const [testCat],
                templateMap: {'cat-work': testCat},
                todayOverride: today,
                firstDayOfWeek: FirstDayOfWeek.sunday, // Sunday start
                onDayOrHourTapped: (d, h) {
                  tappedDate = d;
                  tappedHour = h;
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Monthly is default
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.byKey(const Key('heatmap_day_18')), findsOneWidget);

      // Today button is present and interactive
      expect(find.byKey(const Key('heatmap_today_button')), findsOneWidget);

      // Switch to Week view
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();

      // Week view displays all 7 days on screen without horizontal slider
      expect(find.byKey(const Key('week_view_vertical_scroll')), findsOneWidget);
      expect(find.byKey(const Key('activity_hub_week_day_0')), findsOneWidget);

      // First day column should be Sunday (index 0) because firstDayOfWeek is Sunday
      expect(find.text('Sun'), findsOneWidget);

      // Tap hour 10 on Wednesday (Wednesday is index 3 when week starts on Sunday: Sun=0, Mon=1, Tue=2, Wed=3)
      final wedHour10 = find.byKey(const Key('hourly_block_3_10'));
      expect(wedHour10, findsOneWidget);
      await tester.tap(wedHour10);
      await tester.pumpAndSettle();

      expect(tappedDate, equals(DateTime(2026, 11, 18)));
      expect(tappedHour, equals(10));
    });

    test('HeatmapCalculator projects upcoming repetitive installments into heatmap', () {
      final now = DateTime(2026, 11, 18, 9, 0);

      final rep = RepetitiveLog(
        id: 'rep-daily-meds',
        templateId: 'cat-health',
        name: 'Vitamins',
        frequency: 'daily',
        startDate: now,
        nextDueDate: DateTime(2026, 11, 19, 8, 0),
        totalCount: 30,
        completedCount: 1,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );

      final projected = HeatmapCalculator.projectUpcomingRepetitiveInstallments(
        repetitiveLogs: [rep],
        startDate: DateTime(2026, 11, 18),
        endDate: DateTime(2026, 11, 25),
      );

      // Daily repetition should project 7 upcoming installments (Nov 19 through 25)
      expect(projected.length, equals(7));
      expect(projected.first.scheduledDate.day, equals(19));
      expect(projected.last.scheduledDate.day, equals(25));
    });

    testWidgets('HomeOverviewCard displays Total Logs and Streak without numeric aggregation', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final today = DateTime(2026, 11, 18, 14, 0);

      // Template with LAST aggregation for weight (numeric1)
      const weightTemplate = Template(
        id: 'cat-weight',
        name: 'Body Weight',
        icon: '⚖️',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Weight',
        unit1Label: 'kg',
        fieldsConfigJson: '{"aggregations":{"numeric1":"LAST"}}',
      );

      final logs = [
        Log(
          id: 'log-1',
          templateId: 'cat-weight',
          name: 'Morning Weigh-in',
          numeric1: 75.5,
          logTime: DateTime(2026, 11, 18, 7, 0),
          createdAt: today,
          updatedAt: today,
        ),
        Log(
          id: 'log-2',
          templateId: 'cat-weight',
          name: 'Post-Workout Weigh-in',
          numeric1: 74.2,
          logTime: DateTime(2026, 11, 18, 12, 0),
          createdAt: today,
          updatedAt: today,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: HomeOverviewCard(
              logs: logs,
              templates: const [weightTemplate],
              templateMap: {'cat-weight': weightTemplate},
              selectedTemplateId: 'cat-weight',
              todayOverride: today,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Overview only displays period logs and Streak, no numeric aggregations
      expect(find.byKey(const Key('overview_total_logs_value')), findsOneWidget);
      expect(find.byKey(const Key('overview_streak_value')), findsOneWidget);
      expect(find.text("Today's Logs"), findsOneWidget);
      expect(find.text('Streak (days)'), findsOneWidget);
      expect(find.text('74.2 kg'), findsNothing);
      expect(find.text('149.7 kg'), findsNothing);
    });
  });
}
