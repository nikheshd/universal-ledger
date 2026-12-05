import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/goal_dashboard_models.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/utils/goal_dashboard_calculator.dart';
import 'package:universal_ledger/widgets/goal_charts/goal_chart_shared.dart';
import 'package:universal_ledger/widgets/goal_charts/historic_series_chart.dart';
import 'package:universal_ledger/widgets/goal_charts/milestone_trajectory_chart.dart';
import 'package:universal_ledger/widgets/goal_charts/pacing_burnup_chart.dart';
import 'package:universal_ledger/widgets/goal_charts/segmented_count_progress.dart';

Goal _makeGoal({
  String id = 'g1',
  String goalType = 'recurring',
  String? frequency = 'weekly',
  String formula = 'COUNT',
}) {
  final now = DateTime(2026, 11, 2);
  return Goal(
    id: id,
    templateId: 'cat_1',
    title: 'Workouts',
    goalType: goalType,
    frequency: frequency,
    formula: formula,
    targetCondition: 'atLeast',
    status: 'active',
    tagFilterMode: 'none',
    sortOrder: 0,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  testWidgets('SegmentedCountProgress renders blocks and weekly M..Su strip',
      (tester) async {
    final goal = _makeGoal(frequency: 'weekly', formula: 'COUNT');
    final window = GoalPeriodWindow(
      start: DateTime(2026, 11, 2),
      end: DateTime(2026, 11, 8, 23, 59),
      label: 'Nov 2 – Nov 8',
      isCurrent: true,
      isPast: false,
      isFuture: false,
    );
    final logs = [
      Log(
        id: 'l1',
        templateId: 'cat_1',
        logTime: DateTime(2026, 11, 2, 9, 0),
        createdAt: DateTime(2026, 11, 2),
        updatedAt: DateTime(2026, 11, 2),
      ),
      Log(
        id: 'l2',
        templateId: 'cat_1',
        logTime: DateTime(2026, 11, 4, 18, 0),
        createdAt: DateTime(2026, 11, 4),
        updatedAt: DateTime(2026, 11, 4),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SegmentedCountProgress(
            goal: goal,
            currentCount: 2,
            targetCount: 3,
            currentWindow: window,
            logsInWindow: logs,
            accentColor: Colors.teal,
          ),
        ),
      ),
    );

    expect(find.text('M'), findsOneWidget);
    expect(find.text('Tu'), findsOneWidget);
    expect(find.text('Th'), findsOneWidget);
    expect(find.text('Su'), findsOneWidget);
  });

  testWidgets('GoalChartMetricSelector lets user pick single metric',
      (tester) async {
    const metrics = [
      DashboardMetricInfo(
        metricId: 'm1',
        name: 'Protein',
        formula: 'SUM(numeric1)',
        condition: GoalCondition.atLeast,
      ),
      DashboardMetricInfo(
        metricId: 'm2',
        name: 'Carbs',
        formula: 'SUM(numeric2)',
        condition: GoalCondition.atMost,
      ),
    ];

    String? selectedId = 'm1';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoalChartMetricSelector(
            allMetrics: metrics,
            selectedMetricId: selectedId,
            onSelectMetric: (id) => selectedId = id,
            accentColor: Colors.indigo,
          ),
        ),
      ),
    );

    expect(find.text('Protein'), findsOneWidget);
    await tester.tap(find.text('Protein'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carbs'));
    await tester.pumpAndSettle();
    expect(selectedId, 'm2');
  });

  testWidgets('PacingBurnUpChart renders weekly day labels without Y-axis',
      (tester) async {
    const metrics = [
      DashboardMetricInfo(
        metricId: 'm1',
        name: 'Spend',
        formula: 'SUM(numeric1)',
        condition: GoalCondition.atMost,
      ),
    ];

    final data = PacingBurnUpData(
      period: GoalPeriodWindow(
        start: DateTime(2026, 11, 2),
        end: DateTime(2026, 11, 8),
        label: 'Nov 2 – Nov 8',
        isCurrent: true,
        isPast: false,
        isFuture: false,
      ),
      elapsedFraction: 0.5,
      series: [
        PacingMetricSeries(
          metric: metrics[0],
          targetValue: 140,
          currentValue: 80,
          points: [
            PacingPoint(
                time: DateTime(2026, 11, 2), xFraction: 0.0, value: 0.0),
            PacingPoint(
                time: DateTime(2026, 11, 5), xFraction: 0.5, value: 80.0),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PacingBurnUpChart(
            data: data,
            frequency: GoalFrequency.weekly,
            accentColor: Colors.indigo,
          ),
        ),
      ),
    );

    expect(find.text('M'), findsOneWidget);
    expect(find.text('Su'), findsOneWidget);
  });

  testWidgets('HistoricSeriesChart renders Line & Bar styles with version markers',
      (tester) async {
    const metrics = [
      DashboardMetricInfo(
        metricId: 'default',
        name: 'Spend',
        formula: 'SUM(numeric1)',
        condition: GoalCondition.atMost,
      ),
    ];

    final data = HistoricSeriesData(
      metrics: metrics,
      buckets: [
        HistoricPeriodBucket(
          period: GoalPeriodWindow(
            start: DateTime(2026, 11, 2),
            end: DateTime(2026, 11, 8),
            label: 'Nov 2 – Nov 8',
            isCurrent: false,
            isPast: true,
            isFuture: false,
          ),
          metricValues: const {'default': 45},
          metricTargets: const {'default': 50},
          metricStatuses: const {'default': PeriodEvaluationStatus.met},
          logCount: 2,
          daysInPeriod: 7,
        ),
        HistoricPeriodBucket(
          period: GoalPeriodWindow(
            start: DateTime(2026, 11, 9),
            end: DateTime(2026, 11, 15),
            label: 'Nov 9 – Nov 15',
            isCurrent: true,
            isPast: false,
            isFuture: false,
          ),
          metricValues: const {'default': 65},
          metricTargets: const {'default': 80},
          metricStatuses: const {'default': PeriodEvaluationStatus.met},
          logCount: 3,
          daysInPeriod: 7,
        ),
      ],
      versionMarkers: [
        TargetVersionMarker(
          bucketIndex: 1,
          metricId: 'default',
          oldTarget: 50,
          newTarget: 80,
          effectiveFrom: DateTime(2026, 11, 9),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HistoricSeriesChart(
            data: data,
            frequency: GoalFrequency.weekly,
            chartStyle: HistoricChartStyle.bar,
            accentColor: Colors.orange,
          ),
        ),
      ),
    );

    expect(find.text('Nov 2'), findsOneWidget);
    expect(find.text('Nov 9'), findsOneWidget);
  });

  testWidgets('MilestoneTrajectoryChart renders date ticks', (tester) async {
    const metrics = [
      DashboardMetricInfo(
        metricId: 'default',
        name: 'Weight',
        formula: 'LATEST(numeric1)',
        condition: GoalCondition.atMost,
      ),
    ];

    final data = MilestoneTrajectoryData(
      startDate: DateTime(2026, 11, 1),
      targetDate: DateTime(2026, 12, 1),
      elapsedFraction: 0.5,
      series: [
        MilestoneMetricSeries(
          metric: metrics.first,
          startValue: 80,
          targetValue: 74,
          rawPoints: [
            MilestonePoint(
                time: DateTime(2026, 11, 2), xFraction: 0.03, value: 79.5),
            MilestonePoint(
                time: DateTime(2026, 11, 15), xFraction: 0.48, value: 77.0),
          ],
          smoothedPoints: [
            MilestonePoint(
                time: DateTime(2026, 11, 2), xFraction: 0.03, value: 79.5),
            MilestonePoint(
                time: DateTime(2026, 11, 15), xFraction: 0.48, value: 77.0),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MilestoneTrajectoryChart(
            data: data,
            smoothing: MilestoneSmoothing.weekly,
            accentColor: Colors.blue,
          ),
        ),
      ),
    );

    expect(find.text('Nov 1'), findsOneWidget);
    expect(find.text('Dec 1'), findsOneWidget);
  });
}
