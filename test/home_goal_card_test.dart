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
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/home/home_goal_card.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/templates/goal_detail_screen.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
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

      expect(find.text('#1'), findsOneWidget);
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('Protein'), findsOneWidget);
      expect(find.text('Carbs'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });
  });

  group('GoalDetailScreen Pin to Home Toggle', () {
    testWidgets('toggling pin button adds and removes goal from home layout', (tester) async {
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
      expect(pinButtonFinder, findsOneWidget);

      // Initially not pinned
      expect(HomeLayoutService.isGoalAdded(goal.id), isFalse);

      // Tap to pin
      await tester.tap(pinButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(HomeLayoutService.isGoalAdded(goal.id), isTrue);

      // Tap again to unpin
      await tester.tap(pinButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(HomeLayoutService.isGoalAdded(goal.id), isFalse);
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

      // Tapping the history button opens the bottom sheet directly on HomeScreen without opening GoalDetailScreen
      final historyBtn = find.byKey(const Key('home_goal_card_status_history_btn'));
      expect(historyBtn, findsOneWidget);
      await tester.tap(historyBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Contributing Logs (0)'), findsOneWidget);
      expect(find.byType(GoalDetailScreen), findsNothing);
    });
  });
}
