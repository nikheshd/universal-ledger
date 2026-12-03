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
import '../bootup_animations.dart';
import '../info_tooltip_icon.dart';
import 'historic_series_chart.dart';
import 'milestone_trajectory_chart.dart';
import 'pacing_burnup_chart.dart';

/// Unified chart card rendering any non-compact [GoalDashboardConfig]
/// (`pacingBurnUp`, `historicSeries`, `milestoneTrajectory`).
class GoalDashboardChartCard extends StatelessWidget {
  final Goal goal;
  final Template template;
  final GoalsState goalsState;
  final List<Log> logs;
  final GoalDashboardConfig config;
  final bool isPinned;
  final VoidCallback? onTogglePin;
  final VoidCallback? onDelete;
  final VoidCallback? onOpenGoalDetail;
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
    this.nowOverride,
    this.animationProgress,
    this.bootupEpoch = 0,
    this.bootupCoordinator,
    this.scrollController,
    this.bootupAnimationsEnabled = true,
    this.bootupDataReady = true,
    this.chartHeight = 165,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final catColor =
        template.colorSeed != null ? Color(template.colorSeed!) : cs.primary;

    PreferencesState? prefs;
    try {
      prefs = context.watch<PreferencesBloc>().state;
    } catch (_) {}

    final allMetrics = GoalMetricDefinition.parseList(
      goal.metricsJson,
      fallbackTitle: goal.title,
      fallbackFormula: goal.formula,
      fallbackUnit: goal.unitLabel,
      fallbackCondition: goal.targetCondition,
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

    final sectionId = '${goal.id}_dash_${config.id}';

    return Container(
      key: Key('goal_dashboard_card_${goal.id}_${config.id}'),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context, catColor),
            SizedBox(height: styles.spacingSmall),
            _buildAnimatedChart(
              context,
              sectionId: sectionId,
              catColor: catColor,
              allMetrics: allMetrics,
              prefs: prefs,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color catColor) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onOpenGoalDetail,
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: catColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${goal.title} · ${config.effectiveTitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onTogglePin != null)
          IconButton(
            tooltip: isPinned ? 'Unpin from Home' : 'Pin to Home',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              size: 18,
              color: isPinned ? catColor : cs.onSurfaceVariant,
            ),
            onPressed: () {
              AppHaptics.selection();
              onTogglePin!();
            },
          ),
        IconButton(
          tooltip: 'Dashboard settings',
          visualDensity: VisualDensity.compact,
          icon: Icon(
            Icons.tune_rounded,
            size: 18,
            color: cs.onSurfaceVariant,
          ),
          onPressed: () {
            AppHaptics.selection();
            showGoalDashboardSettingsSheet(
              context: context,
              goal: goal,
              config: config,
              accentColor: catColor,
            );
          },
        ),
        if (onDelete != null && !config.isDefaultCurrent)
          IconButton(
            tooltip: 'Remove dashboard',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: cs.error,
            ),
            onPressed: () {
              AppHaptics.tap();
              onDelete!();
            },
          ),
      ],
    );
  }

  Widget _buildAnimatedChart(
    BuildContext context, {
    required String sectionId,
    required Color catColor,
    required List<DashboardMetricInfo> allMetrics,
    required PreferencesState? prefs,
  }) {
    Widget buildForProgress(BuildContext ctx, double progress) {
      switch (config.variant) {
        case GoalDashboardVariant.pacingBurnUp:
          final data = GoalDashboardCalculator.computePacingBurnUp(
            goal: goal,
            template: template,
            allLogs: logs,
            activeVersion: goalsState.getActiveVersion(goal.id),
            config: config,
            prefs: prefs,
            nowOverride: nowOverride,
          );
          return PacingBurnUpChart(
            data: data,
            allMetrics: allMetrics,
            selectedMetricId: config.selectedMetricId,
            onSelectMetric: (id) => _updateMetricFilter(id),
            accentColor: catColor,
            animationProgress: progress,
            height: chartHeight,
          );

        case GoalDashboardVariant.historicSeries:
          final data = GoalDashboardCalculator.computeHistoricSeries(
            goal: goal,
            template: template,
            allLogs: logs,
            versions: goalsState.getVersions(goal.id),
            fallbackActiveVersion: goalsState.getActiveVersion(goal.id),
            config: config,
            prefs: prefs,
            nowOverride: nowOverride,
          );
          return HistoricSeriesChart(
            data: data,
            allMetrics: allMetrics,
            selectedMetricId: config.selectedMetricId,
            onSelectMetric: (id) => _updateMetricFilter(id),
            chartStyle: config.chartStyle,
            accentColor: catColor,
            animationProgress: progress,
            height: chartHeight,
          );

        case GoalDashboardVariant.milestoneTrajectory:
          final data = GoalDashboardCalculator.computeMilestoneTrajectory(
            goal: goal,
            template: template,
            allLogs: logs,
            activeVersion: goalsState.getActiveVersion(goal.id),
            config: config,
            nowOverride: nowOverride,
          );
          return MilestoneTrajectoryChart(
            data: data,
            allMetrics: allMetrics,
            selectedMetricId: config.selectedMetricId,
            onSelectMetric: (id) => _updateMetricFilter(id),
            smoothing: config.smoothing,
            accentColor: catColor,
            animationProgress: progress,
            height: chartHeight,
          );

        case GoalDashboardVariant.currentProgress:
          return const SizedBox.shrink();
      }
    }

    if (animationProgress != null) {
      return Builder(builder: (ctx) => buildForProgress(ctx, animationProgress!));
    }

    return BootupAnimatedCard(
      sectionId: sectionId,
      bootupEpoch: bootupEpoch,
      coordinator: bootupCoordinator,
      scrollController: scrollController,
      enabled: bootupAnimationsEnabled,
      dataReady: bootupDataReady,
      builder: buildForProgress,
    );
  }

  void _updateMetricFilter(String? metricId) {
    AppHaptics.selection();
    GoalDashboardService.updateDashboard(
      goal,
      metricId == null
          ? config.copyWith(clearSelectedMetricId: true)
          : config.copyWith(selectedMetricId: metricId),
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
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialConfig;
    _titleController = TextEditingController(text: _draft.title ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _saveAndClose() async {
    final trimmed = _titleController.text.trim();
    final updated = trimmed.isEmpty
        ? _draft.copyWith(clearTitle: true)
        : _draft.copyWith(title: trimmed);
    await GoalDashboardService.updateDashboard(widget.goal, updated);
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
            SizedBox(height: styles.spacingMedium),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Dashboard Label (optional)',
                border: OutlineInputBorder(),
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
                children: [6, 12, 24, 30].map((cnt) {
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
