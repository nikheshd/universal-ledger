import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/goal_dashboard_models.dart';
import 'package:universal_ledger/services/goal_dashboard_service.dart';
import 'package:universal_ledger/services/home_layout_service.dart';

Goal _makeGoal({
  required String id,
  String goalType = 'recurring',
  String? frequency = 'weekly',
  String formula = 'SUM(numeric1)',
  String targetCondition = 'atLeast',
}) {
  final now = DateTime(2026, 12, 1);
  return Goal(
    id: id,
    templateId: 'cat_1',
    title: 'Test Goal',
    goalType: goalType,
    frequency: frequency,
    formula: formula,
    targetCondition: targetCondition,
    status: 'active',
    tagFilterMode: 'none',
    sortOrder: 0,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await GoalDashboardService.clearAll();
    await HomeLayoutService.resetToDefault();
  });

  group('GoalDashboardEligibility', () {
    test('Milestone goals only surface currentProgress and milestoneTrajectory',
        () {
      final goal = _makeGoal(
        id: 'g_mile',
        goalType: 'milestone',
        frequency: null,
        formula: 'LATEST(numeric1)',
      );
      expect(
        GoalDashboardEligibility.eligibleVariants(goal),
        [
          GoalDashboardVariant.currentProgress,
          GoalDashboardVariant.ultraCompact,
          GoalDashboardVariant.milestoneTrajectory,
        ],
      );
      expect(
        GoalDashboardEligibility.defaultAverageMode(goal),
        AverageMode.perLog,
      );
    });

    test('Weekly SUM/COUNT goals surface currentProgress, pacingBurnUp, historicSeries',
        () {
      final sumGoal = _makeGoal(
        id: 'g_sum',
        frequency: 'weekly',
        formula: 'SUM(numeric1)',
      );
      expect(
        GoalDashboardEligibility.eligibleVariants(sumGoal),
        [
          GoalDashboardVariant.currentProgress,
          GoalDashboardVariant.ultraCompact,
          GoalDashboardVariant.pacingBurnUp,
          GoalDashboardVariant.historicSeries,
        ],
      );
      expect(
        GoalDashboardEligibility.defaultAverageMode(sumGoal),
        AverageMode.perDay,
      );

      final countGoal = _makeGoal(
        id: 'g_cnt',
        frequency: 'monthly',
        formula: 'COUNT',
      );
      expect(
        GoalDashboardEligibility.eligibleVariants(countGoal),
        [
          GoalDashboardVariant.currentProgress,
          GoalDashboardVariant.ultraCompact,
          GoalDashboardVariant.pacingBurnUp,
          GoalDashboardVariant.historicSeries,
        ],
      );
    });

    test('Daily goals and Weekly AVG goals omit pacingBurnUp', () {
      final dailyGoal = _makeGoal(
        id: 'g_daily',
        frequency: 'daily',
        formula: 'SUM(numeric1)',
      );
      expect(
        GoalDashboardEligibility.eligibleVariants(dailyGoal),
        [
          GoalDashboardVariant.currentProgress,
          GoalDashboardVariant.ultraCompact,
          GoalDashboardVariant.historicSeries,
        ],
      );

      final weeklyAvgGoal = _makeGoal(
        id: 'g_avg',
        frequency: 'weekly',
        formula: 'AVG(numeric1)',
      );
      expect(
        GoalDashboardEligibility.eligibleVariants(weeklyAvgGoal),
        [
          GoalDashboardVariant.currentProgress,
          GoalDashboardVariant.ultraCompact,
          GoalDashboardVariant.historicSeries,
        ],
      );
      expect(
        GoalDashboardEligibility.defaultAverageMode(weeklyAvgGoal),
        AverageMode.perLog,
      );
    });
  });

  group('GoalDashboardConfig & GoalDashboardService', () {
    test('JSON round-trip preserves all fields', () {
      final cfg = GoalDashboardConfig(
        id: 'dash_1',
        goalId: 'g_1',
        variant: GoalDashboardVariant.historicSeries,
        title: 'Weekly Spend',
        selectedMetricId: 'm_1',
        averageMode: AverageMode.perLog,
        chartStyle: HistoricChartStyle.bar,
        aggregation: DashboardAggregation.monthly,
        smoothing: MilestoneSmoothing.weekly,
        lookbackPeriods: 24,
        customRangeStart: DateTime(2026, 1, 1),
        customRangeEnd: DateTime(2026, 6, 1),
      );
      final restored = GoalDashboardConfig.fromJson(cfg.toJson());
      expect(restored, cfg);
    });

    test('Service guarantees default_current, supports CRUD, and persists', () async {
      final goal = _makeGoal(id: 'goal_with_underscores');
      final initial = GoalDashboardService.getDashboardsForGoal(goal);
      expect(initial.length, 4);
      expect(initial.first.id, GoalDashboardConfig.defaultCurrentId);
      expect(
        initial.map((d) => d.variant).toList(),
        [
          GoalDashboardVariant.currentProgress,
          GoalDashboardVariant.ultraCompact,
          GoalDashboardVariant.pacingBurnUp,
          GoalDashboardVariant.historicSeries,
        ],
      );

      final created = await GoalDashboardService.addDashboard(
        goal,
        GoalDashboardEligibility.createWithDefaults(
          id: 'hist_1',
          goal: goal,
          variant: GoalDashboardVariant.historicSeries,
          title: 'Trend',
        ),
      );

      expect(GoalDashboardService.getDashboardsForGoal(goal).length, 4);
      expect(
        GoalDashboardService.findDashboard(goal, 'hist_1')?.effectiveTitle,
        'Trend',
      );

      await GoalDashboardService.updateDashboard(
        goal,
        created.copyWith(chartStyle: HistoricChartStyle.bar),
      );

      await GoalDashboardService.loadDashboards();
      final reloaded = GoalDashboardService.findDashboard(goal, 'hist_1');
      expect(reloaded?.chartStyle, HistoricChartStyle.bar);

      // Cannot delete built-in default
      expect(
        await GoalDashboardService.deleteDashboard(
          goal,
          GoalDashboardConfig.defaultCurrentId,
        ),
        isFalse,
      );
      // Can delete user-created dashboard
      expect(
        await GoalDashboardService.deleteDashboard(goal, 'hist_1'),
        isTrue,
      );
      // Still auto-populates the 4 compatible defaults
      expect(GoalDashboardService.getDashboardsForGoal(goal).length, 4);
    });
  });

  group('HomeLayoutService Goal Dashboards', () {
    test('Supports multiple pinned dashboards per goal and parses IDs cleanly',
        () async {
      const goalId = 'preset_goal_expenses';
      await HomeLayoutService.addGoalSection(goalId, goalTitle: 'Expenses');
      await HomeLayoutService.addGoalDashboardSection(
        goalId,
        'hist_1',
        title: 'Expenses · Historic',
        rowSpan: 2,
      );

      expect(HomeLayoutService.isGoalAdded(goalId), isTrue);
      expect(
        HomeLayoutService.isGoalDashboardAdded(goalId, 'hist_1'),
        isTrue,
      );

      final defaultSecId = HomeLayoutService.goalDashboardSectionId(
        goalId,
        GoalDashboardConfig.defaultCurrentId,
      );
      final histSecId =
          HomeLayoutService.goalDashboardSectionId(goalId, 'hist_1');

      expect(defaultSecId, 'goal_preset_goal_expenses');
      expect(histSecId, 'goal_dash_preset_goal_expenses::hist_1');
      expect(
        HomeLayoutService.parseGoalSection(defaultSecId),
        (goalId: goalId, dashboardId: GoalDashboardConfig.defaultCurrentId),
      );
      expect(
        HomeLayoutService.parseGoalSection(histSecId),
        (goalId: goalId, dashboardId: 'hist_1'),
      );

      await HomeLayoutService.removeGoalDashboardSection(goalId, 'hist_1');
      expect(
        HomeLayoutService.isGoalDashboardAdded(goalId, 'hist_1'),
        isFalse,
      );
      expect(HomeLayoutService.isGoalAdded(goalId), isTrue);
    });
  });
}
