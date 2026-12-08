import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/goal_dashboard_models.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/utils/goal_dashboard_calculator.dart';

Template _makeTemplate(String id) {
  return Template(
    id: id,
    name: 'Test Template',
    templateType: 'custom',
    allowsSelfGrouping: false,
    isPinnedToDashboard: false,
    numeric1Label: 'Value',
  );
}

Goal _makeGoal({
  required String id,
  String templateId = 'cat_1',
  String goalType = 'recurring',
  String? frequency = 'weekly',
  String formula = 'SUM(numeric1)',
  String targetCondition = 'atLeast',
  String? metricsJson,
}) {
  final now = DateTime(2026, 11, 1);
  return Goal(
    id: id,
    templateId: templateId,
    title: 'Goal',
    goalType: goalType,
    frequency: frequency,
    formula: formula,
    targetCondition: targetCondition,
    status: 'active',
    tagFilterMode: 'none',
    sortOrder: 0,
    metricsJson: metricsJson,
    createdAt: now,
    updatedAt: now,
  );
}

Log _makeLog({
  required String id,
  String templateId = 'cat_1',
  required DateTime logTime,
  required double value,
}) {
  return Log(
    id: id,
    templateId: templateId,
    logTime: logTime,
    numeric1: value,
    createdAt: logTime,
    updatedAt: logTime,
  );
}

void main() {
  group('GoalDashboardCalculator', () {
    test('computePacingBurnUp builds cumulative curve within active period',
        () {
      final template = _makeTemplate('cat_1');
      final goal = _makeGoal(
        id: 'g_pace',
        frequency: 'weekly',
        formula: 'SUM(numeric1)',
      );
      final version = GoalVersion(
        id: 'v1',
        goalId: 'g_pace',
        effectiveFrom: DateTime(2026, 11, 1),
        targetValue: 100.0,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      );

      // Wednesday Nov 4, 2026 12:00 (Monday Nov 2 is start of week)
      final now = DateTime(2026, 11, 4, 12, 0);
      final logs = [
        _makeLog(id: 'l1', logTime: DateTime(2026, 11, 2, 10, 0), value: 25),
        _makeLog(id: 'l2', logTime: DateTime(2026, 11, 3, 18, 0), value: 35),
      ];

      final data = GoalDashboardCalculator.computePacingBurnUp(
        goal: goal,
        template: template,
        allLogs: logs,
        activeVersion: version,
        nowOverride: now,
      );

      expect(data.series.length, 1);
      final s = data.series.first;
      expect(s.targetValue, 100.0);
      expect(s.currentValue, 60.0);
      // Initial 0 + 2 logs + current-time point
      expect(s.points.length, 4);
      expect(s.points[0].value, 0.0);
      expect(s.points[1].value, 25.0);
      expect(s.points[2].value, 60.0);
      expect(s.points[3].value, 60.0);
      expect(data.elapsedFraction, greaterThan(0.2));
      expect(data.elapsedFraction, lessThan(0.6));
    });

    test('computeHistoricSeries detects target version step changes', () {
      final template = _makeTemplate('cat_1');
      final goal = _makeGoal(
        id: 'g_hist',
        frequency: 'weekly',
        formula: 'SUM(numeric1)',
      );

      final v1 = GoalVersion(
        id: 'v1',
        goalId: 'g_hist',
        effectiveFrom: DateTime(2026, 10, 1),
        targetValue: 50.0,
        createdAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      );
      final v2 = GoalVersion(
        id: 'v2',
        goalId: 'g_hist',
        effectiveFrom: DateTime(2026, 11, 16),
        targetValue: 80.0,
        createdAt: DateTime(2026, 11, 16),
        updatedAt: DateTime(2026, 11, 16),
      );

      final now = DateTime(2026, 11, 25, 12, 0);
      final data = GoalDashboardCalculator.computeHistoricSeries(
        goal: goal,
        template: template,
        allLogs: [
          _makeLog(id: 'l1', logTime: DateTime(2026, 11, 10, 10, 0), value: 45),
          _makeLog(id: 'l2', logTime: DateTime(2026, 11, 20, 10, 0), value: 70),
        ],
        versions: [v1, v2],
        fallbackActiveVersion: v2,
        config: const GoalDashboardConfig(
          id: 'h1',
          goalId: 'g_hist',
          variant: GoalDashboardVariant.historicSeries,
          lookbackPeriods: 4,
        ),
        nowOverride: now,
      );

      expect(data.buckets.length, 9);
      expect(data.versionMarkers.length, 1);
      final marker = data.versionMarkers.first;
      expect(marker.oldTarget, 50.0);
      expect(marker.newTarget, 80.0);
      expect(marker.bucketIndex, 7);
    });

    test('computeHistoricSeries aggregates daily sums on weekly rollups & evaluates status',
        () {
      final template = _makeTemplate('cat_1');
      final goal = _makeGoal(
        id: 'g_avg_mode',
        frequency: 'daily',
        formula: 'SUM(numeric1)',
      );
      final v1 = GoalVersion(
        id: 'v1',
        goalId: 'g_avg_mode',
        effectiveFrom: DateTime(2026, 11, 1),
        targetValue: 2000.0,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      );

      // 1 log (500) in past week Nov 2..Nov 8 + 3 meal logs on Nov 18 totaling 2100 inside Mon Nov 16..Fri Nov 20
      final now = DateTime(2026, 11, 20, 12, 0);
      final logs = [
        _makeLog(id: 'm0', logTime: DateTime(2026, 11, 4, 12, 0), value: 500),
        _makeLog(id: 'm1', logTime: DateTime(2026, 11, 18, 8, 0), value: 600),
        _makeLog(id: 'm2', logTime: DateTime(2026, 11, 18, 13, 0), value: 700),
        _makeLog(id: 'm3', logTime: DateTime(2026, 11, 18, 20, 0), value: 800),
      ];

      final weeklyRollup = GoalDashboardCalculator.computeHistoricSeries(
        goal: goal,
        template: template,
        allLogs: logs,
        versions: [v1],
        config: const GoalDashboardConfig(
          id: 'h_day',
          goalId: 'g_avg_mode',
          variant: GoalDashboardVariant.historicSeries,
          aggregation: DashboardAggregation.weekly,
        ),
        nowOverride: now,
      );

      // Latest bucket (Mon Nov 16 – Fri Nov 20): un-averaged sum 2100.0 vs scaled target 2000 * 5 = 10000 -> inProgress
      expect(weeklyRollup.buckets.last.metricValues['default'], closeTo(2100.0, 0.01));
      expect(weeklyRollup.buckets.last.metricTargets['default'], closeTo(10000.0, 0.01));
      expect(
        weeklyRollup.buckets.last.metricStatuses['default'],
        PeriodEvaluationStatus.inProgress,
      );
      // Past week Nov 2..Nov 8 with sum 500 (< 2000 * 7 = 14000) -> missed
      expect(weeklyRollup.buckets[1].metricValues['default'], closeTo(500.0, 0.01));
      expect(
        weeklyRollup.buckets[1].metricStatuses['default'],
        PeriodEvaluationStatus.missed,
      );
    });

    test('computeMilestoneTrajectory builds baseline-to-target and weekly smoothing',
        () {
      final template = _makeTemplate('cat_1');
      final goal = _makeGoal(
        id: 'g_mile',
        goalType: 'milestone',
        frequency: null,
        formula: 'LATEST(numeric1)',
        targetCondition: 'atMost',
      );
      final v1 = GoalVersion(
        id: 'v1',
        goalId: 'g_mile',
        effectiveFrom: DateTime(2026, 11, 1),
        startValue: 80.0,
        targetValue: 74.0,
        targetDate: DateTime(2026, 12, 1),
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      );

      final logs = [
        _makeLog(id: 'w1', logTime: DateTime(2026, 11, 2), value: 79.0),
        _makeLog(id: 'w2', logTime: DateTime(2026, 11, 5), value: 77.0),
        _makeLog(id: 'w3', logTime: DateTime(2026, 11, 20), value: 75.0),
      ];

      final data = GoalDashboardCalculator.computeMilestoneTrajectory(
        goal: goal,
        template: template,
        allLogs: logs,
        activeVersion: v1,
        config: const GoalDashboardConfig(
          id: 'm1',
          goalId: 'g_mile',
          variant: GoalDashboardVariant.milestoneTrajectory,
          smoothing: MilestoneSmoothing.weekly,
        ),
        nowOverride: DateTime(2026, 11, 21),
      );

      expect(data.series.length, 1);
      final s = data.series.first;
      expect(s.startValue, 80.0);
      expect(s.targetValue, 74.0);
      expect(s.rawPoints.length, 3);
      expect(s.smoothedPoints.length, 3);
      // Nov 5 is within 7 days of Nov 2 -> avg(79, 77) = 78
      expect(s.smoothedPoints[1].value, closeTo(78.0, 0.01));
      // Nov 20 is >7 days after Nov 5 -> avg(75) = 75
      expect(s.smoothedPoints[2].value, closeTo(75.0, 0.01));
    });
  });
}
