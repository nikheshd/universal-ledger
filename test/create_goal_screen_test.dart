import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/goals/goals_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/screens/templates/create_goal_screen.dart';

void main() {
  late AppDatabase db;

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
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestScreen(Template template) {
    final logsBloc = LogsBloc(database: db);
    final repBloc = RepetitiveLogsBloc(database: db);
    final tagsBloc = TagsBloc(
      database: db,
      logsBloc: logsBloc,
      repetitiveLogsBloc: repBloc,
    );
    final goalsBloc = GoalsBloc(database: db);

    return RepositoryProvider<AppDatabase>.value(
      value: db,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<LogsBloc>.value(value: logsBloc),
          BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
          BlocProvider<TagsBloc>.value(value: tagsBloc),
          BlocProvider<GoalsBloc>.value(value: goalsBloc),
        ],
        child: MaterialApp(
          home: CreateGoalScreen(template: template),
        ),
      ),
    );
  }

  testWidgets('CreateGoalScreen creates multi-metric goal with clean UI', (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    const template = Template(
      id: 'nutrition-cat',
      name: 'Nutrition',
      numeric1Label: 'Calories',
      unit1Label: 'kcal',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    await tester.pumpWidget(buildTestScreen(template));
    await tester.pumpAndSettle();

    // Verify AppBar
    expect(find.text('Create Goal'), findsWidgets);

    // Verify Title input (clean, no pretext/suggestions)
    final titleField = find.widgetWithText(TextField, 'Goal Title');
    expect(titleField, findsOneWidget);
    await tester.enterText(titleField, 'Daily Macros');
    await tester.pumpAndSettle();

    // Verify DateTime card for effective from
    expect(find.text('Active From (Goal Version 1)'), findsOneWidget);

    // Verify Tag Filter modes
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Include'), findsOneWidget);
    expect(find.text('Exclude'), findsOneWidget);

    // Add first metric: Calories (≤ 2000 kcal)
    await tester.tap(find.text('Add First Metric'));
    await tester.pumpAndSettle();

    expect(find.text('Add Metric'), findsWidgets);
    final metricNameField = find.widgetWithText(TextField, 'Metric Name');
    expect(metricNameField, findsOneWidget);
    await tester.enterText(metricNameField, 'Calories');

    // Select query formula (starts empty per user instructions)
    await tester.tap(find.text('Tap to select metric query'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Apply Query'));
    await tester.pumpAndSettle();

    // Toggle Target max condition (turn on Target max and turn off Target min)
    await tester.tap(find.descendant(of: find.byType(InkWell), matching: find.text('Target max')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(InkWell), matching: find.text('Target min')));
    await tester.pumpAndSettle();

    final targetValField = find.widgetWithText(TextField, 'Target max');
    expect(targetValField, findsOneWidget);
    await tester.enterText(targetValField, '2000');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Metric'));
    await tester.pumpAndSettle();

    // Verify staged metric card (no #1 badge when there's only one metric)
    expect(find.text('#1'), findsNothing);
    expect(find.text('Calories'), findsOneWidget);
    expect(find.text('≤ 2000'), findsOneWidget);

    // Verify live summary updates dynamically
    expect(find.textContaining('Keep Calories (SUM(Calories)) ≤ 2000 every day'), findsOneWidget);

    // Tap Create Goal button at bottom
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Goal'));
    await tester.pumpAndSettle();

    // Verify goal is created in database with multi-metric serialization
    final goals = await db.getGoalsForTemplate('nutrition-cat');
    expect(goals.length, equals(1));
    expect(goals.first.title, equals('Daily Macros'));
    expect(goals.first.metricsJson, isNotNull);

    final metricsList = GoalMetricDefinition.parseList(goals.first.metricsJson);
    expect(metricsList.length, equals(1));
    expect(metricsList.first.name, equals('Calories'));

    final activeVersion = await db.getActiveVersionForGoal(goals.first.id);
    expect(activeVersion, isNotNull);
    expect(activeVersion!.targetValue, equals(2000.0));
  });

  testWidgets('CreateGoalScreen supports switching to Milestone goal', (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    const template = Template(
      id: 'nutrition-cat',
      name: 'Nutrition',
      numeric1Label: 'Calories',
      unit1Label: 'kcal',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    await tester.pumpWidget(buildTestScreen(template));
    await tester.pumpAndSettle();

    // Switch goal type to Milestone
    await tester.tap(find.text('Milestone'));
    await tester.pumpAndSettle();

    expect(find.text('Target Deadline'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month_outlined), findsOneWidget);
  });

  testWidgets('Staged metric card matches goal view layout and is tappable for edit/delete', (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    const template = Template(
      id: 'nutrition-cat',
      name: 'Nutrition',
      numeric1Label: 'Calories',
      unit1Label: 'kcal',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    await tester.pumpWidget(buildTestScreen(template));
    await tester.pumpAndSettle();

    // Enter goal title
    await tester.enterText(find.widgetWithText(TextField, 'Goal Title'), 'Daily Protein Target');
    await tester.pumpAndSettle();

    // Add metric
    await tester.tap(find.widgetWithText(OutlinedButton, 'Add First Metric'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Metric Name'), 'Protein');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tap to select metric query'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Apply Query'));
    await tester.pumpAndSettle();

    // Set Target min
    await tester.enterText(find.widgetWithText(TextField, 'Target min'), '150');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Metric'));
    await tester.pumpAndSettle();

    // Verify staged metric card has title, formula, target (no #1 when only one metric)
    expect(find.text('#1'), findsNothing);
    expect(find.text('Protein'), findsOneWidget);
    expect(find.text('SUM(Calories)'), findsOneWidget);
    expect(find.text('≥ 150'), findsOneWidget);

    // Tap on the staged metric card -> directly opens Edit Goal Target modal
    await tester.tap(find.text('Protein'));
    await tester.pumpAndSettle();

    // Directly opens Edit Metric modal with delete trash icon in header
    expect(find.text('Edit Metric'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    // Tap Delete (trash) icon
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    // Metric is deleted and empty state button is visible again
    expect(find.text('Protein'), findsNothing);
    expect(find.text('Add First Metric'), findsOneWidget);
  });
}
