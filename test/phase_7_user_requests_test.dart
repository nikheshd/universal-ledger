import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/app_preferences.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/screens/settings/appearance_settings_screen.dart';
import 'package:universal_ledger/screens/settings/log_history_settings_screen.dart';
import 'package:universal_ledger/screens/templates/import_preview_screen.dart';
import 'package:universal_ledger/services/import/log_import_models.dart';
import 'package:universal_ledger/utils/date_header_helper.dart';
import 'package:universal_ledger/utils/goal_evaluator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NumberFormatSystem Compact Formatting Unit Tests', () {
    test('Indian system formats K, L, Cr accurately', () {
      expect(NumberFormatSystem.indian.formatCompact(500), equals('500'));
      expect(NumberFormatSystem.indian.formatCompact(1500), equals('1.5K'));
      expect(NumberFormatSystem.indian.formatCompact(10000), equals('10K'));
      expect(NumberFormatSystem.indian.formatCompact(50000), equals('50K'));
      expect(NumberFormatSystem.indian.formatCompact(100000), equals('1L'));
      expect(NumberFormatSystem.indian.formatCompact(150000), equals('1.5L'));
      expect(NumberFormatSystem.indian.formatCompact(118044.3), equals('1.18L'));
      expect(NumberFormatSystem.indian.formatCompact(10000000), equals('1Cr'));
      expect(NumberFormatSystem.indian.formatCompact(25000000), equals('2.5Cr'));
    });

    test('International system formats K, M, B accurately', () {
      expect(NumberFormatSystem.international.formatCompact(500), equals('500'));
      expect(NumberFormatSystem.international.formatCompact(1500), equals('1.5K'));
      expect(NumberFormatSystem.international.formatCompact(50000), equals('50K'));
      expect(NumberFormatSystem.international.formatCompact(100000), equals('100K'));
      expect(NumberFormatSystem.international.formatCompact(1000000), equals('1M'));
      expect(NumberFormatSystem.international.formatCompact(3000000), equals('3M'));
      expect(NumberFormatSystem.international.formatCompact(1500000000), equals('1.5B'));
    });

    test('Negative numbers and decimals are formatted cleanly', () {
      expect(NumberFormatSystem.indian.formatCompact(-50000), equals('-50K'));
      expect(NumberFormatSystem.international.formatCompact(-2500000), equals('-2.5M'));
      expect(NumberFormatSystem.indian.formatCompact(0), equals('0'));
    });
  });

  group('GoalMetricDefinition Optional Name and Simplified Format', () {
    test('Blank or empty metric name falls back to empty string and preserves formula', () {
      final metric = GoalMetricDefinition.fromJson({
        'id': 'm-test',
        'name': '',
        'formula': 'SUM(Amount)',
        'targetCondition': 'atMost',
      });

      expect(metric.name, isEmpty);
      expect(metric.formula, equals('SUM(Amount)'));
      expect(metric.formatValue(1500, target: 5000), equals('1.5K / 5K'));
    });

    test('Simplified formatValue ignores legacy displayFormat and returns value / target or limit', () {
      const metric = GoalMetricDefinition(
        id: 'm1',
        name: 'Protein',
        formula: 'SUM(numeric1)',
        targetCondition: GoalCondition.atLeast,
        displayFormat: '{value}g out of {target_low}g',
      );

      expect(metric.formatValue(85.5, target: 150), equals('85.5 / 150'));
    });
  });

  group('AppearanceSettingsScreen Number System Preference', () {
    testWidgets('Renders single compact row for Number System with dropdown', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final prefBloc = PreferencesBloc();
      prefBloc.emit(prefBloc.state.copyWith(
        numberFormatSystem: NumberFormatSystem.indian,
      ));

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<PreferencesBloc>.value(
            value: prefBloc,
            child: const AppearanceSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('number_formatting_card')), findsOneWidget);
      expect(find.text('Number System'), findsOneWidget);
      expect(find.byKey(const Key('number_format_system_dropdown')), findsOneWidget);
      expect(find.text('Indian (K, L, Cr)'), findsOneWidget);
    });
  });

  group('Date and Weekday Formatting Tests', () {
    test('formatDayHeader includes abbreviated day of week', () {
      final now = DateTime(2026, 11, 24); // Tuesday
      final formattedToday = DateHeaderHelper.formatDayHeader(now, nowOverride: now);
      expect(formattedToday, equals('Today (Tue, Nov 24)'));

      final yesterday = DateTime(2026, 11, 23); // Monday
      final formattedYesterday = DateHeaderHelper.formatDayHeader(yesterday, nowOverride: now);
      expect(formattedYesterday, equals('Yesterday (Mon, Nov 23)'));

      final pastDate = DateTime(2026, 11, 20); // Friday
      final formattedPast = DateHeaderHelper.formatDayHeader(pastDate, nowOverride: now);
      expect(formattedPast, equals('Fri, Nov 20'));
    });
  });

  group('ImportPreviewScreen Reordering and Collapsibility Tests', () {
    testWidgets('Renders New Logs on top, Modified Logs on bottom, and both collapsible', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final template = Template(
        id: 't-nutrition',
        name: 'Nutrition',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        colorSeed: 0xFF4CAF50,
      );

      final newCandidate = LogImportCandidate(
        id: 'c-new-1',
        templateId: 't-nutrition',
        logTime: DateTime(2026, 11, 24, 12, 0),
        name: 'Fresh Salad',
        numeric1: 300,
        notes: 'Lunch',
      );

      final modifiedCandidate = LogImportCandidate(
        id: 'c-mod-1',
        templateId: 't-nutrition',
        existingLogId: 'log-101',
        logTime: DateTime(2026, 11, 24, 8, 0),
        name: 'Updated Oatmeal',
        numeric1: 450,
        notes: 'Breakfast modified',
      );

      final valResult = LogImportValidationResult(
        isValid: true,
        stagedLogs: [modifiedCandidate, newCandidate],
        newTagsToCreate: const [],
      );

      final existingLog = Log(
        id: 'log-101',
        templateId: 't-nutrition',
        name: 'Oatmeal',
        logTime: DateTime(2026, 11, 24, 8, 0),
        numeric1: 400,
        createdAt: DateTime(2026, 11, 24, 8, 0),
        updatedAt: DateTime(2026, 11, 24, 8, 0),
      );

      final testDb = AppDatabase(NativeDatabase.memory());
      final testTemplatesBloc = TemplatesBloc(database: testDb)..emit(TemplatesState(templates: [template]));
      final testLogsBloc = LogsBloc(database: testDb)..emit(LogsState(logs: [existingLog]));
      final testTagsBloc = TagsBloc(database: testDb);

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: testTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: testLogsBloc),
              BlocProvider<TagsBloc>.value(value: testTagsBloc),
            ],
            child: ImportPreviewScreen(
              template: template,
              validationResult: valResult,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify headers exist
      final newLogsHeaderFinder = find.text('New Logs (1)');
      final modifiedLogsHeaderFinder = find.text('Modified Logs (1)');
      expect(newLogsHeaderFinder, findsOneWidget);
      expect(modifiedLogsHeaderFinder, findsOneWidget);

      // Verify New Logs appears above Modified Logs in the layout
      final newLogsOffset = tester.getTopLeft(newLogsHeaderFinder);
      final modifiedLogsOffset = tester.getTopLeft(modifiedLogsHeaderFinder);
      expect(newLogsOffset.dy, lessThan(modifiedLogsOffset.dy));

      // Both candidates are visible initially
      expect(find.text('Fresh Salad'), findsOneWidget);
      expect(find.text('Updated Oatmeal'), findsOneWidget);

      // Tap New Logs header to collapse
      await tester.tap(newLogsHeaderFinder);
      await tester.pumpAndSettle();
      expect(find.text('Fresh Salad'), findsNothing);
      expect(find.text('Updated Oatmeal'), findsOneWidget);

      // Tap New Logs header again to expand
      await tester.tap(newLogsHeaderFinder);
      await tester.pumpAndSettle();
      expect(find.text('Fresh Salad'), findsOneWidget);

      // Tap Modified Logs header to collapse
      await tester.tap(modifiedLogsHeaderFinder);
      await tester.pumpAndSettle();
      expect(find.text('Fresh Salad'), findsOneWidget);
      expect(find.text('Updated Oatmeal'), findsNothing);
    });
  });

  group('Multi-metric Goal Evaluation Semantics', () {
    test('Per-metric evaluations distinguish between met, exceeded, and in-progress', () {
      final period = GoalPeriodWindow(
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 11, 30, 23, 59, 59),
        label: 'Nov 2026',
        isCurrent: true,
        isPast: false,
        isFuture: false,
      );

      final goal = Goal(
        id: 'g-macros',
        templateId: 't-nutrition',
        title: 'Macros Target',
        goalType: 'recurring',
        frequency: 'monthly',
        status: 'active',
        formula: 'SUM(numeric1)',
        targetCondition: 'atLeast',
        tagFilterMode: 'all',
        sortOrder: 0,
        metricsJson: '''[
          {"id": "m1", "name": "Protein", "formula": "SUM(numeric1)", "targetCondition": "atLeast"},
          {"id": "m2", "name": "Dining Budget", "formula": "SUM(numeric2)", "targetCondition": "atMost"}
        ]''',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      final activeVersion = GoalVersion(
        id: 'v1',
        goalId: 'g-macros',
        effectiveFrom: DateTime(2026, 1, 1),
        targetValue: 150.0,
        metricsTargetsJson: '''{
          "m1": {"target": 150.0},
          "m2": {"target": 500.0}
        }''',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      // 180 protein (met atLeast), 600 dining (exceeded atMost)
      final logs = [
        Log(
          id: 'l1',
          templateId: 't-nutrition',
          logTime: DateTime(2026, 11, 15),
          numeric1: 180.0,
          numeric2: 600.0,
          createdAt: DateTime(2026, 11, 15, 10, 0),
          updatedAt: DateTime(2026, 11, 15, 10, 0),
        ),
      ];

      final eval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: period,
        logsInWindow: logs,
        activeVersion: activeVersion,
        excludedChildLogCount: 0,
      );

      expect(eval.metricEvaluations.length, equals(2));
      final proteinEval = eval.metricEvaluations[0];
      final diningEval = eval.metricEvaluations[1];

      // Protein: 180 / 150 atLeast -> met
      expect(proteinEval.status, equals(PeriodEvaluationStatus.met));
      expect(proteinEval.progress, greaterThanOrEqualTo(1.0));

      // Dining: 600 / 500 atMost -> exceeded
      expect(diningEval.status, equals(PeriodEvaluationStatus.exceeded));
      expect(diningEval.progress, greaterThan(1.0));
    });
  });

  group('LogHistorySettingsScreen Created vs Log Date Tests', () {
    testWidgets('Renders distinct Log Date, Created, and Modified columns', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final testDb = AppDatabase(NativeDatabase.memory());
      final template = Template(
        id: 't-finance',
        name: 'Finance',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        colorSeed: 0xFF2196F3,
      );

      final log = Log(
        id: 'log-hist-1',
        templateId: 't-finance',
        name: 'Groceries Store',
        logTime: DateTime(2026, 11, 15, 14, 0), // Log/Event Date
        numeric1: 120.0,
        createdAt: DateTime(2026, 11, 20, 10, 30), // Created Date (different from logTime)
        updatedAt: DateTime(2026, 11, 22, 16, 45), // Modified Date
      );

      final testTemplatesBloc = TemplatesBloc(database: testDb)..emit(TemplatesState(templates: [template]));
      final testLogsBloc = LogsBloc(database: testDb)..emit(LogsState(logs: [log]));
      final testPrefBloc = PreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: testTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: testLogsBloc),
              BlocProvider<PreferencesBloc>.value(value: testPrefBloc),
            ],
            child: const LogHistorySettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the 3 distinct column labels are present
      expect(find.text('Log Date'), findsWidgets);
      expect(find.text('Created'), findsWidgets);
      expect(find.text('Modified'), findsWidgets);

      // Verify that Log Date is Nov 15 and Created is Nov 20 and Modified is Nov 22
      expect(find.textContaining('2026-11-15'), findsWidgets);
      expect(find.textContaining('2026-11-20'), findsWidgets);
      expect(find.textContaining('2026-11-22'), findsWidgets);
    });
  });
}
