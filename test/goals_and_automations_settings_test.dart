import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/goals/goals_bloc.dart';
import 'package:universal_ledger/blocs/goals/goals_event.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/settings/settings_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/automation_rule.dart';
import 'package:universal_ledger/screens/settings/automations_settings_screen.dart';
import 'package:universal_ledger/screens/settings/goals_settings_screen.dart';
import 'package:universal_ledger/screens/settings/settings_screen.dart';
import 'package:universal_ledger/services/preferences/preferences_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    PreferencesService.testSharedPreferences = null;
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildScreen({
    required Widget child,
    required TemplatesBloc templatesBloc,
    required GoalsBloc goalsBloc,
    required LogsBloc logsBloc,
  }) {
    final repBloc = RepetitiveLogsBloc(database: db);
    final tagsBloc = TagsBloc(
      database: db,
      logsBloc: logsBloc,
      repetitiveLogsBloc: repBloc,
    );
    final prefBloc = PreferencesBloc();
    final settingsBloc = SettingsBloc(
      database: db,
      templatesBloc: templatesBloc,
      logsBloc: logsBloc,
      tagsBloc: tagsBloc,
      repetitiveLogsBloc: repBloc,
      preferencesBloc: prefBloc,
    );

    return RepositoryProvider<AppDatabase>.value(
      value: db,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<PreferencesBloc>.value(value: prefBloc),
          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          BlocProvider<GoalsBloc>.value(value: goalsBloc),
          BlocProvider<LogsBloc>.value(value: logsBloc),
          BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
          BlocProvider<TagsBloc>.value(value: tagsBloc),
          BlocProvider<SettingsBloc>.value(value: settingsBloc),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: child,
        ),
      ),
    );
  }

  group('GoalsSettingsScreen Tests', () {
    testWidgets('renders category filter, status chips, and adds goal button', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Seed a template
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const drift.Value('nutrition-cat'),
          name: 'Nutrition',
          icon: const drift.Value('🥗'),
          colorSeed: const drift.Value(0xFF4CAF50),
          numeric1Label: const drift.Value('Calories'),
          unit1Label: const drift.Value('kcal'),
        ),
      );

      // Seed a goal
      await db.createGoalWithInitialVersion(
        goalCompanion: const GoalsCompanion(
          id: drift.Value('goal-1'),
          templateId: drift.Value('nutrition-cat'),
          title: drift.Value('Daily Calorie Limit'),
          formula: drift.Value('SUM(numeric1)'),
          frequency: drift.Value('daily'),
          targetCondition: drift.Value('atMost'),
          metricsJson: drift.Value('[{"id":"m1","name":"Calories","formula":"SUM(numeric1)","unitLabel":"kcal","targetCondition":"atMost"}]'),
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          goalId: 'goal-1',
          effectiveFrom: DateTime.now(),
          targetValue: const drift.Value(2000.0),
          metricsTargetsJson: const drift.Value('{"m1":{"targetValue":2000.0}}'),
        ),
      );

      final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
      final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
      final logsBloc = LogsBloc(database: db);
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        buildScreen(
          child: const GoalsSettingsScreen(),
          templatesBloc: templatesBloc,
          goalsBloc: goalsBloc,
          logsBloc: logsBloc,
        ),
      );
      await tester.pumpAndSettle();

      // Top bar
      expect(find.text('Goals'), findsOneWidget);
      expect(find.byKey(const Key('goals_settings_add_button')), findsOneWidget);

      // Category filter chips
      expect(find.byKey(const Key('goals_cat_filter_all')), findsOneWidget);
      expect(find.byKey(const Key('goals_cat_filter_nutrition-cat')), findsOneWidget);

      // Status chips
      expect(find.textContaining('All ('), findsOneWidget);
      expect(find.textContaining('Active ('), findsOneWidget);

      // Rendered Goal card
      expect(find.text('Daily Calorie Limit'), findsOneWidget);
      expect(find.text('Nutrition'), findsWidgets);
      expect(find.text('Daily'), findsOneWidget);
    });

    testWidgets('filtering by category shows only goals for that category', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const drift.Value('fitness-cat'),
          name: 'Fitness',
          icon: const drift.Value('🏋️'),
        ),
      );
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const drift.Value('finances-cat'),
          name: 'Finances',
          icon: const drift.Value('💰'),
        ),
      );

      await db.createGoalWithInitialVersion(
        goalCompanion: const GoalsCompanion(
          id: drift.Value('goal-fit'),
          templateId: drift.Value('fitness-cat'),
          title: drift.Value('Workout Days'),
          formula: drift.Value('COUNT'),
          frequency: drift.Value('weekly'),
          targetCondition: drift.Value('atLeast'),
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          goalId: 'goal-fit',
          effectiveFrom: DateTime.now(),
          targetValue: const drift.Value(4.0),
        ),
      );

      await db.createGoalWithInitialVersion(
        goalCompanion: const GoalsCompanion(
          id: drift.Value('goal-fin'),
          templateId: drift.Value('finances-cat'),
          title: drift.Value('Weekly Budget'),
          formula: drift.Value('SUM(numeric1)'),
          frequency: drift.Value('weekly'),
          targetCondition: drift.Value('atMost'),
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          goalId: 'goal-fin',
          effectiveFrom: DateTime.now(),
          targetValue: const drift.Value(500.0),
        ),
      );

      final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
      final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
      final logsBloc = LogsBloc(database: db);
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        buildScreen(
          child: const GoalsSettingsScreen(),
          templatesBloc: templatesBloc,
          goalsBloc: goalsBloc,
          logsBloc: logsBloc,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Workout Days'), findsWidgets);
      expect(find.text('Weekly Budget'), findsWidgets);

      // Tap Fitness filter chip
      await tester.tap(find.byKey(const Key('goals_cat_filter_fitness-cat')));
      await tester.pumpAndSettle();

      expect(find.text('Workout Days'), findsWidgets);
      expect(find.text('Weekly Budget'), findsNothing);

      // Tap All chip
      await tester.tap(find.byKey(const Key('goals_cat_filter_all')));
      await tester.pumpAndSettle();

      expect(find.text('Workout Days'), findsWidgets);
      expect(find.text('Weekly Budget'), findsWidgets);
    });
  });

  group('AutomationsSettingsScreen Tests', () {
    testWidgets('renders automations list and category filter', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const drift.Value('cat_meals'),
          name: 'Meals',
          icon: const drift.Value('🍳'),
          fieldsConfigJson: drift.Value(
            FormulaEvaluator.encodeAutomationsToConfig(
              automations: [
                const AutomationRule(
                  id: 'auto_1',
                  name: 'Auto Log Water',
                  targetTemplateId: 'cat_water',
                  isEnabled: true,
                  numericFormulas: {1: 'numeric1 * 0.5'},
                ),
              ],
            ),
          ),
        ),
      );

      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const drift.Value('cat_water'),
          name: 'Water',
          icon: const drift.Value('💧'),
        ),
      );

      final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
      final goalsBloc = GoalsBloc(database: db);
      final logsBloc = LogsBloc(database: db);
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        buildScreen(
          child: const AutomationsSettingsScreen(),
          templatesBloc: templatesBloc,
          goalsBloc: goalsBloc,
          logsBloc: logsBloc,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Automations'), findsOneWidget);
      expect(find.byKey(const Key('automations_settings_add_button')), findsOneWidget);

      // Flow chips
      expect(find.text('Meals'), findsWidgets);
      expect(find.text('Water'), findsWidgets);
      expect(find.text('Auto Log Water'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });
  });

  group('SettingsScreen Goals and Automations Cards Tests', () {
    testWidgets('SettingsScreen displays Goals and Automations cards and navigates on tap', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final templatesBloc = TemplatesBloc(database: db)..add(LoadTemplatesRequested());
      final goalsBloc = GoalsBloc(database: db)..add(const LoadGoalsRequested());
      final logsBloc = LogsBloc(database: db);
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        buildScreen(
          child: const SettingsScreen(),
          templatesBloc: templatesBloc,
          goalsBloc: goalsBloc,
          logsBloc: logsBloc,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Goals'), findsOneWidget);
      expect(find.text('Automations'), findsOneWidget);

      // Tap Goals card
      await tester.tap(find.text('Goals'));
      await tester.pumpAndSettle();

      expect(find.byType(GoalsSettingsScreen), findsOneWidget);

      // Go back
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Tap Automations card
      await tester.tap(find.text('Automations'));
      await tester.pumpAndSettle();

      expect(find.byType(AutomationsSettingsScreen), findsOneWidget);
    });
  });
}
