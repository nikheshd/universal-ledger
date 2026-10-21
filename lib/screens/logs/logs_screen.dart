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
import '../../utils/display_format_helper.dart';
import 'log_card.dart';
import 'edit_log_bottom_sheet.dart';

export 'log_card.dart';
export 'edit_log_bottom_sheet.dart';
export 'log_detail_screen.dart';

/// The central chronological ledger screen displaying all user activity grouped by day.
/// Also supports selection mode for picking existing child logs into a parent group.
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
  String? _selectedTemplateId; // null = Show all
  final String _searchQuery = '';
  late Set<String> _selectedLogIds;

  @override
  void initState() {
    super.initState();
    _selectedTemplateId = widget.initialTemplateId;
    _selectedLogIds = Set<String>.from(widget.initialSelectedLogIds ?? {});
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
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final dayName = days[dt.weekday - 1];
      final monthName = months[dt.month - 1];
      if (dt.year == now.year) {
        return '$dayName, $monthName ${dt.day}';
      } else {
        return '$monthName ${dt.day}, ${dt.year}';
      }
    }
  }

  /// Evaluates and formats the summary display value of [log] using [template].
  String _formatValue(Log log, Template? template) {
    return DisplayFormatHelper.formatLogValue(log: log, template: template);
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
                            onPressed: () => context.read<LogsBloc>().add(const LoadLogsRequested()),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                // Filter logs by template and search
                final filteredLogs = logsState.logs.where((log) {
                  if (widget.isSelectionMode) {
                    // Exclude the parent log itself
                    if (widget.excludeLogId != null && log.id == widget.excludeLogId) {
                      return false;
                    }
                    // Filter out logs that are already grouped parents
                    if (log.numeric6 != null && log.numeric6! > 0) {
                      return false;
                    }
                  }
                  if (_selectedTemplateId != null && log.templateId != _selectedTemplateId) {
                    return false;
                  }
                  if (_searchQuery.trim().isNotEmpty) {
                    final query = _searchQuery.toLowerCase();
                    final template = templateMap[log.templateId];
                    final templateName = template?.name.toLowerCase() ?? '';
                    final logName = log.name?.toLowerCase() ?? '';
                    final valueStr = _formatValue(log, template).toLowerCase();
                    return templateName.contains(query) || logName.contains(query) || valueStr.contains(query);
                  }
                  return true;
                }).toList();

                // Group logs by day
                final Map<String, List<Log>> groupedByDay = {};
                for (final log in filteredLogs) {
                  final header = _getDayHeader(log.logTime);
                  groupedByDay.putIfAbsent(header, () => []).add(log);
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    context.read<LogsBloc>().add(const LoadLogsRequested());
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header & Title
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: styles?.spacingMedium ?? 16.0,
                          vertical: styles?.spacingSmall ?? 8.0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (widget.isSelectionMode) ...[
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
                              FilledButton.icon(
                                icon: const Icon(Icons.check, size: 18),
                                label: const Text('Attach'),
                                onPressed: () => Navigator.of(context).pop(_selectedLogIds),
                              ),
                            ] else ...[
                              if (Navigator.of(context).canPop()) ...[
                                IconButton(
                                  icon: Icon(Icons.arrow_back_ios_new, size: 20, color: colorScheme.onSurface),
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: Text(
                                  _selectedTemplateId != null && templateMap.containsKey(_selectedTemplateId)
                                      ? '${templateMap[_selectedTemplateId]!.name} Logs'
                                      : 'Logs History',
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
                                  '${filteredLogs.length} ${filteredLogs.length == 1 ? 'entry' : 'entries'}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Category Filter Chips
                      if (templatesState.templates.isNotEmpty)
                        SizedBox(
                          height: 42,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: EdgeInsets.symmetric(horizontal: styles?.spacingMedium ?? 16.0),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: ChoiceChip(
                                  label: const Text('All'),
                                  selected: _selectedTemplateId == null,
                                  selectedColor: colorScheme.primaryContainer,
                                  labelStyle: TextStyle(
                                    color: _selectedTemplateId == null
                                        ? colorScheme.onPrimaryContainer
                                        : colorScheme.onSurfaceVariant,
                                    fontWeight: _selectedTemplateId == null ? FontWeight.bold : FontWeight.normal,
                                  ),
                                  side: BorderSide.none,
                                  onSelected: (_) {
                                    setState(() => _selectedTemplateId = null);
                                  },
                                ),
                              ),
                              ...templatesState.templates.map((tpl) {
                                final isSelected = _selectedTemplateId == tpl.id;
                                final accentColor = tpl.colorSeed != null
                                    ? Color(tpl.colorSeed!)
                                    : colorScheme.primary;

                                return Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: ChoiceChip(
                                    avatar: Text(tpl.icon ?? '📁', style: const TextStyle(fontSize: 16)),
                                    label: Text(tpl.name),
                                    selected: isSelected,
                                    selectedColor: accentColor.withValues(alpha: 0.25),
                                    labelStyle: TextStyle(
                                      color: isSelected ? accentColor : colorScheme.onSurfaceVariant,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                    side: isSelected ? BorderSide(color: accentColor, width: 1.5) : BorderSide.none,
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedTemplateId = isSelected ? null : tpl.id;
                                      });
                                    },
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),

                      const SizedBox(height: 8),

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
                                  final dayHeader = groupedByDay.keys.elementAt(sectionIndex);
                                  final logsForDay = groupedByDay[dayHeader]!;

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Day Section Header
                                      Padding(
                                        padding: const EdgeInsets.only(top: 14.0, bottom: 8.0, left: 4.0),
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
                                          child: _buildLogCard(context, log, template, allTags),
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

  TagsBloc? _findTagsBloc(BuildContext context) {
    try {
      return context.read<TagsBloc>();
    } catch (_) {
      return null;
    }
  }

  Widget _buildLogCard(BuildContext context, Log log, Template? template, List<Tag> allTags) {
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
                Icons.receipt_long_outlined,
                size: 40,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No logs found',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _selectedTemplateId != null
                  ? 'No entries for this category yet. Tap + on the category card to log your first entry.'
                  : 'Your ledger is empty. Go to the Templates tab and tap the + button to log an entry.',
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
}


