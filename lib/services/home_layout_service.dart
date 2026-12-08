import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal_dashboard_models.dart';

/// Section IDs for customizable Home hub widgets.
class HomeSectionIds {
  static const String greeting = 'greeting';
  static const String categoryFilter = 'category_filter';
  static const String quickActions = 'quick_actions';
  static const String overview = 'overview';
  static const String calendar = 'calendar';

  /// Legacy ID preserved for backward compatibility
  static const String activityHub = 'activity_hub';
}

/// Metadata definition for a home screen section.
class HomeSectionDefinition {
  final String id;
  final String title;
  final String description;
  final IconData icon;

  const HomeSectionDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
  });
}

/// User's ordered visibility preference, height sizing, and grid dimension for a section on Home.
class HomeSectionConfig {
  final String id;
  final bool isVisible;
  final double? customHeight;
  final int colSpan; // 1..3 (default 3)
  final int rowSpan; // 1..3 (default 1)

  const HomeSectionConfig({
    required this.id,
    this.isVisible = true,
    this.customHeight,
    this.colSpan = 3,
    this.rowSpan = 1,
  });

  double? get minHeight {
    if (id.startsWith('spacing')) return 24.0;
    return null;
  }

  double? get maxHeight {
    if (id.startsWith('spacing')) return 300.0;
    return null;
  }

  bool get isResizable => id.startsWith('spacing');

  String get title {
    for (final def in HomeLayoutService.definitions) {
      if (def.id == id) return def.title;
    }
    if (id.startsWith('spacing')) return 'Spacing';
    final parsed = HomeLayoutService.parseGoalSection(id);
    if (parsed != null) {
      final customTitle = HomeLayoutService.dashboardTitles[id];
      if (customTitle != null && customTitle.isNotEmpty) return customTitle;
      return HomeLayoutService.goalTitles[parsed.goalId] ?? 'Goal Card';
    }
    return id;
  }

  HomeSectionConfig copyWith({
    String? id,
    bool? isVisible,
    double? customHeight,
    int? colSpan,
    int? rowSpan,
    bool resetHeight = false,
  }) {
    return HomeSectionConfig(
      id: id ?? this.id,
      isVisible: isVisible ?? this.isVisible,
      customHeight: resetHeight ? null : (customHeight ?? this.customHeight),
      colSpan: (colSpan ?? this.colSpan).clamp(1, 3),
      rowSpan: (rowSpan ?? this.rowSpan).clamp(1, 3),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'isVisible': isVisible,
        if (customHeight != null) 'customHeight': customHeight,
        'colSpan': colSpan,
        'rowSpan': rowSpan,
      };

  factory HomeSectionConfig.fromJson(Map<String, dynamic> json) {
    return HomeSectionConfig(
      id: json['id'] as String? ?? '',
      isVisible: json['isVisible'] as bool? ?? true,
      customHeight: (json['customHeight'] as num?)?.toDouble(),
      colSpan: ((json['colSpan'] as num?)?.toInt() ?? 3).clamp(1, 3),
      rowSpan: ((json['rowSpan'] as num?)?.toInt() ?? 1).clamp(1, 3),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeSectionConfig &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          isVisible == other.isVisible &&
          customHeight == other.customHeight &&
          colSpan == other.colSpan &&
          rowSpan == other.rowSpan;

  @override
  int get hashCode =>
      id.hashCode ^
      isVisible.hashCode ^
      (customHeight?.hashCode ?? 0) ^
      colSpan.hashCode ^
      rowSpan.hashCode;
}

/// Service managing layout customization (hiding, adding back, and rearranging elements)
/// for the Home screen.
class HomeLayoutService {
  static const String prefKey = 'home_layout_sections_v2';
  static const String _prefKey = prefKey;

  static const List<HomeSectionDefinition> definitions = [
    HomeSectionDefinition(
      id: HomeSectionIds.greeting,
      title: 'Greeting & Date',
      description: 'Single-row dynamic greeting and current date.',
      icon: Icons.waving_hand_outlined,
    ),
    HomeSectionDefinition(
      id: HomeSectionIds.categoryFilter,
      title: 'Category Filter Bar',
      description: 'Quick horizontal filter to switch between categories.',
      icon: Icons.tune_rounded,
    ),
    HomeSectionDefinition(
      id: HomeSectionIds.quickActions,
      title: 'Quick Actions',
      description: 'Direct Import and Quick Log action buttons.',
      icon: Icons.bolt_rounded,
    ),
    HomeSectionDefinition(
      id: HomeSectionIds.overview,
      title: 'Overview Dashboard',
      description: 'Total logs and streak (Daily, Weekly, Monthly, Yearly).',
      icon: Icons.insights_rounded,
    ),
    HomeSectionDefinition(
      id: HomeSectionIds.calendar,
      title: 'Activity Calendar',
      description: 'Weekly and monthly activity heatmaps with hourly breakdown.',
      icon: Icons.calendar_month_outlined,
    ),
  ];

  static List<HomeSectionConfig> get defaultSections => const [
        HomeSectionConfig(id: HomeSectionIds.greeting, isVisible: true),
        HomeSectionConfig(id: HomeSectionIds.categoryFilter, isVisible: true),
        HomeSectionConfig(id: HomeSectionIds.quickActions, isVisible: true),
        HomeSectionConfig(id: HomeSectionIds.overview, isVisible: true),
        HomeSectionConfig(id: HomeSectionIds.calendar, isVisible: true),
      ];

  static final ValueNotifier<List<HomeSectionConfig>> layoutNotifier =
      ValueNotifier<List<HomeSectionConfig>>(defaultSections);

  static final Map<String, String> goalTitles = <String, String>{};
  static final Map<String, String> dashboardTitles = <String, String>{};

  static const String goalDashPrefix = 'goal_dash_';
  static const String customDashPrefix = 'custom_dash_';

  /// Builds the canonical Home section ID for a custom dashboard.
  static String customDashboardSectionId(String dashboardId) =>
      '$customDashPrefix$dashboardId';

  /// Parses a `custom_dash_<id>` Home section ID into the dashboard ID.
  static String? parseCustomSection(String sectionId) {
    if (!sectionId.startsWith(customDashPrefix)) return null;
    final id = sectionId.substring(customDashPrefix.length);
    return id.isEmpty ? null : id;
  }

  /// Builds the canonical Home section ID for a goal dashboard.
  ///
  /// Uses `goal_<goalId>` for the default Current Progress dashboard to preserve
  /// backward compatibility, and `goal_dash_<goalId>::<dashboardId>` for
  /// additional dashboards.
  static String goalDashboardSectionId(String goalId, String dashboardId) {
    if (dashboardId == GoalDashboardConfig.defaultCurrentId) {
      return 'goal_$goalId';
    }
    return '$goalDashPrefix$goalId::$dashboardId';
  }

  /// Parses a `goal_` or `goal_dash_` Home section ID into `(goalId, dashboardId)`.
  static ({String goalId, String dashboardId})? parseGoalSection(
    String sectionId,
  ) {
    if (sectionId.startsWith(goalDashPrefix)) {
      final rest = sectionId.substring(goalDashPrefix.length);
      final sepIdx = rest.indexOf('::');
      if (sepIdx > 0 && sepIdx + 2 < rest.length) {
        return (
          goalId: rest.substring(0, sepIdx),
          dashboardId: rest.substring(sepIdx + 2),
        );
      }
      return null;
    }
    if (sectionId.startsWith('goal_')) {
      final goalId = sectionId.substring(5);
      if (goalId.isEmpty) return null;
      return (
        goalId: goalId,
        dashboardId: GoalDashboardConfig.defaultCurrentId,
      );
    }
    return null;
  }

  /// Retrieves metadata definition for a given [id].
  static HomeSectionDefinition? getDefinition(String id) {
    if (id.startsWith('spacing')) {
      return const HomeSectionDefinition(
        id: 'spacing',
        title: 'Spacing',
        description: 'Adjustable vertical spacing between cards.',
        icon: Icons.space_bar_rounded,
      );
    }
    final parsed = parseGoalSection(id);
    if (parsed != null) {
      final title = dashboardTitles[id] ??
          goalTitles[parsed.goalId] ??
          'Goal Card';
      return HomeSectionDefinition(
        id: id,
        title: title,
        description: 'Goal dashboard card on your home screen.',
        icon: Icons.track_changes_rounded,
      );
    }
    final customId = parseCustomSection(id);
    if (customId != null) {
      final title = dashboardTitles[id] ?? 'Custom Dashboard';
      return HomeSectionDefinition(
        id: id,
        title: title,
        description: 'Custom dashboard card on your home screen.',
        icon: Icons.dashboard_customize_outlined,
      );
    }
    for (final def in definitions) {
      if (def.id == id) return def;
    }
    return null;
  }

  /// Checks whether a goal is currently pinned/added and visible on Home.
  static bool isGoalAdded(String goalId) {
    return isGoalDashboardAdded(goalId, GoalDashboardConfig.defaultCurrentId);
  }

  /// Checks whether a specific custom dashboard is pinned and visible on Home.
  static bool isCustomDashboardAdded(String dashboardId) {
    final targetId = customDashboardSectionId(dashboardId);
    return layoutNotifier.value.any((s) => s.id == targetId && s.isVisible);
  }

  /// Adds or unhides a custom dashboard card on Home.
  static Future<void> addCustomDashboardSection(
    String dashboardId, {
    String? title,
    int colSpan = 3,
    int rowSpan = 1,
    SharedPreferences? prefsOverride,
  }) async {
    final targetId = customDashboardSectionId(dashboardId);
    if (title != null && title.isNotEmpty) {
      dashboardTitles[targetId] = title;
    }
    final current = List<HomeSectionConfig>.from(layoutNotifier.value);
    final idx = current.indexWhere((s) => s.id == targetId);
    if (idx != -1) {
      current[idx] = current[idx].copyWith(isVisible: true, resetHeight: true);
    } else {
      current.add(
        HomeSectionConfig(
          id: targetId,
          isVisible: true,
          colSpan: colSpan,
          rowSpan: rowSpan,
        ),
      );
    }
    await saveLayout(current, prefsOverride: prefsOverride);
  }

  /// Removes a custom dashboard card from Home.
  static Future<void> removeCustomDashboardSection(
    String dashboardId, {
    SharedPreferences? prefsOverride,
  }) async {
    final targetId = customDashboardSectionId(dashboardId);
    final current = List<HomeSectionConfig>.from(layoutNotifier.value);
    current.removeWhere((s) => s.id == targetId);
    await saveLayout(current, prefsOverride: prefsOverride);
  }

  /// Checks whether a specific goal dashboard is pinned and visible on Home.
  static bool isGoalDashboardAdded(String goalId, String dashboardId) {
    final targetId = goalDashboardSectionId(goalId, dashboardId);
    return layoutNotifier.value.any((s) => s.id == targetId && s.isVisible);
  }

  /// Returns the pinned and visible Home section ID for [goalId] (preferring
  /// [preferredDashboardId] if pinned, otherwise any visible dashboard of that
  /// goal), or `null` if none of the goal's cards are pinned on Home.
  static String? findVisibleGoalSectionId(
    String goalId, {
    String? preferredDashboardId,
  }) {
    if (preferredDashboardId != null && preferredDashboardId.isNotEmpty) {
      final preferredId = goalDashboardSectionId(goalId, preferredDashboardId);
      if (layoutNotifier.value.any((s) => s.id == preferredId && s.isVisible)) {
        return preferredId;
      }
    }
    for (final s in layoutNotifier.value) {
      if (!s.isVisible) continue;
      final parsed = parseGoalSection(s.id);
      if (parsed != null && parsed.goalId == goalId) {
        return s.id;
      }
    }
    return null;
  }

  /// Adds or unhides a goal card section on Home.
  static Future<void> addGoalSection(
    String goalId, {
    String? goalTitle,
    SharedPreferences? prefsOverride,
  }) async {
    await addGoalDashboardSection(
      goalId,
      GoalDashboardConfig.defaultCurrentId,
      title: goalTitle,
      prefsOverride: prefsOverride,
    );
  }

  /// Adds or unhides a specific goal dashboard card on Home.
  static Future<void> addGoalDashboardSection(
    String goalId,
    String dashboardId, {
    String? title,
    int colSpan = 3,
    int rowSpan = 1,
    SharedPreferences? prefsOverride,
  }) async {
    final targetId = goalDashboardSectionId(goalId, dashboardId);
    if (title != null && title.isNotEmpty) {
      if (dashboardId == GoalDashboardConfig.defaultCurrentId) {
        goalTitles[goalId] = title;
      } else {
        dashboardTitles[targetId] = title;
      }
    }
    final current = List<HomeSectionConfig>.from(layoutNotifier.value);
    final idx = current.indexWhere((s) => s.id == targetId);
    if (idx != -1) {
      current[idx] = current[idx].copyWith(isVisible: true, resetHeight: true);
    } else {
      current.add(
        HomeSectionConfig(
          id: targetId,
          isVisible: true,
          colSpan: colSpan,
          rowSpan: rowSpan,
        ),
      );
    }
    await saveLayout(current, prefsOverride: prefsOverride);
  }

  /// Removes a goal card section from Home.
  static Future<void> removeGoalSection(
    String goalId, {
    SharedPreferences? prefsOverride,
  }) async {
    await removeGoalDashboardSection(
      goalId,
      GoalDashboardConfig.defaultCurrentId,
      prefsOverride: prefsOverride,
    );
  }

  /// Removes a specific goal dashboard card section from Home.
  static Future<void> removeGoalDashboardSection(
    String goalId,
    String dashboardId, {
    SharedPreferences? prefsOverride,
  }) async {
    final targetId = goalDashboardSectionId(goalId, dashboardId);
    final current = List<HomeSectionConfig>.from(layoutNotifier.value);
    final idx = current.indexWhere((s) => s.id == targetId);
    if (idx != -1) {
      current.removeAt(idx);
      await saveLayout(current, prefsOverride: prefsOverride);
    }
  }

  /// Loads saved layout order and visibility preferences.
  ///
  /// Merges any newly introduced system sections seamlessly.
  static Future<List<HomeSectionConfig>> loadLayout({SharedPreferences? prefsOverride}) async {
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_prefKey);
      if (rawJson == null || rawJson.trim().isEmpty) {
        layoutNotifier.value = defaultSections;
        return defaultSections;
      }

      final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;
      final loaded = <HomeSectionConfig>[];
      final seenIds = <String>{};

      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final config = HomeSectionConfig.fromJson(item);
          // Handle legacy activity_hub migration
          if (config.id == HomeSectionIds.activityHub) {
            if (!seenIds.contains(HomeSectionIds.overview)) {
              loaded.add(HomeSectionConfig(id: HomeSectionIds.overview, isVisible: config.isVisible));
              seenIds.add(HomeSectionIds.overview);
            }
            if (!seenIds.contains(HomeSectionIds.calendar)) {
              loaded.add(HomeSectionConfig(id: HomeSectionIds.calendar, isVisible: config.isVisible));
              seenIds.add(HomeSectionIds.calendar);
            }
          } else if (config.id.isNotEmpty && getDefinition(config.id) != null) {
            // Prune any legacy invisible spacing or goal sections
            if ((config.id.startsWith('spacing') || config.id.startsWith('goal_')) && !config.isVisible) {
              continue;
            }
            loaded.add(config);
            seenIds.add(config.id);
          }
        }
      }

      // Append any newly added default sections that weren't in user's saved config
      for (final def in defaultSections) {
        if (!seenIds.contains(def.id)) {
          loaded.add(def);
        }
      }

      layoutNotifier.value = List.unmodifiable(loaded);
      return layoutNotifier.value;
    } catch (_) {
      layoutNotifier.value = defaultSections;
      return defaultSections;
    }
  }

  /// Saves the updated layout order and visibility configuration.
  static Future<void> saveLayout(
    List<HomeSectionConfig> sections, {
    SharedPreferences? prefsOverride,
  }) async {
    layoutNotifier.value = List.unmodifiable(sections);
    try {
      final prefs = prefsOverride ?? await SharedPreferences.getInstance();
      final rawJson = jsonEncode(sections.map((s) => s.toJson()).toList());
      await prefs.setString(_prefKey, rawJson);
    } catch (_) {}
  }

  /// Updates vertical height of a resizable section.
  static Future<void> updateSectionHeight(
    String id,
    double height, {
    SharedPreferences? prefsOverride,
  }) async {
    final current = List<HomeSectionConfig>.from(layoutNotifier.value);
    final idx = current.indexWhere((s) => s.id == id);
    if (idx != -1) {
      final config = current[idx];
      final minH = config.minHeight ?? 24.0;
      final maxH = config.maxHeight ?? 650.0;
      current[idx] = config.copyWith(
        customHeight: height.clamp(minH, maxH),
      );
      await saveLayout(current, prefsOverride: prefsOverride);
    }
  }

  /// Adds a new adjustable Spacing section at the end of the layout.
  static Future<String> addSpacingSection({SharedPreferences? prefsOverride}) async {
    final id = 'spacing_${DateTime.now().millisecondsSinceEpoch}';
    final current = List<HomeSectionConfig>.from(layoutNotifier.value);
    current.add(HomeSectionConfig(id: id, isVisible: true, customHeight: 40.0));
    await saveLayout(current, prefsOverride: prefsOverride);
    return id;
  }

  /// Updates dimensions (colSpan and/or rowSpan in [1-3]x[1-3]) for a section.
  static Future<void> updateSectionDimensions(
    String id, {
    int? colSpan,
    int? rowSpan,
    SharedPreferences? prefsOverride,
  }) async {
    final current = List<HomeSectionConfig>.from(layoutNotifier.value);
    final idx = current.indexWhere((s) => s.id == id);
    if (idx != -1) {
      current[idx] = current[idx].copyWith(
        colSpan: colSpan,
        rowSpan: rowSpan,
      );
      await saveLayout(current, prefsOverride: prefsOverride);
    }
  }

  /// Resets home sections back to the pristine default layout.
  static Future<void> resetToDefault({SharedPreferences? prefsOverride}) async {
    await saveLayout(defaultSections, prefsOverride: prefsOverride);
  }
}
