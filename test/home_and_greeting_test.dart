import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/app_preferences.dart';
import 'package:universal_ledger/screens/home/day_inspection_sheet.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/logs/log_card.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/main_navigation_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/greeting_helper.dart';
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

  group('GreetingHelper Contextual & Dynamic Greeting Tests', () {
    test('New Year milestones take priority without religious greetings like Christmas', () {
      final newYear = DateTime(2026, 1, 1, 10, 0);
      expect(GreetingHelper.getGreeting(time: newYear), equals('Happy New Year! 🎉'));

      final newYearsEve = DateTime(2026, 12, 31, 23, 0);
      expect(GreetingHelper.getGreeting(time: newYearsEve), equals('Farewell to another great year! 🎆'));

      // Dec 25 afternoon should return standard secular afternoon greeting, not Christmas
      final dec25 = DateTime(2026, 12, 25, 15, 0);
      final dec25Greeting = GreetingHelper.getGreeting(time: dec25, seed: 0);
      expect(GreetingHelper.afternoonGreetings.contains(dec25Greeting), isTrue);
      expect(dec25Greeting.contains('Christmas'), isFalse);
    });

    test('Weekly milestones: Friday evenings and Sunday mornings', () {
      final fridayEvening = DateTime(2026, 11, 20, 18, 0);
      expect(fridayEvening.weekday, equals(DateTime.friday));
      expect(GreetingHelper.getGreeting(time: fridayEvening), equals('Happy Friday!'));

      final sundayMorning = DateTime(2026, 11, 22, 9, 30);
      expect(sundayMorning.weekday, equals(DateTime.sunday));
      expect(GreetingHelper.getGreeting(time: sundayMorning), equals('Happy Sunday!'));
    });

    test('Time-of-day greetings: Morning (05:00 - 11:59)', () {
      final morning = DateTime(2026, 11, 18, 8, 30);
      final greeting = GreetingHelper.getGreeting(time: morning, seed: 0);
      expect(GreetingHelper.morningGreetings.contains(greeting), isTrue);
      expect(greeting, equals('Good morning!'));
    });

    test('Time-of-day greetings: Afternoon (12:00 - 16:59)', () {
      final afternoon = DateTime(2026, 11, 18, 14, 0);
      final greeting = GreetingHelper.getGreeting(time: afternoon, seed: 0);
      expect(GreetingHelper.afternoonGreetings.contains(greeting), isTrue);
      expect(greeting, equals('Good afternoon!'));
    });

    test('Time-of-day greetings: Evening (17:00 - 21:59)', () {
      final evening = DateTime(2026, 11, 18, 19, 30);
      final greeting = GreetingHelper.getGreeting(time: evening, seed: 0);
      expect(GreetingHelper.eveningGreetings.contains(greeting), isTrue);
      expect(greeting, equals('Good evening!'));
    });

    test('Time-of-day greetings: Night (22:00 - 04:59)', () {
      final lateNight = DateTime(2026, 11, 18, 23, 45);
      final greeting = GreetingHelper.getGreeting(time: lateNight, seed: 0);
      expect(GreetingHelper.nightGreetings.contains(greeting), isTrue);
      expect(greeting, equals('Good night!'));

      final earlyHours = DateTime(2026, 11, 19, 3, 15);
      final earlyGreeting = GreetingHelper.getGreeting(time: earlyHours, seed: 1);
      expect(GreetingHelper.nightGreetings.contains(earlyGreeting), isTrue);
      expect(earlyGreeting, equals('Burning the midnight oil?'));
    });

    test('formatDateHeader formats dates into weekday and month header', () {
      final testDate = DateTime(2026, 11, 18);
      expect(GreetingHelper.formatDateHeader(testDate), equals('Wednesday, November 18'));

      final janOne = DateTime(2026, 1, 1);
      expect(GreetingHelper.formatDateHeader(janOne), equals('Thursday, January 1'));
    });
  });

  group('HeatmapCalculator Unit Tests', () {
    test('getIntensityLevel scales from level 0 through 4 based on activity count', () {
      expect(HeatmapCalculator.getIntensityLevel(0), equals(0));
      expect(HeatmapCalculator.getIntensityLevel(1), equals(1));
      expect(HeatmapCalculator.getIntensityLevel(2), equals(1));
      expect(HeatmapCalculator.getIntensityLevel(3), equals(2));
      expect(HeatmapCalculator.getIntensityLevel(5), equals(2));
      expect(HeatmapCalculator.getIntensityLevel(6), equals(3));
      expect(HeatmapCalculator.getIntensityLevel(9), equals(3));
      expect(HeatmapCalculator.getIntensityLevel(10), equals(4));
      expect(HeatmapCalculator.getIntensityLevel(25), equals(4));
    });

    test('buildMonthMatrix applies auto relative scaling for high-volume days', () {
      final now = DateTime(2026, 12, 10);
      final logs = <Log>[];
      void addLogsOnDay(int day, int count) {
        for (int i = 0; i < count; i++) {
          logs.add(
            Log(
              id: 'd${day}_$i',
              templateId: 'cat-1',
              logTime: DateTime(2026, 12, day, 9 + (i % 10), 0),
              createdAt: now,
              updatedAt: now,
            ),
          );
        }
      }

      addLogsOnDay(1, 5);
      addLogsOnDay(2, 12);
      addLogsOnDay(3, 18);
      addLogsOnDay(4, 28);

      final matrix = HeatmapCalculator.buildMonthMatrix(
        logs: logs,
        year: 2026,
        month: 12,
        todayOverride: now,
      );
      final byDay = {
        for (final cell in matrix.whereType<HeatmapDayCell>()) cell.day: cell,
      };
      expect(byDay[1]!.level, equals(1));
      expect(byDay[2]!.level, equals(2));
      expect(byDay[3]!.level, equals(3));
      expect(byDay[4]!.level, equals(4));
    });

    test('getDailyCounts and buildMonthMatrix calculate monthly distribution correctly', () {
      final now = DateTime(2026, 11, 18);
      final logs = [
        Log(
          id: '1',
          templateId: 'cat-1',
          logTime: DateTime(2026, 11, 5, 10, 0),
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: '2',
          templateId: 'cat-1',
          logTime: DateTime(2026, 11, 5, 12, 0),
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: '3',
          templateId: 'cat-2',
          logTime: DateTime(2026, 11, 18, 9, 0),
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final countsAll = HeatmapCalculator.getDailyCounts(
        logs: logs,
        year: 2026,
        month: 11,
      );
      expect(countsAll[5], equals(2));
      expect(countsAll[18], equals(1));

      final countsCat1 = HeatmapCalculator.getDailyCounts(
        logs: logs,
        year: 2026,
        month: 11,
        templateId: 'cat-1',
      );
      expect(countsCat1[5], equals(2));
      expect(countsCat1[18], isNull);

      final matrixMonday = HeatmapCalculator.buildMonthMatrix(
        logs: logs,
        year: 2026,
        month: 11,
        firstDayOfWeek: FirstDayOfWeek.monday,
        todayOverride: now,
      );
      // Matrix length must be a multiple of 7
      expect(matrixMonday.length % 7, equals(0));
      final cell18 = matrixMonday.firstWhere((c) => c != null && c.day == 18)!;
      expect(cell18.isToday, isTrue);
      expect(cell18.count, equals(1));
      expect(cell18.level, equals(1));

      final matrixSunday = HeatmapCalculator.buildMonthMatrix(
        logs: logs,
        year: 2026,
        month: 11,
        firstDayOfWeek: FirstDayOfWeek.sunday,
        todayOverride: now,
      );
      expect(matrixSunday.length % 7, equals(0));
    });

    test('calculateCurrentStreak computes continuous streak accurately', () {
      final today = DateTime(2026, 11, 18);
      final logsWithStreak = [
        Log(id: '1', templateId: 'c1', logTime: today, createdAt: today, updatedAt: today),
        Log(id: '2', templateId: 'c1', logTime: today.subtract(const Duration(days: 1)), createdAt: today, updatedAt: today),
        Log(id: '3', templateId: 'c1', logTime: today.subtract(const Duration(days: 2)), createdAt: today, updatedAt: today),
        Log(id: '4', templateId: 'c1', logTime: today.subtract(const Duration(days: 4)), createdAt: today, updatedAt: today), // Gap on day 3
      ];

      final streak = HeatmapCalculator.calculateCurrentStreak(
        logs: logsWithStreak,
        referenceDate: today,
      );
      expect(streak, equals(3)); // Days 18, 17, 16

      // When today has no log yet, but yesterday did, streak is preserved
      final logsYesterdayOnly = [
        Log(id: '2', templateId: 'c1', logTime: today.subtract(const Duration(days: 1)), createdAt: today, updatedAt: today),
        Log(id: '3', templateId: 'c1', logTime: today.subtract(const Duration(days: 2)), createdAt: today, updatedAt: today),
      ];
      final streakYesterday = HeatmapCalculator.calculateCurrentStreak(
        logs: logsYesterdayOnly,
        referenceDate: today,
      );
      expect(streakYesterday, equals(2));

      // Streak broken when neither today nor yesterday had logs
      final logsOld = [
        Log(id: '3', templateId: 'c1', logTime: today.subtract(const Duration(days: 3)), createdAt: today, updatedAt: today),
      ];
      expect(HeatmapCalculator.calculateCurrentStreak(logs: logsOld, referenceDate: today), equals(0));
    });

    test('calculateActiveDaysInMonth, totalLogs, and calculateNumeric1Sum', () {
      final now = DateTime(2026, 11, 18);
      final logs = [
        Log(id: '1', templateId: 'c1', numeric1: 150.0, logTime: DateTime(2026, 11, 2), createdAt: now, updatedAt: now),
        Log(id: '2', templateId: 'c1', numeric1: 250.0, logTime: DateTime(2026, 11, 2), createdAt: now, updatedAt: now),
        Log(id: '3', templateId: 'c1', numeric1: 100.0, logTime: DateTime(2026, 11, 5), createdAt: now, updatedAt: now),
        Log(id: '4', templateId: 'c2', numeric1: 50.0, logTime: DateTime(2026, 11, 8), createdAt: now, updatedAt: now),
      ];

      expect(HeatmapCalculator.calculateActiveDaysInMonth(logs: logs, year: 2026, month: 11), equals(3));
      expect(HeatmapCalculator.calculateTotalLogsInMonth(logs: logs, year: 2026, month: 11), equals(4));

      final c1Sum = HeatmapCalculator.calculateNumeric1Sum(
        logs: logs,
        year: 2026,
        month: 11,
        templateId: 'c1',
      );
      expect(c1Sum, equals(500.0));
    });

    test('getTopTags sorts tags by frequency', () {
      final now = DateTime.now();
      final logs = [
        Log(id: '1', templateId: 'c1', tag1: 'Coffee', tag2: 'Work', logTime: now, createdAt: now, updatedAt: now),
        Log(id: '2', templateId: 'c1', tag1: 'Coffee', tag2: 'Morning', logTime: now, createdAt: now, updatedAt: now),
        Log(id: '3', templateId: 'c1', tag1: 'Coffee', logTime: now, createdAt: now, updatedAt: now),
        Log(id: '4', templateId: 'c1', tag1: 'Work', logTime: now, createdAt: now, updatedAt: now),
      ];

      final top = HeatmapCalculator.getTopTags(logs: logs, limit: 2);
      expect(top.length, equals(2));
      expect(top[0].key, equals('Coffee'));
      expect(top[0].value, equals(3));
      expect(top[1].key, equals('Work'));
      expect(top[1].value, equals(2));
    });
  });

  group('DayInspectionSheet Tests', () {
    testWidgets('Renders date header, log list, and action buttons', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetDate = DateTime(2026, 11, 18, 14, 30);
      const testTemplate = Template(
        id: 'cat-1',
        name: 'Expenses',
        icon: '💸',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Amount',
        unit1Label: '₹',
      );

      final dayLog = Log(
        id: 'log-1',
        templateId: 'cat-1',
        name: 'Lunch with colleagues',
        numeric1: 450.0,
        unit1: '₹',
        logTime: targetDate,
        createdAt: targetDate,
        updatedAt: targetDate,
      );

      bool historyOpened = false;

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
                      allLogs: [dayLog],
                      templateMap: {'cat-1': testTemplate},
                      templates: [testTemplate],
                      onOpenInLogs: () => historyOpened = true,
                    );
                  },
                  child: const Text('Open Sheet'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Wednesday, Nov 18, 2026'), findsOneWidget);
      expect(find.text('1 recorded'), findsOneWidget);
      expect(find.text('Expenses'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('day_inspection_category_cat-1')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      // Category count card itself does not display numeric aggregates
      expect(
        find.descendant(
          of: find.byKey(const Key('day_inspection_category_cat-1')),
          matching: find.textContaining('450 ₹'),
        ),
        findsNothing,
      );
      // Actual interactable log card is displayed below
      expect(find.byType(LogCard), findsOneWidget);

      // Tap Open in History
      await tester.tap(find.byKey(const Key('day_inspection_history_button')));
      await tester.pumpAndSettle();

      expect(historyOpened, isTrue);
    });

    testWidgets('Renders empty state when day has zero logs', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetDate = DateTime(2026, 11, 18);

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
                      allLogs: const [],
                      templateMap: const {},
                      templates: const [],
                    );
                  },
                  child: const Text('Open Empty Sheet'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Empty Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('No logs recorded on this day.'), findsOneWidget);
    });
  });

  group('HomeScreen Category Filter & Metrics Integration Tests', () {
    testWidgets('Renders category filter chips and switches to category metrics on tap', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime(2026, 11, 18, 10, 0);

      const t1 = Template(
        id: 'cat-expenses',
        name: 'Expenses',
        icon: '💸',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Spent',
        unit1Label: '₹',
      );

      const t2 = Template(
        id: 'cat-gym',
        name: 'Gym',
        icon: '💪',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Weight',
        unit1Label: 'kg',
      );

      final logs = [
        Log(
          id: 'l1',
          templateId: 'cat-expenses',
          name: 'Coffee',
          numeric1: 120.0,
          tag1: 'Coffee',
          logTime: now,
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: 'l2',
          templateId: 'cat-gym',
          name: 'Squat',
          numeric1: 100.0,
          logTime: now,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final fakeTemplatesBloc = FakeTemplatesBloc(
        state: const TemplatesState(templates: [t1, t2]),
      );
      final fakeLogsBloc = FakeLogsBloc(
        state: LogsState(logs: logs),
      );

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

      // Brand Title & Greeting
      expect(find.text('Vidha'), findsOneWidget);
      expect(find.text('Good morning!'), findsOneWidget);

      // Default Overview Card (All Categories selected, Daily default)
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text("Today's Logs"), findsOneWidget);
      expect(find.byKey(const Key('overview_streak_value')), findsOneWidget);
      expect(find.text('Streak (days)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('overview_streak_value')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('home_quick_log_button')), findsOneWidget);

      // Filter chips are present
      expect(find.byKey(const Key('home_category_chip_all')), findsOneWidget);
      expect(find.byKey(const Key('home_category_chip_cat-expenses')), findsOneWidget);
      expect(find.byKey(const Key('home_category_chip_cat-gym')), findsOneWidget);

      // Tap Expenses category chip
      await tester.tap(find.byKey(const Key('home_category_chip_cat-expenses')));
      await tester.pumpAndSettle();

      // Specific Category Card is now active
      // Quick Log button remains strictly "Quick Log" (does not change to category name)
      expect(find.widgetWithText(FilledButton, 'Quick Log'), findsOneWidget);
      expect(find.text('120 ₹'), findsNothing);
      expect(find.textContaining('Top tags'), findsNothing);
      expect(find.text('Expenses Overview'), findsOneWidget);
      expect(find.text('Expenses Calendar'), findsOneWidget);

      // Tap All Categories chip to return
      await tester.tap(find.byKey(const Key('home_category_chip_all')));
      await tester.pumpAndSettle();

      expect(find.text('Overview'), findsOneWidget);
    });

    testWidgets('Interacting with monthly calendar (month nav, today, and day drill-down) does not crash or overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime(2026, 11, 18, 14, 30);

      const t1 = Template(
        id: 'cat-expenses',
        name: 'Expenses',
        icon: '💸',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Spent',
        unit1Label: '₹',
      );

      final logs = [
        Log(
          id: 'l1',
          templateId: 'cat-expenses',
          name: 'Coffee',
          numeric1: 120.0,
          tag1: 'Coffee',
          logTime: now,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final fakeTemplatesBloc = FakeTemplatesBloc(
        state: const TemplatesState(templates: [t1]),
      );
      final fakeLogsBloc = FakeLogsBloc(
        state: LogsState(logs: logs),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: HomeScreen(
              testTime: now,
              greetingSeed: 0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Month Navigation: Prev Month
      expect(find.byKey(const Key('heatmap_prev_month_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('heatmap_prev_month_button')));
      await tester.pumpAndSettle();

      // Today button appears when month is not current
      expect(find.byKey(const Key('heatmap_today_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('heatmap_today_button')));
      await tester.pumpAndSettle();

      // Next Month
      expect(find.byKey(const Key('heatmap_next_month_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('heatmap_next_month_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('heatmap_today_button')));
      await tester.pumpAndSettle();

      // Tap Day 18 (has log)
      expect(find.byKey(const Key('heatmap_day_18')), findsOneWidget);
      await tester.tap(find.byKey(const Key('heatmap_day_18')));
      await tester.pumpAndSettle();

      // Day Inspection Sheet should be open with Expenses category count
      expect(
        find.descendant(of: find.byType(DayInspectionSheet), matching: find.text('Expenses')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('day_inspection_category_cat-expenses')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      // Category count card itself does not display numeric aggregates
      expect(
        find.descendant(
          of: find.byKey(const Key('day_inspection_category_cat-expenses')),
          matching: find.textContaining('120 ₹'),
        ),
        findsNothing,
      );
      // Actual interactable log card is displayed below
      expect(find.byType(LogCard), findsOneWidget);

      // Tap Quick Log button in DayInspectionSheet to open quick log bottom sheet
      await tester.tap(find.byKey(const Key('day_inspection_quick_log_button')));
      await tester.pumpAndSettle();

      // Verify QuickLogBottomSheet opened cleanly
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);

      // Close sheet cleanly
      Navigator.of(tester.element(find.byType(QuickLogBottomSheet))).pop();
      await tester.pumpAndSettle();
    });
  });

  group('MainNavigationScreen Home Integration Tests', () {
    testWidgets('Defaults to Home tab and switches tabs upon selection', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeTemplatesBloc = FakeTemplatesBloc();
      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: const MainNavigationScreen(initialIndex: 0),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Vidha'), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);

      // Tap Categories tab (index 1)
      await tester.tap(find.byIcon(Icons.folder_copy_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Categories'), findsOneWidget);
    });

    testWidgets('Programmatic navigation from Home to Logs allows returning to Home on back', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeTemplatesBloc = FakeTemplatesBloc();
      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: const MainNavigationScreen(initialIndex: 0),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);

      // Simulate programmatic navigation to Logs tab (tab index 2) as triggered by Activity Map
      tester.widget<HomeScreen>(find.byType(HomeScreen)).onNavigateToTab?.call(2);
      await tester.pumpAndSettle();

      // Now on LogsScreen with back button shown
      expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);

      // Tapping back button returns to HomeScreen (tab 0)
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Home tab hides top and bottom bars on scroll down and reshows on scroll up', (tester) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeTemplatesBloc = FakeTemplatesBloc();
      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: const MainNavigationScreen(initialIndex: 0),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initially both top header and bottom NavigationBar have full height
      final headerFinder = find.byKey(const Key('home_vidha_about_button'));
      final navBarFinder = find.byType(NavigationBar);
      expect(tester.getSize(headerFinder).height, greaterThan(0));
      expect(tester.getSize(navBarFinder).height, greaterThan(0));

      // Scroll down on Home CustomScrollView
      final scrollFinder = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(CustomScrollView),
      );
      await tester.drag(scrollFinder, const Offset(0, -300));
      await tester.pumpAndSettle();

      // Both bars smoothly collapse to height 0
      final headerAlign = tester.widget<AnimatedAlign>(
        find.ancestor(of: headerFinder, matching: find.byType(AnimatedAlign)).first,
      );
      final navAlign = tester.widget<AnimatedAlign>(
        find.ancestor(of: navBarFinder, matching: find.byType(AnimatedAlign)).first,
      );
      expect(headerAlign.heightFactor, 0.0);
      expect(navAlign.heightFactor, 0.0);

      // Scroll up slightly -> both bars reshow
      await tester.drag(scrollFinder, const Offset(0, 120));
      await tester.pumpAndSettle();

      final headerAlignAfter = tester.widget<AnimatedAlign>(
        find.ancestor(of: headerFinder, matching: find.byType(AnimatedAlign)).first,
      );
      final navAlignAfter = tester.widget<AnimatedAlign>(
        find.ancestor(of: navBarFinder, matching: find.byType(AnimatedAlign)).first,
      );
      expect(headerAlignAfter.heightFactor, 1.0);
      expect(navAlignAfter.heightFactor, 1.0);
    });
  });
}
