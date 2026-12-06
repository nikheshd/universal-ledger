import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/goals/goals_bloc.dart';
import 'package:universal_ledger/blocs/goals/goals_event.dart';
import 'package:universal_ledger/blocs/goals/goals_state.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/screens/home/home_goal_card.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/templates/goal_detail_screen.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
import 'package:universal_ledger/utils/goal_evaluator.dart';
import 'package:universal_ledger/utils/goal_period_calculator.dart';
import 'package:universal_ledger/widgets/app_notification.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Template template;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HomeLayoutService.resetToDefault();
    AppNotification.showToasts = false;

    db = AppDatabase(NativeDatabase.memory());

    await db.into(db.templates).insert(
      TemplatesCompanion.insert(
        id: const drift.Value('fitness-cat'),
        name: 'Fitness',
        colorSeed: const drift.Value(0xFF4CAF50),
        numeric1Label: const drift.Value('Calories'),
      ),
    );

    template = await (db.select(db.templates)..where((t) => t.id.equals('fitness-cat'))).getSingle();
  });

  tearDown(() async {
    AppNotification.showToasts = true;
    await db.close();
  });

  group('HomeLayoutService Goal Sections', () {
    test('addGoalSection, isGoalAdded, and removeGoalSection work correctly', () async {
      const goalId = 'test-goal-42';

      expect(HomeLayoutService.isGoalAdded(goalId), isFalse);

      await HomeLayoutService.addGoalSection(goalId, goalTitle: 'Run 10km');
      expect(HomeLayoutService.isGoalAdded(goalId), isTrue);

      final def = HomeLayoutService.getDefinition('goal_$goalId');
      expect(def, isNotNull);
      expect(def?.title, 'Run 10km');
      expect(def?.icon, Icons.track_changes_rounded);

      await HomeLayoutService.removeGoalSection(goalId);
      expect(HomeLayoutService.isGoalAdded(goalId), isFalse);
    });
  });

  group('HomeGoalCard widget', () {
    testWidgets('renders category, frequency, status, title, and metric progress', (tester) async {
      final goal = Goal(
        id: 'goal-1',
        templateId: template.id,
        title: 'Daily Calorie Target',
        notes: 'Burn at least 500 kcal daily',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(numeric1)',
        targetCondition: 'atLeast',
        tagFilterMode: 'all',
        sortOrder: 0,
        metricsJson: jsonEncode([
          {
            'id': 'm1',
            'name': 'Calories Burned',
            'type': 'sum_field',
            'fieldKey': 'numeric1',
            'targetCondition': 'atLeast',
          }
        ]),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final activeVersion = GoalVersion(
        id: 'gv-1',
        goalId: goal.id,
        effectiveFrom: DateTime.now().subtract(const Duration(days: 1)),
        targetValue: 500,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final goalsState = GoalsState(
        status: GoalsStatus.success,
        goals: [goal],
        activeVersions: {goal.id: activeVersion},
      );

      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeGoalCard(
              goal: goal,
              template: template,
              goalsState: goalsState,
              logs: const [],
              onTap: () {
                tapped = true;
              },
            ),
          ),
        ),
      );

      expect(find.text('Daily Calorie Target'), findsOneWidget);
      expect(find.text('Burn at least 500 kcal daily'), findsNothing); // Goal description omitted on Home
      expect(find.text('Fitness'), findsOneWidget);
      expect(find.text('Daily'), findsOneWidget);
      expect(find.text('Calories Burned'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing); // Removed '>' on Home goal cards

      await tester.tap(find.byType(HomeGoalCard));
      expect(tapped, isTrue);
    });

    testWidgets('multi-metric goal renders compact status history-style rows and no > arrow', (tester) async {
      final goal = Goal(
        id: 'goal-multi',
        templateId: template.id,
        title: 'Macros Goal',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(numeric1)',
        targetCondition: 'atLeast',
        tagFilterMode: 'all',
        sortOrder: 0,
        metricsJson: jsonEncode([
          {
            'id': 'm1',
            'name': 'Protein',
            'type': 'sum_field',
            'fieldKey': 'numeric1',
            'targetCondition': 'atLeast',
          },
          {
            'id': 'm2',
            'name': 'Carbs',
            'type': 'sum_field',
            'fieldKey': 'numeric1',
            'targetCondition': 'atMost',
          },
        ]),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final activeVersion = GoalVersion(
        id: 'gv-multi',
        goalId: goal.id,
        effectiveFrom: DateTime.now().subtract(const Duration(days: 1)),
        targetValue: 150,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final goalsState = GoalsState(
        status: GoalsStatus.success,
        goals: [goal],
        activeVersions: {goal.id: activeVersion},
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeGoalCard(
              goal: goal,
              template: template,
              goalsState: goalsState,
              logs: const [],
            ),
          ),
        ),
      );

      expect(find.text('Protein'), findsOneWidget);
      expect(find.text('Carbs'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });

    testWidgets('keeps time left pill on exceeded single-metric card', (tester) async {
      final now = DateTime(2026, 11, 27, 10, 0);
      final goal = Goal(
        id: 'goal-exceeded',
        templateId: template.id,
        title: 'Sugar Limit',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(Calories)',
        targetCondition: 'at_most',
        tagFilterMode: 'none',
        sortOrder: 0,
        metricsJson: jsonEncode([
          {
            'id': 'm1',
            'name': 'Sugar',
            'formula': 'SUM(Calories)',
            'targetCondition': 'atMost',
          }
        ]),
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
      );

      final activeVersion = GoalVersion(
        id: 'gv-exceeded',
        goalId: goal.id,
        effectiveFrom: now.subtract(const Duration(days: 2)),
        targetValue: 50,
        createdAt: now,
        updatedAt: now,
      );

      final log = Log(
        id: 'log-ex-1',
        templateId: template.id,
        logTime: now,
        numeric1: 80,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeGoalCard(
              goal: goal,
              template: template,
              goalsState: GoalsState(
                status: GoalsStatus.success,
                goals: [goal],
                activeVersions: {goal.id: activeVersion},
              ),
              logs: [log],
              nowOverride: now,
            ),
          ),
        ),
      );

      expect(find.text('Exceeded'), findsOneWidget);
      expect(find.text('13h left'), findsNothing);
    });

    test('rounds large deltas (100..999) to whole numbers while preserving small decimals', () {
      expect(
        GoalMetricDefinition.computeDelta(
          evaluatedValue: 1387.4,
          targetValue: 2300.0,
          condition: GoalCondition.atLeast,
        ),
        '913 to go',
      );
      expect(
        GoalMetricDefinition.computeDelta(
          evaluatedValue: 62.4,
          targetValue: 65.0,
          condition: GoalCondition.atLeast,
        ),
        '2.6 to go',
      );
    });

    testWidgets('renders milestone value as bold current+unit with muted baseline -> target', (tester) async {
      final now = DateTime(2026, 11, 27, 10, 0);
      final goal = Goal(
        id: 'goal-bulk',
        templateId: template.id,
        title: 'Bulk up',
        goalType: 'milestone',
        status: 'active',
        formula: 'LATEST(Calories)',
        unitLabel: 'kg',
        targetCondition: 'at_least',
        tagFilterMode: 'none',
        sortOrder: 0,
        metricsJson: jsonEncode([
          {
            'id': 'm1',
            'name': 'Weight',
            'formula': 'LATEST(Calories)',
            'targetCondition': 'atLeast',
          }
        ]),
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
      );

      final activeVersion = GoalVersion(
        id: 'gv-bulk',
        goalId: goal.id,
        effectiveFrom: now.subtract(const Duration(days: 2)),
        startValue: 62.4,
        targetValue: 65.0,
        targetDate: now.add(const Duration(days: 30)),
        createdAt: now,
        updatedAt: now,
      );

      final log = Log(
        id: 'log-bulk-1',
        templateId: template.id,
        logTime: now,
        numeric1: 62.4,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeGoalCard(
              goal: goal,
              template: template,
              goalsState: GoalsState(
                status: GoalsStatus.success,
                goals: [goal],
                activeVersions: {goal.id: activeVersion},
              ),
              logs: [log],
              nowOverride: now,
            ),
          ),
        ),
      );

      expect(find.textContaining('62.4 kg / 62.4 → 65'), findsOneWidget);
      expect(find.text('0% • 2.6 to go'), findsOneWidget);
    });

    test('GoalCondition.fromString handles symbols and upper limit evaluates as met until exceeded', () {
      expect(GoalCondition.fromString('<='), GoalCondition.atMost);
      expect(GoalCondition.fromString('≤'), GoalCondition.atMost);
      expect(GoalCondition.fromString('>='), GoalCondition.atLeast);
      expect(GoalCondition.fromString('≥'), GoalCondition.atLeast);

      final now = DateTime(2026, 11, 28, 12, 0);
      final goal = Goal(
        id: 'goal-cap',
        templateId: template.id,
        title: 'Calorie Cap',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(Calories)',
        targetCondition: '<=',
        tagFilterMode: 'none',
        sortOrder: 0,
        metricsJson: jsonEncode([
          {
            'id': 'm1',
            'name': 'Calories',
            'formula': 'SUM(Calories)',
            'targetCondition': '<=',
          }
        ]),
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      );

      final activeVersion = GoalVersion(
        id: 'gv-cap',
        goalId: goal.id,
        effectiveFrom: now.subtract(const Duration(days: 1)),
        targetValue: 2300.0,
        createdAt: now,
        updatedAt: now,
      );

      final window = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.daily,
        targetDate: now,
      );

      final emptyEval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: window,
        logsInWindow: const [],
        activeVersion: activeVersion,
        fieldLabels: const {1: 'Calories'},
      );
      expect(emptyEval.status, PeriodEvaluationStatus.met);

      final underLog = Log(
        id: 'log-cap-under',
        templateId: template.id,
        logTime: now,
        numeric1: 1387.4,
        createdAt: now,
        updatedAt: now,
      );
      final underEval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: window,
        logsInWindow: [underLog],
        activeVersion: activeVersion,
        fieldLabels: const {1: 'Calories'},
      );
      expect(underEval.status, PeriodEvaluationStatus.met);
      expect(
        GoalMetricDefinition.computeDelta(
          evaluatedValue: 1387.4,
          targetValue: 2300.0,
          condition: GoalCondition.atMost,
        ),
        '913 left',
      );

      final overLog = Log(
        id: 'log-cap-over',
        templateId: template.id,
        logTime: now,
        numeric1: 2500.0,
        createdAt: now,
        updatedAt: now,
      );
      final overEval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: window,
        logsInWindow: [overLog],
        activeVersion: activeVersion,
        fieldLabels: const {1: 'Calories'},
      );
      expect(overEval.status, PeriodEvaluationStatus.exceeded);
      expect(
        GoalMetricDefinition.computeDelta(
          evaluatedValue: 2500.0,
          targetValue: 2300.0,
          condition: GoalCondition.atMost,
        ),
        '200 over',
      );
    });

    testWidgets('daily goal card uses endOfDayTime from settings for pace line and time left', (tester) async {
      final now = DateTime(2026, 11, 27, 11, 0); // 11:00 AM
      final goal = Goal(
        id: 'goal-eod',
        templateId: template.id,
        title: 'Daily Walk',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(Calories)',
        targetCondition: 'at_least',
        tagFilterMode: 'none',
        sortOrder: 0,
        metricsJson: jsonEncode([
          {
            'id': 'm1',
            'name': 'Steps',
            'formula': 'SUM(Calories)',
            'targetCondition': 'atLeast',
          }
        ]),
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      );

      final activeVersion = GoalVersion(
        id: 'gv-eod',
        goalId: goal.id,
        effectiveFrom: now.subtract(const Duration(days: 1)),
        targetValue: 10000,
        createdAt: now,
        updatedAt: now,
      );

      final window = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.daily,
        targetDate: now,
      );
      const endOfDay = TimeOfDay(hour: 22, minute: 0); // 10:00 PM

      // Pace at 11:00 AM between 00:00 and 22:00 is 0.5
      final pace = GoalPeriodCalculator.computePeriodPace(
        goal: goal,
        period: window,
        nowOverride: now,
        endOfDayTime: endOfDay,
      );
      expect(pace, closeTo(0.5, 0.001));

      // Post-midnight endOfDay (e.g. 02:00 AM) should NOT clamp pace to 1.0 during afternoon
      final afternoonPace = GoalPeriodCalculator.computePeriodPace(
        goal: goal,
        period: window,
        nowOverride: DateTime(2026, 11, 27, 15, 0),
        endOfDayTime: const TimeOfDay(hour: 2, minute: 0),
      );
      expect(afternoonPace, closeTo(15.0 / 26.0, 0.001));

      await tester.pumpWidget(
        BlocProvider<PreferencesBloc>(
          create: (_) => PreferencesBloc()
            // ignore: invalid_use_of_visible_for_testing_member
            ..emit(const PreferencesState(endOfDayTime: endOfDay)),
          child: MaterialApp(
            home: Scaffold(
              body: HomeGoalCard(
                goal: goal,
                template: template,
                goalsState: GoalsState(
                  status: GoalsStatus.success,
                  goals: [goal],
                  activeVersions: {goal.id: activeVersion},
                ),
                logs: const [],
                nowOverride: now,
              ),
            ),
          ),
        ),
      );

      // Daily cards should not show hours left; they show 'In Progress'
      expect(find.text('11h left'), findsNothing);
      expect(find.text('In Progress'), findsOneWidget);
    });
  });

  group('GoalDetailScreen Pin to Home Removed', () {
    testWidgets('does not render goal-level pin to home button', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final now = DateTime.now();
      await db.createGoalWithInitialVersion(
        goalCompanion: GoalsCompanion.insert(
          id: const drift.Value('pin-goal-1'),
          templateId: template.id,
          title: 'Hydration Goal',
          formula: 'SUM(numeric1)',
          goalType: const drift.Value('recurring'),
          frequency: const drift.Value('daily'),
          status: const drift.Value('active'),
          createdAt: drift.Value(now.subtract(const Duration(days: 1))),
          updatedAt: drift.Value(now.subtract(const Duration(days: 1))),
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          id: const drift.Value('v-pin-1'),
          goalId: 'pin-goal-1',
          effectiveFrom: now.subtract(const Duration(days: 1)),
          targetValue: const drift.Value(2000.0),
          createdAt: drift.Value(now.subtract(const Duration(days: 1))),
          updatedAt: drift.Value(now.subtract(const Duration(days: 1))),
        ),
      );

      final goal = await (db.select(db.goals)..where((g) => g.id.equals('pin-goal-1'))).getSingle();

      final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
      final logsBloc = LogsBloc(database: db)..add(const LoadLogsRequested());
      final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
      final repBloc = RepetitiveLogsBloc(database: db);
      final tagsBloc = TagsBloc(database: db, logsBloc: logsBloc, repetitiveLogsBloc: repBloc);

      await tester.pumpWidget(
        RepositoryProvider<AppDatabase>.value(
          value: db,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
              BlocProvider<GoalsBloc>.value(value: goalsBloc),
            ],
            child: MaterialApp(
              home: GoalDetailScreen(
                initialGoal: goal,
                template: template,
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final pinButtonFinder = find.byKey(const Key('goal_detail_pin_home_button'));
      expect(pinButtonFinder, findsNothing);
    });

    testWidgets('pinned goal card appears on HomeScreen and displays goal info', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final now = DateTime(2026, 11, 23, 12, 0);
      await db.createGoalWithInitialVersion(
        goalCompanion: GoalsCompanion.insert(
          id: const drift.Value('home-goal-1'),
          templateId: template.id,
          title: 'Daily Water Intake',
          formula: 'SUM(numeric1)',
          goalType: const drift.Value('recurring'),
          frequency: const drift.Value('daily'),
          status: const drift.Value('active'),
          createdAt: drift.Value(now.subtract(const Duration(days: 1))),
          updatedAt: drift.Value(now.subtract(const Duration(days: 1))),
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          id: const drift.Value('v-home-1'),
          goalId: 'home-goal-1',
          effectiveFrom: now.subtract(const Duration(days: 1)),
          targetValue: const drift.Value(3000.0),
          createdAt: drift.Value(now.subtract(const Duration(days: 1))),
          updatedAt: drift.Value(now.subtract(const Duration(days: 1))),
        ),
      );

      final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
      final logsBloc = LogsBloc(database: db)..add(const LoadLogsRequested());
      final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
      final repBloc = RepetitiveLogsBloc(database: db);
      final tagsBloc = TagsBloc(database: db, logsBloc: logsBloc, repetitiveLogsBloc: repBloc);

      await HomeLayoutService.addGoalSection('home-goal-1', goalTitle: 'Daily Water Intake');

      await tester.pumpWidget(
        RepositoryProvider<AppDatabase>.value(
          value: db,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
              BlocProvider<GoalsBloc>.value(value: goalsBloc),
            ],
            child: MaterialApp(
              home: HomeScreen(testTime: now, greetingSeed: 0),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('home_goal_card_home-goal-1')), findsOneWidget);
      expect(find.text('Daily Water Intake'), findsWidgets);

      // Tapping the card opens the bottom sheet directly on HomeScreen without opening GoalDetailScreen
      final cardFinder = find.byKey(const Key('home_goal_card_home-goal-1'));
      expect(cardFinder, findsOneWidget);
      await tester.tap(cardFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Contributing Logs (0)'), findsOneWidget);
      expect(find.byType(GoalDetailScreen), findsNothing);
    });

    testWidgets('HomeGoalCard half-width Summary renders 2-per-row without overflow and hides cycle toggle', (tester) async {
      final now = DateTime(2026, 11, 27, 10, 0);
      final goal1 = Goal(
        id: 'half-g1',
        templateId: template.id,
        title: 'Daily Calories Target',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(Calories)',
        unitLabel: 'kcal',
        targetCondition: 'at_most',
        tagFilterMode: 'none',
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );
      final goal2 = Goal(
        id: 'half-g2',
        templateId: template.id,
        title: 'Daily Protein',
        goalType: 'recurring',
        frequency: 'daily',
        status: 'active',
        formula: 'SUM(Calories)',
        unitLabel: 'g',
        targetCondition: 'at_least',
        tagFilterMode: 'none',
        sortOrder: 1,
        createdAt: now,
        updatedAt: now,
      );
      final v1 = GoalVersion(
        id: 'half-v1',
        goalId: goal1.id,
        effectiveFrom: now.subtract(const Duration(days: 5)),
        targetValue: 2000,
        createdAt: now,
        updatedAt: now,
      );
      final v2 = GoalVersion(
        id: 'half-v2',
        goalId: goal2.id,
        effectiveFrom: now.subtract(const Duration(days: 5)),
        targetValue: 150,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 360,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: HomeGoalCard(
                      goal: goal1,
                      template: template,
                      goalsState: GoalsState(
                        status: GoalsStatus.success,
                        goals: [goal1, goal2],
                        activeVersions: {goal1.id: v1, goal2.id: v2},
                      ),
                      logs: const [],
                      hideProgressBar: true,
                      isHalfWidth: true,
                      onCycleView: () {},
                      nowOverride: now,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: HomeGoalCard(
                      goal: goal2,
                      template: template,
                      goalsState: GoalsState(
                        status: GoalsStatus.success,
                        goals: [goal1, goal2],
                        activeVersions: {goal1.id: v1, goal2.id: v2},
                      ),
                      logs: const [],
                      hideProgressBar: true,
                      isHalfWidth: true,
                      onCycleView: () {},
                      nowOverride: now,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('home_goal_card_half-g1')), findsOneWidget);
      expect(find.byKey(const Key('home_goal_card_half-g2')), findsOneWidget);
      expect(find.byIcon(Icons.swap_horiz_rounded), findsNothing);
      final rect1 = tester.getRect(find.byKey(const Key('home_goal_card_half-g1')));
      final rect2 = tester.getRect(find.byKey(const Key('home_goal_card_half-g2')));
      expect(rect1.top, equals(rect2.top));
      expect(rect2.left, greaterThan(rect1.left));
    });
  });
}
