import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/logs/logs_state.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import 'log_card.dart';
import 'edit_log_bottom_sheet.dart';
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

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  late LogFilterCriteria _filterCriteria;
  late Set<String> _selectedLogIds;
  bool _isSearchOpen = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filterCriteria = LogFilterCriteria(
      selectedCategoryIds:
          widget.initialTemplateId != null ? {widget.initialTemplateId!} : const {},
    );
    _selectedLogIds = Set<String>.from(widget.initialSelectedLogIds ?? {});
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
    return 'Logs History';
  }

  Future<void> _openFilterSheet(List<Template> templates, List<Tag> allTags) async {
    final result = await LogFilterBottomSheet.show(
      context,
      initialCriteria: _filterCriteria,
      templates: templates,
      allTags: allTags,
    );
    if (result != null) {
      setState(() {
        _filterCriteria = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final tagsBloc = _findTagsBloc(context);

    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<TemplatesBloc, TemplatesState>(
          builder: (context, templatesState) {
            final templateMap = {for (final t in templatesState.templates) t.id: t};

            Widget buildLogsContent(List<Tag> allTags) {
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
                  final hasDateFilter = _filterCriteria.dateRange != null;
                  final DateTime? dateStart = hasDateFilter
                      ? DateTime(
                          _filterCriteria.dateRange!.start.year,
                          _filterCriteria.dateRange!.start.month,
                          _filterCriteria.dateRange!.start.day,
                          0,
                          0,
                          0,
                          0,
                        )
                      : null;
                  final DateTime? dateEnd = hasDateFilter
                      ? DateTime(
                          _filterCriteria.dateRange!.end.year,
                          _filterCriteria.dateRange!.end.month,
                          _filterCriteria.dateRange!.end.day,
                          23,
                          59,
                          59,
                          999,
                        )
                      : null;
                  final query = _searchController.text.trim().toLowerCase();
                  final hasSearch = query.isNotEmpty;

                  // High-performance single-pass filter
                  final filteredLogs = logsState.logs.where((log) {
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
                    if (hasDateFilter) {
                      if (log.logTime.isBefore(dateStart!) || log.logTime.isAfter(dateEnd!)) {
                        return false;
                      }
                    }

                    // 4. Multi-tag filter (O(1) Set lookup)
                    if (hasTagFilter) {
                      final isUntagged =
                          log.tag1 == null && log.tag2 == null && log.tag3 == null;
                      final matchesUntagged = filterUntagged && isUntagged;
                      final matchesNamedTag = (log.tag1 != null &&
                              tagFilterSet.contains(log.tag1)) ||
                          (log.tag2 != null && tagFilterSet.contains(log.tag2)) ||
                          (log.tag3 != null && tagFilterSet.contains(log.tag3));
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

                  // Group logs by day
                  final Map<String, List<Log>> groupedByDay = {};
                  for (final log in filteredLogs) {
                    final header = _getDayHeader(log.logTime);
                    (groupedByDay[header] ??= []).add(log);
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      context.read<LogsBloc>().add(const LoadLogsRequested());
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
                          filteredCount: filteredLogs.length,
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
                          child: filteredLogs.isEmpty
                              ? _buildEmptyState(context)
                              : ListView.builder(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: styles?.spacingMedium ?? 16.0,
                                    vertical: styles?.spacingSmall ?? 8.0,
                                  ),
                                  itemCount: groupedByDay.length,
                                  itemBuilder: (context, sectionIndex) {
                                    final dayHeader =
                                        groupedByDay.keys.elementAt(sectionIndex);
                                    final logsForDay = groupedByDay[dayHeader]!;

                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Day Section Header
                                        Padding(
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
                                        // Cards for this Day
                                        ...logsForDay.map((log) {
                                          final template = templateMap[log.templateId];
                                          return Padding(
                                            padding: const EdgeInsets.only(bottom: 8.0),
                                            child: _buildLogCard(
                                              context,
                                              log,
                                              template,
                                              allTags,
                                            ),
                                          );
                                        }),
                                      ],
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  );
                },
              );
            }

            if (tagsBloc == null) {
              return buildLogsContent(const []);
            }

            return BlocBuilder<TagsBloc, TagsState>(
              bloc: tagsBloc,
              builder: (context, tagsState) => buildLogsContent(tagsState.tags),
            );
          },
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
    required int filteredCount,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: styles?.spacingMedium ?? 16.0,
        vertical: styles?.spacingSmall ?? 8.0,
      ),
      child: widget.isSelectionMode
          ? _buildSelectionHeader(context, theme, colorScheme, styles, templates, allTags)
          : _buildStandardHeader(
              context,
              theme,
              colorScheme,
              styles,
              templateMap,
              templates,
              allTags,
              filteredCount,
            ),
    );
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
    int filteredCount,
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
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
          ),
          child: Text(
            '$filteredCount ${filteredCount == 1 ? 'entry' : 'entries'}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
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
    if (!_filterCriteria.isActive) {
      return const SizedBox.shrink();
    }

    final hasDate = _filterCriteria.dateRange != null;
    final hasCategory = _filterCriteria.selectedCategoryIds.isNotEmpty;
    final hasTags = _filterCriteria.selectedTags.isNotEmpty;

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
                    label: Text(LogFilterBottomSheet.formatDateRange(_filterCriteria.dateRange!)),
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
                        _filterCriteria = _filterCriteria.copyWith(dateRange: () => null);
                      });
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
                          _filterCriteria = const LogFilterCriteria();
                        });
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
                              _filterCriteria = const LogFilterCriteria();
                            });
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
                    return Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: InputChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        avatar: const Text('🏷️', style: TextStyle(fontSize: 12)),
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
                              _filterCriteria = const LogFilterCriteria();
                            });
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
    if (widget.isSelectionMode) {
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
                child: LogCard.fromLog(
                  log: log,
                  template: template,
                  allTags: allTags,
                  formattedTime: _formatTime(log.logTime),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LogCard.fromLog(
      log: log,
      template: template,
      allTags: allTags,
      formattedTime: _formatTime(log.logTime),
      onTap: () => EditLogBottomSheet.show(context, log: log, template: template),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isFiltered =
        _filterCriteria.isActive || _searchController.text.trim().isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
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
                isFiltered ? Icons.search_off_rounded : Icons.receipt_long_outlined,
                size: 40,
                color: colorScheme.onSurfaceVariant,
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
                  ? 'Try clearing or adjusting your search and filters to see more results.'
                  : 'Your ledger is empty. Go to the Categories tab and tap the + button to log an entry.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (isFiltered) ...[
              const SizedBox(height: 16),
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
}
