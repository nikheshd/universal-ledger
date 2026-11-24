import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:universal_ledger/models/app_preferences.dart';
import 'package:universal_ledger/models/default_templates.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/blocs/goals/goals_bloc.dart';
import 'package:universal_ledger/screens/settings/goals_settings_screen.dart';
import 'package:universal_ledger/screens/settings/automations_settings_screen.dart';
import 'package:universal_ledger/screens/settings/help_settings_screen.dart';
import 'package:universal_ledger/screens/templates/create_goal_screen.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/settings/settings_bloc.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:drift/native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('User Request 1 & 3: Theme colors & Presets', () {
    test('Replaced duplicate goldenAmber with cyanTeal', () {
      final cyan = AccentPreset.fromId('cyan_teal');
      expect(cyan, equals(AccentPreset.cyanTeal));
      expect(cyan.name, equals('Cyan Teal'));
      expect(cyan.color, equals(const Color(0xFF80DEEA)));
      expect(cyan.primarySeed, equals(const Color(0xFF00ACC1)));

      // Backward compatibility check for old golden_amber id
      final legacy = AccentPreset.fromId('golden_amber');
      expect(legacy, equals(AccentPreset.cyanTeal));
    });

    test('Default templates contain exactly the 9 official starter categories', () {
      expect(DefaultTemplatePreset.presets.length, equals(9));
      final names = DefaultTemplatePreset.presets.map((p) => p.name).toList();
      expect(names, containsAll(['Nutrition', 'Weight', 'Workout', 'Gym', 'Runs', 'Finance', 'Gaming', 'Fuel', 'Dairy']));
    });

    test('Default goal presets contain All expenses, Macros, Thread the needle', () {
      expect(DefaultGoalPreset.presets.length, equals(3));
      final titles = DefaultGoalPreset.presets.map((g) => g.title).toList();
      expect(titles, containsAll(['All expenses', 'Macros', 'Thread the needle']));

      final allExpenses = DefaultGoalPreset.presets.firstWhere((g) => g.title == 'All expenses');
      expect(allExpenses.frequency, equals('monthly'));
      expect(allExpenses.metrics.first.targetCondition, equals('<='));
      expect(allExpenses.metrics.first.maxTarget, equals(15000.0));

      final macros = DefaultGoalPreset.presets.firstWhere((g) => g.title == 'Macros');
      expect(macros.frequency, equals('daily'));
      expect(macros.metrics.length, equals(3));

      final threadNeedle = DefaultGoalPreset.presets.firstWhere((g) => g.title == 'Thread the needle');
      expect(threadNeedle.frequency, equals('daily'));
      expect(threadNeedle.metrics.first.targetCondition, equals('between'));
      expect(threadNeedle.metrics.first.minTarget, equals(2000.0));
      expect(threadNeedle.metrics.first.maxTarget, equals(2200.0));
    });

    test('Default automation presets contain Fuel automation', () {
      expect(DefaultAutomationPreset.presets.length, equals(1));
      final fuelAuto = DefaultAutomationPreset.presets.first;
      expect(fuelAuto.name, equals('Fuel automation'));
      expect(fuelAuto.triggerCategoryName, equals('Fuel'));
      expect(fuelAuto.targetCategoryName, equals('Finance'));
      expect(fuelAuto.rule.tags, contains('Fuel'));
      expect(fuelAuto.rule.numericFormulas[1], equals('[Amount paid]'));
    });
  });

  group('User Request 6: ResyncDefaultPresetsRequested in TemplatesBloc', () {
    late AppDatabase db;
    late TemplatesBloc bloc;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      bloc = TemplatesBloc(database: db);
    });

    tearDown(() async {
      await bloc.close();
      await db.close();
    });

    test('ResyncDefaultPresetsRequested populates all 9 categories and tags', () async {
      bloc.add(const ResyncDefaultPresetsRequested());
      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<TemplatesState>((s) => s.status == TemplatesStatus.loading),
          predicate<TemplatesState>((s) {
            return s.status == TemplatesStatus.success && s.templates.length == 9;
          }),
        ]),
      );

      final tags = await db.select(db.tags).get();
      expect(tags.isNotEmpty, isTrue);

      // Verify that re-syncing doesn't duplicate categories or tags
      bloc.add(const ResyncDefaultPresetsRequested());
      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<TemplatesState>((s) => s.status == TemplatesStatus.loading),
          predicate<TemplatesState>((s) {
            return s.status == TemplatesStatus.success && s.templates.length == 9;
          }),
        ]),
      );

      final tagsAfterSecondSync = await db.select(db.tags).get();
      expect(tagsAfterSecondSync.length, equals(tags.length));
    });
  });

  group('User Request 1 & 2: Plus button menus & No sparkling icon', () {
    testWidgets('GoalsSettingsScreen + button opens unified Add Goal sheet without sparkle button', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final templatesBloc = TemplatesBloc(database: db);
      final goalsBloc = GoalsBloc(database: db);

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<GoalsBloc>.value(value: goalsBloc),
            ],
            child: const GoalsSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify sparkle icon button is removed
      expect(find.byKey(const Key('goals_settings_presets_button')), findsNothing);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);

      // Verify + button is present
      final addBtn = find.byKey(const Key('goals_settings_add_button'));
      expect(addBtn, findsOneWidget);

      await tester.tap(addBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Bottom sheet should display Custom Goal option and presets
      expect(find.text('Custom Goal'), findsOneWidget);
      expect(find.byKey(const Key('custom_goal_option_tile')), findsOneWidget);
      expect(find.text('All expenses'), findsOneWidget);
      expect(find.text('Macros'), findsOneWidget);
      expect(find.text('Thread the needle'), findsOneWidget);

      // Verify capitalized frequency badges on preset cards
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Daily'), findsNWidgets(2));
      expect(find.text('monthly'), findsNothing);
      expect(find.text('daily'), findsNothing);
    });

    testWidgets('AutomationsSettingsScreen + button opens unified Add Automation sheet without sparkle button', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final templatesBloc = TemplatesBloc(database: db);

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
            ],
            child: const AutomationsSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify sparkle icon button is removed
      expect(find.byKey(const Key('automations_settings_presets_button')), findsNothing);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);

      // Verify + button is present
      final addBtn = find.byKey(const Key('automations_settings_add_button'));
      expect(addBtn, findsOneWidget);

      await tester.tap(addBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Bottom sheet should display Custom Automation option and presets
      expect(find.text('Custom Automation'), findsOneWidget);
      expect(find.byKey(const Key('custom_automation_option_tile')), findsOneWidget);
      expect(find.text('Fuel automation'), findsOneWidget);
    });
  });

  group('User Requests 1, 2, 3: Help Screen & Home Add Card', () {
    testWidgets('HelpSettingsScreen has no search field and no visual map', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HelpSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Request 1: Search removed
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Search guides, steps, tips & pointers...'), findsNothing);

      // Request 2: Visual Map and UI Element Pointers removed
      expect(find.text('Visual Map & Interface Elements'), findsNothing);
      expect(find.text('UI Element Pointers'), findsNothing);

      // Verify step-by-step guides and tips exist
      expect(find.text('Step-by-Step Guide'), findsOneWidget);
      expect(find.text('Define Custom Numeric Fields'), findsOneWidget);
      expect(find.byIcon(Icons.lightbulb_outline_rounded), findsWidgets);
    });

    testWidgets('Home Add Cards sheet displays all default cards with Added status and handles spacing', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      HomeLayoutService.layoutNotifier.value = HomeLayoutService.defaultSections;

      final db = AppDatabase(NativeDatabase.memory());
      final templatesBloc = TemplatesBloc(database: db);
      final logsBloc = LogsBloc(database: db);
      final tagsBloc = TagsBloc(database: db);
      final repetitiveLogsBloc = RepetitiveLogsBloc(database: db);
      final preferencesBloc = PreferencesBloc();
      final settingsBloc = SettingsBloc(database: db);
      final goalsBloc = GoalsBloc(database: db);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: repetitiveLogsBloc),
              BlocProvider<PreferencesBloc>.value(value: preferencesBloc),
              BlocProvider<SettingsBloc>.value(value: settingsBloc),
              BlocProvider<GoalsBloc>.value(value: goalsBloc),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter edit mode via header customize icon
      await tester.tap(find.byKey(const Key('home_customize_button')));
      await tester.pump(const Duration(milliseconds: 200));

      // Tap "Add Card" button
      await tester.tap(find.byKey(const Key('home_add_section_button')));
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      // Verify "Add Cards" bottom sheet
      expect(find.text('Add Cards'), findsOneWidget);
      expect(find.byKey(const Key('add_card_goal')), findsOneWidget);
      expect(find.byKey(const Key('add_card_spacing')), findsOneWidget);

      // All default cards should be present and marked as Added
      for (final def in HomeLayoutService.definitions) {
        expect(find.byKey(Key('add_card_${def.id}')), findsOneWidget);
        expect(find.byKey(Key('added_badge_${def.id}')), findsOneWidget);
      }

      // No stray additional spacing cards in the sheet
      expect(find.text('Spacing'), findsNothing);
    });

    testWidgets('Default goal create view renders predefined display cards without square brackets', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final templatesBloc = TemplatesBloc(database: db);
      final goalsBloc = GoalsBloc(database: db);
      final preferencesBloc = PreferencesBloc();

      final preset = DefaultGoalPreset.presets.firstWhere((p) => p.title == 'All expenses');
      final template = Template(
        id: preset.categoryId,
        name: preset.categoryName,
        templateType: 'custom',
        numeric1Label: 'Amount',
        unit1Label: '₹',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<GoalsBloc>.value(value: goalsBloc),
              BlocProvider<PreferencesBloc>.value(value: preferencesBloc),
            ],
            child: CreateGoalScreen(
              template: template,
              initialPreset: preset,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Metric card in CreateGoalScreen should show "Metric" and "Target Low" chips
      expect(find.text('Metric'), findsOneWidget);
      expect(find.text('Target Low'), findsOneWidget);

      // Must not display unsightly raw bracket tokens like [maxTarget] or [SUM(Amount)]
      expect(find.textContaining('['), findsNothing);
      expect(find.textContaining(']'), findsNothing);
    });
  });
}
