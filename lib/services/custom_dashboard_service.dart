import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/custom_dashboard_models.dart';
import 'logging/app_logger.dart';

/// Persists and manages user-created goal-free [CustomDashboardConfig]s.
class CustomDashboardService {
  static const String _tag = 'CustomDashboardService';
  static const String prefKey = 'custom_dashboards_v1';
  static const _uuid = Uuid();

  /// Live list of all configured custom dashboards.
  static final ValueNotifier<List<CustomDashboardConfig>> dashboardsNotifier =
      ValueNotifier<List<CustomDashboardConfig>>(const []);

  /// Loads custom dashboards from [SharedPreferences] into memory.
  static Future<List<CustomDashboardConfig>> loadDashboards({
    SharedPreferences? prefsOverride,
  }) async {
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      final raw = prefs.getString(prefKey);
      if (raw == null || raw.isEmpty) {
        dashboardsNotifier.value = const [];
        return const [];
      }
      final decoded = jsonDecode(raw) as List<dynamic>;
      final loaded = decoded
          .whereType<Map<String, dynamic>>()
          .map(CustomDashboardConfig.fromJson)
          .where((c) => c.id.isNotEmpty)
          .toList();
      dashboardsNotifier.value = List.unmodifiable(loaded);
      AppLogger.info(_tag, 'Loaded ${loaded.length} custom dashboards');
      return dashboardsNotifier.value;
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to load custom dashboards', e, st);
      dashboardsNotifier.value = const [];
      return const [];
    }
  }

  /// Generates a short unique ID for a new custom dashboard.
  static String generateId() => _uuid.v4().substring(0, 8);

  /// Finds a custom dashboard by [id], or returns `null`.
  static CustomDashboardConfig? findById(String id) {
    for (final d in dashboardsNotifier.value) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Returns all custom dashboards matching [templateId].
  static List<CustomDashboardConfig> forTemplate(String templateId) {
    return dashboardsNotifier.value
        .where((d) => d.templateId == templateId)
        .toList();
  }

  /// Adds a new custom dashboard and persists it.
  static Future<CustomDashboardConfig> addDashboard(
    CustomDashboardConfig config, {
    SharedPreferences? prefsOverride,
  }) async {
    final sanitized = config.id.isEmpty
        ? config.copyWith(id: generateId())
        : config;
    final updated = [...dashboardsNotifier.value, sanitized];
    await _persist(updated, prefsOverride: prefsOverride);
    AppLogger.info(
      _tag,
      'Added custom dashboard variant=${sanitized.variant.name}',
    );
    return sanitized;
  }

  /// Updates an existing custom dashboard (or appends if missing).
  static Future<void> updateDashboard(
    CustomDashboardConfig config, {
    SharedPreferences? prefsOverride,
  }) async {
    final current = List<CustomDashboardConfig>.from(dashboardsNotifier.value);
    final idx = current.indexWhere((d) => d.id == config.id);
    if (idx != -1) {
      current[idx] = config;
    } else {
      current.add(config);
    }
    await _persist(current, prefsOverride: prefsOverride);
    AppLogger.info(_tag, 'Updated custom dashboard id=${config.id}');
  }

  /// Deletes a custom dashboard by [id].
  static Future<void> deleteDashboard(
    String id, {
    SharedPreferences? prefsOverride,
  }) async {
    final updated =
        dashboardsNotifier.value.where((d) => d.id != id).toList();
    await _persist(updated, prefsOverride: prefsOverride);
    AppLogger.info(_tag, 'Deleted custom dashboard id=$id');
  }

  static Future<void> _persist(
    List<CustomDashboardConfig> list, {
    SharedPreferences? prefsOverride,
  }) async {
    dashboardsNotifier.value = List.unmodifiable(list);
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      final encoded = jsonEncode(list.map((d) => d.toJson()).toList());
      await prefs.setString(prefKey, encoded);
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to persist custom dashboards', e, st);
    }
  }
}
