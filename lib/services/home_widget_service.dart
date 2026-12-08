import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';

import '../blocs/preferences/preferences_state.dart';
import '../database/database.dart';
import '../models/app_preferences.dart';
import '../models/custom_dashboard_models.dart';
import '../models/goal_dashboard_models.dart';
import '../models/goal_models.dart';
import '../utils/custom_dashboard_calculator.dart';
import '../utils/duration_utils.dart';
import '../utils/goal_evaluator.dart';
import '../utils/goal_period_calculator.dart';
import '../utils/heatmap_calculator.dart';
import 'custom_dashboard_service.dart';
import 'goal_dashboard_service.dart';
import 'logging/app_logger.dart';
import 'preferences/preferences_service.dart';

/// Top-level background callback invoked by `home_widget` for reloading
/// Activity Calendar data from SQLite in the background.
@pragma('vm:entry-point')
Future<void> homeWidgetBackgroundCallback(Uri? uri) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (uri == null) return;
  if (uri.host == 'widget_action' || uri.host == 'refresh_heatmap') {
    await HomeWidgetService.refreshFromDatabase();
  }
}

/// Manages data synchronization and background refresh for the
/// Android Activity Calendar home screen widget (`HeatmapWidgetProvider`).
class HomeWidgetService {
  HomeWidgetService._();

  static const String _heatmapProviderName = 'HeatmapWidgetProvider';
  static const String _goalProviderName = 'GoalWidgetProvider';
  static const String _themeColorsKey = 'widget_theme_colors';

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _shortWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const int _defaultLightPrimary = 0xFF3B6939;
  static const int _defaultLightOnPrimary = 0xFFFFFFFF;
  static const int _defaultLightSurfaceHighest = 0xFFE1E3DF;
  static const int _defaultDarkPrimary = 0xFFA8D5A8;
  static const int _defaultDarkOnPrimary = 0xFF0F3813;
  static const int _defaultDarkSurfaceHighest = 0xFF2C2E2C;

  static const int _defaultLightError = 0xFFBA1A1A;
  static const int _defaultDarkError = 0xFFFFB4AB;

  static bool _initialized = false;
  static int? activeLightPrimary;
  static int? activeLightOnPrimary;
  static int? activeLightSurfaceHighest;
  static int? activeLightError;
  static int? activeDarkPrimary;
  static int? activeDarkOnPrimary;
  static int? activeDarkSurfaceHighest;
  static int? activeDarkError;

  /// Tracks both light and dark MaterialApp `colorScheme` palettes so Android widgets
  /// always match the launcher's current day/night mode without visual clashes.
  static void updateThemePalettesIfChanged({
    required ColorScheme lightScheme,
    required ColorScheme darkScheme,
    required void Function() onChanged,
  }) {
    final lp = lightScheme.primary.toARGB32();
    final lop = lightScheme.onPrimary.toARGB32();
    final lsh = lightScheme.surfaceContainerHighest.toARGB32();
    final le = lightScheme.error.toARGB32();
    final dp = darkScheme.primary.toARGB32();
    final dop = darkScheme.onPrimary.toARGB32();
    final dsh = darkScheme.surfaceContainerHighest.toARGB32();
    final de = darkScheme.error.toARGB32();

    if (activeLightPrimary == lp &&
        activeLightOnPrimary == lop &&
        activeLightSurfaceHighest == lsh &&
        activeLightError == le &&
        activeDarkPrimary == dp &&
        activeDarkOnPrimary == dop &&
        activeDarkSurfaceHighest == dsh &&
        activeDarkError == de) {
      return;
    }
    activeLightPrimary = lp;
    activeLightOnPrimary = lop;
    activeLightSurfaceHighest = lsh;
    activeLightError = le;
    activeDarkPrimary = dp;
    activeDarkOnPrimary = dop;
    activeDarkSurfaceHighest = dsh;
    activeDarkError = de;
    onChanged();
  }

  /// Registers the background interactivity callback on Android.
  static Future<void> initialize() async {
    if (!Platform.isAndroid || _initialized) return;
    try {
      await HomeWidget.registerInteractivityCallback(homeWidgetBackgroundCallback);
      _initialized = true;
      AppLogger.info('HomeWidgetService', 'Initialized Activity Calendar background callback');
    } catch (e, st) {
      AppLogger.error('HomeWidgetService', 'Failed to initialize home widget callback', e, st);
    }
  }

  /// Opens [AppDatabase] in the background, recomputes calendar data, and updates all widgets.
  static Future<void> refreshFromDatabase() async {
    if (!Platform.isAndroid) return;
    AppDatabase? db;
    try {
      db = AppDatabase();
      await db.ensureLatestSchema();

      final templates = await (db.select(db.templates)
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();
      final logs = await (db.select(db.logs)
            ..orderBy([(l) => OrderingTerm.desc(l.logTime)]))
          .get();
      final scheduledLogs = await db.select(db.scheduledLogs).get();
      final goals = await (db.select(db.goals)
            ..orderBy([(g) => OrderingTerm.asc(g.sortOrder)]))
          .get();
      final versions = await db.select(db.goalVersions).get();
      final firstDayOfWeek = await PreferencesService.getFirstDayOfWeek();

      final now = DateTime.now();
      final versionsByGoal = <String, List<GoalVersion>>{};
      for (final v in versions) {
        versionsByGoal.putIfAbsent(v.goalId, () => []).add(v);
      }
      final activeVersions = <String, GoalVersion>{};
      for (final entry in versionsByGoal.entries) {
        final list = entry.value..sort((a, b) => b.effectiveFrom.compareTo(a.effectiveFrom));
        final effective = list.where((v) => !v.effectiveFrom.isAfter(now)).toList();
        activeVersions[entry.key] = effective.isNotEmpty ? effective.first : list.last;
      }

      final savedColors = await HomeWidget.getWidgetData<String>(_themeColorsKey);
      if (savedColors != null && savedColors.isNotEmpty) {
        try {
          final map = jsonDecode(savedColors) as Map<String, dynamic>;
          activeLightPrimary = map['lightPrimary'] as int? ?? activeLightPrimary;
          activeLightOnPrimary = map['lightOnPrimary'] as int? ?? activeLightOnPrimary;
          activeLightSurfaceHighest =
              map['lightSurfaceHighest'] as int? ?? activeLightSurfaceHighest;
          activeLightError = map['lightError'] as int? ?? activeLightError;
          activeDarkPrimary = map['darkPrimary'] as int? ?? activeDarkPrimary;
          activeDarkOnPrimary = map['darkOnPrimary'] as int? ?? activeDarkOnPrimary;
          activeDarkSurfaceHighest =
              map['darkSurfaceHighest'] as int? ?? activeDarkSurfaceHighest;
          activeDarkError = map['darkError'] as int? ?? activeDarkError;
        } catch (_) {}
      }

      await GoalDashboardService.loadDashboards();
      await CustomDashboardService.loadDashboards();

      await syncHeatmap(
        templates: templates,
        logs: logs,
        scheduledLogs: scheduledLogs,
        firstDayOfWeek: firstDayOfWeek,
      );

      await syncSummaries(
        templates: templates,
        logs: logs,
        scheduledLogs: scheduledLogs,
        goals: goals,
        activeVersions: activeVersions,
        firstDayOfWeek: firstDayOfWeek,
      );
    } catch (e, st) {
      AppLogger.error('HomeWidgetService', 'Background calendar refresh failed', e, st);
    } finally {
      await db?.close();
    }
  }

  /// Computes calendar payloads and pre-caches recent months/weeks for instant widget switching.
  static Future<void> syncHeatmap({
    required List<Template> templates,
    required List<Log> logs,
    required List<ScheduledLog> scheduledLogs,
    required FirstDayOfWeek firstDayOfWeek,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final now = DateTime.now();
      if (activeLightPrimary != null && activeDarkPrimary != null) {
        await HomeWidget.saveWidgetData<String>(
          _themeColorsKey,
          jsonEncode({
            'lightPrimary': activeLightPrimary,
            'lightOnPrimary': activeLightOnPrimary,
            'lightSurfaceHighest': activeLightSurfaceHighest,
            'lightError': activeLightError,
            'darkPrimary': activeDarkPrimary,
            'darkOnPrimary': activeDarkOnPrimary,
            'darkSurfaceHighest': activeDarkSurfaceHighest,
            'darkError': activeDarkError,
          }),
        );
      }

      final lightPrimary = activeLightPrimary ?? _defaultLightPrimary;
      final lightOnPrimary = activeLightOnPrimary ?? _defaultLightOnPrimary;
      final lightSurfaceHighest = activeLightSurfaceHighest ?? _defaultLightSurfaceHighest;
      final darkPrimary = activeDarkPrimary ?? _defaultDarkPrimary;
      final darkOnPrimary = activeDarkOnPrimary ?? _defaultDarkOnPrimary;
      final darkSurfaceHighest = activeDarkSurfaceHighest ?? _defaultDarkSurfaceHighest;

      final templateById = {for (final t in templates) t.id: t};

      final templatesJson = templates
          .map((t) => {
                'id': t.id,
                'name': t.name,
                'color': t.colorSeed ?? darkPrimary,
              })
          .toList();
      await HomeWidget.saveWidgetData<String>(
        'templates_list',
        jsonEncode(templatesJson),
      );

      await _saveTemplateBundle(
        keySuffix: 'all',
        templateId: null,
        categoryName: 'All',
        lightAccent: lightPrimary,
        lightOnPrimary: lightOnPrimary,
        lightSurfaceHighest: lightSurfaceHighest,
        darkAccent: darkPrimary,
        darkOnPrimary: darkOnPrimary,
        darkSurfaceHighest: darkSurfaceHighest,
        logs: logs,
        scheduledLogs: scheduledLogs,
        firstDayOfWeek: firstDayOfWeek,
        now: now,
      );

      for (final template in templates) {
        await _saveTemplateBundle(
          keySuffix: template.id,
          templateId: template.id,
          categoryName: template.name,
          lightAccent: template.colorSeed ?? lightPrimary,
          lightOnPrimary: lightOnPrimary,
          lightSurfaceHighest: lightSurfaceHighest,
          darkAccent: template.colorSeed ?? darkPrimary,
          darkOnPrimary: darkOnPrimary,
          darkSurfaceHighest: darkSurfaceHighest,
          logs: logs,
          scheduledLogs: scheduledLogs,
          firstDayOfWeek: firstDayOfWeek,
          now: now,
        );
      }

      final installed = await HomeWidget.getInstalledWidgets();
      for (final w in installed) {
        if (w.androidClassName?.contains(_heatmapProviderName) != true) continue;
        final id = w.androidWidgetId;
        if (id == null) continue;

        final templateId = await HomeWidget.getWidgetData<String>(
              'widget_heatmap_template_$id',
              defaultValue: 'all',
            ) ??
            'all';
        final year = await HomeWidget.getWidgetData<int>('widget_heatmap_year_$id') ?? now.year;
        final month = await HomeWidget.getWidgetData<int>('widget_heatmap_month_$id') ?? now.month;
        final day = await HomeWidget.getWidgetData<int>('widget_heatmap_day_$id') ?? now.day;

        final effectiveTemplateId = templateId == 'all' ? null : templateId;
        final template = effectiveTemplateId != null ? templateById[effectiveTemplateId] : null;
        final refDate = DateTime(year, month, day);

        final payload = _buildCalendarPayload(
          referenceDate: refDate,
          logs: logs,
          scheduledLogs: scheduledLogs,
          templateId: effectiveTemplateId,
          categoryName: template?.name ?? 'All',
          lightAccent: template?.colorSeed ?? lightPrimary,
          lightOnPrimary: lightOnPrimary,
          lightSurfaceHighest: lightSurfaceHighest,
          darkAccent: template?.colorSeed ?? darkPrimary,
          darkOnPrimary: darkOnPrimary,
          darkSurfaceHighest: darkSurfaceHighest,
          firstDayOfWeek: firstDayOfWeek,
          now: now,
        );
        await HomeWidget.saveWidgetData<String>(
          'widget_heatmap_payload_$id',
          jsonEncode(payload),
        );
      }

      await HomeWidget.updateWidget(androidName: _heatmapProviderName);
      await HomeWidget.updateWidget(androidName: 'QuickLogWidgetProvider');
      await HomeWidget.updateWidget(androidName: 'ImportWidgetProvider');
    } catch (e, st) {
      AppLogger.error('HomeWidgetService', 'syncHeatmap failed', e, st);
    }
  }

  /// Computes Goal & Overview summary card payloads and updates `GoalWidgetProvider`.
  static Future<void> syncSummaries({
    required List<Template> templates,
    required List<Log> logs,
    required List<ScheduledLog> scheduledLogs,
    required List<Goal> goals,
    required Map<String, GoalVersion> activeVersions,
    required FirstDayOfWeek firstDayOfWeek,
    PreferencesState? prefs,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final now = DateTime.now();
      final templateById = {for (final t in templates) t.id: t};

      final lightPrimary = activeLightPrimary ?? _defaultLightPrimary;
      final lightOnPrimary = activeLightOnPrimary ?? _defaultLightOnPrimary;
      final lightSurfaceHighest = activeLightSurfaceHighest ?? _defaultLightSurfaceHighest;
      final lightError = activeLightError ?? _defaultLightError;
      final darkPrimary = activeDarkPrimary ?? _defaultDarkPrimary;
      final darkOnPrimary = activeDarkOnPrimary ?? _defaultDarkOnPrimary;
      final darkSurfaceHighest = activeDarkSurfaceHighest ?? _defaultDarkSurfaceHighest;
      final darkError = activeDarkError ?? _defaultDarkError;

      final items = <Map<String, dynamic>>[];

      // Goal Summary dashboards (Current Progress + Compact Summary)
      final visibleGoals = goals.where((g) => g.status != 'archived').toList()
        ..sort((a, b) {
          if (a.status == 'active' && b.status != 'active') return -1;
          if (a.status != 'active' && b.status == 'active') return 1;
          return a.sortOrder.compareTo(b.sortOrder);
        });

      for (final goal in visibleGoals) {
        final template = templateById[goal.templateId];
        if (template == null) continue;
        final dashboards = GoalDashboardService.getDashboardsForGoal(goal);
        for (final cfg in dashboards) {
          if (cfg.variant != GoalDashboardVariant.currentProgress &&
              cfg.variant != GoalDashboardVariant.ultraCompact) {
            continue;
          }
          items.add(
            _buildGoalSummaryPayload(
              goal: goal,
              template: template,
              config: cfg,
              activeVersion: activeVersions[goal.id],
              logs: logs,
              now: now,
              prefs: prefs,
              lightPrimary: lightPrimary,
              lightOnPrimary: lightOnPrimary,
              lightSurfaceHighest: lightSurfaceHighest,
              lightError: lightError,
              darkPrimary: darkPrimary,
              darkOnPrimary: darkOnPrimary,
              darkSurfaceHighest: darkSurfaceHighest,
              darkError: darkError,
            ),
          );
        }
      }

      // 2. Custom Summary dashboards (CustomDashboardVariant.summary)
      final customDashboards = CustomDashboardService.dashboardsNotifier.value;
      for (final cfg in customDashboards) {
        if (cfg.variant != CustomDashboardVariant.summary) continue;
        items.add(
          _buildCustomSummaryPayload(
            config: cfg,
            templateMap: templateById,
            logs: logs,
            now: now,
            prefs: prefs,
            lightPrimary: lightPrimary,
            lightOnPrimary: lightOnPrimary,
            lightSurfaceHighest: lightSurfaceHighest,
            lightError: lightError,
            darkPrimary: darkPrimary,
            darkOnPrimary: darkOnPrimary,
            darkSurfaceHighest: darkSurfaceHighest,
            darkError: darkError,
          ),
        );
      }

      await HomeWidget.saveWidgetData<String>(
        'summary_widgets_list',
        jsonEncode(items),
      );
      await HomeWidget.updateWidget(androidName: _goalProviderName);
      await HomeWidget.updateWidget(androidName: 'GoalCompactWidgetProvider');
      await HomeWidget.updateWidget(androidName: 'CustomSummaryWidgetProvider');
    } catch (e, st) {
      AppLogger.error('HomeWidgetService', 'syncSummaries failed', e, st);
    }
  }

  static Map<String, dynamic> _buildCustomSummaryPayload({
    required CustomDashboardConfig config,
    required Map<String, Template> templateMap,
    required List<Log> logs,
    required DateTime now,
    PreferencesState? prefs,
    required int lightPrimary,
    required int lightOnPrimary,
    required int lightSurfaceHighest,
    required int lightError,
    required int darkPrimary,
    required int darkOnPrimary,
    required int darkSurfaceHighest,
    required int darkError,
  }) {
    final summary = CustomDashboardCalculator.computeSummaryValues(
      config: config,
      templateMap: templateMap,
      allLogs: logs,
      prefs: prefs,
      nowOverride: now,
    );

    final tids = config.effectiveTemplateIds;
    final singleTemplate = tids.length == 1 ? templateMap[tids.first] : null;
    final catName = singleTemplate?.name ??
        (tids.isEmpty ? 'All Categories' : '${tids.length} Categories');
    final catIcon = singleTemplate?.icon ?? '';
    final catLight = singleTemplate?.colorSeed ?? lightPrimary;
    final catDark = singleTemplate?.colorSeed ?? darkPrimary;

    final metricsJson = <Map<String, dynamic>>[];
    for (int i = 0; i < summary.values.length && i < 5; i++) {
      final item = summary.values[i];
      final isDuration = DurationUtils.isDurationFormula(
        item.metric.formula,
        singleTemplate,
      );
      final valStr = GoalMetricDefinition.formatNumber(
        item.value,
        isDuration: isDuration,
      );
      final unit = config.unitLabel?.trim();
      final unitSuffix =
          (i == 0 && unit != null && unit.isNotEmpty) ? ' $unit' : '';
      metricsJson.add({
        'name': item.metric.name.trim(),
        'currentValueText': '$valStr$unitSuffix',
        'targetValueText': '',
        'displayValue': '$valStr$unitSuffix',
        'percentDelta': '',
        'progress': 1.0,
        'isSegmentedCount': false,
        'statusKind': 'met',
      });
    }

    return {
      'id': 'custom::${config.id}',
      'kind': 'custom',
      'goalId': '',
      'customId': config.id,
      'variant': 'customSummary',
      'title': config.title,
      'categoryName': catName,
      'categoryIcon': catIcon,
      'frequency': summary.periodLabel,
      'statusLabel': '${summary.logCount} ${summary.logCount == 1 ? 'log' : 'logs'}',
      'statusKind': 'normal',
      'hideProgressBar': true,
      'isMultiMetric': summary.values.length > 1,
      'supportsHalfWidth': summary.values.length <= 1,
      'lightAccentColor': catLight,
      'lightOnPrimaryColor': lightOnPrimary,
      'lightSurfaceHighestColor': lightSurfaceHighest,
      'lightErrorColor': lightError,
      'darkAccentColor': catDark,
      'darkOnPrimaryColor': darkOnPrimary,
      'darkSurfaceHighestColor': darkSurfaceHighest,
      'darkErrorColor': darkError,
      'updatedAtMillis': now.millisecondsSinceEpoch,
      'metrics': metricsJson,
    };
  }

  static Map<String, dynamic> _buildGoalSummaryPayload({
    required Goal goal,
    required Template template,
    required GoalDashboardConfig config,
    required GoalVersion? activeVersion,
    required List<Log> logs,
    required DateTime now,
    PreferencesState? prefs,
    required int lightPrimary,
    required int lightOnPrimary,
    required int lightSurfaceHighest,
    required int lightError,
    required int darkPrimary,
    required int darkOnPrimary,
    required int darkSurfaceHighest,
    required int darkError,
  }) {
    final isRecurring = goal.goalType == 'recurring';
    final isPaused = goal.status == 'paused';
    final hideProgressBar = config.variant == GoalDashboardVariant.ultraCompact;

    String statusLabel = 'In Progress';
    String statusKind = 'normal';
    double? periodPace;
    List<GoalMetricEvaluation> metricEvals = [];
    double? milestoneStart;
    double? milestoneTarget;

    if (isPaused) {
      statusLabel = 'Paused';
      statusKind = 'paused';
    } else if (isRecurring) {
      final freq = GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
      final bounds = GoalPeriodCalculator.resolveBoundaries(goal, prefs: prefs);
      final currentWindow = GoalPeriodCalculator.computeWindowForDate(
        frequency: freq,
        targetDate: now,
        startOfDay: bounds.startOfDay,
        firstDayOfWeek: bounds.firstDayOfWeek,
        startOfMonthDay: bounds.startOfMonthDay,
        startOfYearMonth: bounds.startOfYearMonth,
      );

      periodPace = GoalPeriodCalculator.computePeriodPace(
        goal: goal,
        period: currentWindow,
        nowOverride: now,
        endOfDayTime: prefs?.endOfDayTime,
      );

      final filterResult = GoalEvaluator.filterLogsForGoal(
        allLogs: logs,
        goal: goal,
        windowStart: currentWindow.start,
        windowEnd: currentWindow.end,
      );

      final eval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: currentWindow,
        logsInWindow: filterResult.filteredLogs,
        activeVersion: activeVersion,
        excludedChildLogCount: filterResult.excludedChildLogCount,
        fieldLabels: GoalEvaluator.extractFieldLabels(template),
      );

      metricEvals = eval.metricEvaluations;
      if (eval.status == PeriodEvaluationStatus.exceeded) {
        statusLabel = 'Exceeded';
        statusKind = 'error';
      } else if (eval.status == PeriodEvaluationStatus.met) {
        statusLabel = 'Met';
        statusKind = 'met';
      } else if (eval.status == PeriodEvaluationStatus.missed) {
        statusLabel = 'Missed';
        statusKind = 'error';
      } else if (freq != GoalFrequency.daily) {
        final timeLeft = GoalMetricDefinition.formatTimeLeft(
          goal: goal,
          period: currentWindow,
          nowOverride: now,
          endOfDayTime: prefs?.endOfDayTime,
        );
        statusLabel = timeLeft.isNotEmpty ? timeLeft : 'In Progress';
      }
    } else if (activeVersion != null) {
      final eval = GoalEvaluator.evaluateMilestone(
        goal: goal,
        activeVersion: activeVersion,
        logs: logs,
        fieldLabels: GoalEvaluator.extractFieldLabels(template),
      );
      metricEvals = eval.metricEvaluations;
      milestoneStart = activeVersion.startValue;
      milestoneTarget = activeVersion.targetValue;
      if (eval.isCompleted) {
        statusLabel = 'Achieved';
        statusKind = 'met';
      } else if (eval.isPastDeadline) {
        statusLabel = 'Missed';
        statusKind = 'error';
      }
    }

    if (metricEvals.length > 1 && !isPaused) {
      final metCount = metricEvals.where((m) => m.status == PeriodEvaluationStatus.met).length;
      final anyExceeded =
          metricEvals.any((m) => m.status == PeriodEvaluationStatus.exceeded);
      statusLabel = '$metCount/${metricEvals.length} Met';
      statusKind = anyExceeded
          ? 'error'
          : (metCount == metricEvals.length ? 'met' : 'normal');
    }

    final rawFreq = goal.frequency;
    final freqStr = isRecurring
        ? (rawFreq != null && rawFreq.isNotEmpty
            ? (rawFreq[0].toUpperCase() + rawFreq.substring(1))
            : 'Recurring')
        : 'Milestone';

    final isSingle = metricEvals.length <= 1;
    final metricsJson = <Map<String, dynamic>>[];

    for (int i = 0; i < metricEvals.length && i < 5; i++) {
      final mEval = metricEvals[i];
      final metric = mEval.metric;
      final target = mEval.target;
      final isDuration = DurationUtils.isDurationFormula(
        metric.formula,
        template,
      );
      final deltaStr = GoalMetricDefinition.computeDelta(
        evaluatedValue: mEval.evaluatedValue,
        condition: target.condition ?? metric.targetCondition,
        targetValue: target.targetValue ?? target.minTarget ?? target.maxTarget,
        minTarget: target.minTarget,
        maxTarget: target.maxTarget,
        isDuration: isDuration,
      );
      final pct = (mEval.progress * 100).round();
      final suppressMet = isSingle && deltaStr == 'Met';
      final percentDelta =
          (deltaStr.isNotEmpty && !suppressMet) ? '$pct% • $deltaStr' : '$pct%';

      final String currentValueText;
      final String targetValueText;
      if (i == 0 && milestoneStart != null) {
        final currStr = GoalMetricDefinition.formatNumber(
          mEval.evaluatedValue,
          isDuration: isDuration,
        );
        final baseStr = GoalMetricDefinition.formatNumber(
          milestoneStart,
          isDuration: isDuration,
        );
        final tgtStr = GoalMetricDefinition.formatNumber(
          milestoneTarget ?? target.targetValue,
          isDuration: isDuration,
        );
        final unit = goal.unitLabel?.trim();
        final unitSuffix = (unit != null && unit.isNotEmpty) ? ' $unit' : '';
        currentValueText = '$currStr$unitSuffix';
        targetValueText = ' / $baseStr → $tgtStr';
      } else {
        final full = metric.formatValue(
          mEval.evaluatedValue,
          target: target.targetValue,
          minTarget: target.minTarget,
          maxTarget: target.maxTarget,
          isDuration: isDuration,
        );
        final slashIdx = full.indexOf(' / ');
        if (slashIdx != -1) {
          currentValueText = full.substring(0, slashIdx);
          targetValueText = full.substring(slashIdx);
        } else {
          currentValueText = full;
          targetValueText = '';
        }
      }

      final tgtNumeric = target.targetValue ?? target.minTarget ?? target.maxTarget;
      final isSegmented = isRecurring &&
          metric.formula.trim().toUpperCase() == 'COUNT' &&
          tgtNumeric != null &&
          tgtNumeric >= 1 &&
          tgtNumeric <= 7;

      final mStatusKind = switch (mEval.status) {
        PeriodEvaluationStatus.met => 'met',
        PeriodEvaluationStatus.missed || PeriodEvaluationStatus.exceeded => 'error',
        PeriodEvaluationStatus.paused || PeriodEvaluationStatus.noData => 'paused',
        PeriodEvaluationStatus.inProgress =>
          ((target.condition ?? metric.targetCondition) == GoalCondition.atMost &&
                  mEval.progress > 1.0)
              ? 'error'
              : 'normal',
      };

      metricsJson.add({
        'name': metric.name.trim(),
        'currentValueText': currentValueText,
        'targetValueText': targetValueText,
        'displayValue': '$currentValueText$targetValueText',
        'percentDelta': percentDelta,
        'progress': mEval.progress.clamp(0.0, 1.0),
        if (periodPace != null) 'pace': periodPace.clamp(0.0, 1.0),
        'isSegmentedCount': isSegmented,
        'currentCount': (mEval.evaluatedValue ?? 0).round(),
        'targetCount': (tgtNumeric ?? 0).round(),
        'statusKind': mStatusKind,
      });
    }

    final catLight = template.colorSeed ?? lightPrimary;
    final catDark = template.colorSeed ?? darkPrimary;

    return {
      'id': '${goal.id}::${config.id}',
      'kind': 'goal',
      'goalId': goal.id,
      'dashboardId': config.id,
      'variant': config.variant.name,
      'title': goal.title,
      'categoryName': template.name,
      'categoryIcon': template.icon ?? '',
      'frequency': freqStr,
      'statusLabel': statusLabel,
      'statusKind': statusKind,
      'hideProgressBar': hideProgressBar,
      'isMultiMetric': metricEvals.length > 1,
      'supportsHalfWidth': metricEvals.length <= 1,
      'lightAccentColor': catLight,
      'lightOnPrimaryColor': lightOnPrimary,
      'lightSurfaceHighestColor': lightSurfaceHighest,
      'lightErrorColor': lightError,
      'darkAccentColor': catDark,
      'darkOnPrimaryColor': darkOnPrimary,
      'darkSurfaceHighestColor': darkSurfaceHighest,
      'darkErrorColor': darkError,
      'updatedAtMillis': now.millisecondsSinceEpoch,
      'metrics': metricsJson,
    };
  }

  static Future<void> _saveTemplateBundle({
    required String keySuffix,
    required String? templateId,
    required String categoryName,
    required int lightAccent,
    required int lightOnPrimary,
    required int lightSurfaceHighest,
    required int darkAccent,
    required int darkOnPrimary,
    required int darkSurfaceHighest,
    required List<Log> logs,
    required List<ScheduledLog> scheduledLogs,
    required FirstDayOfWeek firstDayOfWeek,
    required DateTime now,
  }) async {
    final currentPayload = _buildCalendarPayload(
      referenceDate: now,
      logs: logs,
      scheduledLogs: scheduledLogs,
      templateId: templateId,
      categoryName: categoryName,
      lightAccent: lightAccent,
      lightOnPrimary: lightOnPrimary,
      lightSurfaceHighest: lightSurfaceHighest,
      darkAccent: darkAccent,
      darkOnPrimary: darkOnPrimary,
      darkSurfaceHighest: darkSurfaceHighest,
      firstDayOfWeek: firstDayOfWeek,
      now: now,
    );
    await HomeWidget.saveWidgetData<String>(
      'heatmap_data_$keySuffix',
      jsonEncode(currentPayload),
    );

    final monthsMap = <String, dynamic>{};
    for (int offset = -12; offset <= 12; offset++) {
      final dt = DateTime(now.year, now.month + offset, 1);
      final mKey = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
      monthsMap[mKey] = _buildMonthOnlyPayload(
        year: dt.year,
        month: dt.month,
        logs: logs,
        scheduledLogs: scheduledLogs,
        templateId: templateId,
        firstDayOfWeek: firstDayOfWeek,
        now: now,
      );
    }

    final weeksMap = <String, dynamic>{};
    final baseWeekStart = HeatmapCalculator.getStartOfWeek(
      referenceDate: now,
      firstDayOfWeek: firstDayOfWeek,
    );
    for (int offset = -52; offset <= 52; offset++) {
      final ref = baseWeekStart.add(Duration(days: offset * 7));
      final wKey = _formatIsoDate(ref);
      weeksMap[wKey] = _buildWeekOnlyPayload(
        referenceDate: ref,
        logs: logs,
        scheduledLogs: scheduledLogs,
        templateId: templateId,
        firstDayOfWeek: firstDayOfWeek,
        now: now,
      );
    }

    final cacheJson = jsonEncode({
      'categoryName': categoryName,
      'lightAccentColor': lightAccent,
      'lightOnPrimaryColor': lightOnPrimary,
      'lightSurfaceHighestColor': lightSurfaceHighest,
      'darkAccentColor': darkAccent,
      'darkOnPrimaryColor': darkOnPrimary,
      'darkSurfaceHighestColor': darkSurfaceHighest,
      'updatedAtMillis': now.millisecondsSinceEpoch,
      'months': monthsMap,
      'weeks': weeksMap,
    });

    final appSupportDir = await getApplicationSupportDirectory();
    final cacheDir = Directory('${appSupportDir.path}/home_widget_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    final cacheFile = File('${cacheDir.path}/heatmap_cache_$keySuffix.json');
    await cacheFile.writeAsString(cacheJson);

    // Clear any legacy SharedPreferences cache entry to keep HomeWidgetPreferences small.
    await HomeWidget.saveWidgetData<String>('heatmap_cache_$keySuffix', null);
  }

  static Map<String, dynamic> _buildMonthOnlyPayload({
    required int year,
    required int month,
    required List<Log> logs,
    required List<ScheduledLog> scheduledLogs,
    required String? templateId,
    required FirstDayOfWeek firstDayOfWeek,
    required DateTime now,
  }) {
    final matrix = HeatmapCalculator.buildMonthMatrix(
      logs: logs,
      scheduledLogs: scheduledLogs,
      year: year,
      month: month,
      templateId: templateId,
      firstDayOfWeek: firstDayOfWeek,
      todayOverride: now,
    );

    const baseHeaders = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final startIdx = (firstDayOfWeek.isoWeekday - 1).clamp(0, 6);
    final dayHeaders = List<String>.generate(
      7,
      (i) => baseHeaders[(startIdx + i) % 7],
    );

    final cells = matrix
        .map(
          (cell) => cell == null
              ? const {'inMonth': false, 'day': 0, 'date': '', 'level': 0, 'isToday': false}
              : {
                  'inMonth': true,
                  'day': cell.day,
                  'date': _formatIsoDate(cell.date),
                  'level': cell.level,
                  'isToday': cell.isToday,
                },
        )
        .toList();

    final monthName = _monthNames[((month - 1) % 12 + 12) % 12];
    return {
      'monthLabel': '$monthName $year',
      'dayHeaders': dayHeaders,
      'cells': cells,
    };
  }

  static Map<String, dynamic> _buildWeekOnlyPayload({
    required DateTime referenceDate,
    required List<Log> logs,
    required List<ScheduledLog> scheduledLogs,
    required String? templateId,
    required FirstDayOfWeek firstDayOfWeek,
    required DateTime now,
  }) {
    final weekStart = HeatmapCalculator.getStartOfWeek(
      referenceDate: referenceDate,
      firstDayOfWeek: firstDayOfWeek,
    );
    final weekEnd = weekStart.add(const Duration(days: 6));

    final weekHourly = HeatmapCalculator.buildWeekHourlyMatrix(
      logs: logs,
      scheduledLogs: scheduledLogs,
      referenceDate: referenceDate,
      templateId: templateId,
      firstDayOfWeek: firstDayOfWeek,
      todayOverride: now,
    );

    final weekDays = weekHourly.map((d) {
      return {
        'weekday': _shortWeekdays[d.date.weekday - 1],
        'day': d.date.day,
        'date': _formatIsoDate(d.date),
        'level': d.dayLevel,
        'isToday': d.isToday,
        'hourlyLevels': d.hourlyLevels,
        'hourlyCounts': d.hourlyCounts,
      };
    }).toList();

    final weekLabel = weekStart.month == weekEnd.month
        ? '${_shortMonths[weekStart.month - 1]} ${weekStart.day} – ${weekEnd.day}, ${weekEnd.year}'
        : '${_shortMonths[weekStart.month - 1]} ${weekStart.day} – ${_shortMonths[weekEnd.month - 1]} ${weekEnd.day}, ${weekEnd.year}';

    return {
      'weekStart': _formatIsoDate(weekStart),
      'weekLabel': weekLabel,
      'currentHour': now.hour,
      'weekDays': weekDays,
    };
  }

  static Map<String, dynamic> _buildCalendarPayload({
    required DateTime referenceDate,
    required List<Log> logs,
    required List<ScheduledLog> scheduledLogs,
    required String? templateId,
    required String categoryName,
    required int lightAccent,
    required int lightOnPrimary,
    required int lightSurfaceHighest,
    required int darkAccent,
    required int darkOnPrimary,
    required int darkSurfaceHighest,
    required FirstDayOfWeek firstDayOfWeek,
    required DateTime now,
  }) {
    final monthPart = _buildMonthOnlyPayload(
      year: referenceDate.year,
      month: referenceDate.month,
      logs: logs,
      scheduledLogs: scheduledLogs,
      templateId: templateId,
      firstDayOfWeek: firstDayOfWeek,
      now: now,
    );
    final weekPart = _buildWeekOnlyPayload(
      referenceDate: referenceDate,
      logs: logs,
      scheduledLogs: scheduledLogs,
      templateId: templateId,
      firstDayOfWeek: firstDayOfWeek,
      now: now,
    );

    return {
      ...monthPart,
      ...weekPart,
      'categoryName': categoryName,
      'lightAccentColor': lightAccent,
      'lightOnPrimaryColor': lightOnPrimary,
      'lightSurfaceHighestColor': lightSurfaceHighest,
      'darkAccentColor': darkAccent,
      'darkOnPrimaryColor': darkOnPrimary,
      'darkSurfaceHighestColor': darkSurfaceHighest,
      'updatedAtMillis': now.millisecondsSinceEpoch,
    };
  }

  static String _formatIsoDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }
}
