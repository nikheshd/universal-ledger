import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/logs/logs_state.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_event.dart';
import '../../blocs/repetitive_logs/repetitive_logs_state.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/planned_log_helper.dart';
import '../../utils/repetition_calculator.dart';
import 'log_card.dart';
import 'edit_log_bottom_sheet.dart';
import 'quick_log_bottom_sheet.dart';
import 'log_filter_bottom_sheet.dart';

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

  /// Initially selected log IDs in selection mode.
  final Set<String>? initialSelectedLogIds;

  /// Creates a [LogsScreen] with an optional [initialTemplateId] filter or selection mode.
  const LogsScreen({
    super.key,
    this.initialTemplateId,
    this.isSelectionMode = false,
    this.excludeLogId,
    this.initialSelectedLogIds,
  });

  /// Displays [LogsScreen] in a modal sheet for picking existing child logs.
  static Future<Set<String>?> showPicker(
    BuildContext context, {
    required String parentLogId,
    Set<String>? initialSelectedLogIds,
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
            initialSelectedLogIds: initialSelectedLogIds,
          ),
        ),
      ),
    );
  }

  /// Resets session filters (used for unit testing clean slates).
  @visibleForTesting
  static void resetSessionFilters() => _LogsScreenState.resetSessionFilters();

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  late LogFilterCriteria _filterCriteria;
  late Set<String> _selectedLogIds;
  bool _isMultiSelectMode = false;
  bool _isSearchOpen = false;
  final TextEditingController _searchController = TextEditingController();
  int _selectedTab = 0; // 0 = Logs, 1 = Upcoming
  int _timeExpansionStage = 0; // 0 = Last 7 days, 1 = This Month, 2 = Last 2 Months, 3 = Last 3 Months...
  int _upcomingTimeExpansionStage = 0; // 0 = Next 7 days, 1 = This Month / Next Month, 2 = Next 2 Months...

  DateTimeRange? _customDateRange;
  bool _logsDateFilterCleared = false;
  bool _upcomingDateFilterCleared = false;

  /// Session-level persistent filter state for the main logs screen until app relaunch.
  static LogFilterCriteria? _sessionFilterCriteria;
  static int _sessionTimeExpansionStage = 0;
  static int _sessionUpcomingTimeExpansionStage = 0;
  static String _sessionSearchQuery = '';
  static int _sessionSelectedTab = 0;
  static DateTimeRange? _sessionCustomDateRange;
  static bool _sessionLogsDateFilterCleared = false;
  static bool _sessionUpcomingDateFilterCleared = false;

  /// Resets session filters (used for unit testing clean slates).
  @visibleForTesting
  static void resetSessionFilters() {
    _sessionFilterCriteria = null;
    _sessionTimeExpansionStage = 0;
    _sessionUpcomingTimeExpansionStage = 0;
    _sessionSearchQuery = '';
    _sessionSelectedTab = 0;
    _sessionCustomDateRange = null;
    _sessionLogsDateFilterCleared = false;
    _sessionUpcomingDateFilterCleared = false;
  }

  void _syncSessionFilters() {
    if (widget.initialTemplateId == null && !widget.isSelectionMode) {
      _sessionFilterCriteria = _filterCriteria;
      _sessionTimeExpansionStage = _timeExpansionStage;
      _sessionUpcomingTimeExpansionStage = _upcomingTimeExpansionStage;
      _sessionSearchQuery = _searchController.text;
      _sessionSelectedTab = _selectedTab;
      _sessionCustomDateRange = _customDateRange;
      _sessionLogsDateFilterCleared = _logsDateFilterCleared;
      _sessionUpcomingDateFilterCleared = _upcomingDateFilterCleared;
    }
  }

  DateTimeRange? _getActiveDateRange(DateTime now) {
    if (widget.isSelectionMode) return null;
    if (_customDateRange != null) return _customDateRange;
    if (_selectedTab == 0) {
      if (_logsDateFilterCleared) return null;
      return _getDateRangeForStage(_timeExpansionStage, now);
    } else {
      if (_upcomingDateFilterCleared) return null;
      return _getUpcomingDateRangeForStage(_upcomingTimeExpansionStage, now);
    }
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

  static DateTimeRange _getUpcomingDateRangeForStage(int stage, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = today;
    DateTime end;

    if (stage == 0) {
      end = today.add(const Duration(days: 7));
    } else if (stage == 1) {
      final endOfThisMonth = DateTime(today.year, today.month + 1, 0);
      final daysRemaining = endOfThisMonth.difference(today).inDays;
      if (daysRemaining > 7) {
        end = endOfThisMonth;
      } else {
        end = DateTime(today.year, today.month + 2, 0);
      }
    } else {
      final monthsAhead = stage;
      end = DateTime(today.year, today.month + monthsAhead, 0);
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

  String _getUpcomingNextStageLabel() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_upcomingTimeExpansionStage == 0) {
      final endOfThisMonth = DateTime(today.year, today.month + 1, 0);
      final daysRemaining = endOfThisMonth.difference(today).inDays;
      return daysRemaining > 7 ? 'This Month' : 'Next 2 Months';
    } else if (_upcomingTimeExpansionStage == 1) {
      return 'Next 2 Months';
    } else if (_upcomingTimeExpansionStage == 2) {
      return 'Next 3 Months';
    } else {
      return 'Next ${_upcomingTimeExpansionStage + 1} Months';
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

  void _expandUpcomingTimeWindow() {
    setState(() {
      _upcomingTimeExpansionStage++;
      _upcomingDateFilterCleared = false;
      _customDateRange = null;
      final now = DateTime.now();
      final newRange = _getUpcomingDateRangeForStage(_upcomingTimeExpansionStage, now);
      _filterCriteria = _filterCriteria.copyWith(dateRange: () => newRange);
    });
    _syncSessionFilters();
  }

  static String _getDateRangeChipLabel(DateTimeRange range) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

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

    // Future / upcoming labels
    if ((range.start == today || range.start == tomorrow) &&
        (range.end == today.add(const Duration(days: 7)) || range.end == today.add(const Duration(days: 6)))) {
      return 'Next 7 Days';
    }
    final endOfThisMonth = DateTime(today.year, today.month + 1, 0);
    if ((range.start == today || range.start == tomorrow) && range.end == endOfThisMonth) {
      return 'This Month';
    }
    for (int m = 2; m <= 36; m++) {
      final endOfM = DateTime(today.year, today.month + m, 0);
      if ((range.start == today || range.start == tomorrow) && range.end == endOfM) {
        return 'Next $m Months';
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
      // Coming from category view: filter by that category specifically
      _filterCriteria = LogFilterCriteria(
        selectedCategoryIds: {widget.initialTemplateId!},
        dateRange: defaultDateRange,
      );
      _timeExpansionStage = 0;
      _upcomingTimeExpansionStage = 0;
      _selectedTab = 0;
    } else if (widget.isSelectionMode) {
      _filterCriteria = const LogFilterCriteria();
      _timeExpansionStage = 0;
      _upcomingTimeExpansionStage = 0;
      _selectedTab = 0;
    } else {
      // Main logs screen: restore session-persisted filters if available
      if (_sessionFilterCriteria != null) {
        _filterCriteria = _sessionFilterCriteria!;
        _timeExpansionStage = _sessionTimeExpansionStage;
        _upcomingTimeExpansionStage = _sessionUpcomingTimeExpansionStage;
        _selectedTab = _sessionSelectedTab;
        _customDateRange = _sessionCustomDateRange;
        _logsDateFilterCleared = _sessionLogsDateFilterCleared;
        _upcomingDateFilterCleared = _sessionUpcomingDateFilterCleared;
        if (_sessionSearchQuery.isNotEmpty) {
          _searchController.text = _sessionSearchQuery;
          _isSearchOpen = true;
        }
      } else {
        _filterCriteria = LogFilterCriteria(
          dateRange: defaultDateRange,
        );
        _timeExpansionStage = 0;
        _upcomingTimeExpansionStage = 0;
        _selectedTab = 0;
        _sessionFilterCriteria = _filterCriteria;
        _sessionTimeExpansionStage = _timeExpansionStage;
        _sessionUpcomingTimeExpansionStage = _upcomingTimeExpansionStage;
      }
    }
    _selectedLogIds = Set<String>.from(widget.initialSelectedLogIds ?? {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _findRepetitiveLogsBloc(context)?.add(const LoadRepetitiveLogsRequested());
      }
    });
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
          );
          _timeExpansionStage = 0;
          _selectedTab = 0;
        });
      } else {
        setState(() {
          if (_sessionFilterCriteria != null) {
            _filterCriteria = _sessionFilterCriteria!;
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
    _searchController.dispose();
    super.dispose();
  }

  /// Formats [dt] into human-readable 12-hour time (e.g. `'2:30 PM'`).
  String _formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  /// Formats [dt] into relative day group headers (`'Today'`, `'Yesterday'`, or `'Mon, Oct 15'`).
  String _getDayHeader(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final date = DateTime(dt.year, dt.month, dt.day);

    if (date == today) {
      return 'Today';
    } else if (date == yesterday) {
      return 'Yesterday';
    } else {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      final dayName = days[dt.weekday - 1];
      final monthName = months[dt.month - 1];
      if (dt.year == now.year) {
        return '$dayName, $monthName ${dt.day}';
      } else {
        return '$monthName ${dt.day}, ${dt.year}';
      }
    }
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

  Future<void> _openFilterSheet(List<Template> templates, List<Tag> allTags) async {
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
          _upcomingDateFilterCleared = false;
        } else {
          _customDateRange = null;
          if (_selectedTab == 0) {
            _logsDateFilterCleared = true;
          } else {
            _upcomingDateFilterCleared = true;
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
              final templateMap = {for (final t in templatesState.templates) t.id: t};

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

                  final upcomingRange = widget.isSelectionMode
                      ? null
                      : (_customDateRange ??
                          (_upcomingDateFilterCleared
                              ? null
                              : _getUpcomingDateRangeForStage(_upcomingTimeExpansionStage, now)));
                  final hasUpcomingDateFilter = upcomingRange != null;
                  final DateTime? upcomingDateStart = hasUpcomingDateFilter
                      ? DateTime(
                          upcomingRange.start.year,
                          upcomingRange.start.month,
                          upcomingRange.start.day,
                          0,
                          0,
                          0,
                          0,
                        )
                      : null;
                  final DateTime? upcomingDateEnd = hasUpcomingDateFilter
                      ? DateTime(
                          upcomingRange.end.year,
                          upcomingRange.end.month,
                          upcomingRange.end.day,
                          23,
                          59,
                          59,
                          999,
                        )
                      : null;

                  final activeRange = _selectedTab == 0 ? logsRange : upcomingRange;
                  final hasDateFilter = activeRange != null;
                  final query = _searchController.text.trim().toLowerCase();
                  final hasSearch = query.isNotEmpty;

                  // High-performance single-pass filter for historical logs
                  final filteredLogs = logsState.logs.where((log) {
                    // Exclude upcoming future logs and unconfirmed due planned logs from historical feed
                    if (PlannedLogHelper.isUpcoming(log) || PlannedLogHelper.isDue(log)) {
                      return false;
                    }

                    // 1. Selection mode exclusions
                    if (widget.isSelectionMode) {
                      if (widget.excludeLogId != null && log.id == widget.excludeLogId) {
                        return false;
                      }
                      if (log.numeric6 != null && log.numeric6! > 0) {
                        return false;
                      }
                    }

                    // 2. Multi-category filter (O(1) Set lookup)
                    if (hasCategoryFilter && !categoryFilterSet.contains(log.templateId)) {
                      return false;
                    }

                    // 3. Date range filter
                    if (hasLogsDateFilter) {
                      if (log.logTime.isBefore(logsDateStart!) || log.logTime.isAfter(logsDateEnd!)) {
                        return false;
                      }
                    }

                    // 4. Multi-tag filter (O(1) Set lookup)
                    if (hasTagFilter) {
                      bool isTagEmpty(String? t) =>
                          t == null || t.trim().isEmpty || t.trim().toLowerCase() == 'no tag';
                      final isUntagged = isTagEmpty(log.tag1) &&
                          isTagEmpty(log.tag2) &&
                          isTagEmpty(log.tag3) &&
                          isTagEmpty(log.tag4) &&
                          isTagEmpty(log.tag5);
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

                      final matchesNamedTag = tagMatches(log.tag1) ||
                          tagMatches(log.tag2) ||
                          tagMatches(log.tag3) ||
                          tagMatches(log.tag4) ||
                          tagMatches(log.tag5);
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
                  }).toList();

                  final hasOlderLogs = hasLogsDateFilter &&
                      logsState.logs.any((log) {
                        if (PlannedLogHelper.isUpcoming(log) || PlannedLogHelper.isDue(log)) return false;
                        if (widget.isSelectionMode) {
                          if (widget.excludeLogId != null && log.id == widget.excludeLogId) return false;
                          if (log.numeric6 != null && log.numeric6! > 0) return false;
                        }
                        if (hasCategoryFilter && !categoryFilterSet.contains(log.templateId)) return false;
                        if (hasTagFilter) {
                          bool isTagEmpty(String? t) =>
                              t == null || t.trim().isEmpty || t.trim().toLowerCase() == 'no tag';
                          final isUntagged = isTagEmpty(log.tag1) &&
                              isTagEmpty(log.tag2) &&
                              isTagEmpty(log.tag3) &&
                              isTagEmpty(log.tag4) &&
                              isTagEmpty(log.tag5);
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

                          final matchesNamedTag = tagMatches(log.tag1) ||
                              tagMatches(log.tag2) ||
                              tagMatches(log.tag3) ||
                              tagMatches(log.tag4) ||
                              tagMatches(log.tag5);
                          if (!matchesUntagged && !matchesNamedTag) return false;
                        }
                        if (hasSearch) {
                          final hasName = log.name != null && log.name!.trim().isNotEmpty;
                          final title = hasName ? log.name!.trim() : (templateMap[log.templateId]?.name ?? '');
                          if (!title.toLowerCase().contains(query)) return false;
                        }
                        return log.logTime.isBefore(logsDateStart!);
                      });

                  // Precompute due repetitive logs for the Logs tab
                  final dueSchedules = repState.dueRepetitiveLogs.where((rep) {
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
                  }).toList();

                  // Precompute due planned future logs for the Logs tab (stacked on log day like repetitives)
                  final duePlannedLogs = logsState.logs.where((log) {
                    if (!PlannedLogHelper.isDue(log)) return false;
                    if (hasCategoryFilter && !categoryFilterSet.contains(log.templateId)) return false;
                    if (hasTagFilter) {
                      bool isTagEmpty(String? t) =>
                          t == null || t.trim().isEmpty || t.trim().toLowerCase() == 'no tag';
                      final isUntagged = isTagEmpty(log.tag1) &&
                          isTagEmpty(log.tag2) &&
                          isTagEmpty(log.tag3) &&
                          isTagEmpty(log.tag4) &&
                          isTagEmpty(log.tag5);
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

                      final matchesNamedTag = tagMatches(log.tag1) ||
                          tagMatches(log.tag2) ||
                          tagMatches(log.tag3) ||
                          tagMatches(log.tag4) ||
                          tagMatches(log.tag5);
                      if (!matchesUntagged && !matchesNamedTag) return false;
                    }
                    if (hasSearch) {
                      final hasName = log.name != null && log.name!.trim().isNotEmpty;
                      final title = hasName ? log.name!.trim() : (templateMap[log.templateId]?.name ?? '');
                      if (!title.toLowerCase().contains(query)) return false;
                    }
                    return true;
                  }).toList()
                    ..sort((a, b) => a.logTime.compareTo(b.logTime));

                  final totalDueCount = dueSchedules.length + duePlannedLogs.length;

                  // Precompute upcoming repetitive logs for the Upcoming tab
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
                    if (hasUpcomingDateFilter) {
                      if (rep.nextDueDate.isBefore(upcomingDateStart!) || rep.nextDueDate.isAfter(upcomingDateEnd!)) {
                        return false;
                      }
                    }
                    return true;
                  }).toList();

                  // Precompute upcoming non-repetitive future logs for the Upcoming tab
                  final upcomingFutureLogs = logsState.logs.where((log) {
                    if (!PlannedLogHelper.isUpcoming(log)) return false;
                    if (hasCategoryFilter && !categoryFilterSet.contains(log.templateId)) return false;
                    if (hasTagFilter) {
                      bool isTagEmpty(String? t) =>
                          t == null || t.trim().isEmpty || t.trim().toLowerCase() == 'no tag';
                      final isUntagged = isTagEmpty(log.tag1) &&
                          isTagEmpty(log.tag2) &&
                          isTagEmpty(log.tag3) &&
                          isTagEmpty(log.tag4) &&
                          isTagEmpty(log.tag5);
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

                      final matchesNamedTag = tagMatches(log.tag1) ||
                          tagMatches(log.tag2) ||
                          tagMatches(log.tag3) ||
                          tagMatches(log.tag4) ||
                          tagMatches(log.tag5);
                      if (!matchesUntagged && !matchesNamedTag) return false;
                    }
                    if (hasSearch) {
                      final hasName = log.name != null && log.name!.trim().isNotEmpty;
                      final title = hasName ? log.name!.trim() : (templateMap[log.templateId]?.name ?? '');
                      if (!title.toLowerCase().contains(query)) return false;
                    }
                    if (hasUpcomingDateFilter) {
                      if (log.logTime.isBefore(upcomingDateStart!) || log.logTime.isAfter(upcomingDateEnd!)) {
                        return false;
                      }
                    }
                    return true;
                  }).toList();

                  final totalUpcomingCount = upcomingSchedules.length + upcomingFutureLogs.length;

                  final hasMoreUpcoming = hasUpcomingDateFilter && (
                    repState.activeRepetitiveLogs.any((rep) {
                      if (hasCategoryFilter && !categoryFilterSet.contains(rep.templateId)) return false;
                      if (hasSearch) {
                        final title = rep.name ?? templateMap[rep.templateId]?.name ?? '';
                        if (!title.toLowerCase().contains(query)) return false;
                      }
                      return rep.nextDueDate.isAfter(upcomingDateEnd!);
                    }) ||
                    logsState.logs.any((log) {
                      if (!PlannedLogHelper.isUpcoming(log)) return false;
                      if (hasCategoryFilter && !categoryFilterSet.contains(log.templateId)) return false;
                      if (hasTagFilter) {
                        bool isTagEmpty(String? t) =>
                            t == null || t.trim().isEmpty || t.trim().toLowerCase() == 'no tag';
                        final isUntagged = isTagEmpty(log.tag1) &&
                            isTagEmpty(log.tag2) &&
                            isTagEmpty(log.tag3) &&
                            isTagEmpty(log.tag4) &&
                            isTagEmpty(log.tag5);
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

                        final matchesNamedTag = tagMatches(log.tag1) ||
                            tagMatches(log.tag2) ||
                            tagMatches(log.tag3) ||
                            tagMatches(log.tag4) ||
                            tagMatches(log.tag5);
                        if (!matchesUntagged && !matchesNamedTag) return false;
                      }
                      if (hasSearch) {
                        final hasName = log.name != null && log.name!.trim().isNotEmpty;
                        final title = hasName ? log.name!.trim() : (templateMap[log.templateId]?.name ?? '');
                        if (!title.toLowerCase().contains(query)) return false;
                      }
                      return log.logTime.isAfter(upcomingDateEnd!);
                    })
                  );

                  // Group logs by day
                  final Map<String, List<Log>> groupedByDay = {};
                  for (final log in filteredLogs) {
                    final header = _getDayHeader(log.logTime);
                    (groupedByDay[header] ??= []).add(log);
                  }

                  final feedItems = <_LogFeedItem>[
                    if (totalDueCount > 0) ...[
                      _DueHeaderItem(totalDueCount),
                      ...dueSchedules.map((rep) => _DueScheduleItem(rep)),
                      ...duePlannedLogs.map((log) => _DuePlannedLogItem(log)),
                    ],
                    for (final entry in groupedByDay.entries) ...[
                      _DayHeaderItem(entry.key),
                      ...entry.value.map((log) => _LogCardItem(log)),
                    ],
                    if (hasOlderLogs) const _ViewMoreItem(),
                  ];

                  return RefreshIndicator(
                    onRefresh: () async {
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
                          templates: templatesState.templates,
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
                            logsCount: filteredLogs.length,
                            upcomingCount: totalUpcomingCount,
                          ),

                        // Active Filter Chips Row (replaces old category pills)
                        _buildActiveFiltersRow(
                          context: context,
                          theme: theme,
                          colorScheme: colorScheme,
                          styles: styles,
                          templateMap: templateMap,
                        ),

                        const SizedBox(height: 4),

                        // Main List View or Empty State
                        Expanded(
                          child: _selectedTab == 1
                              ? (totalUpcomingCount == 0
                                  ? _buildUpcomingEmptyState(
                                      context,
                                      isFiltered: hasCategoryFilter || hasSearch || hasDateFilter,
                                      hasMoreUpcoming: hasMoreUpcoming,
                                    )
                                  : _buildUpcomingList(
                                      context: context,
                                      theme: theme,
                                      colorScheme: colorScheme,
                                      styles: styles,
                                      schedules: upcomingSchedules,
                                      futureLogs: upcomingFutureLogs,
                                      templateMap: templateMap,
                                      allTags: allTags,
                                      hasMoreUpcoming: hasMoreUpcoming,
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
                                                    'Due Today',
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
                                          _DueScheduleItem(:final schedule) => Builder(
                                              builder: (context) {
                                                final template = templateMap[schedule.templateId];
                                                final tempLog = _repetitiveLogToTempLog(schedule);
                                                final now = DateTime.now();
                                                final today = DateTime(now.year, now.month, now.day);
                                                final target = DateTime(
                                                  schedule.nextDueDate.year,
                                                  schedule.nextDueDate.month,
                                                  schedule.nextDueDate.day,
                                                );
                                                final isOverdue = target.isBefore(today);
                                                final timeLabel = isOverdue ? 'Overdue' : 'Due Today';
                                                final accent = template?.colorSeed != null
                                                    ? Color(template!.colorSeed!)
                                                    : colorScheme.primary;

                                                return Padding(
                                                  padding: const EdgeInsets.only(bottom: 8.0),
                                                  child: LogCard.fromLog(
                                                    log: tempLog,
                                                    template: template,
                                                    allTags: allTags,
                                                    formattedTime: timeLabel,
                                                    leading: _buildReloadButton(
                                                      key: Key('reload_button_${schedule.id}'),
                                                      context: context,
                                                      accentColor: accent,
                                                      onPressed: () => _logRepetitiveInstallment(context, schedule),
                                                      tooltip: 'Log installment #${schedule.completedCount + 1}',
                                                    ),
                                                    onTap: () => _showRepetitiveDetailSheet(context, schedule, template),
                                                  ),
                                                );
                                              },
                                            ),
                                          _DuePlannedLogItem(:final log) => Builder(
                                              builder: (context) {
                                                final template = templateMap[log.templateId];
                                                final now = DateTime.now();
                                                final today = DateTime(now.year, now.month, now.day);
                                                final target = DateTime(
                                                  log.logTime.year,
                                                  log.logTime.month,
                                                  log.logTime.day,
                                                );
                                                final isOverdue = target.isBefore(today);
                                                final timeLabel = isOverdue ? 'Overdue' : 'Due Today';
                                                final accent = template?.colorSeed != null
                                                    ? Color(template!.colorSeed!)
                                                    : colorScheme.primary;

                                                return Padding(
                                                  padding: const EdgeInsets.only(bottom: 8.0),
                                                  child: LogCard.fromLog(
                                                    log: log,
                                                    template: template,
                                                    allTags: allTags,
                                                    formattedTime: timeLabel,
                                                    leading: _buildReloadButton(
                                                      key: Key('confirm_due_log_${log.id}'),
                                                      context: context,
                                                      accentColor: accent,
                                                      icon: Icons.check,
                                                      onPressed: () => _confirmDuePlannedLog(context, log, template),
                                                      tooltip: 'Log this entry',
                                                    ),
                                                    trailing: IconButton(
                                                      key: Key('discard_due_log_${log.id}'),
                                                      icon: Icon(Icons.delete_outline, size: 20, color: colorScheme.error),
                                                      tooltip: "Don't log (Delete)",
                                                      onPressed: () => _confirmDiscardPlannedLog(context, log, template),
                                                    ),
                                                    onTap: () => EditLogBottomSheet.show(context, log: log, template: template),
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
                                              ),
                                            ),
                                          _ViewMoreItem() => _buildViewMoreButton(colorScheme),
                                        };
                                      },
                                    )),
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
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search filtered logs...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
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
            onPressed: () {
              setState(() {
                _isSearchOpen = false;
                _searchController.clear();
              });
            },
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
      );
    }

    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Exit selection',
          onPressed: () {
            setState(() {
              _isMultiSelectMode = false;
              _selectedLogIds.clear();
            });
          },
        ),
        const SizedBox(width: 4),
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
          onPressed: () => setState(() => _isSearchOpen = true),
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
        IconButton(
          icon: Icon(
            Icons.delete_outline,
            color: _selectedLogIds.isNotEmpty ? colorScheme.error : colorScheme.outline,
          ),
          tooltip: 'Delete selected',
          onPressed: _selectedLogIds.isEmpty
              ? null
              : () => _confirmDeleteSelected(context, allLogs, templateMap),
        ),
        IconButton(
          icon: Icon(
            Icons.delete_sweep_outlined,
            color: filteredLogs.isNotEmpty ? colorScheme.error : colorScheme.outline,
          ),
          tooltip: 'Delete all logs',
          onPressed: filteredLogs.isEmpty
              ? null
              : () => _confirmDeleteAll(context, filteredLogs, templateMap),
        ),
      ],
    );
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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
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
              Text(
                'This action cannot be undone.',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.error,
                  fontStyle: FontStyle.italic,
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
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final idsToDelete = List<String>.from(_selectedLogIds);
      logsBloc.add(BatchDeleteLogsRequested(logIds: idsToDelete));

      setState(() {
        _selectedLogIds.clear();
        _isMultiSelectMode = false;
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text('Successfully deleted $totalCount ${totalCount == 1 ? 'log' : 'logs'}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmDeleteAll(
    BuildContext context,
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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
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
              Text(
                'This action cannot be undone.',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.error,
                  fontStyle: FontStyle.italic,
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
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final allIds = filteredLogs.map((l) => l.id).toList();
      logsBloc.add(BatchDeleteLogsRequested(logIds: allIds));

      setState(() {
        _selectedLogIds.clear();
        _isMultiSelectMode = false;
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text('Successfully deleted $totalCount ${totalCount == 1 ? 'log' : 'logs'}'),
          behavior: SnackBarBehavior.floating,
        ),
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
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search by title...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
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
            onPressed: () {
              setState(() {
                _isSearchOpen = false;
                _searchController.clear();
              });
            },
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
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          onPressed: () => setState(() => _isSearchOpen = true),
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
        const SizedBox(width: 4),
        FilledButton.icon(
          icon: const Icon(Icons.check, size: 18),
          label: const Text('Attach'),
          onPressed: () => Navigator.of(context).pop(_selectedLogIds),
        ),
      ],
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
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search by title...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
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
            onPressed: () {
              setState(() {
                _isSearchOpen = false;
                _searchController.clear();
              });
            },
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
      );
    }

    return Row(
      children: [
        if (Navigator.of(context).canPop()) ...[
          IconButton(
            icon: Icon(Icons.arrow_back_ios_new, size: 20, color: colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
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
        if (_selectedTab == 0)
          IconButton(
            icon: const Icon(Icons.checklist_rtl),
            tooltip: 'Select multiple logs',
            onPressed: () => setState(() => _isMultiSelectMode = true),
          ),
        IconButton(
          icon: const Icon(Icons.search),
          tooltip: 'Search logs',
          onPressed: () => setState(() => _isSearchOpen = true),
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
  }) {
    final now = DateTime.now();
    final activeDate = _getActiveDateRange(now);
    final hasDate = activeDate != null;
    final hasCategory = _filterCriteria.selectedCategoryIds.isNotEmpty;
    final hasTags = _filterCriteria.selectedTags.isNotEmpty;

    if (!hasDate && !hasCategory && !hasTags) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. DATE RANGE ROW (only if date range is selected)
          if (hasDate)
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: styles?.spacingMedium ?? 16.0),
                children: [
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
                        if (_selectedTab == 0) {
                          _logsDateFilterCleared = true;
                        } else {
                          _upcomingDateFilterCleared = true;
                        }
                        _customDateRange = null;
                        _filterCriteria = _filterCriteria.copyWith(dateRange: () => null);
                      });
                      _syncSessionFilters();
                    },
                  ),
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
                      onPressed: () {
                        setState(() {
                          _logsDateFilterCleared = true;
                          _upcomingDateFilterCleared = true;
                          _customDateRange = null;
                          _filterCriteria = const LogFilterCriteria();
                        });
                        _syncSessionFilters();
                      },
                    ),
                  ),
                ],
              ),
            ),

          if (hasDate && (hasCategory || hasTags)) const SizedBox(height: 3),

          // 2. CATEGORY ROW (only if categories are selected)
          if (hasCategory)
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: styles?.spacingMedium ?? 16.0),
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
                  ..._filterCriteria.selectedCategoryIds.map((catId) {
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
                            _filterCriteria = _filterCriteria.copyWith(selectedCategoryIds: updated);
                          });
                          _syncSessionFilters();
                        },
                      ),
                    );
                  }),
                  // If date row was not rendered, place "Clear all" here
                  if (!hasDate)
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
                          onPressed: () {
                            setState(() {
                              _logsDateFilterCleared = true;
                              _upcomingDateFilterCleared = true;
                              _customDateRange = null;
                              _filterCriteria = const LogFilterCriteria();
                            });
                            _syncSessionFilters();
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),

          if (hasCategory && hasTags) const SizedBox(height: 3),

          // 3. TAGS ROW (only if tags are selected)
          if (hasTags)
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: styles?.spacingMedium ?? 16.0),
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
                    final Widget avatarWidget = isImported
                        ? Icon(Icons.file_download_outlined, size: 13, color: colorScheme.secondary)
                        : (isRepetitive
                            ? Icon(Icons.repeat_rounded, size: 13, color: colorScheme.secondary)
                            : const Text('🏷️', style: TextStyle(fontSize: 12)));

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
                  // If neither date nor category row was rendered (only tags active), place "Clear all" here
                  if (!hasDate && !hasCategory)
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
                          onPressed: () {
                            setState(() {
                              _logsDateFilterCleared = true;
                              _upcomingDateFilterCleared = true;
                              _customDateRange = null;
                              _filterCriteria = const LogFilterCriteria();
                            });
                            _syncSessionFilters();
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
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
    List<Tag> allTags,
  ) {
    if (widget.isSelectionMode || _isMultiSelectMode) {
      final isSelected = _selectedLogIds.contains(log.id);
      return InkWell(
        borderRadius: BorderRadius.circular(14.0),
        onTap: () {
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
        onTap: () => EditLogBottomSheet.show(context, log: log, template: template),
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
                onPressed: () {
                  setState(() {
                    _filterCriteria = const LogFilterCriteria();
                    _searchController.clear();
                  });
                },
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
    required List<Log> futureLogs,
    required Map<String, Template> templateMap,
    required List<Tag> allTags,
    bool hasMoreUpcoming = false,
  }) {
    final items = <_UpcomingFeedItem>[
      ...schedules.map((s) => _UpcomingRepItem(s)),
      ...futureLogs.map((l) => _UpcomingLogItem(l)),
    ]..sort((a, b) => a.date.compareTo(b.date));

    final totalCount = items.length + (hasMoreUpcoming ? 1 : 0);

    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: styles?.spacingMedium ?? 16.0,
        vertical: styles?.spacingSmall ?? 8.0,
      ),
      itemCount: totalCount,
      itemBuilder: (context, index) {
        if (index == items.length) {
          return _buildUpcomingViewMoreButton(colorScheme);
        }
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

                final progressBadge = schedule.totalCount != null
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '#${schedule.completedCount + 1}/${schedule.totalCount}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '#${schedule.completedCount + 1}',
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
                      onPressed: () => _logRepetitiveInstallment(context, schedule),
                      tooltip: 'Log installment #${schedule.completedCount + 1} now',
                    ),
                    onTap: () => _editRepetitiveSchedule(context, schedule, template),
                  ),
                );
              },
            ),
          _UpcomingLogItem(:final log) => Builder(
              builder: (context) {
                final template = templateMap[log.templateId];
                final dueDesc = _formatUpcomingDueDate(log.logTime);
                final accent = template?.colorSeed != null
                    ? Color(template!.colorSeed!)
                    : colorScheme.primary;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: LogCard.fromLog(
                    log: log,
                    template: template,
                    allTags: allTags,
                    formattedTime: dueDesc,
                    trailing: null,
                    leading: _buildReloadButton(
                      key: Key('confirm_upcoming_log_${log.id}'),
                      context: context,
                      accentColor: accent,
                      icon: Icons.check,
                      onPressed: () => _confirmDuePlannedLog(context, log, template),
                      tooltip: 'Log now (mark completed)',
                    ),
                    onTap: () => EditLogBottomSheet.show(context, log: log, template: template),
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
    bool hasMoreUpcoming = false,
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
                  ? (hasMoreUpcoming
                      ? 'No upcoming logs in this period. Tap below to expand your view.'
                      : 'Try clearing or adjusting your search and filters to see more upcoming logs.')
                  : (hasMoreUpcoming
                      ? 'No upcoming logs in this period. Tap below to view further upcoming entries.'
                      : 'Logs scheduled for future dates or repeating schedules will appear here.'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (hasMoreUpcoming) ...[
              const SizedBox(height: 16),
              _buildUpcomingViewMoreButton(colorScheme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingViewMoreButton(ColorScheme colorScheme) {
    final nextLabel = _getUpcomingNextStageLabel();
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 24.0),
      child: Center(
        child: OutlinedButton.icon(
          key: const Key('upcoming_view_more_button'),
          icon: Icon(Icons.update_rounded, size: 16, color: colorScheme.primary),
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
          onPressed: _expandUpcomingTimeWindow,
        ),
      ),
    );
  }

  Widget _buildReloadButton({
    required BuildContext context,
    required Color accentColor,
    required VoidCallback onPressed,
    String tooltip = 'Log repetition now',
    IconData icon = Icons.replay_rounded,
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

  Future<void> _confirmDuePlannedLog(
    BuildContext context,
    Log log,
    Template? template,
  ) async {
    final updatedMetadata = PlannedLogHelper.setPlanned(log.metadataJson, false);
    final now = DateTime.now();
    final updatedTime = log.logTime.isAfter(now) ? now : log.logTime;

    context.read<LogsBloc>().add(
      UpdateLogRequested(
        id: log.id,
        templateId: log.templateId,
        logTime: updatedTime,
        name: log.name,
        parentLogId: log.parentLogId,
        numeric1: log.numeric1,
        numeric2: log.numeric2,
        numeric3: log.numeric3,
        numeric4: log.numeric4,
        numeric5: log.numeric5,
        numeric6: log.numeric6,
        string1: log.string1,
        string2: log.string2,
        string3: log.string3,
        tag1: log.tag1,
        tag2: log.tag2,
        tag3: log.tag3,
        tag4: log.tag4,
        tag5: log.tag5,
        metadataJson: updatedMetadata,
      ),
    );

    final targetName = log.name?.isNotEmpty == true ? log.name! : (template?.name ?? 'Entry');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Logged "$targetName"'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _confirmDiscardPlannedLog(
    BuildContext context,
    Log log,
    Template? template,
  ) async {
    final targetName = log.name?.isNotEmpty == true ? log.name! : (template?.name ?? 'entry');
    final logsBloc = context.read<LogsBloc>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Discard Scheduled Log?'),
        content: Text(
          'Are you sure you want to discard this scheduled log for "$targetName"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      logsBloc.add(DeleteLogRequested(logId: log.id));
      messenger.showSnackBar(
        SnackBar(
          content: Text('Discarded "$targetName"'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Log _repetitiveLogToTempLog(RepetitiveLog rep) {
    final otherTags = [rep.tag1, rep.tag2, rep.tag3, rep.tag4, rep.tag5]
        .where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'repetitive')
        .cast<String>()
        .toList();
    final tagList = ['Repetitive', ...otherTags.take(4)];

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
      string1: rep.string1,
      tag1: tagList.isNotEmpty ? tagList[0] : 'Repetitive',
      tag2: tagList.length > 1 ? tagList[1] : null,
      tag3: tagList.length > 2 ? tagList[2] : null,
      tag4: tagList.length > 3 ? tagList[3] : null,
      tag5: tagList.length > 4 ? tagList[4] : null,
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

  Future<void> _logRepetitiveInstallment(BuildContext context, RepetitiveLog rep) async {
    final repBloc = _findRepetitiveLogsBloc(context);
    final logsBloc = context.read<LogsBloc>();
    final messenger = ScaffoldMessenger.of(context);
    if (repBloc == null) return;

    repBloc.add(LogInstallmentRequested(
      repetitiveLogId: rep.id,
      logTime: DateTime.now(),
    ));
    await Future.delayed(const Duration(milliseconds: 60));
    if (mounted) {
      logsBloc.add(const LoadLogsRequested());
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Logged installment #${rep.completedCount + 1} for ${rep.name ?? 'Repetitive Log'}',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _cancelRepetitiveLog(BuildContext context, RepetitiveLog rep) async {
    final repBloc = _findRepetitiveLogsBloc(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Cancel Repetitive Schedule?'),
        content: Text(
          'Are you sure you want to stop repeating "${rep.name ?? 'this log'}"? Past logs will remain in your history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Keep Active'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Cancel Repetition'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      repBloc?.add(CancelRepetitiveLogRequested(repetitiveLogId: rep.id));
      messenger.showSnackBar(
        SnackBar(
          content: Text('Repetitive schedule for "${rep.name ?? 'log'}" cancelled'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showRepetitiveDetailSheet(
    BuildContext context,
    RepetitiveLog rep,
    Template? template,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = template?.colorSeed != null ? Color(template!.colorSeed!) : colorScheme.primary;
    final icon = template?.icon ?? '📁';
    final freq = RepetitionFrequency.fromString(rep.frequency);
    final freqDesc = RepetitionCalculator.formatScheduleDescription(
      frequency: freq,
      dayOfWeek: rep.dayOfWeek,
      dayOfMonth: rep.dayOfMonth,
      monthOfYear: rep.monthOfYear,
      scheduledTimeStr: rep.scheduledTime,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(child: Text(icon, style: const TextStyle(fontSize: 22))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rep.name ?? template?.name ?? 'Repetitive Log',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          template?.name ?? 'Category',
                          style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.repeat_rounded, size: 14, color: colorScheme.onPrimaryContainer),
                        const SizedBox(width: 4),
                        Text(
                          'Repetitive',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14.0),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    _buildDetailRow('Schedule', freqDesc),
                    const Divider(height: 16),
                    _buildDetailRow('Next Due Date', _getDayHeader(rep.nextDueDate)),
                    const Divider(height: 16),
                    _buildDetailRow(
                      'Progress',
                      rep.totalCount != null
                          ? '${rep.completedCount} of ${rep.totalCount} completed'
                          : '${rep.completedCount} completed',
                    ),
                    if (rep.endDate != null) ...[
                      const Divider(height: 16),
                      _buildDetailRow('Ends on', _getDayHeader(rep.endDate!)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Edit Schedule',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _editRepetitiveSchedule(context, rep, template);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Cancel Schedule'),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _cancelRepetitiveLog(context, rep);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Log Now'),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _logRepetitiveInstallment(context, rep);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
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

    QuickLogBottomSheet.show(
      context,
      template: targetTemplate,
      existingRepetitiveLog: rep,
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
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

class _DueScheduleItem extends _LogFeedItem {
  final RepetitiveLog schedule;
  const _DueScheduleItem(this.schedule);
}

class _DuePlannedLogItem extends _LogFeedItem {
  final Log log;
  const _DuePlannedLogItem(this.log);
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

class _UpcomingLogItem extends _UpcomingFeedItem {
  final Log log;
  _UpcomingLogItem(this.log);

  @override
  DateTime get date => log.logTime;
}
