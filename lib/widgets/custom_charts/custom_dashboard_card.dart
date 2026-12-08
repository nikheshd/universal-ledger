import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/preferences/preferences_bloc.dart';
import '../../database/database.dart';
import '../../models/custom_dashboard_models.dart';
import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../services/custom_dashboard_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/custom_dashboard_calculator.dart';
import '../../utils/goal_dashboard_calculator.dart';
import '../../utils/duration_utils.dart';
import '../bootup_animations.dart';
import '../goal_charts/goal_chart_shared.dart';
import '../goal_charts/historic_series_chart.dart';
import 'custom_dashboard_drill_down_sheet.dart';
import 'stacked_bar_chart.dart';
import 'tag_pie_chart.dart';
import 'upcoming_logs_card.dart';

/// Compact card widget rendering a [CustomDashboardConfig] in either its
/// primary view (Composition / Upcoming / Summary) or its History view.
class CustomDashboardCard extends StatefulWidget {
  final CustomDashboardConfig config;
  final Map<String, Template> templateMap;
  final List<Log> logs;
  final List<ScheduledLog> scheduledLogs;
  final bool showHistoryView;
  final bool isPinned;
  final bool isHalfWidth;
  final VoidCallback? onTogglePin;
  final VoidCallback? onTap;
  final ValueChanged<UpcomingLogItem>? onUpcomingItemTap;
  final DateTime? nowOverride;
  final double? animationProgress;
  final int bootupEpoch;
  final BootupAnimationCoordinator? bootupCoordinator;
  final ScrollController? scrollController;
  final bool bootupAnimationsEnabled;
  final bool bootupDataReady;

  const CustomDashboardCard({
    super.key,
    required this.config,
    required this.templateMap,
    required this.logs,
    required this.scheduledLogs,
    this.showHistoryView = false,
    this.isPinned = false,
    this.isHalfWidth = false,
    this.onTogglePin,
    this.onTap,
    this.onUpcomingItemTap,
    this.nowOverride,
    this.animationProgress,
    this.bootupEpoch = 0,
    this.bootupCoordinator,
    this.scrollController,
    this.bootupAnimationsEnabled = true,
    this.bootupDataReady = true,
  });

  @override
  State<CustomDashboardCard> createState() => _CustomDashboardCardState();
}

class _CustomDashboardCardState extends State<CustomDashboardCard> {
  int _tagPieOffset = 0;
  int _selectedMetricIdx = 0;
  Object? _inlineTitleCacheKey;
  bool? _cachedInlineTitle;
  Object? _memoKey;
  Object? _baseMemoKey;
  List<Log>? _cachedLogsRef;
  List<ScheduledLog>? _cachedScheduledLogsRef;
  List<Log>? _prefilteredTagPieLogs;
  Set<String>? _prefilteredTagNames;
  final Map<int, TagPieData> _tagPieCache = {};
  CompositionHistoryData? _cachedCompositionHistory;
  HistoricSeriesData? _cachedUpcomingHistory;
  HistoricSeriesData? _cachedSummaryHistory;
  TagPieData? _cachedTagPie;
  UpcomingLogsData? _cachedUpcomingLogs;
  dynamic _cachedSummaryData;

  @override
  void didUpdateWidget(covariant CustomDashboardCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.id != widget.config.id ||
        oldWidget.config.frequency != widget.config.frequency) {
      _tagPieOffset = 0;
    }
    if (_selectedMetricIdx >= widget.config.effectiveMetrics.length) {
      _selectedMetricIdx = 0;
    }
  }

  GoalFrequency _effectiveRollupFrequency() {
    final nativeFreq = widget.config.frequency ?? GoalFrequency.monthly;
    return switch (widget.config.aggregation) {
      DashboardAggregation.auto => nativeFreq,
      DashboardAggregation.daily => GoalFrequency.daily,
      DashboardAggregation.weekly => GoalFrequency.weekly,
      DashboardAggregation.monthly => GoalFrequency.monthly,
      DashboardAggregation.yearly => GoalFrequency.yearly,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final ids = widget.config.effectiveTemplateIds;
    final template = ids.length == 1 ? widget.templateMap[ids.first] : null;
    final accentColor = template?.colorSeed != null
        ? Color(template!.colorSeed!)
        : cs.primary;

    PreferencesState? prefs;
    try {
      prefs = context.watch<PreferencesBloc>().state;
    } catch (_) {}

    final sectionId =
        'custom_${widget.config.id}_${widget.showHistoryView ? 'hist' : 'main'}';
    final metrics = widget.config.effectiveMetrics;
    final showMetricDropdown = !widget.isHalfWidth &&
        metrics.length > 1 &&
        widget.config.variant != CustomDashboardVariant.summary;

    return GoalDashboardPinOverlay(
      isPinned: widget.isPinned,
      onTogglePin: widget.onTogglePin,
      accentColor: accentColor,
      child: Container(
        key: Key('custom_dashboard_card_${widget.config.id}'),
        width: double.infinity,
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(styles.radiusMedium),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(styles.radiusMedium),
            onTap: widget.onTap ??
                () => CustomDashboardDrillDownSheet.show(
                      context,
                      config: widget.config,
                      templateMap: widget.templateMap,
                      showHistoryView: widget.showHistoryView,
                      initialTagPieOffset: _tagPieOffset,
                      nowOverride: widget.nowOverride,
                    ),
            child: Padding(
              padding: EdgeInsets.all(widget.isHalfWidth ? 10.0 : 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final inlineKey = (
                        widget.config.title,
                        widget.config.frequency,
                        widget.isHalfWidth,
                        template?.id,
                        template?.name,
                        constraints.maxWidth,
                        showMetricDropdown,
                        metrics.length,
                        theme.textTheme.titleSmall?.fontSize,
                      );
                      final inlineTitle = _inlineTitleCacheKey == inlineKey
                          ? _cachedInlineTitle!
                          : (_cachedInlineTitle = _shouldInlineTitle(
                              context,
                              theme: theme,
                              template: template,
                              maxWidth: constraints.maxWidth,
                              showMetricDropdown: showMetricDropdown,
                              metrics: metrics,
                            ));
                      _inlineTitleCacheKey = inlineKey;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildHeaderRow(
                            context,
                            theme,
                            cs,
                            styles,
                            template,
                            accentColor,
                            inlineTitle: inlineTitle,
                            showMetricDropdown: showMetricDropdown,
                            metrics: metrics,
                          ),
                          if (!inlineTitle) ...[
                            const SizedBox(height: 6),
                            Text(
                              widget.config.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: cs.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  _buildAnimatedBody(
                    context,
                    sectionId: sectionId,
                    accentColor: accentColor,
                    prefs: prefs,
                    theme: theme,
                    cs: cs,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricDropdown(
    BuildContext context,
    List<GoalMetricDefinition> metrics,
    Color accentColor,
    ColorScheme cs,
    ThemeData theme,
  ) {
    final safeIdx = _selectedMetricIdx.clamp(0, metrics.length - 1);
    final active = metrics[safeIdx];
    final label = active.name.trim().isNotEmpty
        ? active.name.trim()
        : 'Metric ${safeIdx + 1}';

    return PopupMenuButton<int>(
      tooltip: 'Select metric',
      initialValue: safeIdx,
      onSelected: (idx) {
        AppHaptics.selection();
        setState(() => _selectedMetricIdx = idx);
      },
      itemBuilder: (_) => [
        for (int i = 0; i < metrics.length; i++)
          PopupMenuItem<int>(
            value: i,
            child: Text(
              metrics[i].name.trim().isNotEmpty
                  ? metrics[i].name.trim()
                  : 'Metric ${i + 1}',
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accentColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w700,
                fontSize: 10.5,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 16,
              color: accentColor,
            ),
          ],
        ),
      ),
    );
  }

  bool _shouldInlineTitle(
    BuildContext context, {
    required ThemeData theme,
    required Template? template,
    required double maxWidth,
    required bool showMetricDropdown,
    required List<GoalMetricDefinition> metrics,
  }) {
    final ids = widget.config.effectiveTemplateIds;
    final catLabel = template?.name ??
        (ids.length > 1 ? '${ids.length} Categories' : 'Multi-Category');
    final catStyle = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.bold,
      fontSize: 10.5,
    );
    final freqLabel = widget.config.frequency?.label ?? 'All Time';
    final freqStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );
    double occupied =
        measureDashboardTextWidth(catLabel, catStyle) +
            (widget.isHalfWidth ? 14 : 18) +
            (template?.icon != null ? 16 : 0);
    if (!widget.isHalfWidth) {
      occupied += 6 + measureDashboardTextWidth(freqLabel, freqStyle) + 14;
    }
    if (showMetricDropdown) {
      final safeIdx = _selectedMetricIdx.clamp(0, metrics.length - 1);
      final mLabel = metrics[safeIdx].name.trim().isNotEmpty
          ? metrics[safeIdx].name.trim()
          : 'Metric ${safeIdx + 1}';
      occupied += 6 + measureDashboardTextWidth(mLabel, freqStyle) + 36;
    }
    final showAgg = widget.showHistoryView &&
        widget.config.variant != CustomDashboardVariant.upcoming &&
        !widget.isHalfWidth;
    if (showAgg) occupied += 72;

    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
    );
    return canInlineDashboardTitle(
      title: widget.config.title,
      titleStyle: titleStyle,
      maxWidth: maxWidth,
      occupiedWidth: occupied,
    );
  }

  Widget _buildHeaderRow(
    BuildContext context,
    ThemeData theme,
    ColorScheme cs,
    AppStyles styles,
    Template? template,
    Color accentColor, {
    required bool inlineTitle,
    required bool showMetricDropdown,
    required List<GoalMetricDefinition> metrics,
  }) {
    final ids = widget.config.effectiveTemplateIds;
    final String catLabel;
    if (template != null) {
      catLabel = template.name;
    } else if (ids.length > 1) {
      final names = [
        for (final id in ids)
          if (widget.templateMap[id] != null) widget.templateMap[id]!.name,
      ];
      catLabel = names.length <= 2 && names.isNotEmpty
          ? names.join(' + ')
          : '${ids.length} Categories';
    } else {
      catLabel = 'Multi-Category';
    }
    final catIcon = template?.icon;
    final freqLabel = widget.config.frequency?.label ?? 'All Time';
    final showAggregationToggle = widget.showHistoryView &&
        widget.config.variant != CustomDashboardVariant.upcoming &&
        !widget.isHalfWidth;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (inlineTitle) ...[
                Flexible(
                  child: Text(
                    widget.config.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isHalfWidth ? 6 : 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (catIcon != null && catIcon.isNotEmpty) ...[
                        Text(catIcon, style: const TextStyle(fontSize: 11)),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          catLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 10.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!widget.isHalfWidth) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                  ),
                  child: Text(
                    freqLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showMetricDropdown) ...[
          const SizedBox(width: 6),
          _buildMetricDropdown(
            context,
            metrics,
            accentColor,
            cs,
            theme,
          ),
        ],
        if (showAggregationToggle) ...[
          const SizedBox(width: 6),
          _buildAggregationPill(context, accentColor, cs, theme),
        ],
      ],
    );
  }

  Widget _buildAggregationPill(
    BuildContext context,
    Color accentColor,
    ColorScheme cs,
    ThemeData theme,
  ) {
    final nativeFreq = widget.config.frequency ?? GoalFrequency.monthly;
    final options = <({DashboardAggregation agg, String label})>[
      if (nativeFreq == GoalFrequency.daily)
        (agg: DashboardAggregation.auto, label: 'D'),
      if (nativeFreq == GoalFrequency.daily ||
          nativeFreq == GoalFrequency.weekly)
        (
          agg: nativeFreq == GoalFrequency.weekly
              ? DashboardAggregation.auto
              : DashboardAggregation.weekly,
          label: 'W',
        ),
      if (nativeFreq != GoalFrequency.yearly)
        (
          agg: nativeFreq == GoalFrequency.monthly
              ? DashboardAggregation.auto
              : DashboardAggregation.monthly,
          label: 'M',
        ),
    ];
    if (options.length <= 1) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final opt in options)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                AppHaptics.selection();
                CustomDashboardService.updateDashboard(
                  widget.config.copyWith(aggregation: opt.agg),
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: widget.config.aggregation == opt.agg
                      ? accentColor.withValues(alpha: 0.2)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  opt.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: widget.config.aggregation == opt.agg
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: widget.config.aggregation == opt.agg
                        ? accentColor
                        : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBody(
    BuildContext context, {
    required String sectionId,
    required Color accentColor,
    required PreferencesState? prefs,
    required ThemeData theme,
    required ColorScheme cs,
  }) {
    final metrics = widget.config.effectiveMetrics;
    final activeMetric = metrics[_selectedMetricIdx.clamp(0, metrics.length - 1)];
    final singleMetricConfig = widget.config.copyWith(
      formula: activeMetric.formula,
      metrics: [activeMetric],
    );

    final now = widget.nowOverride ?? DateTime.now();
    final nowBucket = widget.nowOverride ??
        DateTime(now.year, now.month, now.day, now.hour, now.minute);
    final logsChanged = !identical(widget.logs, _cachedLogsRef);
    final scheduledChanged =
        !identical(widget.scheduledLogs, _cachedScheduledLogsRef);
    final nextBaseMemoKey = (
      widget.config,
      widget.showHistoryView,
      _selectedMetricIdx,
      widget.templateMap.length,
      widget.logs.length,
      widget.logs.isEmpty ? null : widget.logs.last.updatedAt,
      widget.scheduledLogs.length,
      prefs?.startOfDayTime,
      prefs?.firstDayOfWeek,
      prefs?.startOfMonthDay,
      prefs?.startOfYearMonth,
      nowBucket,
    );
    final nextMemoKey = (nextBaseMemoKey, _tagPieOffset);

    if (_baseMemoKey != nextBaseMemoKey || logsChanged || scheduledChanged) {
      _baseMemoKey = nextBaseMemoKey;
      _prefilteredTagPieLogs = null;
      _prefilteredTagNames = null;
      _tagPieCache.clear();
    }

    if (_memoKey != nextMemoKey || logsChanged || scheduledChanged) {
      _memoKey = nextMemoKey;
      _cachedLogsRef = widget.logs;
      _cachedScheduledLogsRef = widget.scheduledLogs;
      _cachedCompositionHistory = null;
      _cachedUpcomingHistory = null;
      _cachedSummaryHistory = null;
      _cachedTagPie = null;
      _cachedUpcomingLogs = null;
      _cachedSummaryData = null;

      if (widget.showHistoryView) {
        switch (widget.config.variant) {
          case CustomDashboardVariant.composition:
            _cachedCompositionHistory =
                CustomDashboardCalculator.computeCompositionHistory(
              config: singleMetricConfig,
              templateMap: widget.templateMap,
              allLogs: widget.logs,
              prefs: prefs,
              nowOverride: widget.nowOverride,
            );
          case CustomDashboardVariant.upcoming:
            _cachedUpcomingHistory =
                CustomDashboardCalculator.computeUpcomingFutureSeries(
              config: singleMetricConfig,
              templateMap: widget.templateMap,
              scheduledLogs: widget.scheduledLogs,
              prefs: prefs,
              nowOverride: widget.nowOverride,
            );
          case CustomDashboardVariant.summary:
            _cachedSummaryHistory =
                CustomDashboardCalculator.computeSummaryHistory(
              config: widget.config,
              templateMap: widget.templateMap,
              allLogs: widget.logs,
              prefs: prefs,
              nowOverride: widget.nowOverride,
            );
        }
      } else {
        switch (widget.config.variant) {
          case CustomDashboardVariant.composition:
            _prefilteredTagPieLogs ??=
                CustomDashboardCalculator.getContributingLogs(
              config: singleMetricConfig,
              allLogs: widget.logs,
            );
            _prefilteredTagNames ??= {
              for (final log in _prefilteredTagPieLogs!)
                ...CustomDashboardCalculator.extractNonSystemTags(log),
            };
            _cachedTagPie = _tagPieCache[_tagPieOffset] ??=
                CustomDashboardCalculator.computeTagPie(
              config: singleMetricConfig,
              templateMap: widget.templateMap,
              allLogs: _prefilteredTagPieLogs!,
              periodOffset: _tagPieOffset,
              prefs: prefs,
              nowOverride: widget.nowOverride,
              alreadyFilteredByConfig: true,
            );
          case CustomDashboardVariant.upcoming:
            _cachedUpcomingLogs = CustomDashboardCalculator.computeUpcomingLogs(
              config: singleMetricConfig,
              templateMap: widget.templateMap,
              scheduledLogs: widget.scheduledLogs,
              prefs: prefs,
              nowOverride: widget.nowOverride,
            );
          case CustomDashboardVariant.summary:
            _cachedSummaryData = CustomDashboardCalculator.computeSummaryValues(
              config: widget.config,
              templateMap: widget.templateMap,
              allLogs: widget.logs,
              prefs: prefs,
              nowOverride: widget.nowOverride,
            );
        }
      }
    }

    Widget buildBody(BuildContext ctx, double animProgress) {
      if (widget.showHistoryView) {
        switch (widget.config.variant) {
          case CustomDashboardVariant.composition:
            return StackedBarChart(
              data: _cachedCompositionHistory!,
              frequency: _effectiveRollupFrequency(),
              animationProgress: animProgress,
              height: 135,
            );

          case CustomDashboardVariant.upcoming:
            return HistoricSeriesChart(
              data: _cachedUpcomingHistory!,
              frequency: widget.config.frequency ?? GoalFrequency.monthly,
              chartStyle: HistoricChartStyle.bar,
              accentColor: accentColor,
              animationProgress: animProgress,
              height: 140,
            );

          case CustomDashboardVariant.summary:
            return HistoricSeriesChart(
              data: _cachedSummaryHistory!,
              frequency: _effectiveRollupFrequency(),
              chartStyle: HistoricChartStyle.bar,
              accentColor: accentColor,
              animationProgress: animProgress,
              height: 140,
            );
        }
      }

      switch (widget.config.variant) {
        case CustomDashboardVariant.composition:
          final data = _cachedTagPie!;
          final tagColors = _prefilteredTagNames != null
              ? buildCompositionTagColorMap(_prefilteredTagNames!, cs)
              : null;
          return TagPieChart(
            data: data,
            tagColors: tagColors,
            animationProgress: animProgress,
            onStepBack: () {
              AppHaptics.selection();
              setState(() => _tagPieOffset -= 1);
            },
            onStepForward: data.canGoForward
                ? () {
                    AppHaptics.selection();
                    setState(() => _tagPieOffset += 1);
                  }
                : null,
          );

        case CustomDashboardVariant.upcoming:
          return UpcomingLogsCardBody(
            data: _cachedUpcomingLogs!,
            accentColor: accentColor,
            isCountFormula:
                activeMetric.formula.trim().toUpperCase() == 'COUNT',
            isHalfWidth: widget.isHalfWidth,
            nowOverride: widget.nowOverride,
            onItemTap: widget.onUpcomingItemTap,
          );

        case CustomDashboardVariant.summary:
          final summary = _cachedSummaryData!;
          final countStr =
              '${summary.logCount} ${summary.logCount == 1 ? 'log' : 'logs'}';
          final metaText = widget.config.frequency == null
              ? countStr
              : '$countStr • ${summary.periodLabel}';
          final singleMetricInlineMeta =
              !widget.isHalfWidth && summary.values.length == 1;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < summary.values.length; i++) ...[
                if (i > 0) const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: singleMetricInlineMeta
                      ? CrossAxisAlignment.baseline
                      : CrossAxisAlignment.center,
                  textBaseline:
                      singleMetricInlineMeta ? TextBaseline.alphabetic : null,
                  children: [
                    if (summary.values[i].metric.name.trim().isNotEmpty) ...[
                      Flexible(
                        child: Text(
                          summary.values[i].metric.name,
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
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          GoalMetricDefinition.formatNumber(
                            summary.values[i].value,
                            isDuration: DurationUtils.isDurationFormula(
                              summary.values[i].metric.formula,
                              widget.config.effectiveTemplateIds.length == 1
                                  ? widget.templateMap[
                                      widget.config.effectiveTemplateIds.first]
                                  : null,
                            ),
                          ),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                            fontSize: widget.isHalfWidth ? 22 : 20,
                          ),
                        ),
                      ),
                    ),
                    if (singleMetricInlineMeta) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          metaText,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              if (!singleMetricInlineMeta) ...[
                const SizedBox(height: 2),
                Text(
                  metaText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          );
      }
    }

    if (widget.animationProgress != null) {
      return Builder(
        builder: (ctx) => buildBody(ctx, widget.animationProgress!),
      );
    }

    return BootupAnimatedCard(
      sectionId: sectionId,
      bootupEpoch: widget.bootupEpoch,
      coordinator: widget.bootupCoordinator,
      scrollController: widget.scrollController,
      enabled: widget.bootupAnimationsEnabled,
      dataReady: widget.bootupDataReady,
      builder: buildBody,
    );
  }
}

/// Horizontal-swiping wrapper for [CustomDashboardCard] allowing the user to
/// swipe right from Composition / Upcoming / Summary to view its History card.
class CustomDashboardSwitcher extends StatefulWidget {
  final CustomDashboardConfig config;
  final Map<String, Template> templateMap;
  final List<Log> logs;
  final List<ScheduledLog> scheduledLogs;
  final bool isPinned;
  final bool isHalfWidth;
  final VoidCallback? onTogglePin;
  final ValueChanged<UpcomingLogItem>? onUpcomingItemTap;
  final DateTime? nowOverride;
  final int bootupEpoch;
  final BootupAnimationCoordinator? bootupCoordinator;
  final ScrollController? scrollController;
  final bool bootupAnimationsEnabled;
  final bool bootupDataReady;

  const CustomDashboardSwitcher({
    super.key,
    required this.config,
    required this.templateMap,
    required this.logs,
    required this.scheduledLogs,
    this.isPinned = false,
    this.isHalfWidth = false,
    this.onTogglePin,
    this.onUpcomingItemTap,
    this.nowOverride,
    this.bootupEpoch = 0,
    this.bootupCoordinator,
    this.scrollController,
    this.bootupAnimationsEnabled = true,
    this.bootupDataReady = true,
  });

  @override
  State<CustomDashboardSwitcher> createState() =>
      _CustomDashboardSwitcherState();
}

class _CustomDashboardSwitcherState extends State<CustomDashboardSwitcher> {
  PageController? _pageController;
  double? _lastViewportFraction;
  int _currentPage = 0;
  int _initialPage = 0;
  bool _hasSwiped = false;
  int _measureEpoch = 0;
  final Map<int, double> _pageHeights = {};

  @override
  void didUpdateWidget(covariant CustomDashboardSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bootupEpoch != widget.bootupEpoch) {
      _hasSwiped = false;
      _initialPage = _currentPage;
    }
    if (oldWidget.config != widget.config ||
        oldWidget.isHalfWidth != widget.isHalfWidth) {
      _pageHeights.clear();
      _measureEpoch++;
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  PageController _ensureController(double viewportFraction) {
    if (_pageController == null ||
        (_lastViewportFraction != null &&
            (_lastViewportFraction! - viewportFraction).abs() > 0.0001)) {
      _pageController?.dispose();
      _lastViewportFraction = viewportFraction;
      _pageController = PageController(
        initialPage: _currentPage,
        viewportFraction: viewportFraction,
      );
    }
    return _pageController!;
  }

  double _estimatedHeight(int page) {
    if (page == 1) return 245.0;
    return switch (widget.config.variant) {
      CustomDashboardVariant.composition => 220.0,
      CustomDashboardVariant.upcoming => 170.0,
      CustomDashboardVariant.summary => 104.0,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isHalfWidth) {
      return CustomDashboardCard(
        config: widget.config,
        templateMap: widget.templateMap,
        logs: widget.logs,
        scheduledLogs: widget.scheduledLogs,
        isPinned: widget.isPinned,
        isHalfWidth: true,
        onTogglePin: widget.onTogglePin,
        onUpcomingItemTap: widget.onUpcomingItemTap,
        nowOverride: widget.nowOverride,
        bootupEpoch: widget.bootupEpoch,
        bootupCoordinator: widget.bootupCoordinator,
        scrollController: widget.scrollController,
        bootupAnimationsEnabled: widget.bootupAnimationsEnabled,
        bootupDataReady: widget.bootupDataReady,
      );
    }

    const cardGap = 16.0;
    final hasMeasuredCurrent = _pageHeights.containsKey(_currentPage);
    final targetHeight =
        _pageHeights[_currentPage] ?? _estimatedHeight(_currentPage);

    return BootupAnimatedCard(
      sectionId: 'custom_${widget.config.id}',
      bootupEpoch: widget.bootupEpoch,
      coordinator: widget.bootupCoordinator,
      scrollController: widget.scrollController,
      enabled: widget.bootupAnimationsEnabled && !_hasSwiped,
      dataReady: widget.bootupDataReady,
      builder: (ctx, outerAnimProgress) => LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth.isFinite && constraints.maxWidth > 0
              ? constraints.maxWidth
              : 360.0;
          final controller = _ensureController((maxW + cardGap) / maxW);

          return AnimatedContainer(
            duration: hasMeasuredCurrent && _hasSwiped
                ? const Duration(milliseconds: 180)
                : Duration.zero,
            curve: Curves.easeOutCubic,
            height: targetHeight,
            child: PageView.builder(
              controller: controller,
              clipBehavior: Clip.hardEdge,
              itemCount: 2,
              onPageChanged: (idx) {
                AppHaptics.selection();
                setState(() {
                  _hasSwiped = true;
                  _currentPage = idx;
                });
              },
              itemBuilder: (context, idx) {
                final forceComplete = _hasSwiped || idx != _initialPage;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: cardGap / 2),
                  child: OverflowBox(
                    minHeight: 0,
                    maxHeight: double.infinity,
                    alignment: Alignment.topCenter,
                    child: _MeasureHeight(
                      measureEpoch: _measureEpoch,
                      onHeight: (h) {
                        final prev = _pageHeights[idx];
                        if (prev == null || (prev - h).abs() > 0.5) {
                          setState(() => _pageHeights[idx] = h);
                        }
                      },
                      child: CustomDashboardCard(
                        config: widget.config,
                        templateMap: widget.templateMap,
                        logs: widget.logs,
                        scheduledLogs: widget.scheduledLogs,
                        showHistoryView: idx == 1,
                        isPinned: widget.isPinned,
                        onTogglePin: widget.onTogglePin,
                        onUpcomingItemTap: widget.onUpcomingItemTap,
                        nowOverride: widget.nowOverride,
                        animationProgress:
                            forceComplete ? 1.0 : outerAnimProgress,
                        bootupEpoch: widget.bootupEpoch,
                        bootupCoordinator: widget.bootupCoordinator,
                        scrollController: widget.scrollController,
                        bootupAnimationsEnabled: false,
                        bootupDataReady: widget.bootupDataReady,
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _MeasureHeight extends StatefulWidget {
  final Widget child;
  final int measureEpoch;
  final ValueChanged<double> onHeight;

  const _MeasureHeight({
    required this.child,
    required this.measureEpoch,
    required this.onHeight,
  });

  @override
  State<_MeasureHeight> createState() => _MeasureHeightState();
}

class _MeasureHeightState extends State<_MeasureHeight> {
  double? _last;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _report());
  }

  @override
  void didUpdateWidget(covariant _MeasureHeight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.measureEpoch != widget.measureEpoch) {
      _last = null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _report());
  }

  void _report() {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final h = box.size.height;
    if (h > 0 && (_last == null || (_last! - h).abs() > 0.5)) {
      _last = h;
      widget.onHeight(h);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<SizeChangedLayoutNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _report());
        return false;
      },
      child: SizeChangedLayoutNotifier(child: widget.child),
    );
  }
}
