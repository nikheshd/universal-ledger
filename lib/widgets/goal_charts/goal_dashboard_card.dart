import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/goals/goals_state.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../database/database.dart';
import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../services/goal_dashboard_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/goal_dashboard_calculator.dart';
import '../../utils/goal_period_calculator.dart';
import '../bootup_animations.dart';
import '../info_tooltip_icon.dart';
import 'goal_chart_shared.dart';
import 'historic_series_chart.dart';
import 'milestone_trajectory_chart.dart';
import 'pacing_burnup_chart.dart';

/// Unified chart card rendering any non-compact [GoalDashboardConfig]
/// (`pacingBurnUp`, `historicSeries`, `milestoneTrajectory`).
class GoalDashboardChartCard extends StatefulWidget {
  final Goal goal;
  final Template template;
  final GoalsState goalsState;
  final List<Log> logs;
  final GoalDashboardConfig config;
  final bool isPinned;
  final VoidCallback? onTogglePin;
  final VoidCallback? onDelete;
  final VoidCallback? onOpenGoalDetail;
  final VoidCallback? onTap;
  final DateTime? nowOverride;
  final double? animationProgress;
  final int bootupEpoch;
  final BootupAnimationCoordinator? bootupCoordinator;
  final ScrollController? scrollController;
  final bool bootupAnimationsEnabled;
  final bool bootupDataReady;
  final double chartHeight;

  const GoalDashboardChartCard({
    super.key,
    required this.goal,
    required this.template,
    required this.goalsState,
    required this.logs,
    required this.config,
    this.isPinned = false,
    this.onTogglePin,
    this.onDelete,
    this.onOpenGoalDetail,
    this.onTap,
    this.nowOverride,
    this.animationProgress,
    this.bootupEpoch = 0,
    this.bootupCoordinator,
    this.scrollController,
    this.bootupAnimationsEnabled = true,
    this.bootupDataReady = true,
    this.chartHeight = 155,
  });

  @override
  State<GoalDashboardChartCard> createState() => _GoalDashboardChartCardState();
}

class _GoalDashboardChartCardState extends State<GoalDashboardChartCard> {
  late final GoalChartInteractionController _interactionController;

  @override
  void initState() {
    super.initState();
    _interactionController = GoalChartInteractionController()
      ..addListener(_onInteractionChanged);
    widget.scrollController?.addListener(_onScrollClearPin);
  }

  @override
  void didUpdateWidget(covariant GoalDashboardChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onScrollClearPin);
      widget.scrollController?.addListener(_onScrollClearPin);
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScrollClearPin);
    _interactionController
      ..removeListener(_onInteractionChanged)
      ..dispose();
    super.dispose();
  }

  void _onScrollClearPin() {
    if (_interactionController.hasPin) {
      _interactionController.clearPin();
    }
  }

  void _onInteractionChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final catColor = widget.template.colorSeed != null
        ? Color(widget.template.colorSeed!)
        : cs.primary;

    PreferencesState? prefs;
    try {
      prefs = context.watch<PreferencesBloc>().state;
    } catch (_) {}

    final allMetrics = GoalMetricDefinition.parseList(
      widget.goal.metricsJson,
      fallbackTitle: widget.goal.title,
      fallbackFormula: widget.goal.formula,
      fallbackUnit: widget.goal.unitLabel,
      fallbackCondition: widget.goal.targetCondition,
    )
        .map(
          (m) => DashboardMetricInfo(
            metricId: m.id,
            name: m.name,
            formula: m.formula,
            condition: m.targetCondition,
            displayFormat: m.displayFormat,
          ),
        )
        .toList();

    final sectionId = '${widget.goal.id}_dash_${widget.config.id}';

    PacingBurnUpData? pacingData;
    HistoricSeriesData? historicData;
    MilestoneTrajectoryData? milestoneData;

    switch (widget.config.variant) {
      case GoalDashboardVariant.pacingBurnUp:
        pacingData = GoalDashboardCalculator.computePacingBurnUp(
          goal: widget.goal,
          template: widget.template,
          allLogs: widget.logs,
          activeVersion: widget.goalsState.getActiveVersion(widget.goal.id),
          config: widget.config,
          prefs: prefs,
          nowOverride: widget.nowOverride,
        );
      case GoalDashboardVariant.historicSeries:
        historicData = GoalDashboardCalculator.computeHistoricSeries(
          goal: widget.goal,
          template: widget.template,
          allLogs: widget.logs,
          versions: widget.goalsState.getVersions(widget.goal.id),
          fallbackActiveVersion:
              widget.goalsState.getActiveVersion(widget.goal.id),
          config: widget.config,
          prefs: prefs,
          nowOverride: widget.nowOverride,
        );
      case GoalDashboardVariant.milestoneTrajectory:
        milestoneData = GoalDashboardCalculator.computeMilestoneTrajectory(
          goal: widget.goal,
          template: widget.template,
          allLogs: widget.logs,
          activeVersion: widget.goalsState.getActiveVersion(widget.goal.id),
          config: widget.config,
          nowOverride: widget.nowOverride,
        );
      case GoalDashboardVariant.currentProgress:
      case GoalDashboardVariant.ultraCompact:
        break;
    }

    final isPacingExceeded = _isPacingExceeded(pacingData);
    final borderAccent = isPacingExceeded ? cs.error : catColor;
    final tintedBg = Color.alphaBlend(
      borderAccent.withValues(alpha: 0.06),
      cs.surface,
    );

    return GoalDashboardPinOverlay(
      isPinned: widget.isPinned,
      onTogglePin: widget.onTogglePin != null
          ? () {
              AppHaptics.selection();
              widget.onTogglePin!();
            }
          : null,
      accentColor: catColor,
      child: TapRegion(
        onTapOutside: (_) => _interactionController.clearPin(),
      child: Container(
        key: Key('goal_dashboard_card_${widget.goal.id}_${widget.config.id}'),
        decoration: BoxDecoration(
          color: tintedBg,
          borderRadius: BorderRadius.circular(styles.radiusMedium),
          border: Border.all(
            color: borderAccent.withValues(alpha: 0.40),
            width: 1.2,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(styles.radiusMedium),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Row 1: Category, Frequency | days left + action icons
                  _buildRow1(
                    context,
                    catColor: catColor,
                    pacingData: pacingData,
                    milestoneData: milestoneData,
                  ),
                  const SizedBox(height: 6),
                  // Row 2: Goal title | Metric selector (when >1 metric)
                  _buildRow2(
                    context,
                    catColor: catColor,
                    allMetrics: allMetrics,
                  ),
                  const SizedBox(height: 2),
                  // Chart with metric KPI row overlaid cleanly at the top
                  Stack(
                    children: [
                      _buildAnimatedChart(
                        context,
                        sectionId: sectionId,
                        catColor: catColor,
                        prefs: prefs,
                        pacingData: pacingData,
                        historicData: historicData,
                        milestoneData: milestoneData,
                      ),
                      Positioned(
                        top: 0,
                        left: 2,
                        right: 2,
                        child: IgnorePointer(
                          child: _buildRow3(
                            context,
                            catColor: catColor,
                            allMetrics: allMetrics,
                            pacingData: pacingData,
                            historicData: historicData,
                            milestoneData: milestoneData,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }

  bool _isPacingExceeded(PacingBurnUpData? pacingData) {
    if (pacingData == null || pacingData.series.isEmpty) return false;
    final s = pacingData.series.first;
    if (s.metric.condition != GoalCondition.atMost || s.targetValue == null) {
      return false;
    }
    return s.currentValue > s.targetValue!;
  }

  Widget _buildRow1(
    BuildContext context, {
    required Color catColor,
    required PacingBurnUpData? pacingData,
    required MilestoneTrajectoryData? milestoneData,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isMilestone =
        GoalType.fromString(widget.goal.goalType) == GoalType.milestone;
    final freq = GoalFrequency.fromString(widget.goal.frequency);
    final typeLabel = isMilestone ? 'Milestone' : (freq?.label ?? 'Recurring');

    String? daysLeftLabel;
    if (pacingData != null) {
      daysLeftLabel = GoalMetricDefinition.formatTimeLeft(
        goal: widget.goal,
        period: pacingData.period,
        nowOverride: widget.nowOverride,
      );
    } else if (milestoneData != null) {
      final daysLeft = milestoneData.targetDate
          .difference(widget.nowOverride ?? DateTime.now())
          .inDays;
      daysLeftLabel =
          daysLeft >= 0 ? '${daysLeft}d left' : '${daysLeft.abs()}d overdue';
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: catColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: catColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.template.icon != null &&
                  widget.template.icon!.isNotEmpty) ...[
                Text(widget.template.icon!, style: const TextStyle(fontSize: 11)),
                const SizedBox(width: 4),
              ],
              Text(
                widget.template.name,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: catColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            typeLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
          ),
        ),
        const Spacer(),
        if (daysLeftLabel != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              daysLeftLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        if (widget.onDelete != null && !widget.config.isDefaultCurrent)
          _compactIconButton(
            tooltip: 'Remove dashboard',
            icon: Icons.delete_outline_rounded,
            color: cs.error,
            onTap: () {
              AppHaptics.tap();
              widget.onDelete!();
            },
          ),
      ],
    );
  }

  Widget _buildRow2(
    BuildContext context, {
    required Color catColor,
    required List<DashboardMetricInfo> allMetrics,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final titleText = widget.goal.title;

    return Row(
      children: [
        Flexible(
          child: InkWell(
            onTap: widget.onOpenGoalDetail,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: Text(
                titleText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: cs.onSurface,
                ),
              ),
            ),
          ),
        ),
        const Spacer(),
        if (allMetrics.length > 1) ...[
          const SizedBox(width: 8),
          GoalChartMetricSelector(
            allMetrics: allMetrics,
            selectedMetricId: widget.config.selectedMetricId,
            onSelectMetric: (id) => _updateMetricFilter(id),
            accentColor: catColor,
          ),
        ],
      ],
    );
  }

  Widget _buildRow3(
    BuildContext context, {
    required Color catColor,
    required List<DashboardMetricInfo> allMetrics,
    required PacingBurnUpData? pacingData,
    required HistoricSeriesData? historicData,
    required MilestoneTrajectoryData? milestoneData,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final unit = widget.goal.unitLabel?.trim();
    final unitSuffix = (unit != null && unit.isNotEmpty) ? ' $unit' : '';

    String metricName = allMetrics.isNotEmpty ? allMetrics.first.name : '';
    String currentPartStr = '';
    String targetPartStr = '';
    String percentDeltaStr = '';
    Color statusColor = catColor;

    if (pacingData != null && pacingData.series.isNotEmpty) {
      final s = pacingData.series.first;
      metricName = s.metric.name;
      currentPartStr =
          '${GoalMetricDefinition.formatNumber(s.currentValue)}$unitSuffix';
      targetPartStr = s.targetValue != null
          ? ' / ${GoalMetricDefinition.formatNumber(s.targetValue)}$unitSuffix'
          : '';

      final pct = (s.targetValue != null && s.targetValue! > 0)
          ? ((s.currentValue / s.targetValue!) * 100).round()
          : 0;
      final delta = GoalMetricDefinition.computeDelta(
        evaluatedValue: s.currentValue,
        targetValue: s.targetValue,
        condition: s.metric.condition,
      );
      percentDeltaStr = delta.isNotEmpty ? '$pct% · $delta' : '$pct%';

      final isOver = s.metric.condition == GoalCondition.atMost &&
          s.targetValue != null &&
          s.currentValue > s.targetValue!;
      final isMet = s.metric.condition == GoalCondition.atLeast
          ? (s.targetValue != null && s.currentValue >= s.targetValue!)
          : !isOver;
      statusColor = isOver
          ? cs.error
          : (isMet ? cs.primary : catColor);
    } else if (milestoneData != null && milestoneData.series.isNotEmpty) {
      final s = milestoneData.series.first;
      metricName = s.metric.name;
      final latest =
          s.rawPoints.isNotEmpty ? s.rawPoints.last.value : s.startValue;
      currentPartStr = '${GoalMetricDefinition.formatNumber(latest)}$unitSuffix';
      targetPartStr = s.targetValue != null
          ? ' / ${GoalMetricDefinition.formatNumber(s.targetValue)}$unitSuffix'
          : '';

      final span = ((s.targetValue ?? 0) - (s.startValue ?? 0)).abs();
      final done = ((latest ?? 0) - (s.startValue ?? 0)).abs();
      final pct = span > 1e-6 ? ((done / span) * 100).round().clamp(0, 999) : 0;
      final delta = GoalMetricDefinition.computeDelta(
        evaluatedValue: latest,
        targetValue: s.targetValue,
        condition: s.metric.condition,
      );
      percentDeltaStr = delta.isNotEmpty ? '$pct% · $delta' : '$pct%';
      statusColor = catColor;
    } else if (historicData != null &&
        historicData.buckets.isNotEmpty &&
        historicData.metrics.isNotEmpty) {
      final m = historicData.metrics.first;
      metricName = m.name;
      double sum = 0;
      int count = 0;
      for (final b in historicData.buckets) {
        final v = b.metricValues[m.metricId];
        if (v != null) {
          sum += v;
          count++;
        }
      }
      final avg = count > 0 ? sum / count : 0.0;
      final avgStr = GoalMetricDefinition.formatNumber(avg);
      final latestVal = historicData.buckets.last.metricValues[m.metricId];
      final latestTgt = historicData.buckets.last.metricTargets[m.metricId];
      currentPartStr = latestVal != null
          ? '${GoalMetricDefinition.formatNumber(latestVal)}$unitSuffix'
          : '—';
      targetPartStr = latestTgt != null
          ? ' / ${GoalMetricDefinition.formatNumber(latestTgt)}$unitSuffix'
          : '';
      percentDeltaStr = 'Avg $avgStr$unitSuffix';
      statusColor = catColor;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (metricName.trim().isNotEmpty) ...[
          Flexible(
            child: Text(
              metricName,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
        ],
        if (currentPartStr.isNotEmpty)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: currentPartStr,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                    fontSize: 20,
                    letterSpacing: -0.4,
                  ),
                ),
                if (targetPartStr.isNotEmpty)
                  TextSpan(
                    text: targetPartStr,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: cs.onSurfaceVariant,
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        if (percentDeltaStr.isNotEmpty) ...[
          const SizedBox(width: 6),
          Text(
            percentDeltaStr,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: statusColor,
            ),
          ),
        ],
      ],
    );
  }

  Widget _compactIconButton({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }

  Widget _buildAnimatedChart(
    BuildContext context, {
    required String sectionId,
    required Color catColor,
    required PreferencesState? prefs,
    required PacingBurnUpData? pacingData,
    required HistoricSeriesData? historicData,
    required MilestoneTrajectoryData? milestoneData,
  }) {
    final effectiveFreq = GoalDashboardCalculator.resolveEffectiveFrequency(
      widget.goal,
      widget.config.aggregation,
    );
    final bounds = GoalPeriodCalculator.resolveBoundaries(
      widget.goal,
      prefs: prefs,
    );

    Widget buildForProgress(BuildContext ctx, double progress) {
      switch (widget.config.variant) {
        case GoalDashboardVariant.pacingBurnUp:
          return PacingBurnUpChart(
            data: pacingData!,
            frequency: effectiveFreq,
            firstDayOfWeek: bounds.firstDayOfWeek,
            accentColor: catColor,
            animationProgress: progress,
            height: widget.chartHeight,
            interactionController: _interactionController,
          );

        case GoalDashboardVariant.historicSeries:
          return HistoricSeriesChart(
            data: historicData!,
            frequency: effectiveFreq,
            chartStyle: widget.config.chartStyle,
            accentColor: catColor,
            animationProgress: progress,
            height: widget.chartHeight,
            interactionController: _interactionController,
          );

        case GoalDashboardVariant.milestoneTrajectory:
          return MilestoneTrajectoryChart(
            data: milestoneData!,
            smoothing: widget.config.smoothing,
            accentColor: catColor,
            animationProgress: progress,
            height: widget.chartHeight,
            interactionController: _interactionController,
          );

        case GoalDashboardVariant.currentProgress:
        case GoalDashboardVariant.ultraCompact:
          return const SizedBox.shrink();
      }
    }

    if (widget.animationProgress != null) {
      return Builder(
        builder: (ctx) => buildForProgress(ctx, widget.animationProgress!),
      );
    }

    return BootupAnimatedCard(
      sectionId: sectionId,
      bootupEpoch: widget.bootupEpoch,
      coordinator: widget.bootupCoordinator,
      scrollController: widget.scrollController,
      enabled: widget.bootupAnimationsEnabled,
      dataReady: widget.bootupDataReady,
      builder: buildForProgress,
    );
  }

  void _updateMetricFilter(String? metricId) {
    AppHaptics.selection();
    GoalDashboardService.updateDashboard(
      widget.goal,
      metricId == null
          ? widget.config.copyWith(clearSelectedMetricId: true)
          : widget.config.copyWith(selectedMetricId: metricId),
    );
  }
}

/// Opens a modal bottom sheet to customize a [GoalDashboardConfig]'s display settings.
Future<void> showGoalDashboardSettingsSheet({
  required BuildContext context,
  required Goal goal,
  required GoalDashboardConfig config,
  required Color accentColor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetCtx) => _GoalDashboardSettingsSheet(
      goal: goal,
      initialConfig: config,
      accentColor: accentColor,
    ),
  );
}

class _GoalDashboardSettingsSheet extends StatefulWidget {
  final Goal goal;
  final GoalDashboardConfig initialConfig;
  final Color accentColor;

  const _GoalDashboardSettingsSheet({
    required this.goal,
    required this.initialConfig,
    required this.accentColor,
  });

  @override
  State<_GoalDashboardSettingsSheet> createState() =>
      _GoalDashboardSettingsSheetState();
}

class _GoalDashboardSettingsSheetState
    extends State<_GoalDashboardSettingsSheet> {
  late GoalDashboardConfig _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialConfig;
  }

  Future<void> _saveAndClose() async {
    await GoalDashboardService.updateDashboard(widget.goal, _draft);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        styles.spacingMedium,
        styles.spacingMedium,
        styles.spacingMedium,
        styles.spacingMedium + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${_draft.variant.label} Settings',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_draft.variant == GoalDashboardVariant.historicSeries) ...[
              SizedBox(height: styles.spacingMedium),
              Text('Chart Style', style: theme.textTheme.labelLarge),
              SizedBox(height: styles.spacingSmall),
              SegmentedButton<HistoricChartStyle>(
                segments: HistoricChartStyle.values
                    .map(
                      (s) => ButtonSegment(value: s, label: Text(s.label)),
                    )
                    .toList(),
                selected: {_draft.chartStyle},
                onSelectionChanged: (sel) {
                  setState(() => _draft = _draft.copyWith(chartStyle: sel.first));
                },
              ),
              SizedBox(height: styles.spacingMedium),
              Row(
                children: [
                  Text('Average by', style: theme.textTheme.labelLarge),
                  const SizedBox(width: 6),
                  const InfoTooltipIcon(
                    message:
                        'Per Day divides totals by days in the period; Per Log divides by the number of logs.',
                  ),
                ],
              ),
              SizedBox(height: styles.spacingSmall),
              SegmentedButton<AverageMode>(
                segments: AverageMode.values
                    .map((m) => ButtonSegment(value: m, label: Text(m.label)))
                    .toList(),
                selected: {_draft.averageMode},
                onSelectionChanged: (sel) {
                  setState(
                    () => _draft = _draft.copyWith(averageMode: sel.first),
                  );
                },
              ),
              SizedBox(height: styles.spacingMedium),
              Text('Aggregation', style: theme.textTheme.labelLarge),
              SizedBox(height: styles.spacingSmall),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: DashboardAggregation.values.map((agg) {
                  final selected = _draft.aggregation == agg;
                  return ChoiceChip(
                    label: Text(agg.label),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _draft = _draft.copyWith(aggregation: agg));
                    },
                  );
                }).toList(),
              ),
              SizedBox(height: styles.spacingMedium),
              Text('Periods Shown', style: theme.textTheme.labelLarge),
              SizedBox(height: styles.spacingSmall),
              Wrap(
                spacing: 8,
                children: [7, 14, 30].map((cnt) {
                  final selected = _draft.lookbackPeriods == cnt;
                  return ChoiceChip(
                    label: Text('$cnt'),
                    selected: selected,
                    onSelected: (_) {
                      setState(
                        () => _draft = _draft.copyWith(lookbackPeriods: cnt),
                      );
                    },
                  );
                }).toList(),
              ),
            ],
            if (_draft.variant == GoalDashboardVariant.milestoneTrajectory) ...[
              SizedBox(height: styles.spacingMedium),
              Text('Trend Smoothing', style: theme.textTheme.labelLarge),
              SizedBox(height: styles.spacingSmall),
              SegmentedButton<MilestoneSmoothing>(
                segments: MilestoneSmoothing.values
                    .map((s) => ButtonSegment(value: s, label: Text(s.label)))
                    .toList(),
                selected: {_draft.smoothing},
                onSelectionChanged: (sel) {
                  setState(() => _draft = _draft.copyWith(smoothing: sel.first));
                },
              ),
            ],
            SizedBox(height: styles.spacingLarge),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.accentColor,
                foregroundColor: cs.onPrimary,
              ),
              onPressed: _saveAndClose,
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
