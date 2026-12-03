import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:home_widget/home_widget.dart';

import '../database/database.dart';
import '../models/app_preferences.dart';
import '../utils/heatmap_calculator.dart';
import 'logging/app_logger.dart';
import 'preferences/preferences_service.dart';

/// Top-level background callback invoked by `home_widget` when the user taps
/// the reload icon on the Activity Heatmap home screen widget.
@pragma('vm:entry-point')
Future<void> homeWidgetBackgroundCallback(Uri? uri) async {
  if (uri == null) return;
  if (uri.host == 'refresh_heatmap') {
    await HomeWidgetService.refreshFromDatabase();
  }
}

/// Manages data synchronization and background refresh for the Android Activity Heatmap widget.
class HomeWidgetService {
  HomeWidgetService._();

  static const String _heatmapProviderName = 'HeatmapWidgetProvider';
  static const String _primaryColorKey = 'widget_primary_color';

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

  static const int _defaultAccentColor = 0xFF6750A4;
  static bool _initialized = false;
  static int? activePrimaryColor;

  /// Tracks the active MaterialApp `colorScheme.primary` and triggers [onChanged] when it updates.
  static void updatePrimaryColorIfChanged(
    int colorValue, {
    required void Function() onChanged,
  }) {
    if (activePrimaryColor == colorValue) return;
    activePrimaryColor = colorValue;
    onChanged();
  }

  /// Registers the background interactivity callback on Android.
  static Future<void> initialize() async {
    if (!Platform.isAndroid || _initialized) return;
    try {
      await HomeWidget.registerInteractivityCallback(homeWidgetBackgroundCallback);
      _initialized = true;
      AppLogger.info('HomeWidgetService', 'Initialized Activity Heatmap background callback');
    } catch (e, st) {
      AppLogger.error('HomeWidgetService', 'Failed to initialize home widget callback', e, st);
    }
  }

  /// Opens [AppDatabase] in the background, recomputes heatmap data, and updates the widget.
  static Future<void> refreshFromDatabase() async {
    if (!Platform.isAndroid) return;
    AppDatabase? db;
    try {
      AppLogger.info('HomeWidgetService', 'Background heatmap refresh started');
      db = AppDatabase();
      await db.ensureLatestSchema();

      final templates = await (db.select(db.templates)
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();
      final logs = await (db.select(db.logs)
            ..orderBy([(l) => OrderingTerm.desc(l.logTime)]))
          .get();
      final scheduledLogs = await db.select(db.scheduledLogs).get();
      final firstDayOfWeek = await PreferencesService.getFirstDayOfWeek();
      final savedPrimaryColor = await HomeWidget.getWidgetData<int>(_primaryColorKey);

      await syncHeatmap(
        templates: templates,
        logs: logs,
        scheduledLogs: scheduledLogs,
        firstDayOfWeek: firstDayOfWeek,
        primaryColorValue: savedPrimaryColor,
      );
      AppLogger.info('HomeWidgetService', 'Background heatmap refresh completed');
    } catch (e, st) {
      AppLogger.error('HomeWidgetService', 'Background heatmap refresh failed', e, st);
    } finally {
      await db?.close();
    }
  }

  /// Computes monthly heatmap payloads from in-memory app state and updates `HeatmapWidgetProvider`.
  static Future<void> syncHeatmap({
    required List<Template> templates,
    required List<Log> logs,
    required List<ScheduledLog> scheduledLogs,
    required FirstDayOfWeek firstDayOfWeek,
    int? primaryColorValue,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final now = DateTime.now();
      if (primaryColorValue != null) {
        await HomeWidget.saveWidgetData<int>(_primaryColorKey, primaryColorValue);
      }
      final resolvedPrimary = primaryColorValue ??
          await HomeWidget.getWidgetData<int>(_primaryColorKey) ??
          _defaultAccentColor;

      final templatesJson = templates
          .map((t) => {
                'id': t.id,
                'name': t.name,
                'color': t.colorSeed ?? _defaultAccentColor,
              })
          .toList();
      await HomeWidget.saveWidgetData<String>(
        'templates_list',
        jsonEncode(templatesJson),
      );

      final allHeatmapPayload = _buildHeatmapPayload(
        year: now.year,
        month: now.month,
        logs: logs,
        scheduledLogs: scheduledLogs,
        templateId: null,
        categoryName: 'All',
        accentColor: resolvedPrimary,
        firstDayOfWeek: firstDayOfWeek,
        now: now,
      );
      await HomeWidget.saveWidgetData<String>(
        'heatmap_data_all',
        jsonEncode(allHeatmapPayload),
      );

      for (final template in templates) {
        final payload = _buildHeatmapPayload(
          year: now.year,
          month: now.month,
          logs: logs,
          scheduledLogs: scheduledLogs,
          templateId: template.id,
          categoryName: template.name,
          accentColor: template.colorSeed ?? resolvedPrimary,
          firstDayOfWeek: firstDayOfWeek,
          now: now,
        );
        await HomeWidget.saveWidgetData<String>(
          'heatmap_data_${template.id}',
          jsonEncode(payload),
        );
      }

      await HomeWidget.updateWidget(androidName: _heatmapProviderName);
    } catch (e, st) {
      AppLogger.error('HomeWidgetService', 'syncHeatmap failed', e, st);
    }
  }

  static Map<String, dynamic> _buildHeatmapPayload({
    required int year,
    required int month,
    required List<Log> logs,
    required List<ScheduledLog> scheduledLogs,
    required String? templateId,
    required String categoryName,
    required int accentColor,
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

    final totalLogs = HeatmapCalculator.calculateTotalLogsInMonth(
      logs: logs,
      scheduledLogs: scheduledLogs,
      year: year,
      month: month,
      templateId: templateId,
    );

    final activeDays = HeatmapCalculator.calculateActiveDaysInMonth(
      logs: logs,
      scheduledLogs: scheduledLogs,
      year: year,
      month: month,
      templateId: templateId,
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
              ? const {'inMonth': false, 'day': 0, 'level': 0, 'isToday': false}
              : {
                  'inMonth': true,
                  'day': cell.day,
                  'level': cell.level,
                  'isToday': cell.isToday,
                },
        )
        .toList();

    final monthName = _monthNames[((month - 1) % 12 + 12) % 12];
    return {
      'monthLabel': '$monthName $year',
      'categoryName': categoryName,
      'totalLogs': totalLogs,
      'activeDays': activeDays,
      'dayHeaders': dayHeaders,
      'cells': cells,
      'accentColor': accentColor,
      'updatedAtMillis': now.millisecondsSinceEpoch,
    };
  }
}
