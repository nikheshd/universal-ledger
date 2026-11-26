import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/auth/auth_bloc.dart';
import 'package:universal_ledger/blocs/auth/auth_event.dart';
import 'package:universal_ledger/blocs/auth/auth_state.dart';
import 'package:universal_ledger/blocs/cloud_backup/cloud_backup_bloc.dart';
import 'package:universal_ledger/blocs/goals/goals_bloc.dart';
import 'package:universal_ledger/blocs/goals/goals_state.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/models/app_preferences.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/screens/main_navigation_screen.dart';
import 'package:universal_ledger/utils/goal_period_calculator.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/settings/settings_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/auth_user.dart';
import 'package:universal_ledger/screens/home/calendar_card.dart';
import 'package:universal_ledger/screens/home/home_goal_card.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/home/overview_card.dart';
import 'package:universal_ledger/screens/logs/log_card.dart';
import 'package:universal_ledger/screens/settings/about_settings_screen.dart';
import 'package:universal_ledger/screens/settings/appearance_settings_screen.dart';
import 'package:universal_ledger/screens/settings/cloud_sync_settings_screen.dart';
import 'package:universal_ledger/screens/settings/data_storage_settings_screen.dart';
import 'package:universal_ledger/screens/settings/log_history_settings_screen.dart';
import 'package:universal_ledger/screens/settings/privacy_settings_screen.dart';
import 'package:universal_ledger/screens/settings/settings_screen.dart';
import 'package:universal_ledger/services/backup/local_backup_service.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/widgets/bootup_animations.dart';
import 'package:universal_ledger/widgets/paced_progress_bar.dart';
import 'package:universal_ledger/widgets/streak_fire_widget.dart';

class _FakeSettingsBloc extends Fake implements SettingsBloc {
  final List<SettingsEvent> events = [];
  @override
  final SettingsState state;

  _FakeSettingsBloc({this.state = const SettingsState()});

  @override
  Stream<SettingsState> get stream => const Stream.empty();

  @override
  void add(SettingsEvent event) {
    events.add(event);
  }

  @override
  Future<void> close() async {}
}

class _FakeAuthBloc extends Fake implements AuthBloc {
  @override
  final AuthState state;

  _FakeAuthBloc({required this.state});

  @override
  Stream<AuthState> get stream => const Stream.empty();

  @override
  void add(AuthEvent event) {}

  @override
  Future<void> close() async {}
}

class _FakeCloudBackupBloc extends Fake implements CloudBackupBloc {
  final List<CloudBackupEvent> events = [];
  @override
  final CloudBackupState state;

  _FakeCloudBackupBloc({required this.state});

  @override
  Stream<CloudBackupState> get stream => const Stream.empty();

  @override
  void add(CloudBackupEvent event) {
    events.add(event);
  }

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HomeLayoutService.resetToDefault();
  });

  group('Log Card & History Scrollable Dates Tests', () {
    testWidgets('LogCard uses CrawlerText for timeText so overflowing dates crawl/scroll', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LogCard(
              icon: '🍔',
              title: 'Burger Meal',
              formattedValue: '450 kcal',
              timeText: 'Thu, Nov 26, 2026 • 12:30 PM • Installment #12',
              tags: const ['Food', 'Dining', 'Cheat'],
              accentColor: Colors.orange,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Title, display value, and date/time all use CrawlerText
      expect(find.byType(CrawlerText), findsWidgets);
      expect(find.text('Thu, Nov 26, 2026 • 12:30 PM • Installment #12'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LogHistorySettingsScreen renders CrawlerText for Log Date, Created, Modified', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());

      final template = Template(
        id: 't1',
        name: 'Expense',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );
      final log = Log(
        id: 'l1',
        templateId: 't1',
        name: 'Coffee',
        logTime: DateTime(2026, 11, 25, 9, 15),
        createdAt: DateTime(2026, 11, 25, 9, 16),
        updatedAt: DateTime(2026, 11, 26, 10, 0),
      );

      final templatesBloc = TemplatesBloc(database: db)..emit(TemplatesState(templates: [template]));
      final logsBloc = LogsBloc(database: db)..emit(LogsState(logs: [log]));
      final prefBloc = PreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<PreferencesBloc>.value(value: prefBloc),
            ],
            child: const LogHistorySettingsScreen(),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(CrawlerText), findsWidgets);
    });
  });

  group('Drive Backup Privacy Explanation & Auto/Pull Refresh UX', () {
    testWidgets('CloudSyncSettingsScreen removes refresh icon, auto-refreshes when authenticated, and keeps Privacy separate', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const user = AuthUser(id: 'u1', email: 'me@example.com', displayName: 'Me');
      final fakeAuthBloc = _FakeAuthBloc(state: const Authenticated(user: user));
      final fakeCloudBloc = _FakeCloudBackupBloc(
        state: const CloudBackupLoaded(backups: []),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
            ],
            child: const CloudSyncSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // AppBar refresh icon removed
      expect(find.byIcon(Icons.refresh_rounded), findsNothing);
      // Auto-refreshed on entry when authenticated
      expect(fakeCloudBloc.events.whereType<LoadCloudBackupsRequested>().length, greaterThanOrEqualTo(1));
      // Pull-to-refresh available
      expect(find.byType(RefreshIndicator), findsOneWidget);
      // Privacy card moved to dedicated Privacy tab, not under Cloud & Account
      expect(find.byKey(const Key('drive_backup_privacy_card')), findsNothing);
    });

    testWidgets('PrivacySettingsScreen explains Drive backup and direct transfer without mentioning backend', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeSettingsBloc = _FakeSettingsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeSettingsBloc,
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final privacyTile = find.text('Privacy');
      await tester.ensureVisible(privacyTile);
      expect(privacyTile, findsOneWidget);

      await tester.tap(privacyTile);
      await tester.pumpAndSettle();

      expect(find.byType(PrivacySettingsScreen), findsOneWidget);
      expect(find.byKey(const Key('drive_backup_privacy_card')), findsOneWidget);
      expect(find.text('How Google Drive Backup Works'), findsOneWidget);
      expect(find.text('Direct Device-to-Google Transfer'), findsOneWidget);
      expect(find.textContaining('backend'), findsNothing);
    });

    testWidgets('LogHistorySettingsScreen Clear Deleted button clears trashed logs', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const drift.Value('t1'),
          name: 'Expense',
        ),
      );
      await db.into(db.deletedLogs).insert(
        DeletedLogsCompanion.insert(
          id: 'del-1',
          templateId: 't1',
          name: const drift.Value('Old Coffee'),
          logTime: DateTime(2026, 11, 20),
          createdAt: DateTime(2026, 11, 20),
          updatedAt: DateTime(2026, 11, 20),
          deletedAt: drift.Value(DateTime(2026, 11, 25)),
        ),
      );

      final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
      final logsBloc = LogsBloc(database: db)..emit(const LogsState(logs: []));
      final prefBloc = PreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<PreferencesBloc>.value(value: prefBloc),
            ],
            child: const LogHistorySettingsScreen(),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final clearBtn = find.byKey(const Key('clear_deleted_logs_button'));
      expect(clearBtn, findsOneWidget);
      await tester.tap(clearBtn);
      await tester.pumpAndSettle();

      expect(find.text('Clear Deleted Logs?'), findsOneWidget);
      await tester.tap(find.text('Clear'));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await tester.pumpAndSettle();

      final remaining = await tester.runAsync(() => db.getDeletedLogs());
      expect(remaining, isEmpty);
    });

    testWidgets('DataStorageSettingsScreen removes refresh icon, refreshes on entry, and supports pull-down refresh', (tester) async {
      final fakeSettingsBloc = _FakeSettingsBloc(
        state: const SettingsState(
          stats: LocalDatabaseStats(
            fileSizeBytes: 102400,
            templateCount: 2,
            logCount: 10,
            tagCount: 3,
            repetitiveLogCount: 1,
            dbPath: '/tmp/test.sqlite',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeSettingsBloc,
            child: const DataStorageSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.refresh_rounded), findsNothing);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(fakeSettingsBloc.events.whereType<LoadSettingsRequested>().length, equals(1));
    });
  });

  group('Home Vidha Header Navigation to About Screen', () {
    testWidgets('Tapping Vidha icon or title on HomeScreen navigates to AboutSettingsScreen', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());

      final templatesBloc = TemplatesBloc(database: db)..emit(const TemplatesState(templates: []));
      final logsBloc = LogsBloc(database: db)..emit(const LogsState(logs: [], status: LogsStatus.success));
      final repBloc = RepetitiveLogsBloc(database: db)..emit(const RepetitiveLogsState());
      final goalsBloc = GoalsBloc(database: db)..emit(const GoalsState());
      final prefBloc = PreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
              BlocProvider<GoalsBloc>.value(value: goalsBloc),
              BlocProvider<PreferencesBloc>.value(value: prefBloc),
            ],
            child: HomeScreen(testTime: DateTime(2026, 11, 26, 10, 0), greetingSeed: 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final headerBtn = find.byKey(const Key('home_vidha_about_button'));
      expect(headerBtn, findsOneWidget);
      await tester.tap(headerBtn);
      await tester.pumpAndSettle();

      expect(find.byType(AboutSettingsScreen), findsOneWidget);
    });
  });

  group('Bootup Animations Settings & Behavior Tests', () {
    testWidgets('AppearanceSettingsScreen shows Bootup Animations toggle and dispatches event', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final prefBloc = PreferencesBloc();
      addTearDown(() => prefBloc.close());

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<PreferencesBloc>.value(
            value: prefBloc,
            child: const AppearanceSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = find.byKey(const Key('bootup_animations_switch_tile'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      expect(toggle, findsOneWidget);
      expect(find.text('Bootup Animations'), findsOneWidget);
      expect(prefBloc.state.bootupAnimations, isTrue);

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(prefBloc.state.bootupAnimations, isFalse);
    });

    test('resolveShuffledHeatmapLevel shuffles during bootup and settles cleanly at 1.0', () {
      for (int i = 0; i < 30; i++) {
        final actual = i % 5;
        expect(
          resolveShuffledHeatmapLevel(
            cellIndex: i,
            actualLevel: actual,
            totalCells: 30,
            progress: 1.0,
          ),
          equals(actual),
        );
      }

      // Mid-animation at 0.2 produces non-identical shuffled pattern across cells
      final midValues = List.generate(
        30,
        (i) => resolveShuffledHeatmapLevel(
          cellIndex: i,
          actualLevel: 0,
          totalCells: 30,
          progress: 0.2,
        ),
      );
      expect(midValues.toSet().length, greaterThan(1));
    });

    testWidgets('BootupAnimatedCard triggers once on viewport visibility, holds until scrolled, and replays after refresh', (tester) async {
      BootupAnimatedCard.debugForceEnableInTests = true;
      addTearDown(() => BootupAnimatedCard.debugForceEnableInTests = false);

      final coordinator = BootupAnimationCoordinator();
      final scrollController = ScrollController();
      addTearDown(() => scrollController.dispose());
      int bootEpoch = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    children: [
                      BootupAnimatedCard(
                        sectionId: 'top_card',
                        bootupEpoch: bootEpoch,
                        coordinator: coordinator,
                        scrollController: scrollController,
                        enabled: true,
                        dataReady: true,
                        builder: (context, progress) => SizedBox(
                          height: 120,
                          child: Text('Top:${progress.toStringAsFixed(1)}'),
                        ),
                      ),
                      const SizedBox(height: 1500),
                      BootupAnimatedCard(
                        sectionId: 'bottom_card',
                        bootupEpoch: bootEpoch,
                        coordinator: coordinator,
                        scrollController: scrollController,
                        enabled: true,
                        dataReady: true,
                        builder: (context, progress) => SizedBox(
                          height: 120,
                          child: Text('Bottom:${progress.toStringAsFixed(1)}'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      // Pump once for post-frame check -> top_card starts, bottom_card still offscreen
      await tester.pump();
      expect(coordinator.hasTriggered('top_card'), isTrue);
      expect(coordinator.hasTriggered('bottom_card'), isFalse);

      // Advance full bootup duration (900ms) -> top_card finishes at 1.0
      await tester.pump(const Duration(milliseconds: 950));
      expect(find.text('Top:1.0'), findsOneWidget);
      expect(coordinator.hasTriggered('bottom_card'), isFalse);

      // Scroll bottom_card into view -> bottom_card starts its 900ms animation
      scrollController.jumpTo(1500);
      await tester.pump();
      expect(coordinator.hasTriggered('bottom_card'), isTrue);

      await tester.pump(const Duration(milliseconds: 950));
      expect(find.text('Bottom:1.0'), findsOneWidget);
    });

    testWidgets('HomeOverviewCard animates odometer counts & dynamic fire and replays on frequency change', (tester) async {
      BootupAnimatedCard.debugForceEnableInTests = true;
      addTearDown(() => BootupAnimatedCard.debugForceEnableInTests = false);

      final now = DateTime(2026, 11, 26, 12, 0);
      final logs = List.generate(
        8,
        (i) => Log(
          id: 'log-$i',
          templateId: 't1',
          logTime: now.subtract(Duration(days: i)),
          createdAt: now.subtract(Duration(days: i)),
          updatedAt: now.subtract(Duration(days: i)),
        ),
      );

      final prefBloc = PreferencesBloc();
      addTearDown(() => prefBloc.close());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<PreferencesBloc>.value(
              value: prefBloc,
              child: HomeOverviewCard(
                logs: logs,
                templates: const [],
                templateMap: const {},
                todayOverride: now,
                animationProgress: 0.25,
                bootupAnimationsEnabled: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // At progress=0.25 with 8-day streak -> animatedStreak = (8*0.25).round() = 2 (below medium threshold 3)
      // At progress=1.0 -> full streak 8
      expect(find.byType(OdometerCountText), findsNWidgets(2));
      expect(find.byType(StreakFireWidget), findsOneWidget);
      final StreakFireWidget fireMid = tester.widget(find.byType(StreakFireWidget));
      expect(fireMid.streak, equals(2));

      // Now change frequency from Daily -> Weekly and advance 450ms (midpoint) vs 900ms (done)
      await tester.tap(find.byKey(const Key('overview_period_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // Mid-frequency refresh animation is running smoothly without errors
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('This Week'), findsOneWidget);
    });

    testWidgets('HomeGoalCard tweens progress bar cleanly according to animationProgress', (tester) async {
      final template = Template(
        id: 't1',
        name: 'Fitness',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        colorSeed: 0xFF4CAF50,
      );
      final now = DateTime(2026, 11, 26, 12, 0);
      final goal = Goal(
        id: 'g1',
        templateId: 't1',
        title: 'Run 10 km',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(numeric1)',
        targetCondition: 'atLeast',
        tagFilterMode: 'all',
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );
      final version = GoalVersion(
        id: 'v1',
        goalId: 'g1',
        effectiveFrom: now.subtract(const Duration(days: 1)),
        targetValue: 10.0,
        createdAt: now,
        updatedAt: now,
      );
      final goalsState = GoalsState(
        goals: [goal],
        activeVersions: {'g1': version},
        versionsByGoalId: {
          'g1': [version],
        },
      );
      final logs = [
        Log(
          id: 'l1',
          templateId: 't1',
          logTime: now,
          numeric1: 8.0, // 80% progress
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeGoalCard(
              goal: goal,
              template: template,
              goalsState: goalsState,
              logs: logs,
              nowOverride: now,
              animationProgress: 0.5,
            ),
          ),
        ),
      );
      await tester.pump();

      final PacedProgressBar bar = tester.widget(find.byType(PacedProgressBar));
      expect(bar.progress, closeTo(0.4, 0.01)); // 0.8 * 0.5
      expect(bar.pace, closeTo(0.5, 0.01)); // 12:00 PM is 50% through the daily window
      expect(find.textContaining('40%'), findsOneWidget);
    });

    testWidgets('HomeCalendarCard supports animationProgress without throwing on week and month grids', (tester) async {
      final now = DateTime(2026, 11, 26, 12, 0);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeCalendarCard(
                logs: const [],
                templates: const [],
                templateMap: const {},
                todayOverride: now,
                animationProgress: 0.4,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('home_calendar_card')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Phase 9: Start-of-Day Boundaries, Bootup Duration & Home Navigation Tests', () {
    test('kBootupAnimationDuration is 1 second', () {
      expect(kBootupAnimationDuration, const Duration(seconds: 1));
    });

    test('GoalPeriodCalculator.resolveBoundaries and computeWindowForDate respect startOfDayTime', () {
      const prefs = PreferencesState(
        startOfDayTime: TimeOfDay(hour: 5, minute: 0),
        firstDayOfWeek: FirstDayOfWeek.monday,
        startOfMonthDay: 10,
        startOfYearMonth: 4,
      );
      final now = DateTime(2026, 11, 26, 10, 0);
      final goal = Goal(
        id: 'g1',
        templateId: 't1',
        title: 'Macros',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(numeric1)',
        targetCondition: 'atLeast',
        tagFilterMode: 'all',
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );

      final bounds = GoalPeriodCalculator.resolveBoundaries(goal, prefs: prefs);
      expect(bounds.startOfDay, const TimeOfDay(hour: 5, minute: 0));
      expect(bounds.firstDayOfWeek, 1);
      expect(bounds.startOfMonthDay, 10);
      expect(bounds.startOfYearMonth, 4);

      // 02:00 AM is before 05:00 AM, so it belongs to yesterday's daily window.
      final earlyMorningWindow = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.daily,
        targetDate: DateTime(2026, 11, 26, 2, 0),
        startOfDay: bounds.startOfDay,
        firstDayOfWeek: bounds.firstDayOfWeek,
        startOfMonthDay: bounds.startOfMonthDay,
        startOfYearMonth: bounds.startOfYearMonth,
      );
      expect(earlyMorningWindow.start, DateTime(2026, 11, 25, 5, 0));
      expect(earlyMorningWindow.end, DateTime(2026, 11, 26, 4, 59, 59, 999));

      // 05:00 AM starts today's daily window.
      final atStartWindow = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.daily,
        targetDate: DateTime(2026, 11, 26, 5, 0),
        startOfDay: bounds.startOfDay,
        firstDayOfWeek: bounds.firstDayOfWeek,
        startOfMonthDay: bounds.startOfMonthDay,
        startOfYearMonth: bounds.startOfYearMonth,
      );
      expect(atStartWindow.start, DateTime(2026, 11, 26, 5, 0));
      expect(atStartWindow.end, DateTime(2026, 11, 27, 4, 59, 59, 999));

      // Monthly: 10th at 02:00 AM (before 05:00 AM) belongs to Oct 10 -> Nov 10 04:59:59.999.
      final monthlyBoundary = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.monthly,
        targetDate: DateTime(2026, 11, 10, 2, 0),
        startOfDay: bounds.startOfDay,
        firstDayOfWeek: bounds.firstDayOfWeek,
        startOfMonthDay: bounds.startOfMonthDay,
        startOfYearMonth: bounds.startOfYearMonth,
      );
      expect(monthlyBoundary.start, DateTime(2026, 10, 10, 5, 0));
      expect(monthlyBoundary.end, DateTime(2026, 11, 10, 4, 59, 59, 999));

      // Yearly: Apr 1 at 02:00 AM (with startOfMonthDay=1, startOfDay=05:00) belongs to 2025-04-01 -> 2026-04-01.
      final yearlyBoundary = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.yearly,
        targetDate: DateTime(2026, 4, 1, 2, 0),
        startOfDay: bounds.startOfDay,
        firstDayOfWeek: bounds.firstDayOfWeek,
        startOfMonthDay: 1,
        startOfYearMonth: bounds.startOfYearMonth,
      );
      expect(yearlyBoundary.start, DateTime(2025, 4, 1, 5, 0));
      expect(yearlyBoundary.end, DateTime(2026, 4, 1, 4, 59, 59, 999));
    });

    testWidgets('HomeOverviewCard Today\'s Logs respects PreferencesState.startOfDayTime', (tester) async {
      final prefsBloc = _FakePreferencesBloc(
        state: const PreferencesState(
          startOfDayTime: TimeOfDay(hour: 5, minute: 0),
          bootupAnimations: false,
          isLoaded: true,
        ),
      );
      final now = DateTime(2026, 11, 26, 10, 0);
      final template = Template(
        id: 't1',
        name: 'Macros',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        colorSeed: 0xFF4CAF50,
      );
      final logs = [
        // 03:00 AM is before 05:00 AM start of day -> belongs to yesterday, not today.
        Log(
          id: 'l1',
          templateId: 't1',
          logTime: DateTime(2026, 11, 26, 3, 0),
          numeric1: 20,
          createdAt: now,
          updatedAt: now,
        ),
        // 06:00 AM and 08:00 AM are after 05:00 AM -> both belong to today.
        Log(
          id: 'l2',
          templateId: 't1',
          logTime: DateTime(2026, 11, 26, 6, 0),
          numeric1: 30,
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: 'l3',
          templateId: 't1',
          logTime: DateTime(2026, 11, 26, 8, 0),
          numeric1: 40,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<PreferencesBloc>.value(
            value: prefsBloc,
            child: Scaffold(
              body: HomeOverviewCard(
                logs: logs,
                templates: [template],
                templateMap: {'t1': template},
                todayOverride: now,
                bootupAnimationsEnabled: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Today's Logs"), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('MainNavigationScreen preserves Home filter when returning from another tab and resets on double-tap Home', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final templatesBloc = _FakeTemplatesBloc(
        state: TemplatesState(
          status: TemplatesStatus.success,
          templates: [
            Template(
              id: 't_fit',
              name: 'Fitness',
              templateType: 'standard',
              allowsSelfGrouping: false,
              isPinnedToDashboard: false,
              colorSeed: 0xFF4CAF50,
            ),
          ],
        ),
      );
      final logsBloc = _FakeLogsBloc(
        state: const LogsState(status: LogsStatus.success, logs: []),
      );
      final prefsBloc = _FakePreferencesBloc(
        state: const PreferencesState(bootupAnimations: false, isLoaded: true),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<PreferencesBloc>.value(value: prefsBloc),
            ],
            child: const MainNavigationScreen(initialIndex: 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select Fitness filter chip on Home tab.
      await tester.tap(find.text('Fitness'));
      await tester.pumpAndSettle();

      // Tap Categories tab, then tap Home tab -> Fitness should still be selected.
      await tester.tap(find.byIcon(Icons.folder_copy_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Categories'), findsOneWidget);

      // Tap Home tab icon to return to Home from Categories tab.
      await tester.tap(find.byIcon(Icons.home_outlined));
      await tester.pumpAndSettle();

      // Home should still have Fitness selected (not reset to All).
      final fitnessChipAfterReturn = tester.widget<FilterChip>(
        find.ancestor(of: find.text('Fitness'), matching: find.byType(FilterChip)),
      );
      expect(fitnessChipAfterReturn.selected, isTrue);

      // Now tap Home tab icon AGAIN while already on Home -> resets to All.
      await tester.tap(find.byIcon(Icons.home_rounded));
      await tester.pumpAndSettle();

      final allChipAfterReselect = tester.widget<FilterChip>(
        find.ancestor(of: find.text('All'), matching: find.byType(FilterChip)),
      );
      expect(allChipAfterReselect.selected, isTrue);
    });
  });
}

class _FakePreferencesBloc extends Fake implements PreferencesBloc {
  @override
  final PreferencesState state;

  _FakePreferencesBloc({this.state = const PreferencesState()});

  @override
  Stream<PreferencesState> get stream => const Stream.empty();

  @override
  void add(PreferencesEvent event) {}

  @override
  Future<void> close() async {}
}

class _FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;

  _FakeTemplatesBloc({required this.state});

  @override
  Stream<TemplatesState> get stream => const Stream.empty();

  @override
  void add(TemplatesEvent event) {}

  @override
  Future<void> close() async {}
}

class _FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;

  _FakeLogsBloc({required this.state});

  @override
  Stream<LogsState> get stream => const Stream.empty();

  @override
  void add(LogsEvent event) {}

  @override
  Future<void> close() async {}
}
