import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/logs/logs_state.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/date_header_helper.dart';
import '../../widgets/app_notification.dart';
import '../logs/edit_log_bottom_sheet.dart';
import '../logs/log_card.dart';

/// Screen displaying the complete history of user logs, including created/updated dates,
/// active logs, and soft-deleted logs with the ability to restore.
class LogHistorySettingsScreen extends StatefulWidget {
  const LogHistorySettingsScreen({super.key});

  @override
  State<LogHistorySettingsScreen> createState() => _LogHistorySettingsScreenState();
}

enum _LogHistoryTab { all, active, deleted }

class _LogHistorySettingsScreenState extends State<LogHistorySettingsScreen> {
  _LogHistoryTab _selectedTab = _LogHistoryTab.all;
  String? _selectedTemplateId;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  int _displayLimit = 50;

  List<DeletedLog> _deletedLogs = [];
  bool _isLoadingDeleted = true;

  @override
  void initState() {
    super.initState();
    _loadDeletedLogs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDeletedLogs() async {
    try {
      final db = context.read<LogsBloc>().database;
      final dLogs = await db.getDeletedLogs();
      if (mounted) {
        setState(() {
          _deletedLogs = dLogs;
          _isLoadingDeleted = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingDeleted = false;
        });
      }
    }
  }

  Future<void> _confirmClearDeletedLogs() async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Clear Deleted Logs?'),
        content: Text(
          'Permanently remove all ${_deletedLogs.length} deleted ${_deletedLogs.length == 1 ? 'log' : 'logs'} from trash?',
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
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final db = context.read<LogsBloc>().database;
      await db.clearAllDeletedLogs();
      await _loadDeletedLogs();
      if (mounted) {
        AppNotification.show(context, 'Deleted logs cleared');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log History'),
        elevation: 0,
        actions: [
          if (_deletedLogs.isNotEmpty)
            TextButton.icon(
              key: const Key('clear_deleted_logs_button'),
              onPressed: _confirmClearDeletedLogs,
              icon: Icon(Icons.delete_sweep_outlined, size: 18, color: colorScheme.error),
              label: Text(
                'Clear Deleted',
                style: TextStyle(color: colorScheme.error),
              ),
            ),
        ],
      ),
      body: BlocConsumer<LogsBloc, LogsState>(
        listener: (context, state) {
          _loadDeletedLogs();
        },
        builder: (context, logsState) {
          final templatesState = context.watch<TemplatesBloc>().state;
          final templates = templatesState.templates;
          final templateMap = {for (final t in templates) t.id: t};

          // Combine / sort active logs
          final activeLogs = List<Log>.from(logsState.logs);

          // Build unified items
          final items = <_HistoryItem>[];

          if (_selectedTab == _LogHistoryTab.all || _selectedTab == _LogHistoryTab.active) {
            for (final log in activeLogs) {
              if (_selectedTemplateId != null && log.templateId != _selectedTemplateId) {
                continue;
              }
              final t = templateMap[log.templateId];
              final title = (log.name != null && log.name!.trim().isNotEmpty)
                  ? log.name!
                  : (t?.name ?? 'Log');
              if (_searchQuery.isNotEmpty &&
                  !title.toLowerCase().contains(_searchQuery.toLowerCase())) {
                continue;
              }
              items.add(_HistoryItem(
                id: log.id,
                templateId: log.templateId,
                title: title,
                template: t,
                createdAt: log.createdAt,
                logTime: log.logTime,
                updatedAt: log.updatedAt,
                isDeleted: false,
                activeLog: log,
              ));
            }
          }

          if (_selectedTab == _LogHistoryTab.all || _selectedTab == _LogHistoryTab.deleted) {
            for (final dLog in _deletedLogs) {
              if (_selectedTemplateId != null && dLog.templateId != _selectedTemplateId) {
                continue;
              }
              final t = templateMap[dLog.templateId];
              final title = (dLog.name != null && dLog.name!.trim().isNotEmpty)
                  ? dLog.name!
                  : (t?.name ?? 'Log');
              if (_searchQuery.isNotEmpty &&
                  !title.toLowerCase().contains(_searchQuery.toLowerCase())) {
                continue;
              }
              items.add(_HistoryItem(
                id: dLog.id,
                templateId: dLog.templateId,
                title: title,
                template: t,
                createdAt: dLog.createdAt,
                logTime: dLog.logTime,
                updatedAt: dLog.updatedAt,
                deletedAt: dLog.deletedAt,
                isDeleted: true,
                deletedLog: dLog,
              ));
            }
          }

          // Sort by modified / updatedAt descending
          items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          final prefState = context.watch<PreferencesBloc>().state;

          return Column(
            children: [
              // Search & filter header
              Padding(
                padding: EdgeInsets.fromLTRB(
                  styles.spacingMedium,
                  styles.spacingSmall,
                  styles.spacingMedium,
                  styles.spacingSmall,
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search history by title...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _displayLimit = 50;
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(styles.radiusMedium),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    isDense: true,
                  ),
                  onChanged: (val) => setState(() {
                    _searchQuery = val.trim();
                    _displayLimit = 50;
                  }),
                ),
              ),

              // Status segmented tabs
              Padding(
                padding: EdgeInsets.symmetric(horizontal: styles.spacingMedium),
                child: SegmentedButton<_LogHistoryTab>(
                  segments: [
                    ButtonSegment(
                      value: _LogHistoryTab.all,
                      label: Text('All (${activeLogs.length + _deletedLogs.length})'),
                    ),
                    ButtonSegment(
                      value: _LogHistoryTab.active,
                      label: Text('Active (${activeLogs.length})'),
                    ),
                    ButtonSegment(
                      value: _LogHistoryTab.deleted,
                      label: Text('Deleted (${_deletedLogs.length})'),
                    ),
                  ],
                  selected: {_selectedTab},
                  onSelectionChanged: (newSelection) {
                    AppHaptics.selection();
                    setState(() {
                      _selectedTab = newSelection.first;
                      _displayLimit = 50;
                    });
                  },
                ),
              ),

              const SizedBox(height: 8),

              // Category filter chip bar
              if (templates.isNotEmpty)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: styles.spacingMedium),
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All Categories'),
                        selected: _selectedTemplateId == null,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedTemplateId = null;
                              _displayLimit = 50;
                            });
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      ...templates.map((t) {
                        final isSelected = _selectedTemplateId == t.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            avatar: Text(t.icon ?? '📁', style: const TextStyle(fontSize: 14)),
                            label: Text(t.name),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                _selectedTemplateId = selected ? t.id : null;
                                _displayLimit = 50;
                              });
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),

              const SizedBox(height: 8),

              // History list
              Expanded(
                child: _isLoadingDeleted
                    ? const Center(child: CircularProgressIndicator())
                    : items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Text(
                                'No log history found.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        : Builder(
                            builder: (context) {
                              final displayedItems = items.take(_displayLimit).toList();
                              final hasMore = items.length > _displayLimit;
                              final remaining = items.length - _displayLimit;

                              return ListView.separated(
                                padding: EdgeInsets.fromLTRB(
                                  styles.spacingMedium,
                                  styles.spacingSmall,
                                  styles.spacingMedium,
                                  styles.spacingLarge,
                                ),
                                itemCount: displayedItems.length + (hasMore ? 1 : 0),
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  if (index == displayedItems.length) {
                                    return Center(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        child: OutlinedButton.icon(
                                          icon: const Icon(Icons.expand_more_rounded, size: 18),
                                          label: Text('View More ($remaining remaining)'),
                                          onPressed: () {
                                            setState(() {
                                              _displayLimit += 50;
                                            });
                                          },
                                        ),
                                      ),
                                    );
                                  }
                                  final item = displayedItems[index];
                                  final currentHeader = DateHeaderHelper.formatDayHeader(item.updatedAt);
                                  final prevHeader = index > 0
                                      ? DateHeaderHelper.formatDayHeader(displayedItems[index - 1].updatedAt)
                                      : null;
                                  final isNewDay = prevHeader != currentHeader;

                                  final card = _buildHistoryCard(
                                    context,
                                    item: item,
                                    prefState: prefState,
                                  );

                                  if (!isNewDay) return card;

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: EdgeInsets.only(
                                          top: index == 0 ? 2.0 : 10.0,
                                          bottom: 6.0,
                                          left: 4.0,
                                        ),
                                        child: Text(
                                          currentHeader,
                                          style: textTheme.labelMedium?.copyWith(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      card,
                                    ],
                                  );
                                },
                              );
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHistoryCard(
    BuildContext context, {
    required _HistoryItem item,
    required PreferencesState prefState,
  }) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final catColor = item.template?.colorSeed != null
        ? Color(item.template!.colorSeed!)
        : colorScheme.primary;

    final logDateStr = prefState.formatDateTime(item.logTime);
    final createdStr = prefState.formatDateTime(item.createdAt);
    final modifiedStr = prefState.formatDateTime(item.updatedAt);

    return InkWell(
      borderRadius: BorderRadius.circular(styles.radiusMedium),
      onTap: () {
        if (!item.isDeleted && item.activeLog != null && item.template != null) {
          EditLogBottomSheet.show(
            context,
            log: item.activeLog!,
            template: item.template!,
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(styles.radiusMedium),
          border: Border.all(
            color: item.isDeleted
                ? colorScheme.error.withValues(alpha: 0.4)
                : colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
          color: item.isDeleted
              ? colorScheme.errorContainer.withValues(alpha: 0.1)
              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: category badge + title + status
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      item.template?.icon ?? '📁',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        item.template?.name ?? 'Unknown Category',
                        style: textTheme.bodySmall?.copyWith(
                          color: catColor,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (item.isDeleted)
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    ),
                    icon: const Icon(Icons.restore_rounded, size: 16),
                    label: const Text('Restore', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      context.read<LogsBloc>().add(RestoreLogRequested(logId: item.id));
                      AppNotification.show(context, 'Log restored to ledger');
                    },
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
              ],
            ),

            const SizedBox(height: 8),

            // Timestamps: Entry Date (Log Date), Created, and Modified/Deleted
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Log Date',
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      CrawlerText(
                        text: logDateStr,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                        autoCrawl: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Created',
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      CrawlerText(
                        text: createdStr,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                        autoCrawl: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.isDeleted ? 'Deleted' : 'Modified',
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      CrawlerText(
                        text: item.isDeleted && item.deletedAt != null
                            ? prefState.formatDateTime(item.deletedAt!)
                            : modifiedStr,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                        autoCrawl: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryItem {
  final String id;
  final String templateId;
  final String title;
  final Template? template;
  final DateTime createdAt;
  final DateTime logTime;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool isDeleted;
  final Log? activeLog;
  final DeletedLog? deletedLog;

  _HistoryItem({
    required this.id,
    required this.templateId,
    required this.title,
    required this.template,
    required this.createdAt,
    required this.logTime,
    required this.updatedAt,
    this.deletedAt,
    required this.isDeleted,
    this.activeLog,
    this.deletedLog,
  });
}
