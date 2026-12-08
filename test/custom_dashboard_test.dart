import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/custom_dashboard_models.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/screens/settings/create_custom_dashboard_sheet.dart';
import 'package:universal_ledger/services/custom_dashboard_service.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
import 'package:universal_ledger/utils/custom_dashboard_calculator.dart';
import 'package:universal_ledger/widgets/custom_charts/custom_dashboard_card.dart';
import 'package:universal_ledger/widgets/custom_charts/tag_pie_chart.dart';
import 'package:universal_ledger/widgets/custom_charts/upcoming_logs_card.dart';

void main() {
  final now = DateTime(2026, 12, 7, 12, 0);
  final financeTemplate = Template(
    id: 'tpl-fin',
    name: 'Finance',
    templateType: 'standard',
    icon: '💰',
    numeric1Label: 'Amount',
    unit1Label: '₹',
    isPinnedToDashboard: false,
    allowsSelfGrouping: false,
  );
  final templateMap = {financeTemplate.id: financeTemplate};

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CustomDashboardService.loadDashboards();
    await HomeLayoutService.loadLayout();
  });

  group('CustomDashboardModels & Service', () {
    test('JSON round-trip preserves fields and backward-compatible variants', () {
      final cfg = CustomDashboardConfig(
        id: 'cd-1',
        title: 'Finance',
        templateId: 'tpl-fin',
        variant: CustomDashboardVariant.composition,
        formula: 'SUM(Amount)',
        unitLabel: '₹',
        frequency: GoalFrequency.monthly,
        tagMultiMode: TagMultiMode.eachTag,
        selectedTags: const ['Food', 'Travel'],
        createdAt: now,
      );
      final restored = CustomDashboardConfig.fromJson(cfg.toJson());
      expect(restored, equals(cfg));
      expect(
        CustomDashboardVariant.fromString('tagPie'),
        CustomDashboardVariant.composition,
      );
      expect(
        CustomDashboardVariant.fromString('upcomingLogs'),
        CustomDashboardVariant.upcoming,
      );
      expect(
        CustomDashboardVariant.fromString('kpiSummary'),
        CustomDashboardVariant.summary,
      );
    });

    test('CustomDashboardService and HomeLayoutService persist and pin', () async {
      final cfg = CustomDashboardConfig(
        id: 'cd-pin',
        title: 'Coffee Spend',
        templateId: 'tpl-fin',
        variant: CustomDashboardVariant.summary,
        formula: 'SUM(Amount)',
        unitLabel: '₹',
        frequency: GoalFrequency.monthly,
        createdAt: now,
      );
      await CustomDashboardService.addDashboard(cfg);
      expect(CustomDashboardService.findById('cd-pin')?.title, 'Coffee Spend');

      await HomeLayoutService.addCustomDashboardSection(cfg.id, title: cfg.title);
      expect(HomeLayoutService.isCustomDashboardAdded(cfg.id), isTrue);
      expect(
        HomeLayoutService.parseCustomSection(
          HomeLayoutService.customDashboardSectionId(cfg.id),
        ),
        cfg.id,
      );

      await HomeLayoutService.removeCustomDashboardSection(cfg.id);
      expect(HomeLayoutService.isCustomDashboardAdded(cfg.id), isFalse);
    });
  });

  group('CustomDashboardCalculator', () {
    test('computeTagPie excludes system tags (imported/repetitive) and respects selectedTags', () {
      final decLog1 = Log(
        id: 'l1',
        templateId: 'tpl-fin',
        logTime: DateTime(2026, 12, 2, 10, 0),
        numeric1: 600,
        tag1: 'imported',
        tag2: 'Food',
        tag3: 'Work',
        createdAt: now,
        updatedAt: now,
      );
      final decLog2 = Log(
        id: 'l2',
        templateId: 'tpl-fin',
        logTime: DateTime(2026, 12, 3, 10, 0),
        numeric1: 400,
        tag1: 'repetitive',
        createdAt: now,
        updatedAt: now,
      );
      final novLog = Log(
        id: 'l3',
        templateId: 'tpl-fin',
        logTime: DateTime(2026, 11, 15, 10, 0),
        numeric1: 250,
        tag1: 'Travel',
        createdAt: now,
        updatedAt: now,
      );

      final primaryCfg = CustomDashboardConfig(
        id: 'pie-1',
        title: 'Finance',
        templateId: 'tpl-fin',
        variant: CustomDashboardVariant.composition,
        formula: 'SUM(Amount)',
        unitLabel: '₹',
        frequency: GoalFrequency.monthly,
        tagMultiMode: TagMultiMode.primaryOnly,
        createdAt: now,
      );

      final decData = CustomDashboardCalculator.computeTagPie(
        config: primaryCfg,
        templateMap: templateMap,
        allLogs: [decLog1, decLog2, novLog],
        periodOffset: 0,
        nowOverride: now,
      );
      expect(decData.periodLabel, 'Dec 2026');
      expect(decData.totalValue, 1000);
      // 'imported' skipped -> 'Food' becomes primary tag
      expect(decData.slices.first.tag, 'Food');
      expect(decData.slices.first.value, 600);
      // 'repetitive' skipped -> log2 falls into Untagged
      expect(decData.slices.last.tag, 'Untagged');
      expect(decData.slices.last.value, 400);
      expect(decData.canGoForward, isFalse);

      // Stepping back 1 period shows Nov 2026
      final novData = CustomDashboardCalculator.computeTagPie(
        config: primaryCfg,
        templateMap: templateMap,
        allLogs: [decLog1, decLog2, novLog],
        periodOffset: -1,
        nowOverride: now,
      );
      expect(novData.periodLabel, 'Nov 2026');
      expect(novData.totalValue, 250);
      expect(novData.slices.single.tag, 'Travel');
      expect(novData.canGoForward, isTrue);

      // Selected tags + eachTag counts decLog1 under Work
      final filteredEach = CustomDashboardCalculator.computeTagPie(
        config: primaryCfg.copyWith(
          tagMultiMode: TagMultiMode.eachTag,
          selectedTags: const ['Food', 'Work'],
        ),
        templateMap: templateMap,
        allLogs: [decLog1, decLog2],
        periodOffset: 0,
        nowOverride: now,
      );
      expect(filteredEach.totalValue, 1200);
      expect(filteredEach.slices.where((s) => s.tag == 'Work').single.value, 600);
    });

    test('computeUpcomingLogs & computeUpcomingFutureSeries place overdue in current period only', () {
      final overdue = ScheduledLog(
        id: 's1',
        templateId: 'tpl-fin',
        scheduledDate: DateTime(2026, 12, 5, 9, 0),
        name: 'Internet Bill',
        numeric1: 1000,
        createdAt: now,
        updatedAt: now,
      );
      final today = ScheduledLog(
        id: 's2',
        templateId: 'tpl-fin',
        scheduledDate: DateTime(2026, 12, 7, 18, 0),
        name: 'Electricity',
        numeric1: 2500,
        createdAt: now,
        updatedAt: now,
      );
      final nextMonth = ScheduledLog(
        id: 's3',
        templateId: 'tpl-fin',
        scheduledDate: DateTime(2027, 1, 15, 9, 0),
        name: 'Jan Rent',
        numeric1: 15000,
        createdAt: now,
        updatedAt: now,
      );

      final cfg = CustomDashboardConfig(
        id: 'up-1',
        title: 'Upcoming Bills',
        templateId: null,
        variant: CustomDashboardVariant.upcoming,
        formula: 'SUM(Amount)',
        unitLabel: '₹',
        frequency: GoalFrequency.monthly,
        includeOverdue: true,
        createdAt: now,
      );

      final data = CustomDashboardCalculator.computeUpcomingLogs(
        config: cfg,
        templateMap: templateMap,
        scheduledLogs: [nextMonth, overdue, today],
        nowOverride: now,
      );
      expect(data.totalValue, 3500);
      expect(data.overdueCount, 1);
      expect(data.overdueTotal, 1000);
      expect(data.dueTodayCount, 1);
      expect(data.dueTodayTotal, 2500);

      final future = CustomDashboardCalculator.computeUpcomingFutureSeries(
        config: cfg,
        templateMap: templateMap,
        scheduledLogs: [nextMonth, overdue, today],
        nowOverride: now,
        futurePeriods: 3,
      );
      final metricId = future.metrics.single.metricId;
      expect(future.buckets.length, 3);
      // Dec 2026 bucket includes overdue (1000) + today (2500) = 3500
      expect(future.buckets[0].metricValues[metricId], 3500);
      // Jan 2027 bucket includes only Jan Rent = 15000
      expect(future.buckets[1].metricValues[metricId], 15000);
      // Feb 2027 bucket has 0
      expect(future.buckets[2].metricValues[metricId], 0);
    });
  });

  group('Custom Dashboard Widgets', () {
    testWidgets('TagPieChart renders period label, legend with values, and triggers step back', (tester) async {
      bool steppedBack = false;
      final data = TagPieData(
        period: GoalPeriodWindow(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
          label: 'Dec 2026',
          isCurrent: true,
          isPast: false,
          isFuture: false,
        ),
        periodLabel: 'Dec 2026',
        totalValue: 1000,
        totalLogs: 3,
        canGoForward: false,
        slices: const [
          TagPieSlice(tag: 'Food', value: 700, percentage: 70, logCount: 2),
          TagPieSlice(tag: 'Travel', value: 300, percentage: 30, logCount: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagPieChart(
              data: data,
              onStepBack: () => steppedBack = true,
            ),
          ),
        ),
      );

      expect(find.text('Dec 2026'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('700 · 70%'), findsOneWidget);
      await tester.tap(find.byKey(const Key('tag_pie_prev_period')));
      expect(steppedBack, isTrue);
    });

    testWidgets('UpcomingLogsCardBody renders total, status pills, and rows', (tester) async {
      final overdue = ScheduledLog(
        id: 's1',
        templateId: 'tpl-fin',
        scheduledDate: DateTime(2026, 12, 5, 9, 0),
        name: 'Internet Bill',
        numeric1: 1000,
        createdAt: now,
        updatedAt: now,
      );
      final data = UpcomingLogsData(
        period: null,
        periodLabel: 'Dec 2026',
        totalValue: 1000,
        overdueTotal: 1000,
        dueTodayTotal: 0,
        scheduledTotal: 0,
        overdueCount: 1,
        dueTodayCount: 0,
        scheduledCount: 0,
        items: [
          UpcomingLogItem(
            scheduledLog: overdue,
            template: financeTemplate,
            status: UpcomingLogStatus.overdue,
            value: 1000,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpcomingLogsCardBody(
              data: data,
              accentColor: Colors.teal,
              nowOverride: now,
            ),
          ),
        ),
      );

      expect(find.text('1K'), findsOneWidget);
      expect(find.text('1 item'), findsOneWidget);
      expect(find.text('Overdue: 1K (1)'), findsOneWidget);
      expect(find.text('Internet Bill'), findsNothing);
      expect(find.text('2d overdue'), findsNothing);
    });

    test('computeCompositionHistory returns buckets in ascending chronological order', () {
      final now = DateTime(2026, 12, 8, 12, 0);
      final cfg = CustomDashboardConfig(
        id: 'comp-asc',
        title: 'Spending',
        templateId: 'tpl-fin',
        variant: CustomDashboardVariant.composition,
        formula: 'SUM(Amount)',
        frequency: GoalFrequency.monthly,
        createdAt: DateTime(2026, 10, 1),
      );
      final logs = [
        Log(
          id: 'l-oct',
          templateId: 'tpl-fin',
          name: 'Oct',
          logTime: DateTime(2026, 10, 5),
          numeric1: 100,
          tag1: 'Food',
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: 'l-nov',
          templateId: 'tpl-fin',
          name: 'Nov',
          logTime: DateTime(2026, 11, 5),
          numeric1: 200,
          tag1: 'Food',
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: 'l-dec',
          templateId: 'tpl-fin',
          name: 'Dec',
          logTime: DateTime(2026, 12, 5),
          numeric1: 300,
          tag1: 'Food',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final hist = CustomDashboardCalculator.computeCompositionHistory(
        config: cfg,
        templateMap: templateMap,
        allLogs: logs,
        nowOverride: now,
      );

      expect(hist.buckets.length, 3);
      expect(hist.buckets[0].period.start.month, 10);
      expect(hist.buckets[1].period.start.month, 11);
      expect(hist.buckets[2].period.start.month, 12);
    });

    testWidgets('CustomDashboardSwitcher steps back and forward on single tap', (tester) async {
      final now = DateTime(2026, 12, 8, 12, 0);
      final cfg = CustomDashboardConfig(
        id: 'comp-step',
        title: 'Spending',
        templateId: 'tpl-fin',
        variant: CustomDashboardVariant.composition,
        formula: 'SUM(Amount)',
        frequency: GoalFrequency.monthly,
        createdAt: DateTime(2026, 10, 1),
      );
      final logs = [
        Log(
          id: 'l-nov',
          templateId: 'tpl-fin',
          name: 'Nov',
          logTime: DateTime(2026, 11, 5),
          numeric1: 200,
          tag1: 'Food',
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: 'l-dec-1',
          templateId: 'tpl-fin',
          name: 'Dec1',
          logTime: DateTime(2026, 12, 5),
          numeric1: 300,
          tag1: 'Food',
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: 'l-dec-2',
          templateId: 'tpl-fin',
          name: 'Dec2',
          logTime: DateTime(2026, 12, 6),
          numeric1: 150,
          tag1: 'Travel',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: CustomDashboardSwitcher(
                config: cfg,
                templateMap: templateMap,
                logs: logs,
                scheduledLogs: const [],
                nowOverride: now,
                bootupAnimationsEnabled: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dec 2026'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tag_pie_prev_period')));
      await tester.pumpAndSettle();
      expect(find.text('Nov 2026'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tag_pie_next_period')));
      await tester.pumpAndSettle();
      expect(find.text('Dec 2026'), findsOneWidget);
    });
  });

  group('CreateCustomDashboardSheet Discard Confirmation', () {
    testWidgets('closes immediately when unchanged, prompts to discard when edited', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final fakeTemplatesBloc = _FakeTemplatesBloc(
        TemplatesState(status: TemplatesStatus.success, templates: [financeTemplate]),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<TemplatesBloc>.value(
            value: fakeTemplatesBloc,
            child: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => CreateCustomDashboardSheet.show(
                    ctx,
                    initialTemplateId: financeTemplate.id,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      // 1. Open and close immediately without edits -> no confirmation dialog
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateCustomDashboardSheet), findsOneWidget);

      await tester.tap(find.byKey(const Key('custom_dash_close_button')));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(CreateCustomDashboardSheet), findsNothing);

      // 2. Open, edit title, tap close -> shows Discard changes? dialog
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('custom_dash_title_field')),
        'Edited Title',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('custom_dash_close_button')));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);

      // Keep Editing keeps sheet open
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateCustomDashboardSheet), findsOneWidget);

      // Tap close again -> Discard closes sheet
      await tester.tap(find.byKey(const Key('custom_dash_close_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateCustomDashboardSheet), findsNothing);
    });
  });
}

class _FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;

  _FakeTemplatesBloc(this.state);

  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}
