import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';

import '../database/database.dart';
import '../models/app_preferences.dart';
import '../utils/heatmap_calculator.dart';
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

  static bool _initialized = false;
  static int? activeLightPrimary;
  static int? activeLightOnPrimary;
  static int? activeLightSurfaceHighest;
  static int? activeDarkPrimary;
  static int? activeDarkOnPrimary;
  static int? activeDarkSurfaceHighest;

  /// Tracks both light and dark MaterialApp `colorScheme` palettes so the Android widget
  /// always matches the launcher's current day/night mode without visual clashes.
  static void updateThemePalettesIfChanged({
    required ColorScheme lightScheme,
    required ColorScheme darkScheme,
    required void Function() onChanged,
  }) {
    final lp = lightScheme.primary.toARGB32();
    final lop = lightScheme.onPrimary.toARGB32();
    final lsh = lightScheme.surfaceContainerHighest.toARGB32();
    final dp = darkScheme.primary.toARGB32();
    final dop = darkScheme.onPrimary.toARGB32();
    final dsh = darkScheme.surfaceContainerHighest.toARGB32();

    if (activeLightPrimary == lp &&
        activeLightOnPrimary == lop &&
        activeLightSurfaceHighest == lsh &&
        activeDarkPrimary == dp &&
        activeDarkOnPrimary == dop &&
        activeDarkSurfaceHighest == dsh) {
      return;
    }
    activeLightPrimary = lp;
    activeLightOnPrimary = lop;
    activeLightSurfaceHighest = lsh;
    activeDarkPrimary = dp;
    activeDarkOnPrimary = dop;
    activeDarkSurfaceHighest = dsh;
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
      final firstDayOfWeek = await PreferencesService.getFirstDayOfWeek();

      final savedColors = await HomeWidget.getWidgetData<String>(_themeColorsKey);
      if (savedColors != null && savedColors.isNotEmpty) {
        try {
          final map = jsonDecode(savedColors) as Map<String, dynamic>;
          activeLightPrimary = map['lightPrimary'] as int? ?? activeLightPrimary;
          activeLightOnPrimary = map['lightOnPrimary'] as int? ?? activeLightOnPrimary;
          activeLightSurfaceHighest =
              map['lightSurfaceHighest'] as int? ?? activeLightSurfaceHighest;
          activeDarkPrimary = map['darkPrimary'] as int? ?? activeDarkPrimary;
          activeDarkOnPrimary = map['darkOnPrimary'] as int? ?? activeDarkOnPrimary;
          activeDarkSurfaceHighest =
              map['darkSurfaceHighest'] as int? ?? activeDarkSurfaceHighest;
        } catch (_) {}
      }

      await syncHeatmap(
        templates: templates,
        logs: logs,
        scheduledLogs: scheduledLogs,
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
            'darkPrimary': activeDarkPrimary,
            'darkOnPrimary': activeDarkOnPrimary,
            'darkSurfaceHighest': activeDarkSurfaceHighest,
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
    } catch (e, st) {
      AppLogger.error('HomeWidgetService', 'syncHeatmap failed', e, st);
    }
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
        'level': HeatmapCalculator.getIntensityLevel(d.totalCount),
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
