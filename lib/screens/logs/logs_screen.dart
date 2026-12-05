import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/logs/logs_state.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_event.dart';
import '../../blocs/repetitive_logs/repetitive_logs_state.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/date_header_helper.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/category_picker_modal.dart';
import '../../services/category_order_service.dart';
import 'log_card.dart';
import 'edit_log_bottom_sheet.dart';
import 'quick_log_bottom_sheet.dart';
import 'log_filter_bottom_sheet.dart';
import '../templates/export_logs_modal.dart';

export 'log_card.dart';
export 'edit_log_bottom_sheet.dart';
export 'log_detail_screen.dart';
export 'log_filter_bottom_sheet.dart';

/// The central chronological ledger screen displaying user activity grouped by day.
/// Supports high-performance multi-dimensional filtering, log title search, and
/// selection mode for picking child logs.
class LogsScreen extends StatefulWidget {
  /// Optional template ID to initially filter logs by upon loading.
  final String? initialTemplateId;

  /// Whether this screen is functioning as a multi-selection picker for existing logs.
  final bool isSelectionMode;

  /// Optional log ID to exclude from selection (e.g. current parent log).
  final String? excludeLogId;

  /// Optional list of allowed category template IDs in selection mode.
  final List<String>? allowedTemplateIds;

  /// Initially selected log IDs in selection mode.
  final Set<String>? initialSelectedLogIds;

  /// Whether to open directly in multi-select mode.
  final bool initialMultiSelect;

  /// Optional callback invoked when the user taps the top-bar back button.
  final VoidCallback? onBackPressed;

  /// Creates a [LogsScreen] with an optional [initialTemplateId] filter or selection mode.
  const LogsScreen({
    super.key,
    this.initialTemplateId,
    this.isSelectionMode = false,
    this.excludeLogId,
    this.allowedTemplateIds,
    this.initialSelectedLogIds,
    this.initialMultiSelect = false,
    this.onBackPressed,
  });

  /// Displays [LogsScreen] in a modal sheet for picking existing child logs.
  static Future<Set<String>?> showPicker(
    BuildContext context, {
    required String parentLogId,
    Set<String>? initialSelectedLogIds,
    List<String>? allowedTemplateIds,
  }) {
    final logsBloc = context.read<LogsBloc>();
    final templatesBloc = context.read<TemplatesBloc>();
    TagsBloc? tagsBloc;
    try {
      tagsBloc = context.read<TagsBloc>();
    } catch (_) {}

    return showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider<LogsBloc>.value(value: logsBloc),
          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
        ],
        child: FractionallySizedBox(
          heightFactor: 0.9,
          child: LogsScreen(
            isSelectionMode: true,
            excludeLogId: parentLogId,
            allowedTemplateIds: allowedTemplateIds,
            initialSelectedLogIds: initialSelectedLogIds,
          ),
        ),
      ),
    );
  }

  /// Resets session filters (used for unit testing clean slates).
  @visibleForTesting
  static void resetSessionFilters() => _LogsScreenState.resetSessionFilters();

  /// Listens for external filter triggers (e.g. DayInspectionSheet in Home Calendar).
  static ValueNotifier<LogFilterCriteria?> get externalFilterNotifier => _LogsScreenState.externalFilterNotifier;

  /// Programmatically applies a date and/or category filter to the LogsScreen.
  static void applyExternalFilter({
    DateTimeRange? dateRange,
    String? categoryId,
    Set<String>? selectedTags,
  }) {
    _LogsScreenState.applyExternalFilter(
      dateRange: dateRange,
      categoryId: categoryId,
      selectedTags: selectedTags,
    );
  }

  /// Pre-selects concise logs when navigating to Logs screen from category tab or any tab.
  static void preSelectConcise() {
    _LogsScreenState.preSelectConcise();
  }

  /// Resets session and active filters to default settings.
  static void resetToDefaultFilters() {
    _LogsScreenState.resetToDefaultFilters();
  }

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  late LogFilterCriteria _filterCriteria;
  late Set<String> _selectedLogIds;
  bool _isMultiSelectMode = false;
  bool _isSearchOpen = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  int _selectedTab = 0; // 0 = Logs, 1 = Upcoming
  int _timeExpansionStage = 0; // 0 = Last 7 days, 1 = This Month, 2 = Last 2 Months, 3 = Last 3 Months...

  DateTimeRange? _customDateRange;
  bool _logsDateFilterCleared = false;

  /// Session-level persistent filter state for the main logs screen until app relaunch.
  static LogFilterCriteria? _sessionFilterCriteria;
  static int _sessionTimeExpansionStage = 0;
  static String _sessionSearchQuery = '';
  static int _sessionSelectedTab = 0;
  static DateTimeRange? _sessionCustomDateRange;
  static bool _sessionLogsDateFilterCleared = false;

  /// Listens for external filter triggers (e.g. DayInspectionSheet in Home Calendar).
  static final ValueNotifier<LogFilterCriteria?> externalFilterNotifier = ValueNotifier<LogFilterCriteria?>(null);

  /// Notifier to pre-select concise logs when navigating to Logs screen from category tab or any tab.
  static final ValueNotifier<int> preSelectConciseNotifier = ValueNotifier<int>(0);

  /// Programmatically applies a date and/or category filter to the LogsScreen.
  static void applyExternalFilter({
    DateTimeRange? dateRange,
    String? categoryId,
    Set<String>? selectedTags,
  }) {
    _sessionCustomDateRange = dateRange;
    _sessionLogsDateFilterCleared = false;
    _sessionSelectedTab = 0;
    _sessionSearchQuery = '';
    _sessionFilterCriteria = LogFilterCriteria(
      selectedCategoryIds: categoryId != null ? {categoryId} : {},
      selectedTags: selectedTags ?? const {},
      dateRange: dateRange,
      conciseLogs: true,
    );
    externalFilterNotifier.value = _sessionFilterCriteria;
  }

  /// Notifier triggered to force resetting filters back to system defaults.
  static final ValueNotifier<int> resetToDefaultFiltersNotifier = ValueNotifier<int>(0);

  /// Resets session and active filters to default settings:
  /// Stage 0 date range (Last 7 Days), conciseLogs: true, no category/tag filters.
  static void resetToDefaultFilters() {
    final now = DateTime.now();
    final defaultRange = _getDateRangeForStage(0, now);
    _sessionFilterCriteria = LogFilterCriteria(
      dateRange: defaultRange,
      conciseLogs: true,
    );
    _sessionTimeExpansionStage = 0;
    _sessionSearchQuery = '';
    _sessionCustomDateRange = null;
    _sessionLogsDateFilterCleared = false;
    _sessionSelectedTab = 0;
    resetToDefaultFiltersNotifier.value++;
  }

  /// Pre-selects concise logs when navigating to Logs screen from category tab or any tab.
  static void preSelectConcise() {
    if (_sessionFilterCriteria != null) {
      _sessionFilterCriteria = _sessionFilterCriteria!.copyWith(conciseLogs: true);
    } else {
      _sessionFilterCriteria = const LogFilterCriteria(conciseLogs: true);
    }
    preSelectConciseNotifier.value++;
  }

  /// Resets session filters (used for unit testing clean slates).
  @visibleForTesting
  static void resetSessionFilters() {
    _sessionFilterCriteria = null;
    _sessionTimeExpansionStage = 0;
    _sessionSearchQuery = '';
    _sessionSelectedTab = 0;
    _sessionCustomDateRange = null;
    _sessionLogsDateFilterCleared = false;
    externalFilterNotifier.value = null;
    preSelectConciseNotifier.value = 0;
    resetToDefaultFiltersNotifier.value = 0;
  }

  void _syncSessionFilters() {
    if (widget.initialTemplateId == null && !widget.isSelectionMode) {
      _sessionFilterCriteria = _filterCriteria;
      _sessionTimeExpansionStage = _timeExpansionStage;
      _sessionSearchQuery = _searchController.text;
      _sessionSelectedTab = _selectedTab;
      _sessionCustomDateRange = _customDateRange;
      _sessionLogsDateFilterCleared = _logsDateFilterCleared;
    }
  }

  DateTimeRange? _getActiveDateRange(DateTime now) {
    if (widget.isSelectionMode) return null;
    if (_selectedTab == 1) return null; // Upcoming tab has no date filter
    if (_customDateRange != null) return _customDateRange;
    if (_logsDateFilterCleared) return null;
    return _getDateRangeForStage(_timeExpansionStage, now);
  }

  static DateTimeRange _getDateRangeForStage(int stage, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final end = today;
    DateTime start;

    if (stage == 0) {
      start = today.subtract(const Duration(days: 6));
    } else if (stage == 1) {
      final startOf7Days = today.subtract(const Duration(days: 6));
      final startOfMonth = DateTime(today.year, today.month, 1);
      start = startOfMonth.isBefore(startOf7Days)
          ? startOfMonth
          : DateTime(today.year, today.month - 1, 1);
    } else {
      final monthsBack = stage;
      start = DateTime(today.year, today.month - (monthsBack - 1), 1);
    }

    return DateTimeRange(start: start, end: end);
  }

  String _getNextStageLabel() {
    if (_timeExpansionStage == 0) {
      return 'This Month';
    } else if (_timeExpansionStage == 1) {
      return 'Last 2 Months';
    } else if (_timeExpansionStage == 2) {
      return 'Last 3 Months';
    } else {
      return 'Last ${_timeExpansionStage + 1} Months';
    }
  }

  void _expandTimeWindow() {
    setState(() {
      _timeExpansionStage++;
      _logsDateFilterCleared = false;
      _customDateRange = null;
      final now = DateTime.now();
      final newRange = _getDateRangeForStage(_timeExpansionStage, now);
      _filterCriteria = _filterCriteria.copyWith(dateRange: () => newRange);
    });
    _syncSessionFilters();
  }

  static String _getDateRangeChipLabel(DateTimeRange range) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Past / historical labels
    final expected7Days = today.subtract(const Duration(days: 6));
    if (range.start == expected7Days && range.end == today) {
      return 'Last 7 Days';
    }
    final startOfMonth = DateTime(today.year, today.month, 1);
    if (range.start == startOfMonth && range.end == today) {
      return 'This Month';
    }
    for (int m = 2; m <= 36; m++) {
      final startOfM = DateTime(today.year, today.month - (m - 1), 1);
      if (range.start == startOfM && range.end == today) {
        return 'Last $m Months';
      }
    }

    return LogFilterBottomSheet.formatDateRange(range);
  }

  RepetitiveLogsBloc? _findRepetitiveLogsBloc(BuildContext context) {
    try {
      return context.read<RepetitiveLogsBloc>();
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final defaultDateRange = !widget.isSelectionMode
        ? _getDateRangeForStage(0, now)
        : null;

    if (widget.initialTemplateId != null) {
      if (_sessionFilterCriteria != null &&
          _sessionFilterCriteria!.selectedCategoryIds.contains(widget.initialTemplateId)) {
        _filterCriteria = _sessionFilterCriteria!.copyWith(conciseLogs: true);
        _customDateRange = _sessionCustomDateRange ?? _sessionFilterCriteria!.dateRange;
        _logsDateFilterCleared = _sessionLogsDateFilterCleared;
      } else {
        // Coming from category view: filter by that category specifically with conciseLogs pre-selected
        _filterCriteria = LogFilterCriteria(
          selectedCategoryIds: {widget.initialTemplateId!},
          dateRange: defaultDateRange,
          conciseLogs: true,
        );
      }
      _timeExpansionStage = 0;
      _selectedTab = 0;
    } else if (widget.isSelectionMode) {
      _filterCriteria = const LogFilterCriteria();
      _timeExpansionStage = 0;
      _selectedTab = 0;
    } else {
      // Main logs screen: restore session-persisted filters if available (ensuring conciseLogs is pre-selected)
      if (_sessionFilterCriteria != null) {
        _filterCriteria = _sessionFilterCriteria!.copyWith(conciseLogs: true);
        _timeExpansionStage = _sessionTimeExpansionStage;
        _selectedTab = _sessionSelectedTab;
        _customDateRange = _sessionCustomDateRange;
        _logsDateFilterCleared = _sessionLogsDateFilterCleared;
        if (_sessionSearchQuery.isNotEmpty) {
          _searchController.text = _sessionSearchQuery;
          _isSearchOpen = true;
        }
      } else {
        _filterCriteria = LogFilterCriteria(
          dateRange: defaultDateRange,
          conciseLogs: true,
        );
        _timeExpansionStage = 0;
        _selectedTab = 0;
        _sessionFilterCriteria = _filterCriteria;
        _sessionTimeExpansionStage = _timeExpansionStage;
      }
    }
    _selectedLogIds = Set<String>.from(widget.initialSelectedLogIds ?? {});
    _isMultiSelectMode = widget.initialMultiSelect;

    if (!widget.isSelectionMode) {
      externalFilterNotifier.addListener(_handleExternalFilterNotification);
      preSelectConciseNotifier.addListener(_handlePreSelectConcise);
      resetToDefaultFiltersNotifier.addListener(_handleResetToDefaultFilters);
    }

    CategoryOrderService.loadOrder().then((_) {
      if (mounted) setState(() {});
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _findRepetitiveLogsBloc(context)?.add(const LoadRepetitiveLogsRequested());
      }
    });
  }

  void _handleExternalFilterNotification() {
    final criteria = externalFilterNotifier.value;
    if (criteria == null || !mounted) return;
    setState(() {
      _filterCriteria = criteria;
      _customDateRange = criteria.dateRange;
      _logsDateFilterCleared = false;
      _selectedTab = 0;
      _searchController.clear();
      _isSearchOpen = false;
      _timeExpansionStage = 0;
    });
    _syncSessionFilters();
  }

  void _handleResetToDefaultFilters() {
    if (!mounted || widget.isSelectionMode) return;
    final now = DateTime.now();
    final defaultDateRange = _getDateRangeForStage(0, now);
    setState(() {
      _filterCriteria = LogFilterCriteria(
        dateRange: defaultDateRange,
        conciseLogs: true,
      );
      _timeExpansionStage = 0;
      _selectedTab = 0;
      _customDateRange = null;
      _logsDateFilterCleared = false;
      _searchController.clear();
      _isSearchOpen = false;
      _isMultiSelectMode = false;
      _selectedLogIds.clear();
    });
    _syncSessionFilters();
  }

  void _handleClearAllFilters() {
    if (!mounted || widget.isSelectionMode) return;
    setState(() {
      _filterCriteria = const LogFilterCriteria();
      _timeExpansionStage = 0;
      _selectedTab = 0;
      _customDateRange = null;
      _logsDateFilterCleared = true;
      _searchController.clear();
      _isSearchOpen = false;
      _isMultiSelectMode = false;
      _selectedLogIds.clear();
    });
    _syncSessionFilters();
  }

  void _handlePreSelectConcise() {
    if (!mounted) return;
    if (!_filterCriteria.conciseLogs) {
      setState(() {
        _filterCriteria = _filterCriteria.copyWith(conciseLogs: true);
      });
      _syncSessionFilters();
    }
  }

  @override
  void didUpdateWidget(LogsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTemplateId != oldWidget.initialTemplateId) {
      if (widget.initialTemplateId != null) {
        final now = DateTime.now();
        final defaultDateRange = !widget.isSelectionMode
            ? _getDateRangeForStage(0, now)
            : null;
        setState(() {
          _filterCriteria = LogFilterCriteria(
            selectedCategoryIds: {widget.initialTemplateId!},
            dateRange: defaultDateRange,
            conciseLogs: true,
          );
          _timeExpansionStage = 0;
          _selectedTab = 0;
        });
      } else {
        setState(() {
          if (_sessionFilterCriteria != null) {
            _filterCriteria = _sessionFilterCriteria!.copyWith(conciseLogs: true);
            _timeExpansionStage = _sessionTimeExpansionStage;
            _selectedTab = _sessionSelectedTab;
            if (_sessionSearchQuery.isNotEmpty) {
              _searchController.text = _sessionSearchQuery;
              _isSearchOpen = true;
            }
          }
        });
      }
    }
  }

  @override
  void dispose() {
    if (!widget.isSelectionMode) {
      externalFilterNotifier.removeListener(_handleExternalFilterNotification);
      preSelectConciseNotifier.removeListener(_handlePreSelectConcise);
      resetToDefaultFiltersNotifier.removeListener(_handleResetToDefaultFilters);
    }
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  /// Formats [dt] into human-readable 12-hour time (e.g. `'2:30 PM'`).
  String _formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  /// Formats [dt] into relative day group headers (`'Today (Nov 23)'`, `'Yesterday (Nov 22)'`, etc.).
  String _getDayHeader(DateTime dt) {
    return DateHeaderHelper.formatDayHeader(dt);
  }

  String _selectedCategoryTitle(Map<String, Template> templateMap) {
    if (_filterCriteria.selectedCategoryIds.length == 1) {
      final catId = _filterCriteria.selectedCategoryIds.first;
      if (templateMap.containsKey(catId)) {
        return '${templateMap[catId]!.name} Logs';
      }
    }
    return 'Logs';
  }

  void _openSearch() {
    setState(() => _isSearchOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isSearchOpen) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  void _closeSearch() {
    _searchFocusNode.unfocus();
    setState(() {
      _isSearchOpen = false;
      _searchController.clear();
    });
  }

  Future<void> _openFilterSheet(List<Template> templates, List<Tag> allTags) async {
    _searchFocusNode.unfocus();
    AppHaptics.tap();
    final now = DateTime.now();
    final activeRange = _getActiveDateRange(now);
    final initialCriteria = _filterCriteria.copyWith(dateRange: () => activeRange);

    final result = await LogFilterBottomSheet.show(
      context,
      initialCriteria: initialCriteria,
      templates: templates,
      allTags: allTags,
    );
    if (result != null) {
      setState(() {
        _filterCriteria = result;
        if (result.dateRange != null) {
          _customDateRange = result.dateRange;
          _logsDateFilterCleared = false;
        } else {
          _customDateRange = null;
          if (_selectedTab == 0) {
            _logsDateFilterCleared = true;
          }
        }
      });
      _syncSessionFilters();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    PreferencesState? prefsState;
    try {
      prefsState = context.watch<PreferencesBloc>().state;
    } catch (_) {}
    final autoScrollHorizontal = prefsState?.autoScrollHorizontalLists ?? true;
    final conciseAcrossAll = prefsState?.conciseAcrossAllCategories ?? false;

    final tagsBloc = _findTagsBloc(context);

    return PopScope(
      canPop: !_isMultiSelectMode,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isMultiSelectMode) {
          setState(() {
            _isMultiSelectMode = false;
            _selectedLogIds.clear();
          });
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<TemplatesBloc, TemplatesState>(
            builder: (context, templatesState) {
              final orderedTemplates = CategoryOrderService.sortTemplates(
                templates: templatesState.templates,
                getId: (t) => t.id,
              );
              final templateMap = {for (final t in orderedTemplates) t.id: t};

              Widget buildLogsContent(List<Tag> allTags, RepetitiveLogsState repState) {
                return BlocBuilder<LogsBloc, LogsState>(
                  builder: (context, logsState) {
                  if (logsState.status == LogsStatus.loading && logsState.logs.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (logsState.status == LogsStatus.failure) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: colorScheme.error),
                          const SizedBox(height: 12),
                          Text('Failed to load logs', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () =>
                                context.read<LogsBloc>().add(const LoadLogsRequested()),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  // Precompute filtering criteria for optimal O(1) performance
                  final hasCategoryFilter = _filterCriteria.selectedCategoryIds.isNotEmpty;
                  final categoryFilterSet = _filterCriteria.selectedCategoryIds;
                  final hasTagFilter = _filterCriteria.selectedTags.isNotEmpty;
                  final tagFilterSet = _filterCriteria.selectedTags;
                  final filterUntagged =
                      tagFilterSet.contains('No Tag') || tagFilterSet.contains('no tag');
                  final now = DateTime.now();
                  final logsRange = widget.isSelectionMode
                      ? null
                      : (_customDateRange ??
                          (_logsDateFilterCleared
                              ? null
                              : _getDateRangeForStage(_timeExpansionStage, now)));
                  final hasLogsDateFilter = logsRange != null;
                  final DateTime? logsDateStart = hasLogsDateFilter
                      ? DateTime(
                          logsRange.start.year,
                          logsRange.start.month,
                          logsRange.start.day,
                          0,
                          0,
                          0,
                          0,
                        )
                      : null;
                  final DateTime? logsDateEnd = hasLogsDateFilter
                      ? DateTime(
                          logsRange.end.year,
                          logsRange.end.month,
                          logsRange.end.day,
                          23,
                          59,
                          59,
                          999,
                        )
                      : null;

                  final query = _searchController.text.trim().toLowerCase();
                  final hasSearch = query.isNotEmpty;
                  final logsById = {for (final l in logsState.logs) l.id: l};

                  // Precompute live child counts
                  final Map<String, int> childCounts = {};
                  for (final l in logsState.logs) {
                    if (l.parentLogId != null) {
                      childCounts[l.parentLogId!] = (childCounts[l.parentLogId!] ?? 0) + 1;
                    }
                  }
                  for (final s in logsState.scheduledLogs) {
                    if (s.parentLogId != null) {
                      childCounts[s.parentLogId!] = (childCounts[s.parentLogId!] ?? 0) + 1;
                    }
                  }

                  // Helper to test non-concise filters (selection, category, date, tag, search)
                  bool matchesCriteria(Log log, {bool checkDate = true}) {
                    // 1. Selection mode exclusions
                    if (widget.isSelectionMode) {
                      if (widget.excludeLogId != null && log.id == widget.excludeLogId) {
                        return false;
                      }
                      if (widget.allowedTemplateIds != null &&
                          !widget.allowedTemplateIds!.contains(log.templateId)) {
                        return false;
                      }
                      if ((log.childCount != null && log.childCount! > 0) ||
                          (childCounts[log.id] != null && childCounts[log.id]! > 0)) {
                        return false;
                      }
                    }

                    // 2. Multi-category filter (O(1) Set lookup)
                    if (hasCategoryFilter && !categoryFilterSet.contains(log.templateId)) {
                      return false;
                    }

                    // 3. Date range filter
                    if (checkDate && hasLogsDateFilter) {
                      if (log.logTime.isBefore(logsDateStart!) ||
                          (_customDateRange != null && log.logTime.isAfter(logsDateEnd!))) {
                        return false;
                      }
                    }

                    // 4. Multi-tag filter (O(1) Set lookup)
                    if (hasTagFilter) {
                      bool isTagEmpty(String? t) =>
                          t == null || t.trim().isEmpty || t.trim().toLowerCase() == 'no tag';
                      final tags = [
                        log.tag1,
                        log.tag2,
                        log.tag3,
                        log.tag4,
                        log.tag5,
                        log.tag6,
                        log.tag7,
                        log.tag8,
                        log.tag9,
                        log.tag10,
                      ];
                      final isUntagged = tags.every(isTagEmpty);
                      final matchesUntagged = filterUntagged && isUntagged;
                      bool tagMatches(String? t) {
                        if (t == null || isTagEmpty(t)) return false;
                        if (tagFilterSet.contains(t)) return true;
                        final lt = t.trim().toLowerCase();
                        for (final s in tagFilterSet) {
                          final ls = s.trim().toLowerCase();
                          if (ls == lt) return true;
                          if (ls == 'imported' &&
                              (lt == 'imported' || lt == '⤓' || lt == 'file_download_outlined')) {
                            return true;
                          }
                          if (ls == 'repetitive' &&
                              (lt == 'repetitive' ||
                                  lt == '🔁' ||
                                  lt == 'repeat_rounded' ||
                                  lt == 'repeat')) {
                            return true;
                          }
                        }
                        return false;
                      }

                      final matchesNamedTag = tags.any(tagMatches);
                      if (!matchesUntagged && !matchesNamedTag) {
                        return false;
                      }
                    }

                    // 5. Search: only based on log title for the filtered logs
                    if (hasSearch) {
                      final hasName = log.name != null && log.name!.trim().isNotEmpty;
                      final title = hasName
                          ? log.name!.trim()
                          : (templateMap[log.templateId]?.name ?? '');
                      if (!title.toLowerCase().contains(query)) {
                        return false;
                      }
                    }

                    return true;
                  }

                  // 1. Identify all logs matching non-concise criteria
                  final matchingHistoricalLogIds = <String>{};
                  for (final log in logsState.logs) {
                    if (matchesCriteria(log, checkDate: true)) {
                      matchingHistoricalLogIds.add(log.id);
                    }
                  }

                  // 2. Concise filter: child is hidden ONLY if its parent is part of the filter result
                  bool shouldHideConcise(String? parentLogId, String? repetitiveLogId, String childTemplateId) {
                    if (!_filterCriteria.conciseLogs || parentLogId == null || repetitiveLogId != null) return false;
                    final parent = logsById[parentLogId];
                    if (parent == null || parent.repetitiveLogId != null) return false;
                    if (!matchingHistoricalLogIds.contains(parentLogId)) return false;
                    if (conciseAcrossAll) return true;
                    return parent.templateId == childTemplateId;
                  }

                  // High-performance single-pass filter for historical logs
                  final filteredLogs = logsState.logs.where((log) {
                    if (!matchingHistoricalLogIds.contains(log.id)) {
                      return false;
                    }
                    if (shouldHideConcise(log.parentLogId, log.repetitiveLogId, log.templateId)) {
                      return false;
                    }
                    return true;
                  }).toList();

                  // Apply single-category custom sort (or default logTime desc)
                  final isSingleCategory = _filterCriteria.selectedCategoryIds.length == 1;
                  final effectiveSortField = isSingleCategory ? _filterCriteria.sortField : LogSortField.logTime;
                  final effectiveSortOrder = isSingleCategory ? _filterCriteria.sortOrder : LogSortOrder.desc;

                  double? getNumericValue(Log log, LogSortField field) {
                    switch (field) {
                      case LogSortField.numeric1:
                        return log.numeric1;
                      case LogSortField.numeric2:
                        return log.numeric2;
                      case LogSortField.numeric3:
                        return log.numeric3;
                      case LogSortField.numeric4:
                        return log.numeric4;
                      case LogSortField.numeric5:
                        return log.numeric5;
                      case LogSortField.logTime:
                        return null;
                    }
                  }

                  filteredLogs.sort((a, b) {
                    if (effectiveSortField == LogSortField.logTime) {
                      final cmp = a.logTime.compareTo(b.logTime);
                      return effectiveSortOrder == LogSortOrder.asc ? cmp : -cmp;
                    }

                    final valA = getNumericValue(a, effectiveSortField);
                    final valB = getNumericValue(b, effectiveSortField);
                    if (valA == null && valB == null) {
                      return b.logTime.compareTo(a.logTime);
                    }
                    if (valA == null) return 1;
                    if (valB == null) return -1;

                    final cmp = valA.compareTo(valB);
                    if (cmp == 0) {
                      return b.logTime.compareTo(a.logTime);
                    }
                    return effectiveSortOrder == LogSortOrder.asc ? cmp : -cmp;
                  });

                  final hasOlderLogs = hasLogsDateFilter &&
                      logsState.logs.any((log) {
                        if (!log.logTime.isBefore(logsDateStart!)) return false;
                        if (!matchesCriteria(log, checkDate: false)) return false;
                        final parent = log.parentLogId != null ? logsById[log.parentLogId] : null;
                        if (_filterCriteria.conciseLogs && parent != null && parent.repetitiveLogId == null) {
                          if (matchesCriteria(parent, checkDate: false) &&
                              (conciseAcrossAll || parent.templateId == log.templateId)) {
                            return false;
                          }
                        }
                        return true;
                      });

                  final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

                  bool matchesScheduled(ScheduledLog s) {
                    if (s.scheduledDate.isAfter(endOfToday)) return false;
                    if (hasCategoryFilter && !categoryFilterSet.contains(s.templateId)) return false;
                    if (hasTagFilter) {
                      bool isTagEmpty(String? t) =>
                          t == null || t.trim().isEmpty || t.trim().toLowerCase() == 'no tag';
                      final sTags = [
                        s.tag1,
                        s.tag2,
                        s.tag3,
                        s.tag4,
                        s.tag5,
                        s.tag6,
                        s.tag7,
                        s.tag8,
                        s.tag9,
                        s.tag10,
                      ];
                      final isUntagged = sTags.every(isTagEmpty);
                      final matchesUntagged = filterUntagged && isUntagged;
                      bool tagMatches(String? t) {
                        if (t == null || isTagEmpty(t)) return false;
                        if (tagFilterSet.contains(t)) return true;
                        final lt = t.trim().toLowerCase();
                        for (final st in tagFilterSet) {
                          final lst = st.trim().toLowerCase();
                          if (lst == lt) return true;
                          if (lst == 'imported' &&
                              (lt == 'imported' || lt == '⤓' || lt == 'file_download_outlined')) {
                            return true;
                          }
                          if (lst == 'repetitive' &&
                              (lt == 'repetitive' ||
                                  lt == '🔁' ||
                                  lt == 'repeat_rounded' ||
                                  lt == 'repeat')) {
                            return true;
                          }
                        }
                        return false;
                      }

                      final matchesNamedTag = sTags.any(tagMatches);
                      if (!matchesUntagged && !matchesNamedTag) return false;
                    }
                    if (hasSearch) {
                      final hasName = s.name != null && s.name!.trim().isNotEmpty;
                      final title = hasName ? s.name!.trim() : (templateMap[s.templateId]?.name ?? '');
                      if (!title.toLowerCase().contains(query)) return false;
                    }
                    return true;
                  }

                  final matchingScheduledIds = {
                    for (final s in logsState.scheduledLogs)
                      if (matchesScheduled(s)) s.id
                  };

                  // Precompute due scheduled logs for the Logs tab (hidden when opened from Category View)
                  final dueScheduledLogs = widget.initialTemplateId != null
                      ? <ScheduledLog>[]
                      : (logsState.scheduledLogs.where((s) {
                    if (!matchingScheduledIds.contains(s.id)) return false;
                    if (_filterCriteria.conciseLogs && s.parentLogId != null && s.repetitiveLogId == null) {
                      final parentAppears = matchingScheduledIds.contains(s.parentLogId) || matchingHistoricalLogIds.contains(s.parentLogId);
                      if (parentAppears) {
                        final parentLog = logsById[s.parentLogId];
                        final parentScheduled = logsState.scheduledLogs.where((x) => x.id == s.parentLogId).firstOrNull;
                        final parentTemplateId = parentLog?.templateId ?? parentScheduled?.templateId;
                        if (parentTemplateId != null && (conciseAcrossAll || parentTemplateId == s.templateId)) {
                          return false;
                        }
                      }
                    }
                    return true;
                  }).toList()
                    ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate)));

                  final totalDueCount = dueScheduledLogs.length;

                  final Map<String, int> remainingRepCounts = {};
                  for (final s in logsState.scheduledLogs) {
                    if (s.repetitiveLogId != null) {
                      remainingRepCounts[s.repetitiveLogId!] =
                          (remainingRepCounts[s.repetitiveLogId!] ?? 0) + 1;
                    }
                  }

                  // Precompute upcoming repetitive logs for the Upcoming tab (all active schedules irrespective of date filter)
                  final upcomingSchedules = repState.activeRepetitiveLogs.where((rep) {
                    if (hasCategoryFilter && !categoryFilterSet.contains(rep.templateId)) {
                      return false;
                    }
                    if (hasSearch) {
                      final title = rep.name ?? templateMap[rep.templateId]?.name ?? '';
                      if (!title.toLowerCase().contains(query)) {
                        return false;
                      }
                    }
                    return true;
                  }).toList()
                    ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));

                  // Precompute upcoming standalone scheduled logs for Upcoming tab (excluding child repetitive installments)
                  final upcomingScheduledLogs = logsState.scheduledLogs.where((s) {
                    if (!s.scheduledDate.isAfter(endOfToday)) return false;
                    if (s.repetitiveLogId != null) return false;
                    if (_filterCriteria.conciseLogs && s.parentLogId != null) {
                      final hasParent = logsState.scheduledLogs.any((p) => p.id == s.parentLogId);
                      if (hasParent) return false;
                    }
                    if (hasCategoryFilter && !categoryFilterSet.contains(s.templateId)) return false;
                    if (hasTagFilter) {
                      bool isTagEmpty(String? t) =>
                          t == null || t.trim().isEmpty || t.trim().toLowerCase() == 'no tag';
                      final sTags = [
                        s.tag1,
                        s.tag2,
                        s.tag3,
                        s.tag4,
                        s.tag5,
                        s.tag6,
                        s.tag7,
                        s.tag8,
                        s.tag9,
                        s.tag10,
                      ];
                      final isUntagged = sTags.every(isTagEmpty);
                      final matchesUntagged = filterUntagged && isUntagged;
                      bool tagMatches(String? t) {
                        if (t == null || isTagEmpty(t)) return false;
                        if (tagFilterSet.contains(t)) return true;
                        final lt = t.trim().toLowerCase();
                        for (final st in tagFilterSet) {
                          final lst = st.trim().toLowerCase();
                          if (lst == lt) return true;
                          if (lst == 'imported' &&
                              (lt == 'imported' || lt == '⤓' || lt == 'file_download_outlined')) {
                            return true;
                          }
                          if (lst == 'repetitive' &&
                              (lt == 'repetitive' ||
                                  lt == '🔁' ||
                                  lt == 'repeat_rounded' ||
                                  lt == 'repeat')) {
                            return true;
                          }
                        }
                        return false;
                      }

                      final matchesNamedTag = sTags.any(tagMatches);
                      if (!matchesUntagged && !matchesNamedTag) return false;
                    }
                    if (hasSearch) {
                      final hasName = s.name != null && s.name!.trim().isNotEmpty;
                      final title = hasName ? s.name!.trim() : (templateMap[s.templateId]?.name ?? '');
                      if (!title.toLowerCase().contains(query)) return false;
                    }
                    return true;
                  }).toList()
                    ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));

                  final totalUpcomingCount = upcomingSchedules.length + upcomingScheduledLogs.length;

                  // Group logs by day
                  final Map<String, List<Log>> groupedByDay = {};
                  for (final log in filteredLogs) {
                    final header = _getDayHeader(log.logTime);
                    (groupedByDay[header] ??= []).add(log);
                  }

                  final feedItems = <_LogFeedItem>[
                    if (totalDueCount > 0) ...[
                      _DueHeaderItem(totalDueCount),
                      ...dueScheduledLogs.map((s) => _DueScheduledLogItem(s)),
                    ],
                    if (effectiveSortField != LogSortField.logTime)
                      ...filteredLogs.map((log) => _LogCardItem(log))
                    else
                      for (final entry in groupedByDay.entries) ...[
                        _DayHeaderItem(entry.key),
                        ...entry.value.map((log) => _LogCardItem(log)),
                      ],
                    if (hasOlderLogs) const _ViewMoreItem(),
                  ];

                  return RefreshIndicator(
                    onRefresh: () async {
                      AppHaptics.tap();
                      context.read<LogsBloc>().add(const LoadLogsRequested());
                      _findRepetitiveLogsBloc(context)?.add(const LoadRepetitiveLogsRequested());
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Title / Search bar + Action buttons
                        _buildHeader(
                          context: context,
                          theme: theme,
                          colorScheme: colorScheme,
                          styles: styles,
                          templateMap: templateMap,
                          templates: orderedTemplates,
                          allTags: allTags,
                          filteredLogs: filteredLogs,
                          allLogs: logsState.logs,
                        ),

                        // Top Segmented Tabs: [ Logs (X) ] and [ Upcoming (Y) ]
                        if (!widget.isSelectionMode && !_isMultiSelectMode)
                          _buildTabs(
                            context: context,
                            theme: theme,
                            colorScheme: colorScheme,
                            styles: styles,
                            logsCount: filteredLogs.length + totalDueCount,
                            upcomingCount: totalUpcomingCount,
                          ),

                        // Active Filter Chips Row (replaces old category pills)
                        _buildActiveFiltersRow(
                          context: context,
                          theme: theme,
                          colorScheme: colorScheme,
                          styles: styles,
                          templateMap: templateMap,
                          allTags: allTags,
                          autoScroll: autoScrollHorizontal,
                        ),

                        const SizedBox(height: 4),

                        // Main List View or Empty State
                        Expanded(
                          child: _selectedTab == 1
                              ? (totalUpcomingCount == 0
                                  ? _buildUpcomingEmptyState(
                                      context,
                                      isFiltered: hasCategoryFilter || hasSearch,
                                    )
                                  : _buildUpcomingList(
                                      context: context,
                                      theme: theme,
                                      colorScheme: colorScheme,
                                      styles: styles,
                                      schedules: upcomingSchedules,
                                      scheduledLogs: upcomingScheduledLogs,
                                      templateMap: templateMap,
                                      allTags: allTags,
                                      childCounts: childCounts,
                                      remainingRepCounts: remainingRepCounts,
                                    ))
                              : (filteredLogs.isEmpty && totalDueCount == 0
                                  ? _buildEmptyState(context, hasOlderLogs: hasOlderLogs, colorScheme: colorScheme)
                                  : ListView.builder(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: styles?.spacingMedium ?? 16.0,
                                        vertical: styles?.spacingSmall ?? 8.0,
                                      ),
                                      itemCount: feedItems.length,
                                      itemBuilder: (context, index) {
                                        final item = feedItems[index];
                                        return switch (item) {
                                          _DueHeaderItem(:final count) => Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4.0,
                                                bottom: 8.0,
                                                left: 4.0,
                                              ),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.replay_rounded,
                                                    size: 16,
                                                    color: colorScheme.primary,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    'Due',
                                                    style: theme.textTheme.labelLarge?.copyWith(
                                                      color: colorScheme.primary,
                                                      fontWeight: FontWeight.bold,
                                                      letterSpacing: 0.5,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 1,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: colorScheme.primaryContainer,
                                                      borderRadius: BorderRadius.circular(10),
                                                    ),
                                                    child: Text(
                                                      '$count',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.bold,
                                                        color: colorScheme.onPrimaryContainer,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          _DueScheduledLogItem(:final scheduledLog) => Builder(
                                              builder: (context) {
                                                final template = templateMap[scheduledLog.templateId];
                                                final tempLog = _scheduledLogToTempLog(scheduledLog);
                                                final now = DateTime.now();
                                                final today = DateTime(now.year, now.month, now.day);
                                                final target = DateTime(
                                                  scheduledLog.scheduledDate.year,
                                                  scheduledLog.scheduledDate.month,
                                                  scheduledLog.scheduledDate.day,
                                                );
                                                final isOverdue = target.isBefore(today);
                                                final baseTime = isOverdue
                                                    ? 'Overdue'
                                                    : (scheduledLog.scheduledDate.isAfter(now)
                                                        ? 'Scheduled at ${_formatTime(scheduledLog.scheduledDate)}'
                                                        : 'Due Today');
                                                final timeLabel = scheduledLog.installmentIndex != null
                                                    ? '$baseTime • Installment #${scheduledLog.installmentIndex}'
                                                    : baseTime;
                                                final accent = template?.colorSeed != null
                                                    ? Color(template!.colorSeed!)
                                                    : colorScheme.primary;

                                                final progressBadge = scheduledLog.installmentIndex != null
                                                    ? Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                        decoration: BoxDecoration(
                                                          color: colorScheme.surfaceContainerHighest,
                                                          borderRadius: BorderRadius.circular(8),
                                                        ),
                                                        child: Text(
                                                          '#${scheduledLog.installmentIndex}',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.bold,
                                                            color: colorScheme.onSurfaceVariant,
                                                          ),
                                                        ),
                                                      )
                                                    : null;

                                                return Padding(
                                                  padding: const EdgeInsets.only(bottom: 8.0),
                                                  child: LogCard.fromLog(
                                                    log: tempLog,
                                                    template: template,
                                                    allTags: allTags,
                                                    formattedTime: timeLabel,
                                                    childCount: childCounts[scheduledLog.id] ?? scheduledLog.childCount,
                                                    trailing: progressBadge,
                                                    leading: _buildReloadButton(
                                                      key: Key('confirm_due_log_${scheduledLog.id}'),
                                                      context: context,
                                                      accentColor: accent,
                                                      icon: Icons.check,
                                                      onPressed: () => _confirmScheduledLog(context, scheduledLog, template),
                                                      tooltip: 'Log this entry',
                                                    ),
                                                    onTap: () => _editScheduledLog(context, scheduledLog, template),
                                                  ),
                                                );
                                              },
                                            ),
                                          _DayHeaderItem(:final dayHeader) => Padding(
                                              padding: const EdgeInsets.only(
                                                top: 14.0,
                                                bottom: 8.0,
                                                left: 4.0,
                                              ),
                                              child: Text(
                                                dayHeader,
                                                style: theme.textTheme.labelLarge?.copyWith(
                                                  color: colorScheme.primary,
                                                  fontWeight: FontWeight.bold,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                            ),
                                          _LogCardItem(:final log) => Padding(
                                              padding: const EdgeInsets.only(bottom: 8.0),
                                              child: _buildLogCard(
                                                context,
                                                log,
                                                templateMap[log.templateId],
                                                allTags,
                                                childCount: childCounts[log.id] ?? log.childCount,
                                              ),
                                            ),
                                          _ViewMoreItem() => _buildViewMoreButton(colorScheme),
                                        };
                                      },
                                    )),
                        ),
                        if (_isMultiSelectMode)
                          _buildMultiSelectBottomBar(
                            context: context,
                            theme: theme,
                            colorScheme: colorScheme,
                            styles: styles,
                            filteredLogs: filteredLogs,
                            allLogs: logsState.logs,
                            templateMap: templateMap,
                            templates: orderedTemplates,
                          ),
                      ],
                    ),
                  );
                },
              );
            }

            Widget buildLogsWithRep(List<Tag> allTags) {
              final repBloc = _findRepetitiveLogsBloc(context);
              if (repBloc != null) {
                return BlocBuilder<RepetitiveLogsBloc, RepetitiveLogsState>(
                  bloc: repBloc,
                  builder: (context, repState) => buildLogsContent(allTags, repState),
                );
              }
              return buildLogsContent(allTags, const RepetitiveLogsState());
            }

            if (tagsBloc == null) {
              return buildLogsWithRep(const []);
            }

            return BlocBuilder<TagsBloc, TagsState>(
              bloc: tagsBloc,
              builder: (context, tagsState) => buildLogsWithRep(tagsState.tags),
            );
          },
        ),
      ),
    ),
  );
}

  Widget _buildHeader({
    required BuildContext context,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppStyles? styles,
    required Map<String, Template> templateMap,
    required List<Template> templates,
    required List<Tag> allTags,
    required List<Log> filteredLogs,
    required List<Log> allLogs,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: styles?.spacingMedium ?? 16.0,
        vertical: styles?.spacingSmall ?? 8.0,
      ),
      child: widget.isSelectionMode
          ? _buildSelectionHeader(context, theme, colorScheme, styles, templates, allTags)
          : _isMultiSelectMode
              ? _buildMultiSelectHeader(
                  context: context,
                  theme: theme,
                  colorScheme: colorScheme,
                  styles: styles,
                  filteredLogs: filteredLogs,
                  allLogs: allLogs,
                  templateMap: templateMap,
                  templates: templates,
                  allTags: allTags,
                )
              : _buildStandardHeader(
                  context,
                  theme,
                  colorScheme,
                  styles,
                  templateMap,
                  templates,
                  allTags,
                ),
    );
  }

  Widget _buildMultiSelectHeader({
    required BuildContext context,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppStyles? styles,
    required List<Log> filteredLogs,
    required List<Log> allLogs,
    required Map<String, Template> templateMap,
    required List<Template> templates,
    required List<Tag> allTags,
  }) {
    if (_isSearchOpen) {
      return SizedBox(
        height: 48.0,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                decoration: InputDecoration(
                  hintText: 'Search filtered logs...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    borderSide: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Close search',
              onPressed: _closeSearch,
            ),
            IconButton(
              icon: Badge(
                isLabelVisible: _filterCriteria.isActive,
                label: Text('${_filterCriteria.activeCount}'),
                child: const Icon(Icons.tune_rounded),
              ),
              tooltip: 'Filter logs',
              onPressed: () => _openFilterSheet(templates, allTags),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 48.0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${_selectedLogIds.length} selected',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search logs',
            onPressed: () {
              AppHaptics.tap();
              _openSearch();
            },
          ),
          IconButton(
            key: const Key('filter_button'),
            icon: Badge(
              isLabelVisible: _filterCriteria.isActive,
              label: Text('${_filterCriteria.activeCount}'),
              child: const Icon(Icons.tune_rounded),
            ),
            tooltip: 'Filter logs',
            onPressed: () => _openFilterSheet(templates, allTags),
          ),
          IconButton(
            key: const Key('multi_select_exit_button'),
            icon: const Icon(Icons.close),
            tooltip: 'Exit selection',
            onPressed: () {
              AppHaptics.selection();
              setState(() {
                _isMultiSelectMode = false;
                _selectedLogIds.clear();
              });
            },
          ),
        ],
      ),
    );
  }

  /// Automatically includes all child sub-logs for any selected parent log.
  List<Log> _expandParentLogsWithChildren(List<Log> inputLogs, List<Log> allLogs) {
    final resultIds = inputLogs.map((l) => l.id).toSet();
    bool addedNew = true;
    while (addedNew) {
      addedNew = false;
      for (final log in allLogs) {
        if (log.parentLogId != null && resultIds.contains(log.parentLogId) && !resultIds.contains(log.id)) {
          resultIds.add(log.id);
          addedNew = true;
        }
      }
    }
    return allLogs.where((l) => resultIds.contains(l.id)).toList();
  }

  /// Exports selected or filtered logs across single or multiple categories.
  void _onExportLogs({
    required List<Log> allLogs,
    required List<Log> filteredLogs,
    required Map<String, Template> templateMap,
    required List<Template> templates,
  }) {
    final baseLogs = _selectedLogIds.isNotEmpty
        ? allLogs.where((l) => _selectedLogIds.contains(l.id)).toList()
        : filteredLogs;

    final exportLogs = _expandParentLogsWithChildren(baseLogs, allLogs);

    final targetTemplateIds = exportLogs.map((l) => l.templateId).toSet();
    final exportTemplates = templates.where((t) => targetTemplateIds.contains(t.id)).toList();

    Template? primaryTemplate;
    if (exportTemplates.length == 1) {
      primaryTemplate = exportTemplates.first;
    } else if (widget.initialTemplateId != null && templateMap.containsKey(widget.initialTemplateId)) {
      primaryTemplate = templateMap[widget.initialTemplateId];
    } else if (exportTemplates.isNotEmpty) {
      primaryTemplate = exportTemplates.first;
    }

    ExportLogsModal.show(
      context,
      template: primaryTemplate ?? (templates.isNotEmpty ? templates.first : null),
      templates: exportTemplates.isNotEmpty ? exportTemplates : templates,
      customLogs: exportLogs,
    );
  }

  /// Builds the persistent bottom bar in multi-select mode with:
  /// - Select All square button
  /// - Delete rectangle button
  /// - Export rectangle button
  Widget _buildMultiSelectBottomBar({
    required BuildContext context,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppStyles? styles,
    required List<Log> filteredLogs,
    required List<Log> allLogs,
    required Map<String, Template> templateMap,
    required List<Template> templates,
  }) {
    final selectedCount = _selectedLogIds.length;
    final allSelected = filteredLogs.isNotEmpty && selectedCount == filteredLogs.length;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: styles?.spacingMedium ?? 16.0,
        vertical: styles?.spacingSmall ?? 12.0,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -2),
            blurRadius: 6,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // 1. Select All Square button
            SizedBox(
              width: 48,
              height: 48,
              child: Tooltip(
                message: allSelected ? 'Deselect all' : 'Select all',
                child: OutlinedButton(
                  key: const Key('multi_select_all_toggle_button'),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    ),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  onPressed: () {
                    setState(() {
                      if (allSelected) {
                        _selectedLogIds.clear();
                      } else {
                        _selectedLogIds.addAll(filteredLogs.map((l) => l.id));
                      }
                    });
                  },
                  child: Icon(
                    allSelected ? Icons.deselect_rounded : Icons.select_all_rounded,
                    size: 22,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // 2. Delete Rectangle button
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  key: const Key('multi_select_delete_button'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: Text(
                    selectedCount > 0 ? 'Delete ($selectedCount)' : 'Delete',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: selectedCount > 0
                      ? () => _confirmDeleteSelected(context, allLogs, templateMap)
                      : (filteredLogs.isNotEmpty
                          ? () => _confirmDeleteAll(context, allLogs, filteredLogs, templateMap)
                          : null),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // 3. Export Rectangle button
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton.icon(
                  key: const Key('multi_select_export_button'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    ),
                  ),
                  icon: const Icon(Icons.file_upload_outlined, size: 20),
                  label: const Text(
                    'Export',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => _confirmExport(
                    context: context,
                    allLogs: allLogs,
                    filteredLogs: filteredLogs,
                    templateMap: templateMap,
                    templates: templates,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmExport({
    required BuildContext context,
    required List<Log> allLogs,
    required List<Log> filteredLogs,
    required Map<String, Template> templateMap,
    required List<Template> templates,
  }) async {
    final targetLogs = _selectedLogIds.isNotEmpty
        ? allLogs.where((l) => _selectedLogIds.contains(l.id)).toList()
        : filteredLogs;
    if (targetLogs.isEmpty) return;

    final Map<String, int> countPerCategory = {};
    for (final log in targetLogs) {
      countPerCategory[log.templateId] = (countPerCategory[log.templateId] ?? 0) + 1;
    }

    final totalCount = targetLogs.length;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.file_upload_outlined, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Export $totalCount ${totalCount == 1 ? 'Log' : 'Logs'}?',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to export $totalCount ${totalCount == 1 ? 'log' : 'logs'}?',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              Text(
                'Breakdown by category:',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: countPerCategory.entries.map((entry) {
                    final tpl = templateMap[entry.key];
                    final catName = tpl?.name ?? 'Category';
                    final catIcon = tpl?.icon ?? '📁';
                    final count = entry.value;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                      child: Row(
                        children: [
                          Text(catIcon, style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              catName,
                              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$count ${count == 1 ? 'log' : 'logs'}',
                              style: TextStyle(
                                color: colorScheme.onPrimaryContainer,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Export'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted && context.mounted) {
      _onExportLogs(
        allLogs: allLogs,
        filteredLogs: targetLogs,
        templateMap: templateMap,
        templates: templates,
      );
    }
  }

  Future<void> _confirmDeleteSelected(
    BuildContext context,
    List<Log> allLogs,
    Map<String, Template> templateMap,
  ) async {
    final selectedLogs = allLogs.where((l) => _selectedLogIds.contains(l.id)).toList();
    if (selectedLogs.isEmpty) return;

    // Group count per category
    final Map<String, int> countPerCategory = {};
    for (final log in selectedLogs) {
      countPerCategory[log.templateId] = (countPerCategory[log.templateId] ?? 0) + 1;
    }

    final totalCount = selectedLogs.length;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final logsBloc = context.read<LogsBloc>();
    final messenger = ScaffoldMessenger.of(context);
    bool deleteChildLogs = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.delete_outline, color: colorScheme.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Delete $totalCount ${totalCount == 1 ? 'Log' : 'Logs'}?',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Are you sure you want to permanently delete $totalCount ${totalCount == 1 ? 'log' : 'logs'}?',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                Text(
                  'Breakdown by category:',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: countPerCategory.entries.map((entry) {
                      final tpl = templateMap[entry.key];
                      final catName = tpl?.name ?? 'Category';
                      final catIcon = tpl?.icon ?? '📁';
                      final count = entry.value;

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                        child: Row(
                          children: [
                            Text(catIcon, style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                catName,
                                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: colorScheme.errorContainer.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$count ${count == 1 ? 'log' : 'logs'}',
                                style: TextStyle(
                                  color: colorScheme.error,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: deleteChildLogs,
                  title: const Text('Also delete attached child logs'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (val) {
                    setDialogState(() {
                      deleteChildLogs = val ?? false;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted && context.mounted) {
      final idsToDelete = Set<String>.from(_selectedLogIds);
      if (deleteChildLogs) {
        for (final l in allLogs) {
          if (l.parentLogId != null && _selectedLogIds.contains(l.parentLogId)) {
            idsToDelete.add(l.id);
          }
        }
      }
      logsBloc.add(BatchDeleteLogsRequested(logIds: idsToDelete.toList()));

      setState(() {
        _selectedLogIds.clear();
        _isMultiSelectMode = false;
      });

      final deletedCount = idsToDelete.length;
      AppNotification.show(
        context,
        '$deletedCount ${deletedCount == 1 ? 'log' : 'logs'} deleted',
        messenger: messenger,
      );
    }
  }

  Future<void> _confirmDeleteAll(
    BuildContext context,
    List<Log> allLogs,
    List<Log> filteredLogs,
    Map<String, Template> templateMap,
  ) async {
    if (filteredLogs.isEmpty) return;

    // Group count per category
    final Map<String, int> countPerCategory = {};
    for (final log in filteredLogs) {
      countPerCategory[log.templateId] = (countPerCategory[log.templateId] ?? 0) + 1;
    }

    final totalCount = filteredLogs.length;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final logsBloc = context.read<LogsBloc>();
    final messenger = ScaffoldMessenger.of(context);
    bool deleteChildLogs = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.delete_sweep_outlined, color: colorScheme.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Delete All $totalCount ${totalCount == 1 ? 'Log' : 'Logs'}?',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Are you sure you want to permanently delete all $totalCount ${totalCount == 1 ? 'log' : 'logs'} matching the current view?',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                Text(
                  'Breakdown by category:',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: countPerCategory.entries.map((entry) {
                      final tpl = templateMap[entry.key];
                      final catName = tpl?.name ?? 'Category';
                      final catIcon = tpl?.icon ?? '📁';
                      final count = entry.value;

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                        child: Row(
                          children: [
                            Text(catIcon, style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                catName,
                                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: colorScheme.errorContainer.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$count ${count == 1 ? 'log' : 'logs'}',
                                style: TextStyle(
                                  color: colorScheme.error,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: deleteChildLogs,
                  title: const Text('Also delete attached child logs'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (val) {
                    setDialogState(() {
                      deleteChildLogs = val ?? false;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Delete All'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted && context.mounted) {
      final allIds = Set<String>.from(filteredLogs.map((l) => l.id));
      if (deleteChildLogs) {
        for (final l in allLogs) {
          if (l.parentLogId != null && allIds.contains(l.parentLogId)) {
            allIds.add(l.id);
          }
        }
      }
      logsBloc.add(BatchDeleteLogsRequested(logIds: allIds.toList()));

      setState(() {
        _selectedLogIds.clear();
        _isMultiSelectMode = false;
      });

      final deletedCount = allIds.length;
      AppNotification.show(
        context,
        '$deletedCount ${deletedCount == 1 ? 'log' : 'logs'} deleted',
        messenger: messenger,
      );
    }
  }

  Widget _buildSelectionHeader(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    AppStyles? styles,
    List<Template> templates,
    List<Tag> allTags,
  ) {
    if (_isSearchOpen) {
      return SizedBox(
        height: 48.0,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                decoration: InputDecoration(
                  hintText: 'Search by title...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    borderSide: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Close search',
              onPressed: _closeSearch,
            ),
            IconButton(
              icon: Badge(
                isLabelVisible: _filterCriteria.isActive,
                label: Text('${_filterCriteria.activeCount}'),
                child: const Icon(Icons.tune_rounded),
              ),
              tooltip: 'Filter logs',
              onPressed: () => _openFilterSheet(templates, allTags),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 48.0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Select Logs (${_selectedLogIds.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search logs',
            onPressed: () {
              AppHaptics.tap();
              _openSearch();
            },
          ),
          IconButton(
            key: const Key('filter_button'),
            icon: Badge(
              isLabelVisible: _filterCriteria.isActive,
              label: Text('${_filterCriteria.activeCount}'),
              child: const Icon(Icons.tune_rounded),
            ),
            tooltip: 'Filter logs',
            onPressed: () => _openFilterSheet(templates, allTags),
          ),
          const SizedBox(width: 6),
          FilledButton.icon(
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Attach'),
            onPressed: () => Navigator.of(context).pop(_selectedLogIds),
          ),
        ],
      ),
    );
  }

  Widget _buildStandardHeader(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    AppStyles? styles,
    Map<String, Template> templateMap,
    List<Template> templates,
    List<Tag> allTags,
  ) {
    if (_isSearchOpen) {
      return SizedBox(
        height: 48.0,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                decoration: InputDecoration(
                  hintText: 'Search by title...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    borderSide: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Close search',
              onPressed: _closeSearch,
            ),
            IconButton(
              icon: Badge(
                isLabelVisible: _filterCriteria.isActive,
                label: Text('${_filterCriteria.activeCount}'),
                child: const Icon(Icons.tune_rounded),
              ),
              tooltip: 'Filter logs',
              onPressed: () => _openFilterSheet(templates, allTags),
            ),
          ],
        ),
      );
    }

    final canPopRouter = GoRouter.maybeOf(context)?.canPop() ?? false;
    final canPopNav = Navigator.of(context).canPop();
    final showBackButton = widget.onBackPressed != null ||
        ((widget.initialTemplateId != null || widget.isSelectionMode) && (canPopRouter || canPopNav));

    return SizedBox(
      height: 48.0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showBackButton) ...[
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new, size: 20, color: colorScheme.onSurface),
              onPressed: () {
                if (widget.onBackPressed != null) {
                  widget.onBackPressed!();
                  return;
                }
                final router = GoRouter.maybeOf(context);
                if (router != null && router.canPop()) {
                  router.pop();
                } else if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              _selectedCategoryTitle(templateMap),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search logs',
            onPressed: () {
              AppHaptics.tap();
              _openSearch();
            },
          ),
          IconButton(
            key: const Key('filter_button'),
            icon: Badge(
              isLabelVisible: _filterCriteria.isActive,
              label: Text('${_filterCriteria.activeCount}'),
              child: const Icon(Icons.tune_rounded),
            ),
            tooltip: 'Filter logs',
            onPressed: () => _openFilterSheet(templates, allTags),
          ),
          if (!widget.isSelectionMode) ...[
            const SizedBox(width: 6),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.primary,
              ),
              child: IconButton(
                key: const Key('logs_screen_add_button'),
                icon: Icon(Icons.add, color: colorScheme.onPrimary, size: 20),
                tooltip: 'Add Log',
                padding: EdgeInsets.zero,
                onPressed: () async {
                AppHaptics.tap();
                Template? template;
                if (_filterCriteria.selectedCategoryIds.length == 1) {
                  final catId = _filterCriteria.selectedCategoryIds.first;
                  template = templateMap[catId];
                }
                if (template != null) {
                  QuickLogBottomSheet.show(context, template: template);
                } else if (templates.isNotEmpty) {
                  final sorted = CategoryOrderService.sortTemplates(
                    templates: templates,
                    getId: (t) => t.id,
                  );
                  final picked = await CategoryPickerModal.show(
                    context,
                    templates: sorted,
                    title: 'Select Category for Log',
                  );
                  if (!mounted || picked == null) return;
                  QuickLogBottomSheet.show(this.context, template: picked);
                }
              },
            ),
          ),
        ],
      ],
    ),
  );
}

  /// Displays separated horizontal scrollable rows for active filters:
  /// Row 1: [date range] (if active)
  /// Row 2: Category: [selected ones] (if active)
  /// Row 3: Tags: [selected ones] (if active)
  Widget _buildActiveFiltersRow({
    required BuildContext context,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppStyles? styles,
    required Map<String, Template> templateMap,
    required List<Tag> allTags,
    required bool autoScroll,
  }) {
    final now = DateTime.now();
    final activeDate = _getActiveDateRange(now);
    final hasDate = activeDate != null;
    final hasCategory = _filterCriteria.selectedCategoryIds.isNotEmpty;
    final hasTags = _filterCriteria.selectedTags.isNotEmpty;
    final isSingleCategory = _filterCriteria.selectedCategoryIds.length == 1;
    final isCustomSort = isSingleCategory && _filterCriteria.isCustomSort;
    final hasConcise = _filterCriteria.conciseLogs;

    if (!hasDate && !hasCategory && !hasTags && !isCustomSort && !hasConcise) {
      return const SizedBox.shrink();
    }

    final rowPadding = EdgeInsets.symmetric(horizontal: styles?.spacingMedium ?? 16.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. DATE RANGE & CONCISE ROW (if date range or concise filter is active)
          if (hasDate || hasConcise)
            SizedBox(
              height: 34,
              child: _AutoScrollHorizontalRow(
                autoScroll: autoScroll,
                padding: rowPadding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasDate)
                      InputChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        avatar: Icon(Icons.calendar_month, size: 14, color: colorScheme.primary),
                        label: Text(_getDateRangeChipLabel(activeDate)),
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                        backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.35),
                        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.35)),
                        deleteIcon: Icon(Icons.close, size: 14, color: colorScheme.primary),
                        onDeleted: () {
                          setState(() {
                            _logsDateFilterCleared = true;
                            _customDateRange = null;
                            _filterCriteria = _filterCriteria.copyWith(dateRange: () => null);
                          });
                          _syncSessionFilters();
                        },
                      ),
                    if (hasConcise) ...[
                      if (hasDate) const SizedBox(width: 8),
                      InputChip(
                        key: const Key('active_concise_chip'),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        avatar: Icon(Icons.compress_rounded, size: 14, color: colorScheme.primary),
                        label: const Text('Concise'),
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                        backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.35),
                        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.35)),
                        deleteIcon: Icon(Icons.close, size: 14, color: colorScheme.primary),
                        onDeleted: () {
                          setState(() {
                            _filterCriteria = _filterCriteria.copyWith(conciseLogs: false);
                          });
                          _syncSessionFilters();
                        },
                      ),
                    ],
                    const SizedBox(width: 8),
                    Center(
                      child: ActionChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        avatar: Icon(Icons.close, size: 12, color: colorScheme.error),
                        label: Text(
                          'Clear all',
                          style: TextStyle(
                            fontSize: 11,
                            color: colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: colorScheme.errorContainer.withValues(alpha: 0.2),
                        side: BorderSide(color: colorScheme.error.withValues(alpha: 0.3)),
                        onPressed: _handleClearAllFilters,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if ((hasDate || hasConcise) && (hasCategory || hasTags)) const SizedBox(height: 3),

          // 2. CATEGORY ROW (only if categories are selected, sorted according to custom order)
          if (hasCategory)
            Builder(builder: (context) {
              final orderedSelectedCatIds = CategoryOrderService.sortTemplates(
                templates: _filterCriteria.selectedCategoryIds
                    .map((id) => templateMap[id])
                    .whereType<Template>()
                    .toList(),
                getId: (t) => t.id,
              ).map((t) => t.id).toList();
              final allOrderedCatIds = [
                ...orderedSelectedCatIds,
                ..._filterCriteria.selectedCategoryIds.where((id) => !orderedSelectedCatIds.contains(id)),
              ];

              return SizedBox(
                height: 34,
                child: _AutoScrollHorizontalRow(
                  autoScroll: autoScroll,
                  padding: rowPadding,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: Center(
                          child: Text(
                            'Category:',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      ...allOrderedCatIds.map((catId) {
                        final tpl = templateMap[catId];
                        final accentColor = tpl?.colorSeed != null
                            ? Color(tpl!.colorSeed!)
                            : colorScheme.primary;

                        return Padding(
                          padding: const EdgeInsets.only(right: 6.0),
                          child: InputChip(
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            avatar: Text(tpl?.icon ?? '📁', style: const TextStyle(fontSize: 12)),
                            label: Text(tpl?.name ?? 'Category'),
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: accentColor,
                            ),
                            backgroundColor: accentColor.withValues(alpha: 0.15),
                            side: BorderSide(color: accentColor.withValues(alpha: 0.35)),
                            deleteIcon: Icon(Icons.close, size: 14, color: accentColor),
                            onDeleted: () {
                              setState(() {
                                final updated =
                                    Set<String>.from(_filterCriteria.selectedCategoryIds)..remove(catId);
                                _filterCriteria = _filterCriteria.copyWith(
                                  selectedCategoryIds: updated,
                                  sortField: updated.length == 1 ? _filterCriteria.sortField : LogSortField.logTime,
                                  sortOrder: updated.length == 1 ? _filterCriteria.sortOrder : LogSortOrder.desc,
                                );
                              });
                              _syncSessionFilters();
                            },
                          ),
                        );
                      }),
                      // If top (date/concise) row was not rendered, place "Clear all" here
                      if (!hasDate && !hasConcise)
                        Padding(
                          padding: const EdgeInsets.only(left: 4.0),
                          child: Center(
                            child: ActionChip(
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              avatar: Icon(Icons.close, size: 12, color: colorScheme.error),
                              label: Text(
                                'Clear all',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              backgroundColor: colorScheme.errorContainer.withValues(alpha: 0.2),
                              side: BorderSide(color: colorScheme.error.withValues(alpha: 0.3)),
                              onPressed: _handleClearAllFilters,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),

          if (hasCategory && hasTags) const SizedBox(height: 3),

          // 3. TAGS ROW (only if tags are selected)
          if (hasTags)
            SizedBox(
              height: 34,
              child: _AutoScrollHorizontalRow(
                autoScroll: autoScroll,
                padding: rowPadding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: Center(
                        child: Text(
                          'Tags:',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    ..._filterCriteria.selectedTags.map((tagName) {
                      final lName = tagName.trim().toLowerCase();
                      final isImported = lName == 'imported' || lName == '⤓' || lName == 'file_download_outlined';
                      final isRepetitive = lName == 'repetitive' || lName == '🔁' || lName == 'repeat_rounded' || lName == 'repeat';

                      // Find matching tag definition in allTags
                      Tag? matchedTag;
                      for (final t in allTags) {
                        if (t.name.trim().toLowerCase() == lName) {
                          matchedTag = t;
                          break;
                        }
                      }

                      final iconStr = matchedTag?.icon?.trim();
                      final Widget avatarWidget;
                      if (isImported || iconStr == 'file_download_outlined' || iconStr == '⤓') {
                        avatarWidget = Icon(Icons.file_download_outlined, size: 13, color: colorScheme.secondary);
                      } else if (isRepetitive || iconStr == 'repeat_rounded' || iconStr == '🔁') {
                        avatarWidget = Icon(Icons.repeat_rounded, size: 13, color: colorScheme.secondary);
                      } else if (iconStr != null && iconStr.isNotEmpty) {
                        avatarWidget = Text(iconStr, style: const TextStyle(fontSize: 12));
                      } else {
                        avatarWidget = const Text('🏷️', style: TextStyle(fontSize: 12));
                      }

                      return Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: InputChip(
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          avatar: avatarWidget,
                          label: Text(tagName),
                          labelStyle: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.secondary,
                          ),
                          backgroundColor: colorScheme.secondaryContainer.withValues(alpha: 0.45),
                          side: BorderSide(color: colorScheme.secondary.withValues(alpha: 0.35)),
                          deleteIcon: Icon(Icons.close, size: 14, color: colorScheme.secondary),
                          onDeleted: () {
                            setState(() {
                              final updated =
                                  Set<String>.from(_filterCriteria.selectedTags)..remove(tagName);
                              _filterCriteria = _filterCriteria.copyWith(selectedTags: updated);
                            });
                            _syncSessionFilters();
                          },
                        ),
                      );
                    }),
                    // If neither top (date/concise) nor category row was rendered (only tags active), place "Clear all" here
                    if (!hasDate && !hasConcise && !hasCategory)
                      Padding(
                        padding: const EdgeInsets.only(left: 4.0),
                        child: Center(
                          child: ActionChip(
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            avatar: Icon(Icons.close, size: 12, color: colorScheme.error),
                            label: Text(
                              'Clear all',
                              style: TextStyle(
                                fontSize: 11,
                                color: colorScheme.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: colorScheme.errorContainer.withValues(alpha: 0.2),
                            side: BorderSide(color: colorScheme.error.withValues(alpha: 0.3)),
                            onPressed: _handleClearAllFilters,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          if (isCustomSort) ...[
            if (hasDate || hasConcise || hasCategory || hasTags) const SizedBox(height: 3),
            // 4. SORT ROW (only if single category and custom sort is active)
            SizedBox(
              height: 34,
              child: _AutoScrollHorizontalRow(
                autoScroll: autoScroll,
                padding: rowPadding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: Center(
                        child: Text(
                          'Sort:',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    InputChip(
                      key: const Key('active_sort_chip'),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      avatar: Icon(
                        _filterCriteria.sortOrder == LogSortOrder.asc
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded,
                        size: 14,
                        color: colorScheme.primary,
                      ),
                      label: Text(_getSortChipLabel(templateMap[_filterCriteria.selectedCategoryIds.first])),
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.primary,
                      ),
                      backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.35),
                      side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.35)),
                      deleteIcon: Icon(Icons.close, size: 14, color: colorScheme.primary),
                      onDeleted: () {
                        setState(() {
                          _filterCriteria = _filterCriteria.copyWith(
                            sortField: LogSortField.logTime,
                            sortOrder: LogSortOrder.desc,
                          );
                        });
                        _syncSessionFilters();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getSortChipLabel(Template? template) {
    final orderSuffix = _filterCriteria.sortOrder == LogSortOrder.asc ? 'Asc' : 'Desc';
    String fieldName;
    switch (_filterCriteria.sortField) {
      case LogSortField.logTime:
        fieldName = 'Log Time';
        break;
      case LogSortField.numeric1:
        fieldName = template?.numeric1Label?.trim().isNotEmpty == true
            ? template!.numeric1Label!
            : 'Numeric 1';
        break;
      case LogSortField.numeric2:
        fieldName = template?.numeric2Label?.trim().isNotEmpty == true
            ? template!.numeric2Label!
            : 'Numeric 2';
        break;
      case LogSortField.numeric3:
        fieldName = template?.numeric3Label?.trim().isNotEmpty == true
            ? template!.numeric3Label!
            : 'Numeric 3';
        break;
      case LogSortField.numeric4:
        fieldName = template?.numeric4Label?.trim().isNotEmpty == true
            ? template!.numeric4Label!
            : 'Numeric 4';
        break;
      case LogSortField.numeric5:
        fieldName = template?.numeric5Label?.trim().isNotEmpty == true
            ? template!.numeric5Label!
            : 'Numeric 5';
        break;
    }
    return '$fieldName ($orderSuffix)';
  }

  TagsBloc? _findTagsBloc(BuildContext context) {
    try {
      return context.read<TagsBloc>();
    } catch (_) {
      return null;
    }
  }

  Widget _buildLogCard(
    BuildContext context,
    Log log,
    Template? template,
    List<Tag> allTags, {
    int? childCount,
  }) {
    if (widget.isSelectionMode || _isMultiSelectMode) {
      final isSelected = _selectedLogIds.contains(log.id);
      return InkWell(
        borderRadius: BorderRadius.circular(14.0),
        onTap: () {
          _searchFocusNode.unfocus();
          AppHaptics.selection();
          setState(() {
            if (isSelected) {
              _selectedLogIds.remove(log.id);
            } else {
              _selectedLogIds.add(log.id);
            }
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.0),
          child: Row(
            children: [
              Checkbox(
                value: isSelected,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.0)),
                onChanged: (val) {
                  _searchFocusNode.unfocus();
                  AppHaptics.selection();
                  setState(() {
                    if (val == true) {
                      _selectedLogIds.add(log.id);
                    } else {
                      _selectedLogIds.remove(log.id);
                    }
                  });
                },
              ),
              Expanded(
                child: IgnorePointer(
                  child: LogCard.fromLog(
                    log: log,
                    template: template,
                    allTags: allTags,
                    formattedTime: _formatTime(log.logTime),
                    childCount: childCount,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onLongPress: () {
        AppHaptics.heavy();
        setState(() {
          _isMultiSelectMode = true;
          _selectedLogIds.add(log.id);
        });
      },
      child: LogCard.fromLog(
        log: log,
        template: template,
        allTags: allTags,
        formattedTime: _formatTime(log.logTime),
        onTap: () {
          _searchFocusNode.unfocus();
          AppHaptics.tap();
          EditLogBottomSheet.show(context, log: log, template: template);
        },
        childCount: childCount,
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    bool hasOlderLogs = false,
    ColorScheme? colorScheme,
  }) {
    final theme = Theme.of(context);
    final colors = colorScheme ?? theme.colorScheme;
    final isFiltered =
        _filterCriteria.isActive || _searchController.text.trim().isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFiltered ? Icons.search_off_rounded : Icons.receipt_long_outlined,
                size: 40,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isFiltered ? 'No matching logs' : 'No logs found',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? (hasOlderLogs
                      ? 'No logs recorded in this period. Tap below to expand your view.'
                      : 'Try clearing or adjusting your search and filters to see more results.')
                  : 'Your ledger is empty. Go to the Categories tab and tap the + button to log an entry.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (hasOlderLogs) ...[
              const SizedBox(height: 16),
              _buildViewMoreButton(colors),
            ],
            if (isFiltered) ...[
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.clear_all, size: 18),
                label: const Text('Reset Search & Filters'),
                onPressed: _handleResetToDefaultFilters,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildViewMoreButton(ColorScheme colorScheme) {
    final nextLabel = _getNextStageLabel();
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 24.0),
      child: Center(
        child: OutlinedButton.icon(
          key: const Key('logs_view_more_button'),
          icon: Icon(Icons.history, size: 16, color: colorScheme.primary),
          label: Text(
            'View More ($nextLabel)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: colorScheme.primary,
            ),
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.5)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          onPressed: _expandTimeWindow,
        ),
      ),
    );
  }

  Widget _buildTabs({
    required BuildContext context,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppStyles? styles,
    required int logsCount,
    required int upcomingCount,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: styles?.spacingMedium ?? 16.0,
        vertical: 4.0,
      ),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment<int>(
              value: 0,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Logs', style: TextStyle(fontWeight: FontWeight.w600)),
                  if (logsCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: _selectedTab == 0
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$logsCount',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _selectedTab == 0
                              ? colorScheme.onPrimary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              icon: const Icon(Icons.receipt_long_outlined, size: 16),
            ),
            ButtonSegment<int>(
              value: 1,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Upcoming', style: TextStyle(fontWeight: FontWeight.w600)),
                  if (upcomingCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: _selectedTab == 1
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$upcomingCount',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _selectedTab == 1
                              ? colorScheme.onPrimary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              icon: const Icon(Icons.event_repeat_rounded, size: 16),
            ),
          ],
          selected: {_selectedTab},
          onSelectionChanged: (newSelection) {
            AppHaptics.selection();
            setState(() {
              _selectedTab = newSelection.first;
              final now = DateTime.now();
              final activeRange = _getActiveDateRange(now);
              _filterCriteria = _filterCriteria.copyWith(dateRange: () => activeRange);
            });
            _syncSessionFilters();
          },
        ),
      ),
    );
  }

  Widget _buildUpcomingList({
    required BuildContext context,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppStyles? styles,
    required List<RepetitiveLog> schedules,
    required List<ScheduledLog> scheduledLogs,
    required Map<String, Template> templateMap,
    required List<Tag> allTags,
    required Map<String, int> childCounts,
    required Map<String, int> remainingRepCounts,
  }) {
    final items = <_UpcomingFeedItem>[
      ...schedules.map((s) => _UpcomingRepItem(s)),
      ...scheduledLogs.map((s) => _UpcomingScheduledLogItem(s)),
    ]..sort((a, b) => a.date.compareTo(b.date));

    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: styles?.spacingMedium ?? 16.0,
        vertical: styles?.spacingSmall ?? 8.0,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return switch (item) {
          _UpcomingRepItem(:final schedule) => Builder(
              builder: (context) {
                final template = templateMap[schedule.templateId];
                final tempLog = _repetitiveLogToTempLog(schedule);
                final dueDesc = _formatUpcomingDueDate(schedule.nextDueDate);
                final timeText =
                    '${schedule.frequency[0].toUpperCase()}${schedule.frequency.substring(1)} • $dueDesc';
                final accent = template?.colorSeed != null
                    ? Color(template!.colorSeed!)
                    : colorScheme.primary;

                final leftCount = remainingRepCounts[schedule.id] ?? 0;
                final progressBadge = Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$leftCount left',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: LogCard.fromLog(
                    log: tempLog,
                    template: template,
                    allTags: allTags,
                    formattedTime: timeText,
                    trailing: progressBadge,
                    leading: _buildReloadButton(
                      key: Key('upcoming_reload_button_${schedule.id}'),
                      context: context,
                      accentColor: accent,
                      icon: Icons.replay_rounded,
                      onPressed: () => _logRepetitiveInstallment(schedule),
                      tooltip: 'Log installment #${schedule.completedCount + 1} now',
                    ),
                    onTap: () => _editRepetitiveSchedule(context, schedule, template),
                  ),
                );
              },
            ),
          _UpcomingScheduledLogItem(:final scheduledLog) => Builder(
              builder: (context) {
                final template = templateMap[scheduledLog.templateId];
                final tempLog = _scheduledLogToTempLog(scheduledLog);
                final dueDesc = _formatUpcomingDueDate(scheduledLog.scheduledDate);
                final accent = template?.colorSeed != null
                    ? Color(template!.colorSeed!)
                    : colorScheme.primary;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: LogCard.fromLog(
                    log: tempLog,
                    template: template,
                    allTags: allTags,
                    formattedTime: dueDesc,
                    childCount: childCounts[scheduledLog.id] ?? scheduledLog.childCount,
                    trailing: null,
                    leading: _buildReloadButton(
                      key: Key('confirm_upcoming_log_${scheduledLog.id}'),
                      context: context,
                      accentColor: accent,
                      icon: Icons.check,
                      onPressed: () => _confirmScheduledLog(context, scheduledLog, template),
                      tooltip: 'Log now (mark completed)',
                    ),
                    onTap: () => _editScheduledLog(context, scheduledLog, template),
                  ),
                );
              },
            ),
        };
      },
    );
  }

  Widget _buildUpcomingEmptyState(
    BuildContext context, {
    required bool isFiltered,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFiltered ? Icons.search_off_rounded : Icons.event_available_rounded,
                size: 40,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isFiltered ? 'No matching upcoming logs' : 'No upcoming logs',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Try clearing or adjusting your search and filters to see more upcoming logs.'
                  : 'Logs scheduled for future dates or repeating schedules will appear here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReloadButton({
    required BuildContext context,
    required Color accentColor,
    required VoidCallback onPressed,
    String tooltip = 'Log now',
    IconData icon = Icons.check,
    Key? key,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        key: key,
        color: colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.0),
          side: BorderSide(
            color: colorScheme.primary.withValues(alpha: 0.6),
            width: 1.2,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10.0),
          onTap: onPressed,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: Icon(
                icon,
                size: 20,
                color: colorScheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _confirmScheduledLog(
    BuildContext context,
    ScheduledLog scheduledLog,
    Template? template,
  ) {
    _searchFocusNode.unfocus();
    context.read<LogsBloc>().add(
          ConfirmScheduledLogRequested(scheduledLog.id),
        );
    try {
      final repBloc = _findRepetitiveLogsBloc(context);
      repBloc?.add(const LoadRepetitiveLogsRequested());
    } catch (_) {}

    AppNotification.show(context, '1 log created');
  }

  void _editScheduledLog(
    BuildContext context,
    ScheduledLog scheduledLog,
    Template? template,
  ) {
    if (scheduledLog.repetitiveLogId != null) {
      AppNotification.show(
        context,
        'Edit the parent repetitive log to modify scheduled occurrences',
      );
      return;
    }

    Template? targetTemplate = template;
    if (targetTemplate == null) {
      try {
        final templatesBloc = context.read<TemplatesBloc>();
        final matches = templatesBloc.state.templates.where((t) => t.id == scheduledLog.templateId);
        if (matches.isNotEmpty) {
          targetTemplate = matches.first;
        }
      } catch (_) {}
    }

    targetTemplate ??= Template(
      id: scheduledLog.templateId,
      name: scheduledLog.name ?? 'Scheduled Entry',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    _searchFocusNode.unfocus();
    QuickLogBottomSheet.show(
      context,
      template: targetTemplate,
      existingScheduledLog: scheduledLog,
    );
  }

  Log _scheduledLogToTempLog(ScheduledLog s) {
    return Log(
      id: s.id,
      templateId: s.templateId,
      name: s.name,
      logTime: s.scheduledDate,
      numeric1: s.numeric1,
      numeric2: s.numeric2,
      numeric3: s.numeric3,
      numeric4: s.numeric4,
      numeric5: s.numeric5,
      numeric6: s.numeric6,
      numeric7: s.numeric7,
      numeric8: s.numeric8,
      numeric9: s.numeric9,
      numeric10: s.numeric10,
      string1: s.string1,
      string2: s.string2,
      string3: s.string3,
      tag1: s.tag1,
      tag2: s.tag2,
      tag3: s.tag3,
      tag4: s.tag4,
      tag5: s.tag5,
      tag6: s.tag6,
      tag7: s.tag7,
      tag8: s.tag8,
      tag9: s.tag9,
      tag10: s.tag10,
      parentLogId: s.parentLogId,
      repetitiveLogId: s.repetitiveLogId,
      installmentIndex: s.installmentIndex,
      childCount: s.childCount,
      metadataJson: s.metadataJson,
      createdAt: s.createdAt,
      updatedAt: s.updatedAt,
    );
  }

  Log _repetitiveLogToTempLog(RepetitiveLog rep) {
    final otherTags = [
      rep.tag1,
      rep.tag2,
      rep.tag3,
      rep.tag4,
      rep.tag5,
      rep.tag6,
      rep.tag7,
      rep.tag8,
      rep.tag9,
      rep.tag10,
    ]
        .where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'repetitive')
        .cast<String>()
        .toList();
    final tagList = ['Repetitive', ...otherTags.take(9)];

    return Log(
      id: rep.id,
      templateId: rep.templateId,
      name: rep.name,
      logTime: rep.nextDueDate,
      numeric1: rep.numeric1,
      numeric2: rep.numeric2,
      numeric3: rep.numeric3,
      numeric4: rep.numeric4,
      numeric5: rep.numeric5,
      numeric6: rep.numeric6,
      numeric7: rep.numeric7,
      numeric8: rep.numeric8,
      numeric9: rep.numeric9,
      numeric10: rep.numeric10,
      string1: rep.string1,
      tag1: tagList.isNotEmpty ? tagList[0] : 'Repetitive',
      tag2: tagList.length > 1 ? tagList[1] : null,
      tag3: tagList.length > 2 ? tagList[2] : null,
      tag4: tagList.length > 3 ? tagList[3] : null,
      tag5: tagList.length > 4 ? tagList[4] : null,
      tag6: tagList.length > 5 ? tagList[5] : null,
      tag7: tagList.length > 6 ? tagList[6] : null,
      tag8: tagList.length > 7 ? tagList[7] : null,
      tag9: tagList.length > 8 ? tagList[8] : null,
      tag10: tagList.length > 9 ? tagList[9] : null,
      createdAt: rep.createdAt,
      updatedAt: rep.updatedAt,
    );
  }

  String _formatUpcomingDueDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = target.difference(today).inDays;

    if (diffDays < 0) {
      return 'Overdue';
    } else if (diffDays == 0) {
      return 'Due Today';
    } else if (diffDays == 1) {
      return 'Tomorrow';
    } else if (diffDays < 7) {
      return 'In $diffDays days';
    } else {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${months[dt.month - 1]} ${dt.day}';
    }
  }

  Future<void> _logRepetitiveInstallment(RepetitiveLog rep) async {
    final repBloc = _findRepetitiveLogsBloc(context);
    final logsBloc = context.read<LogsBloc>();
    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.read<TemplatesBloc>();
    } catch (_) {}
    final messenger = ScaffoldMessenger.of(context);
    final db = logsBloc.database;

    final newLog = await db.logRepetitiveInstallmentDirectly(rep.id, logTime: DateTime.now());

    if (repBloc != null) {
      repBloc.add(const LoadRepetitiveLogsRequested());
    }
    logsBloc.add(const LoadLogsRequested());

    Template? template;
    if (templatesBloc != null) {
      final matches = templatesBloc.state.templates.where((t) => t.id == rep.templateId);
      if (matches.isNotEmpty) {
        template = matches.first;
      }
    }
    template ??= Template(
      id: rep.templateId,
      name: rep.name ?? 'Log',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    if (mounted) {
      // Switch to normal logs tab (tab 0)
      setState(() => _selectedTab = 0);

      AppNotification.show(context, '1 log created', messenger: messenger);

      // Show the edit view of this normal log in normal log tab
      await QuickLogBottomSheet.show(
        context,
        template: template,
        existingLog: newLog,
      );
    }
  }

  void _editRepetitiveSchedule(
    BuildContext context,
    RepetitiveLog rep,
    Template? template,
  ) {
    Template? targetTemplate = template;
    if (targetTemplate == null) {
      try {
        final templatesBloc = context.read<TemplatesBloc>();
        final matches = templatesBloc.state.templates.where((t) => t.id == rep.templateId);
        if (matches.isNotEmpty) {
          targetTemplate = matches.first;
        }
      } catch (_) {}
    }

    targetTemplate ??= Template(
      id: rep.templateId,
      name: rep.name ?? 'Repetitive Log',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    _searchFocusNode.unfocus();
    QuickLogBottomSheet.show(
      context,
      template: targetTemplate,
      existingRepetitiveLog: rep,
    );
  }
}

/// Strongly typed items for lazy virtualized rendering in [ListView.builder].
sealed class _LogFeedItem {
  const _LogFeedItem();
}

class _DueHeaderItem extends _LogFeedItem {
  final int count;
  const _DueHeaderItem(this.count);
}

class _DueScheduledLogItem extends _LogFeedItem {
  final ScheduledLog scheduledLog;
  const _DueScheduledLogItem(this.scheduledLog);
}

class _DayHeaderItem extends _LogFeedItem {
  final String dayHeader;
  const _DayHeaderItem(this.dayHeader);
}

class _LogCardItem extends _LogFeedItem {
  final Log log;
  const _LogCardItem(this.log);
}

class _ViewMoreItem extends _LogFeedItem {
  const _ViewMoreItem();
}

/// Sealed hierarchy for items displayed on the [Upcoming] tab.
sealed class _UpcomingFeedItem {
  DateTime get date;
}

class _UpcomingRepItem extends _UpcomingFeedItem {
  final RepetitiveLog schedule;
  _UpcomingRepItem(this.schedule);

  @override
  DateTime get date => schedule.nextDueDate;
}

class _UpcomingScheduledLogItem extends _UpcomingFeedItem {
  final ScheduledLog scheduledLog;
  _UpcomingScheduledLogItem(this.scheduledLog);

  @override
  DateTime get date => scheduledLog.scheduledDate;
}

/// Automatically scrolls horizontal row content back and forth when [autoScroll] is true,
/// while preserving full manual touch/mouse scrolling at all times.
class _AutoScrollHorizontalRow extends StatefulWidget {
  final Widget child;
  final bool autoScroll;
  final EdgeInsetsGeometry? padding;

  const _AutoScrollHorizontalRow({
    required this.child,
    required this.autoScroll,
    this.padding,
  });

  @override
  State<_AutoScrollHorizontalRow> createState() => _AutoScrollHorizontalRowState();
}

class _AutoScrollHorizontalRowState extends State<_AutoScrollHorizontalRow> {
  final ScrollController _scrollController = ScrollController();
  Timer? _scrollTimer;
  Timer? _pauseTimer;

  @override
  void initState() {
    super.initState();
    if (widget.autoScroll) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startAutoScroll();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _AutoScrollHorizontalRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoScroll != oldWidget.autoScroll) {
      if (widget.autoScroll) {
        _startAutoScroll();
      } else {
        _scrollTimer?.cancel();
        _pauseTimer?.cancel();
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _pauseTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    if (!widget.autoScroll) return;
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) return;
    _scrollTimer?.cancel();
    if (!mounted || !_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    if (maxScroll <= 0) return;

    _scrollTimer = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
      final max = _scrollController.position.maxScrollExtent;
      if (max <= 0) return;

      _scrollController.animateTo(
        max,
        duration: Duration(milliseconds: (max * 30).toInt().clamp(1000, 8000)),
        curve: Curves.linear,
      ).then((_) {
        if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
        _scrollTimer = Timer(const Duration(milliseconds: 2000), () {
          if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
          _scrollController.animateTo(
            0,
            duration: Duration(milliseconds: (max * 30).toInt().clamp(1000, 8000)),
            curve: Curves.linear,
          ).then((_) {
            if (mounted && widget.autoScroll) {
              _startAutoScroll();
            }
          });
        });
      });
    });
  }

  void _onUserInteraction() {
    if (!widget.autoScroll) return;
    _scrollTimer?.cancel();
    _pauseTimer?.cancel();
    _pauseTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && widget.autoScroll) {
        _startAutoScroll();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification && notification.dragDetails != null) {
          _onUserInteraction();
        }
        return false;
      },
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}
