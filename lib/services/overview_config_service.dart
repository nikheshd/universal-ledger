import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/home/overview_card.dart';

/// Manages persistence and configuration for the Overview dashboard card:
/// - Default time period (Daily, Weekly, Monthly, Yearly).
/// - Category-specific selection of numeric fields to aggregate and display.
class OverviewConfigService {
  static const String keyDefaultPeriod = 'overview_default_period';
  static const String keyCategoryNumerics = 'overview_category_numerics_map';

  static const String _keyDefaultPeriod = keyDefaultPeriod;
  static const String _keyCategoryNumerics = keyCategoryNumerics;

  static OverviewPeriod defaultPeriod = OverviewPeriod.daily;
  static Map<String, List<int>> categoryNumerics = {};

  static final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);

  /// Loads overview card settings from SharedPreferences.
  static Future<void> loadConfig({SharedPreferences? prefsOverride}) async {
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      final periodStr = prefs.getString(_keyDefaultPeriod);
      if (periodStr != null) {
        switch (periodStr.toLowerCase()) {
          case 'weekly':
            defaultPeriod = OverviewPeriod.weekly;
            break;
          case 'monthly':
            defaultPeriod = OverviewPeriod.monthly;
            break;
          case 'yearly':
            defaultPeriod = OverviewPeriod.yearly;
            break;
          case 'daily':
          default:
            defaultPeriod = OverviewPeriod.daily;
            break;
        }
      }

      final rawMapJson = prefs.getString(_keyCategoryNumerics);
      if (rawMapJson != null && rawMapJson.trim().isNotEmpty) {
        final decoded = jsonDecode(rawMapJson);
        if (decoded is Map<String, dynamic>) {
          categoryNumerics = decoded.map((key, value) {
            if (value is List) {
              return MapEntry(
                key,
                value.map((e) => (e as num).toInt()).toList(),
              );
            }
            return MapEntry(key, <int>[1]);
          });
        }
      }
      changeNotifier.value++;
    } catch (_) {}
  }

  /// Saves the default period for the Overview card.
  static Future<void> saveDefaultPeriod(
    OverviewPeriod period, {
    SharedPreferences? prefsOverride,
  }) async {
    defaultPeriod = period;
    changeNotifier.value++;
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      await prefs.setString(_keyDefaultPeriod, period.name);
    } catch (_) {}
  }

  /// Retrieves the list of visible numeric indices (1..10) configured for [categoryId].
  ///
  /// Defaults to `[1]` if not explicitly overridden.
  static List<int> getVisibleNumerics(String categoryId) {
    if (categoryNumerics.containsKey(categoryId)) {
      return List<int>.from(categoryNumerics[categoryId]!);
    }
    return [1];
  }

  /// Saves the list of visible numeric indices for [categoryId].
  static Future<void> saveVisibleNumerics(
    String categoryId,
    List<int> fieldIndices, {
    SharedPreferences? prefsOverride,
  }) async {
    categoryNumerics[categoryId] = List<int>.from(fieldIndices);
    changeNotifier.value++;
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      final raw = jsonEncode(categoryNumerics);
      await prefs.setString(_keyCategoryNumerics, raw);
    } catch (_) {}
  }

  /// Resets configuration back to defaults.
  static Future<void> resetToDefault({SharedPreferences? prefsOverride}) async {
    defaultPeriod = OverviewPeriod.daily;
    categoryNumerics = {};
    changeNotifier.value++;
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      await prefs.remove(_keyDefaultPeriod);
      await prefs.remove(_keyCategoryNumerics);
    } catch (_) {}
  }
}
