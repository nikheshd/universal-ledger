import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../models/custom_dashboard_models.dart';
import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../screens/home/day_inspection_sheet.dart';
import '../../screens/logs/logs_screen.dart';
import '../../screens/settings/create_custom_dashboard_sheet.dart';
import '../../services/custom_dashboard_service.dart';
import '../../services/home_layout_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/custom_dashboard_calculator.dart';
import '../goal_charts/historic_series_chart.dart';
import 'stacked_bar_chart.dart';
import 'tag_pie_chart.dart';

/// Modal bottom sheet opened when tapping a Custom Dashboard card.
///
/// Displays the dashboard visualization, Edit & Delete actions, and the list of
/// contributing logs (or upcoming scheduled logs) below.
class CustomDashboardDrillDownSheet extends StatefulWidget {
  final CustomDashboardConfig config;
  final Map<String, Template> templateMap;
  final bool showHistoryView;
  final int initialTagPieOffset;
  final DateTime? nowOverride;

  const CustomDashboardDrillDownSheet({
    super.key,
    required this.config,
    required this.templateMap,
    this.showHistoryView = false,
    this.initialTagPieOffset = 0,
    this.nowOverride,
  });

  /// Opens the drill-down sheet for [config].
  static Future<void> show(
    BuildContext context, {
    required CustomDashboardConfig config,
    required Map<String, Template> templateMap,
    bool showHistoryView = false,
    int initialTagPieOffset = 0,
    DateTime? nowOverride,
  }) {
    final logsBloc = context.read<LogsBloc>();
    final templatesBloc = context.read<TemplatesBloc>();
    PreferencesBloc? prefsBloc;
    try {
      prefsBloc = context.read<PreferencesBloc>();
    } catch (_) {}

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<LogsBloc>.value(value: logsBloc),
          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          if (prefsBloc != null)
            BlocProvider<PreferencesBloc>.value(value: prefsBloc),
        ],
        child: CustomDashboardDrillDownSheet(
          config: config,
          templateMap: templateMap,
          showHistoryView: showHistoryView,
          initialTagPieOffset: initialTagPieOffset,
          nowOverride: nowOverride,
        ),
      ),
    );
  }

  @override
  State<CustomDashboardDrillDownSheet> createState() =>
      _CustomDashboardDrillDownSheetState();
}

class _CustomDashboardDrillDownSheetState
    extends State<CustomDashboardDrillDownSheet> {
  late CustomDashboardConfig _config;
  int _tagPieOffset = 0;
  int _upcomingOffset = 0;
  String? _selectedTag;
  GoalPeriodWindow? _selectedHistoryPeriod;
  Object? _logsCacheKey;
  List<Log>? _cachedAllLogsRef;
  List<Log>? _prefilteredSortedLogs;
  Set<String>? _prefilteredTagNames;
  final Map<int, TagPieData> _tagPieCache = {};

  @override
  void initState() {
    super.initState();
    _config = widget.config;
    _tagPieOffset = widget.initialTagPieOffset;
  }

  Future<void> _handleEdit() async {
    final updated = await CreateCustomDashboardSheet.show(
      context,
      existing: _config,
    );
    if (updated != null && mounted) {
      setState(() => _config = updated);
    }
  }

  Future<void> _handleDelete() async {
    final cs = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Dashboard?'),
        content: Text('Delete "${_config.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cs.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await CustomDashboardService.deleteDashboard(_config.id);
      await HomeLayoutService.removeCustomDashboardSection(_config.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final logsState = context.watch<LogsBloc>().state;
    final allLogs = logsState.logs;
    final scheduledLogs = logsState.scheduledLogs;
    final templates = context.watch<TemplatesBloc>().state.templates;
    PreferencesState? prefs;
    try {
      prefs = context.watch<PreferencesBloc>().state;
    } catch (_) {}

    final ids = _config.effectiveTemplateIds;
    final template = ids.length == 1 ? widget.templateMap[ids.first] : null;
    final accent = template?.colorSeed != null
        ? Color(template!.colorSeed!)
        : cs.primary;

    final periodResolved = CustomDashboardCalculator.resolvePeriodWindow(
      frequency: _config.frequency,
      periodOffset:
          _config.variant == CustomDashboardVariant.composition ? _tagPieOffset : 0,
      prefs: prefs,
      nowOverride: widget.nowOverride,
    );

    final nextLogsKey = (
      _config,
      widget.templateMap.length,
      allLogs.length,
      allLogs.isEmpty ? null : allLogs.last.updatedAt,
    );
    if (_logsCacheKey != nextLogsKey || !identical(allLogs, _cachedAllLogsRef)) {
      _logsCacheKey = nextLogsKey;
      _cachedAllLogsRef = allLogs;
      _prefilteredSortedLogs = CustomDashboardCalculator.getContributingLogs(
        config: _config,
        allLogs: allLogs,
      )..sort((a, b) => b.logTime.compareTo(a.logTime));
      _prefilteredTagNames = {
        for (final log in _prefilteredSortedLogs!)
          ...CustomDashboardCalculator.extractNonSystemTags(log),
      };
      _tagPieCache.clear();
    }

    final baseLogs = _prefilteredSortedLogs!;
    final GoalPeriodWindow? activeFilterWindow = widget.showHistoryView
        ? _selectedHistoryPeriod
        : periodResolved.window;
    var contributingLogs = activeFilterWindow == null
        ? baseLogs
        : [
            for (final log in baseLogs)
              if (!log.logTime.isBefore(activeFilterWindow.start) &&
                  !log.logTime.isAfter(activeFilterWindow.end))
                log,
          ];

    if (_selectedTag != null) {
      contributingLogs = contributingLogs.where((log) {
        final nonSys = CustomDashboardCalculator.extractNonSystemTags(log);
        if (_selectedTag == 'Untagged') {
          return nonSys.isEmpty;
        }
        return nonSys.any(
          (t) => t.toLowerCase() == _selectedTag!.toLowerCase(),
        );
      }).toList();
    }

    final upcomingData = _config.variant == CustomDashboardVariant.upcoming
        ? CustomDashboardCalculator.computeUpcomingLogs(
            config: _config,
            templateMap: widget.templateMap,
            scheduledLogs: scheduledLogs,
            periodOffset: _upcomingOffset,
            prefs: prefs,
            nowOverride: widget.nowOverride,
          )
        : null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(styles.radiusLarge),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                styles.spacingMedium,
                styles.spacingMedium,
                styles.spacingSmall,
                styles.spacingSmall,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: accent.withValues(alpha: 0.16),
                    child: template?.icon != null
                        ? Text(
                            template!.icon!,
                            style: const TextStyle(fontSize: 16),
                          )
                        : Icon(
                            Icons.dashboard_customize_outlined,
                            size: 18,
                            color: accent,
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _config.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: cs.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${template?.name ?? (ids.length > 1 ? '${ids.length} Categories' : 'Multi-Category')} • ${_config.variant.label}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('custom_dash_sheet_edit'),
                    tooltip: 'Edit Dashboard',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: _handleEdit,
                  ),
                  IconButton(
                    key: const Key('custom_dash_sheet_delete'),
                    tooltip: 'Delete Dashboard',
                    icon: Icon(Icons.delete_outline_rounded, size: 20, color: cs.error),
                    onPressed: _handleDelete,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(
                padding: EdgeInsets.all(styles.spacingMedium),
                children: [
                  _buildVisual(
                    context,
                    accent: accent,
                    allLogs: allLogs,
                    scheduledLogs: scheduledLogs,
                    prefs: prefs,
                    upcomingData: upcomingData,
                    templates: templates,
                    cs: cs,
                    theme: theme,
                  ),
                  SizedBox(height: styles.spacingMedium),
                  if (_config.variant == CustomDashboardVariant.upcoming &&
                      upcomingData != null) ...[
                    Text(
                      '${upcomingData.periodLabel} (${upcomingData.items.length}) • ${GoalMetricDefinition.formatNumber(upcomingData.totalValue)}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (upcomingData.items.isEmpty)
                      Text(
                        'No upcoming items in ${upcomingData.periodLabel}.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      )
                    else
                      for (final item in upcomingData.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _buildUpcomingScheduledTile(
                            context,
                            item: item,
                            allLogs: allLogs,
                            scheduledLogs: scheduledLogs,
                            templates: templates,
                            accent: accent,
                            cs: cs,
                            theme: theme,
                            styles: styles,
                          ),
                        ),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Contributing Logs (${contributingLogs.length})',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        if (_selectedHistoryPeriod != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: InputChip(
                              label: Text(
                                CustomDashboardCalculator.formatWindowLabel(
                                  _config.frequency ?? GoalFrequency.monthly,
                                  _selectedHistoryPeriod,
                                ),
                              ),
                              visualDensity: VisualDensity.compact,
                              onDeleted: () =>
                                  setState(() => _selectedHistoryPeriod = null),
                            ),
                          ),
                        if (_selectedTag != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: InputChip(
                              label: Text(_selectedTag!),
                              visualDensity: VisualDensity.compact,
                              onDeleted: () =>
                                  setState(() => _selectedTag = null),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (contributingLogs.isEmpty)
                      Text(
                        'No contributing logs in this period.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      )
                    else
                      for (final log in contributingLogs.take(50))
                        if (widget.templateMap[log.templateId] != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: LogCard.fromLog(
                              log: log,
                              template: widget.templateMap[log.templateId]!,
                              onTap: () {
                                EditLogBottomSheet.show(
                                  context,
                                  log: log,
                                  template: widget.templateMap[log.templateId]!,
                                );
                              },
                            ),
                          ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisual(
    BuildContext context, {
    required Color accent,
    required List<Log> allLogs,
    required List<ScheduledLog> scheduledLogs,
    required PreferencesState? prefs,
    required UpcomingLogsData? upcomingData,
    required List<Template> templates,
    required ColorScheme cs,
    required ThemeData theme,
  }) {
    if (widget.showHistoryView) {
      if (_config.variant == CustomDashboardVariant.composition) {
        final data = CustomDashboardCalculator.computeCompositionHistory(
          config: _config,
          templateMap: widget.templateMap,
          allLogs: allLogs,
          prefs: prefs,
          nowOverride: widget.nowOverride,
          maxDirectTags: 1000,
        );
        return StackedBarChart(
          data: data,
          frequency: _config.frequency ?? GoalFrequency.monthly,
          onBucketTap: (bucket) {
            setState(() {
              _selectedHistoryPeriod = bucket?.period;
            });
          },
        );
      }
      if (_config.variant == CustomDashboardVariant.upcoming) {
        final data = CustomDashboardCalculator.computeUpcomingFutureSeries(
          config: _config,
          templateMap: widget.templateMap,
          scheduledLogs: scheduledLogs,
          prefs: prefs,
          nowOverride: widget.nowOverride,
        );
        return HistoricSeriesChart(
          data: data,
          frequency: _config.frequency ?? GoalFrequency.monthly,
          chartStyle: HistoricChartStyle.bar,
          accentColor: accent,
          height: 155,
        );
      }
      final data = CustomDashboardCalculator.computeSummaryHistory(
        config: _config,
        templateMap: widget.templateMap,
        allLogs: allLogs,
        prefs: prefs,
        nowOverride: widget.nowOverride,
      );
      return HistoricSeriesChart(
        data: data,
        frequency: _config.frequency ?? GoalFrequency.monthly,
        chartStyle: HistoricChartStyle.bar,
        accentColor: accent,
        height: 155,
      );
    }

    switch (_config.variant) {
      case CustomDashboardVariant.composition:
        final data = _tagPieCache[_tagPieOffset] ??=
            CustomDashboardCalculator.computeTagPie(
          config: _config,
          templateMap: widget.templateMap,
          allLogs: _prefilteredSortedLogs ?? allLogs,
          periodOffset: _tagPieOffset,
          prefs: prefs,
          nowOverride: widget.nowOverride,
          maxDirectSlices: 1000,
          alreadyFilteredByConfig: _prefilteredSortedLogs != null,
        );
        return TagPieChart(
          data: data,
          tagColors: _prefilteredTagNames != null
              ? buildCompositionTagColorMap(_prefilteredTagNames!, cs)
              : null,
          onStepBack: () => setState(() {
            _tagPieOffset -= 1;
            _selectedTag = null;
          }),
          onStepForward: data.canGoForward
              ? () => setState(() {
                  _tagPieOffset += 1;
                  _selectedTag = null;
                })
              : null,
          onSliceTap: (slice) {
            setState(() {
              _selectedTag =
                  (slice == null || slice.isOther) ? null : slice.tag;
            });
          },
        );

      case CustomDashboardVariant.upcoming:
        final futureData =
            CustomDashboardCalculator.computeUpcomingFutureSeries(
          config: _config,
          templateMap: widget.templateMap,
          scheduledLogs: scheduledLogs,
          prefs: prefs,
          nowOverride: widget.nowOverride,
        );
        return HistoricSeriesChart(
          data: futureData,
          frequency: _config.frequency ?? GoalFrequency.monthly,
          chartStyle: HistoricChartStyle.bar,
          accentColor: accent,
          height: 150,
          onBucketTap: (bucket) {
            final idx = futureData.buckets.indexWhere(
              (b) => b.period.start == bucket.period.start,
            );
            if (idx != -1 && idx != _upcomingOffset) {
              setState(() => _upcomingOffset = idx);
            }
          },
        );

      case CustomDashboardVariant.summary:
        final data = CustomDashboardCalculator.computeSummaryHistory(
          config: _config,
          templateMap: widget.templateMap,
          allLogs: allLogs,
          prefs: prefs,
          nowOverride: widget.nowOverride,
        );
        return HistoricSeriesChart(
          data: data,
          frequency: _config.frequency ?? GoalFrequency.monthly,
          chartStyle: HistoricChartStyle.bar,
          accentColor: accent,
          height: 150,
        );
    }
  }

  Widget _buildUpcomingScheduledTile(
    BuildContext context, {
    required UpcomingLogItem item,
    required List<Log> allLogs,
    required List<ScheduledLog> scheduledLogs,
    required List<Template> templates,
    required Color accent,
    required ColorScheme cs,
    required ThemeData theme,
    required AppStyles styles,
  }) {
    final d = item.scheduledLog.scheduledDate;
    final dateStr =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final statusColor = switch (item.status) {
      UpcomingLogStatus.overdue => cs.error,
      UpcomingLogStatus.dueToday => cs.primary,
      UpcomingLogStatus.scheduled => cs.onSurfaceVariant,
    };
    final statusText = switch (item.status) {
      UpcomingLogStatus.overdue => 'Overdue',
      UpcomingLogStatus.dueToday => 'Today',
      UpcomingLogStatus.scheduled => dateStr,
    };
    final title = item.scheduledLog.name?.isNotEmpty == true
        ? item.scheduledLog.name!
        : (item.template?.name ?? 'Scheduled');

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: accent.withValues(alpha: 0.14),
          child: item.template?.icon != null
              ? Text(item.template!.icon!, style: const TextStyle(fontSize: 15))
              : Icon(Icons.schedule_rounded, size: 16, color: accent),
        ),
        title: Text(
          title,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '$dateStr • $statusText',
          style: theme.textTheme.labelSmall?.copyWith(
            color: statusColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Text(
          GoalMetricDefinition.formatNumber(item.value),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: cs.onSurface,
          ),
        ),
        onTap: () {
          DayInspectionSheet.show(
            context,
            date: item.scheduledLog.scheduledDate,
            allLogs: allLogs,
            scheduledLogs: scheduledLogs,
            templateMap: widget.templateMap,
            templates: templates,
            initialSelectedCategoryId: item.scheduledLog.templateId,
          );
        },
      ),
    );
  }
}
