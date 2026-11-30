import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/goals/goals_bloc.dart';
import 'package:universal_ledger/blocs/goals/goals_event.dart';
import 'package:universal_ledger/blocs/goals/goals_state.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/models/app_preferences.dart';
import 'package:universal_ledger/screens/settings/about_settings_screen.dart';
import 'package:universal_ledger/screens/settings/appearance_settings_screen.dart';
import 'package:universal_ledger/screens/settings/help_settings_screen.dart';
import 'package:universal_ledger/screens/settings/privacy_settings_screen.dart';
import 'package:universal_ledger/screens/templates/goal_detail_screen.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/widgets/info_tooltip_icon.dart';

class _FakeTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState>
    implements TemplatesBloc {
  @override
  final TemplatesState state;
  _FakeTemplatesBloc(this.state);
}

class _FakeLogsBloc extends MockBloc<LogsEvent, LogsState> implements LogsBloc {
  @override
  final LogsState state;
  _FakeLogsBloc(this.state);
}

class _FakeTagsBloc extends MockBloc<TagsEvent, TagsState> implements TagsBloc {
  @override
  final TagsState state;
  _FakeTagsBloc(this.state);
}

class _FakeGoalsBloc extends MockBloc<GoalsEvent, GoalsState>
    implements GoalsBloc {
  @override
  final GoalsState state;
  _FakeGoalsBloc(this.state);
}

class _FakePreferencesBloc extends MockBloc<PreferencesEvent, PreferencesState>
    implements PreferencesBloc {
  @override
  final PreferencesState state;
  _FakePreferencesBloc(this.state);
}

void main() {
  group('UX Simplification & InfoTooltipIcon Tests', () {
    testWidgets('InfoTooltipIcon shows hovering explanation on tap and dismisses on outside tap',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Section Title'),
                  InfoTooltipIcon(
                    title: 'Helpful Title',
                    message: 'Detailed explanation appears on tap.',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Detailed explanation appears on tap.'), findsNothing);

      await tester.tap(find.byIcon(Icons.info_outline_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Helpful Title'), findsOneWidget);
      expect(find.text('Detailed explanation appears on tap.'), findsOneWidget);

      // Tap outside to dismiss
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Detailed explanation appears on tap.'), findsNothing);
    });

    testWidgets('InfoTooltipIcon dismisses on scroll outside and intercepts back navigation',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('Second Screen')),
                          body: ListView(
                            children: const [
                              SizedBox(height: 120),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Info Target'),
                                  InfoTooltipIcon(
                                    title: 'Overlay Title',
                                    message: 'Overlay explanation text.',
                                  ),
                                ],
                              ),
                              SizedBox(height: 1200),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Second Screen'), findsOneWidget);

      // Open info card
      await tester.tap(find.byIcon(Icons.info_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Overlay explanation text.'), findsOneWidget);

      // Pressing back (maybePop) only dismisses the info card, stays on Second Screen
      final BuildContext screenContext = tester.element(find.text('Second Screen'));
      await Navigator.of(screenContext).maybePop();
      await tester.pumpAndSettle();

      expect(find.text('Overlay explanation text.'), findsNothing);
      expect(find.text('Second Screen'), findsOneWidget);

      // Open info card again and scroll outside -> dismisses info card
      await tester.tap(find.byIcon(Icons.info_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Overlay explanation text.'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(find.text('Overlay explanation text.'), findsNothing);

      // Now back pops the route since no info card is active
      await Navigator.of(screenContext).maybePop();
      await tester.pumpAndSettle();
      expect(find.text('Second Screen'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('AboutSettingsScreen and HelpSettingsScreen indent underlying items',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const AboutSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final capHeaderDx = tester.getTopLeft(find.text('Key Capabilities')).dx;
      final capRowDx = tester.getTopLeft(find.text('100% Offline-First')).dx;
      expect(capRowDx, greaterThan(capHeaderDx));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const HelpSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final guideHeaderDx = tester.getTopLeft(find.text('Step-by-Step Guide')).dx;
      final stepTitleDx =
          tester.getTopLeft(find.text('Name, Icon & Theme Accent Color')).dx;
      expect(stepTitleDx, greaterThan(guideHeaderDx));
    });

    testWidgets('PrivacySettingsScreen indents underlying rows relative to section titles',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const PrivacySettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final headerDx =
          tester.getTopLeft(find.text('How Google Drive Backup Works')).dx;
      final rowTitleDx =
          tester.getTopLeft(find.text('Isolated AppData Snapshots')).dx;

      expect(rowTitleDx, greaterThan(headerDx));
    });

    testWidgets(
        'TemplateDetailScreen hides advanced sections behind View More and keeps Recent Activity at the end',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final template = Template(
        id: 't-simple',
        name: 'Fuel',
        description: 'Vehicle fuel expenses',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '⛽',
        colorSeed: 0xFF4CAF50,
        isPinnedToDashboard: false,
        numeric1Label: 'Amount',
        unit1Label: '₹',
      );

      final templatesBloc =
          _FakeTemplatesBloc(TemplatesState(templates: [template]));
      final logsBloc = _FakeLogsBloc(const LogsState());
      final tagsBloc = _FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: TemplateDetailScreen(template: template),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Upfront sections visible
      expect(find.text('Fuel'), findsWidgets);
      expect(find.text('Vehicle fuel expenses'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Log Entry'), findsOneWidget);
      expect(find.text('Import'), findsOneWidget);
      expect(find.text('Export'), findsOneWidget);
      expect(find.text('View More'), findsOneWidget);
      expect(find.text('Recent Activity'), findsOneWidget);

      // Advanced sections hidden initially
      expect(find.text('Configured Fields'), findsNothing);
      expect(find.text('Allowed Sub-Log Categories'), findsNothing);
      expect(find.text('Category Tags'), findsNothing);
      expect(find.text('Tag Slot Guidelines'), findsNothing);
      expect(find.text('Automations'), findsNothing);

      // Tap View More
      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      expect(find.text('View Less'), findsOneWidget);
      expect(find.text('Configured Fields'), findsOneWidget);
      expect(find.text('Allowed Sub-Log Categories'), findsOneWidget);
      expect(find.text('Category Tags'), findsOneWidget);
      expect(find.text('Tag Slot Guidelines'), findsOneWidget);
      expect(find.text('Automations'), findsOneWidget);
      expect(find.text('Recent Activity'), findsOneWidget);

      // Recent Activity stays below Automations
      final automationsDy = tester.getTopLeft(find.text('Automations')).dy;
      final recentDy = tester.getTopLeft(find.text('Recent Activity')).dy;
      expect(recentDy, greaterThan(automationsDy));

      // Upfront explanatory subtext is hidden behind InfoTooltipIcon
      expect(
        find.text(
          'Sub-log categories permitted under this category. Configurable in edit category.',
        ),
        findsNothing,
      );
      expect(find.byType(InfoTooltipIcon), findsWidgets);
    });

    testWidgets(
        'GoalDetailScreen hides details behind View More and keeps Status History | Target Versions at the end',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final template = Template(
        id: 't-goal',
        name: 'Nutrition',
        description: 'Daily nutrition',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '🥗',
        colorSeed: 0xFF4CAF50,
        isPinnedToDashboard: false,
        numeric1Label: 'Calories',
        unit1Label: 'kcal',
      );
      final now = DateTime(2026, 11, 29);
      final goal = Goal(
        id: 'g-1',
        templateId: 't-goal',
        title: 'Daily Calories',
        goalType: 'recurring',
        frequency: 'daily',
        targetCondition: 'at_most',
        formula: 'SUM(Calories)',
        unitLabel: 'kcal',
        status: 'active',
        tagFilterMode: 'none',
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );
      final version = GoalVersion(
        id: 'gv-1',
        goalId: 'g-1',
        effectiveFrom: now,
        targetValue: 2000,
        createdAt: now,
        updatedAt: now,
      );

      final goalsBloc = _FakeGoalsBloc(
        GoalsState(
          goals: [goal],
          versionsByGoalId: {
            'g-1': [version],
          },
        ),
      );
      final logsBloc = _FakeLogsBloc(const LogsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<GoalsBloc>.value(value: goalsBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
            ],
            child: GoalDetailScreen(initialGoal: goal, template: template),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Upfront: title card, View More button, and Status History | Target Versions
      expect(find.text('Daily Calories'), findsWidgets);
      expect(find.text('View More'), findsOneWidget);
      expect(find.text('Status History'), findsOneWidget);
      expect(find.text('Target Versions'), findsOneWidget);

      // Hidden initially
      expect(find.text('Recurring Schedule & Boundaries'), findsNothing);
      expect(find.text('Configured Metrics'), findsNothing);

      // Tap View More
      await tester.tap(find.byKey(const Key('goal_view_more_button')));
      await tester.pumpAndSettle();

      expect(find.text('View Less'), findsOneWidget);
      expect(find.text('Recurring Schedule & Boundaries'), findsOneWidget);
      expect(find.text('Configured Metrics'), findsOneWidget);

      // Status History | Target Versions remains at the end below Configured Metrics
      final metricsDy = tester.getTopLeft(find.text('Configured Metrics')).dy;
      final historyDy = tester.getTopLeft(find.text('Status History')).dy;
      expect(historyDy, greaterThan(metricsDy));
    });

    test('AppTheme monochrome produces neutral grayscale colors for light and dark themes', () {
      final lightTheme = AppTheme.buildTheme(
        brightness: Brightness.light,
        isMonochrome: true,
      );
      final darkTheme = AppTheme.buildTheme(
        brightness: Brightness.dark,
        isMonochrome: true,
      );

      // Neutral grayscale: R == G == B
      expect(lightTheme.colorScheme.primary.r, closeTo(lightTheme.colorScheme.primary.g, 0.02));
      expect(lightTheme.colorScheme.primary.g, closeTo(lightTheme.colorScheme.primary.b, 0.02));
      expect(darkTheme.colorScheme.primary.r, closeTo(darkTheme.colorScheme.primary.g, 0.02));
      expect(darkTheme.colorScheme.primary.g, closeTo(darkTheme.colorScheme.primary.b, 0.02));

      // Light primary is dark, dark primary is light
      expect(
        ThemeData.estimateBrightnessForColor(lightTheme.colorScheme.primary),
        equals(Brightness.dark),
      );
      expect(
        ThemeData.estimateBrightnessForColor(darkTheme.colorScheme.primary),
        equals(Brightness.light),
      );
    });

    testWidgets('AppearanceSettingsScreen check icon contrasts with light swatch in dark mode',
        (tester) async {
      final prefsBloc = _FakePreferencesBloc(
        const PreferencesState(
          themeMode: ThemeMode.dark,
          useMaterialYou: false,
          accentPreset: AccentPreset.monochrome,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(
            brightness: Brightness.dark,
            isMonochrome: true,
          ),
          home: BlocProvider<PreferencesBloc>.value(
            value: prefsBloc,
            child: const AppearanceSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final checkIcon = tester.widget<Icon>(find.byIcon(Icons.check_rounded));
      expect(
        ThemeData.estimateBrightnessForColor(checkIcon.color!),
        equals(Brightness.dark),
      );
    });
  });
}
