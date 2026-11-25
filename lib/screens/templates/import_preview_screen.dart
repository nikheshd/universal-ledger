import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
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
  bool _newLogsExpanded = true;
  bool _modifiedLogsExpanded = true;

  @override
  void initState() {
    super.initState();
    // Create an editable copy of candidates and new tags
    _stagedLogs = List<LogImportCandidate>.from(widget.validationResult.stagedLogs);
    _preserveHierarchyOrder();
    _newTagsToCreate = List<LogImportTag>.from(widget.validationResult.newTagsToCreate);
  }

  void _preserveHierarchyOrder() {
    final topLevel = <LogImportCandidate>[];
    final childrenByParent = <String, List<LogImportCandidate>>{};
    for (final c in _stagedLogs) {
      if (c.parentCandidateId != null) {
        (childrenByParent[c.parentCandidateId!] ??= []).add(c);
      } else {
        topLevel.add(c);
      }
    }
    topLevel.sort((a, b) => b.logTime.compareTo(a.logTime));

    final ordered = <LogImportCandidate>[];
    for (int i = 0; i < topLevel.length; i++) {
      final parent = topLevel[i];
      final children = childrenByParent[parent.id];
      if (children != null && children.isNotEmpty) {
        final updatedParent = parent.copyWith(childCount: children.length);
        ordered.add(updatedParent);
        children.sort((a, b) => a.logTime.compareTo(b.logTime));
        ordered.addAll(children);
      } else {
        ordered.add(parent);
      }
    }
    for (final c in _stagedLogs) {
      if (c.parentCandidateId != null && !ordered.contains(c)) {
        ordered.add(c);
      }
    }
    _stagedLogs = ordered;
  }

  void _recalculateParentAggregations(String parentId) {
    final parentIdx = _stagedLogs.indexWhere((c) => c.id == parentId);
    if (parentIdx == -1) return;
    final parent = _stagedLogs[parentIdx];
    final templatesState = context.read<TemplatesBloc?>()?.state;
    final templatesMap = {for (final t in templatesState?.templates ?? <Template>[]) t.id: t};
    final pTemplate = (parent.templateId != null ? templatesMap[parent.templateId] : null) ?? widget.template;

    final children = _stagedLogs.where((c) => c.parentCandidateId == parentId).toList();
    final childCount = children.length;

    Map<String, dynamic> aggregations = {};
    if (pTemplate.fieldsConfigJson != null && pTemplate.fieldsConfigJson!.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(pTemplate.fieldsConfigJson!) as Map<String, dynamic>;
        if (decoded.containsKey('aggregations') && decoded['aggregations'] is Map) {
          aggregations = Map<String, dynamic>.from(decoded['aggregations'] as Map);
        }
      } catch (_) {}
    }

    final sameCategoryChildren = children.where((c) => (c.templateId ?? widget.template.id) == pTemplate.id).toList();

    double? aggregateField(int index, List<double?> values) {
      final valid = values.whereType<double>().toList();
      if (valid.isEmpty) return null;
      final aggRule = (aggregations['numeric$index'] ?? 'SUM').toString().toUpperCase();
      switch (aggRule) {
        case 'AVG':
          return valid.reduce((a, b) => a + b) / valid.length;
        case 'MIN':
          return valid.reduce((a, b) => a < b ? a : b);
        case 'MAX':
          return valid.reduce((a, b) => a > b ? a : b);
        case 'COUNT':
          return valid.length.toDouble();
        case 'LAST':
          return valid.last;
        case 'SUM':
        default:
          return valid.reduce((a, b) => a + b);
      }
    }

    if (pTemplate.allowsSelfGrouping && sameCategoryChildren.isNotEmpty) {
      final n1 = aggregateField(1, sameCategoryChildren.map((c) => c.numeric1).toList());
      final n2 = aggregateField(2, sameCategoryChildren.map((c) => c.numeric2).toList());
      final n3 = aggregateField(3, sameCategoryChildren.map((c) => c.numeric3).toList());
      final n4 = aggregateField(4, sameCategoryChildren.map((c) => c.numeric4).toList());
      final n5 = aggregateField(5, sameCategoryChildren.map((c) => c.numeric5).toList());
      final n6 = aggregateField(6, sameCategoryChildren.map((c) => c.numeric6).toList());
      final n7 = aggregateField(7, sameCategoryChildren.map((c) => c.numeric7).toList());
      final n8 = aggregateField(8, sameCategoryChildren.map((c) => c.numeric8).toList());
      final n9 = aggregateField(9, sameCategoryChildren.map((c) => c.numeric9).toList());
      final n10 = aggregateField(10, sameCategoryChildren.map((c) => c.numeric10).toList());

      _stagedLogs[parentIdx] = parent.copyWith(
        childCount: childCount,
        numeric1: n1,
        numeric2: n2,
        numeric3: n3,
        numeric4: n4,
        numeric5: n5,
        numeric6: n6,
        numeric7: n7,
        numeric8: n8,
        numeric9: n9,
        numeric10: n10,
      );
    } else {
      _stagedLogs[parentIdx] = parent.copyWith(
        childCount: childCount,
      );
    }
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
    final templatesState = context.read<TemplatesBloc?>()?.state;
    final templatesMap = {for (final t in templatesState?.templates ?? <Template>[]) t.id: t};
    final targetTemplate = (candidate.templateId != null ? templatesMap[candidate.templateId] : null) ?? widget.template;

    final log = candidate.toLog(targetTemplate.id);

    // In-memory child logs staged for this parent candidate
    final childLogs = _stagedLogs
        .where((c) => c.parentCandidateId == candidate.id)
        .map((c) => c.toLog(c.templateId ?? targetTemplate.id))
        .toList();

    // In-memory parent logs staged for this child candidate
    final parentLogs = <Log>[];
    if (candidate.isChild && candidate.parentCandidateId != null) {
      final parentMatches = _stagedLogs
          .where((c) => c.id == candidate.parentCandidateId)
          .map((c) => c.toLog(c.templateId ?? targetTemplate.id));
      if (parentMatches.isNotEmpty) {
        parentLogs.addAll(parentMatches);
      }
    }

    EditLogBottomSheet.show(
      context,
      log: log,
      template: targetTemplate,
      initialChildLogs: childLogs.isNotEmpty ? childLogs : null,
      initialParentLogs: parentLogs.isNotEmpty ? parentLogs : null,
      onSaveCustomWithChildren: (updatedLog, updatedChildLogs) {
        setState(() {
          final old = _stagedLogs[index];
          _stagedLogs[index] = old.copyWith(
            name: updatedLog.name,
            logTime: updatedLog.logTime,
            numeric1: updatedLog.numeric1,
            numeric2: updatedLog.numeric2,
            numeric3: updatedLog.numeric3,
            numeric4: updatedLog.numeric4,
            numeric5: updatedLog.numeric5,
            numeric6: updatedLog.numeric6,
            numeric7: updatedLog.numeric7,
            numeric8: updatedLog.numeric8,
            numeric9: updatedLog.numeric9,
            numeric10: updatedLog.numeric10,
            notes: updatedLog.string1,
            string2: updatedLog.string2,
            string3: updatedLog.string3,
            tags: [
              updatedLog.tag1,
              updatedLog.tag2,
              updatedLog.tag3,
              updatedLog.tag4,
              updatedLog.tag5,
              updatedLog.tag6,
              updatedLog.tag7,
              updatedLog.tag8,
              updatedLog.tag9,
              updatedLog.tag10,
            ].where((t) => t != null && t.trim().isNotEmpty).cast<String>().toList(),
            childCount: updatedChildLogs.isNotEmpty ? updatedChildLogs.length : null,
          );

          // Synchronize child logs for this candidate
          final updatedChildIds = updatedChildLogs.map((c) => c.id).toSet();
          // Remove deleted children
          _stagedLogs.removeWhere((c) => c.parentCandidateId == old.id && !updatedChildIds.contains(c.id) && !updatedChildIds.contains(c.existingLogId));

          // Update existing or add new children
          for (final child in updatedChildLogs) {
            final existingIdx = _stagedLogs.indexWhere((c) => c.id == child.id || (c.existingLogId != null && c.existingLogId == child.id));
            if (existingIdx != -1) {
              final cOld = _stagedLogs[existingIdx];
              _stagedLogs[existingIdx] = cOld.copyWith(
                name: child.name,
                logTime: child.logTime,
                numeric1: child.numeric1,
                numeric2: child.numeric2,
                numeric3: child.numeric3,
                numeric4: child.numeric4,
                numeric5: child.numeric5,
                numeric6: child.numeric6,
                numeric7: child.numeric7,
                numeric8: child.numeric8,
                numeric9: child.numeric9,
                numeric10: child.numeric10,
                notes: child.string1,
                isChild: true,
                parentCandidateId: old.id,
              );
            } else {
              _stagedLogs.add(LogImportCandidate.fromLog(child).copyWith(
                isChild: true,
                parentCandidateId: old.id,
              ));
            }
          }

          // If old was a child of another candidate, recompute parent aggregations
          if (old.parentCandidateId != null) {
            _recalculateParentAggregations(old.parentCandidateId!);
          }

          _preserveHierarchyOrder();
        });
      },
      onSaveCustom: (updatedLog) {
        setState(() {
          final old = _stagedLogs[index];
          _stagedLogs[index] = old.copyWith(
            name: updatedLog.name,
            logTime: updatedLog.logTime,
            numeric1: updatedLog.numeric1,
            numeric2: updatedLog.numeric2,
            numeric3: updatedLog.numeric3,
            numeric4: updatedLog.numeric4,
            numeric5: updatedLog.numeric5,
            numeric6: updatedLog.numeric6,
            numeric7: updatedLog.numeric7,
            numeric8: updatedLog.numeric8,
            numeric9: updatedLog.numeric9,
            numeric10: updatedLog.numeric10,
            notes: updatedLog.string1,
            string2: updatedLog.string2,
            string3: updatedLog.string3,
            tags: [
              updatedLog.tag1,
              updatedLog.tag2,
              updatedLog.tag3,
              updatedLog.tag4,
              updatedLog.tag5,
              updatedLog.tag6,
              updatedLog.tag7,
              updatedLog.tag8,
              updatedLog.tag9,
              updatedLog.tag10,
            ].where((t) => t != null && t.trim().isNotEmpty).cast<String>().toList(),
          );

          if (old.parentCandidateId != null) {
            _recalculateParentAggregations(old.parentCandidateId!);
          }

          _preserveHierarchyOrder();
        });
      },
      onDeleteCustom: (deletedLog) {
        setState(() {
          final removed = _stagedLogs.removeAt(index);
          for (int i = 0; i < _stagedLogs.length; i++) {
            if (_stagedLogs[i].parentCandidateId == removed.id) {
              _stagedLogs[i] = _stagedLogs[i].copyWith(isChild: false, parentCandidateId: null);
            }
          }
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

    AppNotification.show(
      context,
      '${_stagedLogs.length} logs imported',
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
    final templatesState = context.watch<TemplatesBloc?>()?.state;
    final templatesMap = {for (final t in templatesState?.templates ?? <Template>[]) t.id: t};

    final combinedTags = <Tag>[
      ...dbTags,
      ..._newTagsToCreate.map((t) => Tag(
            id: t.name,
            templateId: t.templateId ?? widget.template.id,
            name: t.name,
            icon: t.icon,
            colorSeed: t.colorSeed,
          )),
    ];

    final existingLogs = context.watch<LogsBloc>().state.logs;
    final existingDbIds = existingLogs.map((l) => l.id).toSet();

    final modifiedEntries = <MapEntry<int, LogImportCandidate>>[];
    final newEntries = <MapEntry<int, LogImportCandidate>>[];

    for (int i = 0; i < _stagedLogs.length; i++) {
      final c = _stagedLogs[i];
      if (c.existingLogId != null && existingDbIds.contains(c.existingLogId)) {
        modifiedEntries.add(MapEntry(i, c));
      } else {
        newEntries.add(MapEntry(i, c));
      }
    }

    Widget buildEntryList(List<MapEntry<int, LogImportCandidate>> entries) {
      final Map<String, List<MapEntry<int, LogImportCandidate>>> grouped = {};
      for (final entry in entries) {
        final header = _getDayHeader(entry.value.logTime);
        grouped.putIfAbsent(header, () => []).add(entry);
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final group in grouped.entries) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
              child: Text(
                group.key,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...group.value.map((entry) {
              final originalIndex = entry.key;
              final candidate = entry.value;
              final cardTemplate = (candidate.templateId != null ? templatesMap[candidate.templateId] : null) ?? widget.template;
              final log = candidate.toLog(cardTemplate.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: LogCard.fromLog(
                  log: log,
                  template: cardTemplate,
                  allTags: combinedTags,
                  formattedTime: _formatTime(candidate.logTime),
                  onTap: () => _editCandidate(originalIndex),
                ),
              );
            }),
          ],
        ],
      );
    }

    final uniqueCatNames = _stagedLogs
        .map((c) => c.categoryName ?? (templatesMap[c.templateId]?.name) ?? widget.template.name)
        .toSet();
    final titleText = uniqueCatNames.length > 1
        ? 'Preview Import (${uniqueCatNames.length} categories)'
        : 'Preview Import: ${uniqueCatNames.isNotEmpty ? uniqueCatNames.first : widget.template.name}';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titleText,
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
                      modifiedEntries.isNotEmpty
                          ? '${modifiedEntries.length} to update, ${newEntries.length} new'
                          : '${_stagedLogs.length} ${_stagedLogs.length == 1 ? 'entry' : 'entries'} ready',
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
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                    children: [
                      // New Logs on top (collapsible)
                      if (newEntries.isNotEmpty) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            setState(() {
                              _newLogsExpanded = !_newLogsExpanded;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Row(
                              children: [
                                Icon(Icons.add_circle_outline, size: 18, color: accentColor),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'New Logs (${newEntries.length})',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: accentColor,
                                    ),
                                  ),
                                ),
                                Icon(
                                  _newLogsExpanded
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  size: 20,
                                  color: accentColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_newLogsExpanded) ...[
                          const SizedBox(height: 4),
                          buildEntryList(newEntries),
                        ],
                        const SizedBox(height: 16),
                      ],

                      // Modified Logs on bottom (collapsible)
                      if (modifiedEntries.isNotEmpty) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            setState(() {
                              _modifiedLogsExpanded = !_modifiedLogsExpanded;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Row(
                              children: [
                                Icon(Icons.edit_note_rounded, size: 18, color: colorScheme.secondary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Modified Logs (${modifiedEntries.length})',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.secondary,
                                    ),
                                  ),
                                ),
                                Icon(
                                  _modifiedLogsExpanded
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  size: 20,
                                  color: colorScheme.secondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_modifiedLogsExpanded) ...[
                          const SizedBox(height: 4),
                          buildEntryList(modifiedEntries),
                        ],
                        const SizedBox(height: 16),
                      ],
                    ],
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
