import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../services/import/log_import_models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_notification.dart';
import '../logs/edit_log_bottom_sheet.dart';
import '../logs/log_card.dart';

/// Screen displaying staged candidate logs and new tags ready for import.
///
/// Features:
/// 1. Visual parity with [LogsScreen], grouping logs chronologically by day headers.
/// 2. Interactive editing: Tapping any card opens [EditLogBottomSheet] for in-memory modification.
/// 3. Swipe-to-delete to discard unwanted candidate entries.
/// 4. Sticky header displaying total count and new tags to be created.
/// 5. Sticky bottom confirmation button executing atomic batch persistence.
class ImportPreviewScreen extends StatefulWidget {
  final Template template;
  final LogImportValidationResult validationResult;

  const ImportPreviewScreen({
    super.key,
    required this.template,
    required this.validationResult,
  });

  @override
  State<ImportPreviewScreen> createState() => _ImportPreviewScreenState();
}

class _ImportPreviewScreenState extends State<ImportPreviewScreen> {
  late List<LogImportCandidate> _stagedLogs;
  late List<LogImportTag> _newTagsToCreate;

  @override
  void initState() {
    super.initState();
    // Create an editable copy of candidates and new tags
    _stagedLogs = List<LogImportCandidate>.from(widget.validationResult.stagedLogs);
    // Sort chronologically descending
    _stagedLogs.sort((a, b) => b.logTime.compareTo(a.logTime));
    _newTagsToCreate = List<LogImportTag>.from(widget.validationResult.newTagsToCreate);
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
      return '$dayName, $monthName ${dt.day}';
    }
  }

  void _editCandidate(int index) {
    final candidate = _stagedLogs[index];
    final log = candidate.toLog(widget.template.id);

    EditLogBottomSheet.show(
      context,
      log: log,
      template: widget.template,
      onSaveCustom: (updatedLog) {
        setState(() {
          _stagedLogs[index] = LogImportCandidate.fromLog(updatedLog);
          _stagedLogs.sort((a, b) => b.logTime.compareTo(a.logTime));
        });
      },
      onDeleteCustom: (deletedLog) {
        setState(() {
          _stagedLogs.removeAt(index);
        });
      },
    );
  }

  void _confirmImport() {
    if (_stagedLogs.isEmpty) return;

    final logsBloc = context.read<LogsBloc>();
    logsBloc.add(
      BatchImportLogsRequested(
        templateId: widget.template.id,
        candidates: _stagedLogs,
        newTags: _newTagsToCreate,
      ),
    );

    try {
      context.read<TagsBloc>().add(const LoadTagsRequested());
    } catch (_) {}

    Navigator.of(context).pop(true);

    AppNotification.showSuccess(
      context,
      'Successfully imported ${_stagedLogs.length} logs and created ${_newTagsToCreate.length} tags',
      iconWidget: widget.template.icon != null
          ? Text(widget.template.icon!, style: const TextStyle(fontSize: 18))
          : null,
      accentColor: widget.template.colorSeed != null ? Color(widget.template.colorSeed!) : null,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accentColor = widget.template.colorSeed != null
        ? Color(widget.template.colorSeed!)
        : colorScheme.primary;

    // Combine existing DB tags with staged new tags for icon mapping in LogCard
    final dbTags = context.watch<TagsBloc?>()?.state.tags ?? <Tag>[];
    final combinedTags = <Tag>[
      ...dbTags,
      ..._newTagsToCreate.map((t) => Tag(
            id: t.name,
            templateId: widget.template.id,
            name: t.name,
            icon: t.icon,
            colorSeed: t.colorSeed,
          )),
    ];

    // Group candidates by day
    final Map<String, List<MapEntry<int, LogImportCandidate>>> groupedLogs = {};
    for (int i = 0; i < _stagedLogs.length; i++) {
      final candidate = _stagedLogs[i];
      final header = _getDayHeader(candidate.logTime);
      groupedLogs.putIfAbsent(header, () => []).add(MapEntry(i, candidate));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Preview Import: ${widget.template.name}',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          // 1. Sticky Summary & Tags Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: Border(
                bottom: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_stagedLogs.length} ${_stagedLogs.length == 1 ? 'entry' : 'entries'} ready',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_newTagsToCreate.length} new tags to create',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_newTagsToCreate.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 28,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _newTagsToCreate.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, idx) {
                        final tag = _newTagsToCreate[idx];
                        final isImported = tag.name.toLowerCase() == 'imported' || tag.icon == 'file_download_outlined' || tag.icon == '⤓';
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isImported) ...[
                                Icon(Icons.file_download_outlined, size: 13, color: accentColor),
                                const SizedBox(width: 4),
                                Text(
                                  tag.name,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ] else ...[
                                Text(
                                  '${tag.icon != null ? "${tag.icon} " : "🏷️ "}${tag.name}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (widget.validationResult.warnings.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 16, color: Colors.amber),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${widget.validationResult.warnings.length} non-fatal warnings (e.g. capped tags, default timestamps). Tap any card to review.',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.brightness == Brightness.dark
                                  ? Colors.amber.shade200
                                  : Colors.amber.shade900,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 2. Candidate Logs List grouped by Day
          Expanded(
            child: _stagedLogs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox_outlined, size: 48, color: colorScheme.outline),
                        const SizedBox(height: 12),
                        Text(
                          'No logs to import',
                          style: theme.textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'All candidate entries have been discarded.',
                          style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.outline),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                    itemCount: groupedLogs.length,
                    itemBuilder: (context, groupIndex) {
                      final groupEntry = groupedLogs.entries.elementAt(groupIndex);
                      final dayHeader = groupEntry.key;
                      final entriesInDay = groupEntry.value;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                            child: Text(
                              dayHeader,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          ...entriesInDay.map((entry) {
                            final originalIndex = entry.key;
                            final candidate = entry.value;
                            final log = candidate.toLog(widget.template.id);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Dismissible(
                                key: ValueKey('candidate_${candidate.id}'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.symmetric(horizontal: 20),
                                  decoration: BoxDecoration(
                                    color: colorScheme.error,
                                    borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                                  ),
                                  child: Icon(Icons.delete_outline, color: colorScheme.onError),
                                ),
                                onDismissed: (_) {
                                  setState(() {
                                    _stagedLogs.removeWhere((c) => c.id == candidate.id);
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Entry removed'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                                child: LogCard.fromLog(
                                  log: log,
                                  template: widget.template,
                                  allTags: combinedTags,
                                  formattedTime: _formatTime(candidate.logTime),
                                  onTap: () => _editCandidate(originalIndex),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                    tooltip: 'Edit entry',
                                    onPressed: () => _editCandidate(originalIndex),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
          ),

          // 3. Sticky Bottom Confirmation Button
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  icon: const Icon(Icons.check_circle_outline, size: 20),
                  label: Text(
                    'Confirm Import (${_stagedLogs.length} ${_stagedLogs.length == 1 ? 'Log' : 'Logs'})',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                    ),
                  ),
                  onPressed: _stagedLogs.isEmpty ? null : _confirmImport,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
