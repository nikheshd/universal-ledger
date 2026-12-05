import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../database/database.dart';
import '../models/goal_dashboard_models.dart';
import 'logging/app_logger.dart';

/// Persists and manages per-goal [GoalDashboardConfig]s in [SharedPreferences].
class GoalDashboardService {
  static const String _tag = 'GoalDashboardService';
  static const String prefKey = 'goal_dashboards_v1';
  static const Uuid _uuid = Uuid();

  /// Reactive map of `goalId -> List<GoalDashboardConfig>`.
  static final ValueNotifier<Map<String, List<GoalDashboardConfig>>>
      dashboardsNotifier =
      ValueNotifier<Map<String, List<GoalDashboardConfig>>>({});

  /// Loads all saved goal dashboards from [SharedPreferences].
  static Future<Map<String, List<GoalDashboardConfig>>> loadDashboards({
    SharedPreferences? prefsOverride,
  }) async {
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      final rawJson = prefs.getString(prefKey);
      if (rawJson == null || rawJson.trim().isEmpty) {
        dashboardsNotifier.value = const {};
        return dashboardsNotifier.value;
      }

      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) {
        dashboardsNotifier.value = const {};
        return dashboardsNotifier.value;
      }

      final loaded = <String, List<GoalDashboardConfig>>{};
      for (final entry in decoded.entries) {
        final goalId = entry.key.toString();
        final value = entry.value;
        if (goalId.isEmpty || value is! List) continue;

        final configs = <GoalDashboardConfig>[];
        final seenIds = <String>{};
        for (final item in value) {
          if (item is Map) {
            final cfg = GoalDashboardConfig.fromJson(
              Map<String, dynamic>.from(item),
            ).copyWith(goalId: goalId);
            if (cfg.id.isNotEmpty && seenIds.add(cfg.id)) {
              configs.add(cfg);
            }
          }
        }
        if (configs.isNotEmpty) {
          loaded[goalId] = List.unmodifiable(configs);
        }
      }

      dashboardsNotifier.value = Map.unmodifiable(loaded);
      AppLogger.info(_tag, 'Loaded dashboards for ${loaded.length} goals');
      return dashboardsNotifier.value;
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to load goal dashboards', e, st);
      dashboardsNotifier.value = const {};
      return dashboardsNotifier.value;
    }
  }

  /// Returns all dashboards for [goal], auto-populating every variant
  /// compatible with [goal]'s shape (plus any saved customizations).
  static List<GoalDashboardConfig> getDashboardsForGoal(Goal goal) {
    final saved = dashboardsNotifier.value[goal.id] ?? const [];
    final eligible = GoalDashboardEligibility.eligibleVariants(goal);
    final result = <GoalDashboardConfig>[];
    final seenIds = <String>{};

    for (final variant in eligible) {
      final defaultId = variant == GoalDashboardVariant.currentProgress
          ? GoalDashboardConfig.defaultCurrentId
          : 'default_${variant.name}';
      final existing = saved.cast<GoalDashboardConfig?>().firstWhere(
            (d) => d?.id == defaultId || d?.variant == variant,
            orElse: () => null,
          );
      if (existing != null) {
        if (seenIds.add(existing.id)) {
          result.add(existing);
        }
      } else {
        seenIds.add(defaultId);
        result.add(
          GoalDashboardEligibility.createWithDefaults(
            id: defaultId,
            goal: goal,
            variant: variant,
          ),
        );
      }
    }

    for (final extra in saved) {
      if (seenIds.add(extra.id)) {
        result.add(extra);
      }
    }
    return result;
  }

  /// Looks up a specific dashboard by [goalId] and [dashboardId].
  static GoalDashboardConfig? findDashboard(Goal goal, String dashboardId) {
    for (final d in getDashboardsForGoal(goal)) {
      if (d.id == dashboardId) return d;
    }
    return null;
  }

  /// Generates a unique dashboard ID for a newly created dashboard.
  static String generateDashboardId() => _uuid.v4().substring(0, 8);

  /// Adds a new dashboard configuration for [goal] and persists it.
  static Future<GoalDashboardConfig> addDashboard(
    Goal goal,
    GoalDashboardConfig config, {
    SharedPreferences? prefsOverride,
  }) async {
    final current = _ensureGoalList(goal);
    final sanitized = config.copyWith(
      goalId: goal.id,
      id: config.id.isEmpty ? generateDashboardId() : config.id,
    );
    final updatedList = [...current, sanitized];
    await _saveForGoal(goal.id, updatedList, prefsOverride: prefsOverride);
    AppLogger.info(
      _tag,
      'Added dashboard id=${sanitized.id} variant=${sanitized.variant.name} goalId=${goal.id}',
    );
    return sanitized;
  }

  /// Updates an existing dashboard configuration for [goal] and persists it.
  static Future<void> updateDashboard(
    Goal goal,
    GoalDashboardConfig updated, {
    SharedPreferences? prefsOverride,
  }) async {
    final current = List<GoalDashboardConfig>.from(_ensureGoalList(goal));
    final idx = current.indexWhere((d) => d.id == updated.id);
    if (idx == -1) {
      current.add(updated.copyWith(goalId: goal.id));
    } else {
      current[idx] = updated.copyWith(goalId: goal.id);
    }
    await _saveForGoal(goal.id, current, prefsOverride: prefsOverride);
    AppLogger.info(
      _tag,
      'Updated dashboard id=${updated.id} variant=${updated.variant.name} goalId=${goal.id}',
    );
  }

  /// Deletes a user-created dashboard (the built-in default cannot be deleted).
  static Future<bool> deleteDashboard(
    Goal goal,
    String dashboardId, {
    SharedPreferences? prefsOverride,
  }) async {
    if (dashboardId == GoalDashboardConfig.defaultCurrentId) {
      AppLogger.warn(_tag, 'Attempted to delete default dashboard for ${goal.id}');
      return false;
    }
    final current = List<GoalDashboardConfig>.from(_ensureGoalList(goal));
    final before = current.length;
    current.removeWhere((d) => d.id == dashboardId);
    if (current.length == before) return false;

    await _saveForGoal(goal.id, current, prefsOverride: prefsOverride);
    AppLogger.info(
      _tag,
      'Deleted dashboard id=$dashboardId goalId=${goal.id}',
    );
    return true;
  }

  /// Clears all saved dashboards (primarily for tests/reset).
  static Future<void> clearAll({SharedPreferences? prefsOverride}) async {
    dashboardsNotifier.value = const {};
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      await prefs.remove(prefKey);
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to clear goal dashboards', e, st);
    }
  }

  static List<GoalDashboardConfig> _ensureGoalList(Goal goal) {
    final saved = dashboardsNotifier.value[goal.id] ?? const [];
    final hasDefault =
        saved.any((d) => d.id == GoalDashboardConfig.defaultCurrentId);
    if (hasDefault) return saved;
    return [
      GoalDashboardEligibility.defaultCurrentDashboard(goal),
      ...saved,
    ];
  }

  static Future<void> _saveForGoal(
    String goalId,
    List<GoalDashboardConfig> configs, {
    SharedPreferences? prefsOverride,
  }) async {
    final nextMap =
        Map<String, List<GoalDashboardConfig>>.from(dashboardsNotifier.value);
    nextMap[goalId] = List.unmodifiable(configs);
    dashboardsNotifier.value = Map.unmodifiable(nextMap);

    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      final encoded = <String, dynamic>{};
      for (final entry in nextMap.entries) {
        encoded[entry.key] = entry.value.map((c) => c.toJson()).toList();
      }
      await prefs.setString(prefKey, jsonEncode(encoded));
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to save goal dashboards', e, st);
    }
  }
}
