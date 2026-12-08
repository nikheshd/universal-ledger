import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/goals/goals_bloc.dart';
import 'package:universal_ledger/blocs/goals/goals_event.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/templates/goal_detail_screen.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';

void main() {
  late AppDatabase db;
  late Template nutritionTemplate;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());

    await db.into(db.templates).insert(
      TemplatesCompanion.insert(
        id: const drift.Value('nutrition-cat'),
        name: 'Nutrition',
        numeric1Label: const drift.Value('Calories'),
        unit1Label: const drift.Value('kcal'),
      ),
    );

    nutritionTemplate = await (db.select(db.templates)..where((t) => t.id.equals('nutrition-cat'))).getSingle();
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildCategoryScreen({
    required Template template,
    required GoalsBloc goalsBloc,
    required LogsBloc logsBloc,
    required TemplatesBloc templatesBloc,
  }) {
    final repBloc = RepetitiveLogsBloc(database: db);
    final tagsBloc = TagsBloc(
      database: db,
      logsBloc: logsBloc,
      repetitiveLogsBloc: repBloc,
    );

    return RepositoryProvider<AppDatabase>.value(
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
          home: TemplateDetailScreen(template: template),
        ),
      ),
    );
  }

  Widget buildGoalDetailScreen({
    required Goal goal,
    required Template template,
    required GoalsBloc goalsBloc,
    required LogsBloc logsBloc,
    required TemplatesBloc templatesBloc,
  }) {
    final repBloc = RepetitiveLogsBloc(database: db);
    final tagsBloc = TagsBloc(
      database: db,
      logsBloc: logsBloc,
      repetitiveLogsBloc: repBloc,
    );

    return RepositoryProvider<AppDatabase>.value(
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
          home: GoalDetailScreen(initialGoal: goal, template: template),
        ),
      ),
    );
  }

  testWidgets('TemplateDetailScreen shows empty Goals section and navigates', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
    final logsBloc = LogsBloc(database: db);
    final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      buildCategoryScreen(
        template: nutritionTemplate,
        goalsBloc: goalsBloc,
        logsBloc: logsBloc,
        templatesBloc: templatesBloc,
      ),
    );
    await tester.pumpAndSettle();

    final viewMoreBtn = find.byKey(const Key('category_view_more_button'));
    await tester.ensureVisible(viewMoreBtn);
    await tester.tap(viewMoreBtn);
    await tester.pumpAndSettle();

    // Verify Goals card header and empty state
    expect(find.text('Goals'), findsOneWidget);
    expect(find.text('No goals yet for Nutrition'), findsOneWidget);
    expect(find.text('Set a Goal'), findsOneWidget);
  });

  testWidgets('TemplateDetailScreen shows active goal card with live progress', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();

    // Create a goal in DB
    await db.createGoalWithInitialVersion(
      goalCompanion: GoalsCompanion.insert(
        id: const drift.Value('calorie-goal'),
        templateId: 'nutrition-cat',
        title: 'Daily Calories',
        goalType: const drift.Value('recurring'),
        frequency: const drift.Value('daily'),
        targetCondition: const drift.Value('at_most'),
        formula: 'SUM(Calories)',
        unitLabel: const drift.Value('kcal'),
        createdAt: drift.Value(now.subtract(const Duration(days: 2))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 2))),
      ),
      versionCompanion: GoalVersionsCompanion.insert(
        id: const drift.Value('v1'),
        goalId: 'calorie-goal',
        effectiveFrom: now.subtract(const Duration(days: 2)),
        targetValue: const drift.Value(2000.0),
        createdAt: drift.Value(now.subtract(const Duration(days: 2))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 2))),
      ),
    );

    // Insert a log today
    await db.into(db.logs).insert(
      LogsCompanion.insert(
        id: const drift.Value('meal-1'),
        templateId: 'nutrition-cat',
        logTime: now,
        numeric1: const drift.Value(650.0),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      ),
    );

    final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
    final logsBloc = LogsBloc(database: db)..add(const LoadLogsRequested());
    final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      buildCategoryScreen(
        template: nutritionTemplate,
        goalsBloc: goalsBloc,
        logsBloc: logsBloc,
        templatesBloc: templatesBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily Calories'), findsWidgets);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.textContaining('650 / 2K'), findsOneWidget);
  });

  testWidgets('GoalDetailScreen renders status history, drill-down, and target versions', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();

    // Create goal
    await db.createGoalWithInitialVersion(
      goalCompanion: GoalsCompanion.insert(
        id: const drift.Value('daily-cal'),
        templateId: 'nutrition-cat',
        title: 'Daily Calorie Limit',
        goalType: const drift.Value('recurring'),
        frequency: const drift.Value('daily'),
        targetCondition: const drift.Value('at_most'),
        formula: 'SUM(Calories)',
        unitLabel: const drift.Value('kcal'),
        createdAt: drift.Value(now.subtract(const Duration(days: 1))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 1))),
      ),
      versionCompanion: GoalVersionsCompanion.insert(
        id: const drift.Value('cal-v1'),
        goalId: 'daily-cal',
        effectiveFrom: now.subtract(const Duration(days: 1)),
        targetValue: const drift.Value(2100.0),
        createdAt: drift.Value(now.subtract(const Duration(days: 1))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 1))),
      ),
    );

    final goal = await (db.select(db.goals)..where((g) => g.id.equals('daily-cal'))).getSingle();

    // Insert log
    await db.into(db.logs).insert(
      LogsCompanion.insert(
        id: const drift.Value('lunch-log'),
        templateId: 'nutrition-cat',
        name: const drift.Value('Healthy Lunch'),
        logTime: now,
        numeric1: const drift.Value(750.0),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      ),
    );

    final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
    final logsBloc = LogsBloc(database: db)..add(const LoadLogsRequested());
    final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      buildGoalDetailScreen(
        goal: goal,
        template: nutritionTemplate,
        goalsBloc: goalsBloc,
        logsBloc: logsBloc,
        templatesBloc: templatesBloc,
      ),
    );
    await tester.pumpAndSettle();

    // Verify tabs
    expect(find.text('Status History'), findsOneWidget);
    expect(find.text('Target Versions'), findsOneWidget);

    // Verify goal details
    expect(find.text('Daily Calorie Limit'), findsWidgets);

    // Tap the period card to open drill-down sheet
    await tester.tap(find.textContaining('750 /').first);
    await tester.pumpAndSettle();

    // Metric card in sheet matches history card UI; contributing logs drop down below
    expect(find.text('Healthy Lunch'), findsOneWidget);

    // Close bottom sheet
    Navigator.of(tester.element(find.text('Healthy Lunch'))).pop();
    await tester.pumpAndSettle();

    // Switch to Target Versions tab
    await tester.tap(find.text('Target Versions'));
    await tester.pumpAndSettle();

    expect(find.text('ACTIVE'), findsOneWidget);
    expect(find.text('Update Target'), findsOneWidget);

    // Tap Update Target to open modal
    await tester.tap(find.text('Update Target'));
    await tester.pumpAndSettle();

    expect(find.text('Update Goal Target'), findsOneWidget);
    expect(find.text('Effective From'), findsWidgets);
  });

  testWidgets('GoalDetailScreen renders milestone goals correctly', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();

    // Create a milestone goal
    await db.createGoalWithInitialVersion(
      goalCompanion: GoalsCompanion.insert(
        id: const drift.Value('target-weight'),
        templateId: 'nutrition-cat',
        title: 'Target Weight',
        goalType: const drift.Value('milestone'),
        targetCondition: const drift.Value('at_most'),
        formula: 'LATEST(Calories)',
        unitLabel: const drift.Value('kg'),
        createdAt: drift.Value(now.subtract(const Duration(days: 10))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 10))),
      ),
      versionCompanion: GoalVersionsCompanion.insert(
        id: const drift.Value('weight-v1'),
        goalId: 'target-weight',
        effectiveFrom: now.subtract(const Duration(days: 10)),
        startValue: const drift.Value(80.0),
        targetValue: const drift.Value(72.0),
        targetDate: drift.Value(now.add(const Duration(days: 50))),
        createdAt: drift.Value(now.subtract(const Duration(days: 10))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 10))),
      ),
    );

    final goal = await (db.select(db.goals)..where((g) => g.id.equals('target-weight'))).getSingle();

    // Add log with current weight 76.0 kg
    await db.into(db.logs).insert(
      LogsCompanion.insert(
        id: const drift.Value('weight-log-1'),
        templateId: 'nutrition-cat',
        logTime: now,
        numeric1: const drift.Value(76.0),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      ),
    );

    final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
    final logsBloc = LogsBloc(database: db)..add(const LoadLogsRequested());
    final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      buildGoalDetailScreen(
        goal: goal,
        template: nutritionTemplate,
        goalsBloc: goalsBloc,
        logsBloc: logsBloc,
        templatesBloc: templatesBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Target Weight'), findsWidgets);
    expect(find.text('Milestone Progress'), findsOneWidget);
    expect(find.textContaining('50%'), findsWidgets); // (80 - 76) / (80 - 72) = 4 / 8 = 50%
    expect(find.textContaining('76'), findsWidgets); // Current
    expect(find.textContaining('72'), findsWidgets); // Target
  });

  testWidgets('Target Versions tab only shows edit button for active version', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();

    // Goal with 2 versions: v1 (closed/historical) and v2 (active)
    await db.createGoalWithInitialVersion(
      goalCompanion: GoalsCompanion.insert(
        id: const drift.Value('history-edit-goal'),
        templateId: 'nutrition-cat',
        title: 'Water Intake',
        goalType: const drift.Value('recurring'),
        frequency: const drift.Value('daily'),
        targetCondition: const drift.Value('at_least'),
        formula: 'SUM(Calories)',
        unitLabel: const drift.Value('ml'),
        createdAt: drift.Value(now.subtract(const Duration(days: 10))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 10))),
      ),
      versionCompanion: GoalVersionsCompanion.insert(
        id: const drift.Value('water-v1'),
        goalId: 'history-edit-goal',
        effectiveFrom: now.subtract(const Duration(days: 10)),
        effectiveTo: drift.Value(now.subtract(const Duration(days: 2))),
        targetValue: const drift.Value(2000.0),
        createdAt: drift.Value(now.subtract(const Duration(days: 10))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 10))),
      ),
    );

    await db.into(db.goalVersions).insert(
      GoalVersionsCompanion.insert(
        id: const drift.Value('water-v2'),
        goalId: 'history-edit-goal',
        effectiveFrom: now.subtract(const Duration(days: 2)),
        targetValue: const drift.Value(2500.0),
        createdAt: drift.Value(now.subtract(const Duration(days: 2))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 2))),
      ),
    );

    final goal = await (db.select(db.goals)..where((g) => g.id.equals('history-edit-goal'))).getSingle();

    final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
    final logsBloc = LogsBloc(database: db)..add(const LoadLogsRequested());
    final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      buildGoalDetailScreen(
        goal: goal,
        template: nutritionTemplate,
        goalsBloc: goalsBloc,
        logsBloc: logsBloc,
        templatesBloc: templatesBloc,
      ),
    );
    await tester.pumpAndSettle();

    // Switch to Target Versions tab
    await tester.tap(find.text('Target Versions'));
    await tester.pumpAndSettle();

    // Both versions exist in timeline
    expect(find.text('ACTIVE'), findsOneWidget);

    // There must be exactly ONE edit button (for active version only, NOT for closed v1)
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
  });

  testWidgets('GoalDetailScreen drill-down sheet supports < and > navigation', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();

    await db.createGoalWithInitialVersion(
      goalCompanion: GoalsCompanion.insert(
        id: const drift.Value('nav-goal'),
        templateId: 'nutrition-cat',
        title: 'Daily Steps',
        goalType: const drift.Value('recurring'),
        frequency: const drift.Value('daily'),
        targetCondition: const drift.Value('at_least'),
        formula: 'SUM(Calories)',
        unitLabel: const drift.Value('steps'),
        createdAt: drift.Value(now.subtract(const Duration(days: 5))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 5))),
      ),
      versionCompanion: GoalVersionsCompanion.insert(
        id: const drift.Value('nav-v1'),
        goalId: 'nav-goal',
        effectiveFrom: now.subtract(const Duration(days: 5)),
        targetValue: const drift.Value(10000.0),
        createdAt: drift.Value(now.subtract(const Duration(days: 5))),
        updatedAt: drift.Value(now.subtract(const Duration(days: 5))),
      ),
    );

    final goal = await (db.select(db.goals)..where((g) => g.id.equals('nav-goal'))).getSingle();

    final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
    final logsBloc = LogsBloc(database: db)..add(const LoadLogsRequested());
    final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      buildGoalDetailScreen(
        goal: goal,
        template: nutritionTemplate,
        goalsBloc: goalsBloc,
        logsBloc: logsBloc,
        templatesBloc: templatesBloc,
      ),
    );
    await tester.pumpAndSettle();

    // Tap the first history period card to open drill-down sheet
    await tester.tap(find.textContaining('Today').first);
    await tester.pumpAndSettle();

    // Drill down sheet is shown with navigation arrows
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);

    // Tap < to go to previous period
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();

    // Now showing Yesterday
    expect(find.textContaining('Yesterday'), findsWidgets);

    // Triggering a parent rebuild (e.g. after viewing/closing a log) must keep it on Yesterday
    await tester.binding.setSurfaceSize(const Size(801, 1800));
    await tester.pumpAndSettle();
    expect(find.textContaining('Yesterday'), findsWidgets);

    // Tap > to go back to Today
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();

    expect(find.textContaining('Today'), findsWidgets);
  });

  testWidgets('Goal Version modal renders Target Intent toggle and single Target value without math operators', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();

    await db.createGoalWithInitialVersion(
      goalCompanion: GoalsCompanion.insert(
        id: const drift.Value('target-test-goal'),
        templateId: 'nutrition-cat',
        title: 'Daily Steps',
        goalType: const drift.Value('recurring'),
        frequency: const drift.Value('daily'),
        targetCondition: const drift.Value('at_least'),
        formula: 'SUM(Calories)',
        unitLabel: const drift.Value('steps'),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      ),
      versionCompanion: GoalVersionsCompanion.insert(
        id: const drift.Value('target-v1'),
        goalId: 'target-test-goal',
        effectiveFrom: now,
        targetValue: const drift.Value(10000.0),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      ),
    );

    final goal = await (db.select(db.goals)..where((g) => g.id.equals('target-test-goal'))).getSingle();

    final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
    final logsBloc = LogsBloc(database: db)..add(const LoadLogsRequested());
    final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      buildGoalDetailScreen(
        goal: goal,
        template: nutritionTemplate,
        goalsBloc: goalsBloc,
        logsBloc: logsBloc,
        templatesBloc: templatesBloc,
      ),
    );
    await tester.pumpAndSettle();

    // Switch to Target Versions tab
    await tester.tap(find.text('Target Versions'));
    await tester.pumpAndSettle();

    // Tap Update Target button
    final updateTargetBtn = find.widgetWithText(ElevatedButton, 'Update Target');
    expect(updateTargetBtn, findsOneWidget);
    await tester.tap(updateTargetBtn);
    await tester.pumpAndSettle();

    // Modal is opened
    expect(find.text('Update Goal Target'), findsOneWidget);

    // Verify Goal (reach) and Limit (stay under) toggles exist
    expect(find.text('Goal (reach)'), findsWidgets);
    expect(find.text('Limit (stay under)'), findsWidgets);

    // Verify symbols >=, <=, <> are NOT present
    expect(find.text('≥'), findsNothing);
    expect(find.text('≤'), findsNothing);
    expect(find.text('<>'), findsNothing);
    expect(find.text('↔'), findsNothing);

    // Single Target Value text field exists
    expect(find.widgetWithText(TextField, 'Goal Target Value'), findsOneWidget);

    // Tap Limit (stay under)
    await tester.tap(find.text('Limit (stay under)').first);
    await tester.pumpAndSettle();

    // Now Limit Max Target Value text field exists
    expect(find.widgetWithText(TextField, 'Limit Max Target Value'), findsOneWidget);
  });
}
