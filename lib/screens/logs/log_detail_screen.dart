import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/logs/logs_state.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/card_expansion_page_route.dart';
import '../../utils/display_format_helper.dart';
import '../../utils/duration_utils.dart';
import '../../utils/formula_evaluator.dart';
import '../../widgets/app_notification.dart';
import '../templates/template_detail_screen.dart';
import 'edit_log_bottom_sheet.dart';
import 'log_card.dart';
import 'quick_log_bottom_sheet.dart';

/// A dedicated view page for an individual Log entry.
///
/// Displays formatted summary value, field-by-field numeric breakdown,
/// multiline notes, creation timestamps, and clear Edit/Delete actions.
class LogDetailScreen extends StatelessWidget {
  /// The initial log entry to display.
  final Log log;

  /// The optional template defining field labels, units, and formulas for this log.
  final Template? template;

  /// Creates a [LogDetailScreen] for [log] and optional [template].
  const LogDetailScreen({
    super.key,
    required this.log,
    this.template,
  });

  /// Formats [dt] into human-readable 12-hour full date and time string.
  static String formatFullDateTime(DateTime dt) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dayName = days[dt.weekday - 1];
    final monthName = months[dt.month - 1];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$dayName, $monthName ${dt.day}, ${dt.year} • $hour:$minute $ampm';
  }

  /// Opens the edit bottom sheet for the active log entry.
  void _editLog(BuildContext context, Log currentLog, Template? currentTemplate) {
    EditLogBottomSheet.show(
      context,
      log: currentLog,
      template: currentTemplate,
    );
  }

  /// Shows a confirmation dialog to delete the log entry.
  void _confirmDeleteLog(BuildContext context, Log currentLog) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Log Entry?'),
        content: const Text(
          'Are you sure you want to delete this log?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: colorScheme.error),
            onPressed: () {
              context.read<LogsBloc>().add(DeleteLogRequested(logId: currentLog.id));
              Navigator.of(dialogCtx).pop();
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
              AppNotification.show(context, 'Log deleted');
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Navigates to the parent template view screen.
  void _openTemplateDetail(BuildContext context, Template currentTemplate) {
    if (GoRouter.maybeOf(context) != null) {
      context.push('/template-detail', extra: currentTemplate);
    } else {
      final templatesBloc = context.read<TemplatesBloc>();
      final logsBloc = context.read<LogsBloc>();
      TagsBloc? tagsBloc;
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}

      Navigator.of(context).push(
        CardExpansionPageRoute(
          child: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: TemplateDetailScreen(template: currentTemplate),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return BlocListener<LogsBloc, LogsState>(
      listener: (context, state) {
        // If log was deleted from database, pop back
        if (state.status == LogsStatus.success &&
            !state.logs.any((l) => l.id == log.id)) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        }
      },
      child: BlocBuilder<TemplatesBloc, TemplatesState>(
        builder: (context, templatesState) {
          return BlocBuilder<LogsBloc, LogsState>(
            builder: (context, logsState) {
              // Retrieve reactive log instance if available
              final currentLog = logsState.logs.firstWhere(
                (l) => l.id == log.id,
                orElse: () => log,
              );

              // Resolve template
              final currentTemplate = templatesState.templates.firstWhere(
                (t) => t.id == currentLog.templateId,
                orElse: () => template ??
                    Template(
                      id: currentLog.templateId,
                      name: currentLog.name ?? 'Log Entry',
                      templateType: 'standard',
                      allowsSelfGrouping: false,
                      isPinnedToDashboard: false,
                      icon: '📁',
                    ),
              );

              final accentColor = currentTemplate.colorSeed != null
                  ? Color(currentTemplate.colorSeed!)
                  : colorScheme.primary;

              final formattedValue = DisplayFormatHelper.formatLogValue(
                log: currentLog,
                template: currentTemplate,
              );

              return Scaffold(
                appBar: AppBar(
                  title: const Text('Log Entry'),
                  actions: [
                    IconButton(
                      key: const Key('copy_log_button'),
                      icon: const Icon(Icons.content_copy_rounded),
                      tooltip: 'Duplicate Log (Now)',
                      onPressed: () {
                        QuickLogBottomSheet.show(
                          context,
                          template: currentTemplate,
                          copiedFromLog: currentLog,
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit Entry',
                      onPressed: () => _editLog(context, currentLog, currentTemplate),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: colorScheme.error),
                      tooltip: 'Delete Entry',
                      onPressed: () => _confirmDeleteLog(context, currentLog),
                    ),
                  ],
                ),
                body: SafeArea(
                  child: ListView(
                    padding: EdgeInsets.symmetric(
                      horizontal: styles?.spacingMedium ?? 16.0,
                      vertical: styles?.spacingSmall ?? 8.0,
                    ),
                    children: [
                      // 1. Hero Summary Card
                      _buildHeroSummaryCard(
                        context,
                        currentLog,
                        currentTemplate,
                        accentColor,
                        formattedValue,
                      ),
                      const SizedBox(height: 16),

                      // 2. Field-by-field Numeric Breakdown
                      _buildFieldBreakdownCard(
                        context,
                        currentLog,
                        currentTemplate,
                        accentColor,
                      ),
                      const SizedBox(height: 16),

                      // 3. Child Logs Section (if this entry has sub-logs)
                      if (currentLog.numeric6 != null && currentLog.numeric6! > 0) ...[
                        _buildChildLogsCard(context, currentLog),
                        const SizedBox(height: 16),
                      ],

                      // 4. Notes Section
                      _buildNotesCard(context, currentLog, currentTemplate),
                      const SizedBox(height: 16),

                      // 4. Timestamps & Metadata
                      _buildMetadataCard(context, currentLog),
                      const SizedBox(height: 24),

                      // 5. Action Buttons (Edit / Delete)
                      _buildActionButtons(context, currentLog, currentTemplate),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Builds the top hero summary card showing the category pill, big formatted value,
  /// optional entry name, and log time.
  Widget _buildHeroSummaryCard(
    BuildContext context,
    Log currentLog,
    Template currentTemplate,
    Color accentColor,
    String formattedValue,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final cardBg = accentColor.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 24.0),
        border: Border.all(color: accentColor.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Pill & Group Badge
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openTemplateDetail(context, currentTemplate),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        currentTemplate.icon ?? '📁',
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        currentTemplate.name,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_ios, size: 10, color: accentColor),
                    ],
                  ),
                ),
              ),
              if (currentLog.numeric6 != null && currentLog.numeric6! > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.layers_rounded, size: 14, color: colorScheme.onSecondaryContainer),
                      const SizedBox(width: 4),
                      Text(
                        '${currentLog.numeric6!.toInt()} sub-logs',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Main Display Value (if numerics exist)
          if (formattedValue.isNotEmpty) ...[
            Text(
              formattedValue,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            if (currentLog.name != null && currentLog.name!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              CrawlerText(
                text: currentLog.name!,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
                autoCrawl: true,
              ),
            ],
          ] else if (currentLog.name != null && currentLog.name!.trim().isNotEmpty) ...[
            Text(
              currentLog.name!,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Log Timestamp
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 16, color: colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  formatFullDateTime(currentLog.logTime),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),

          // Optional Tags
          Builder(
            builder: (context) {
              final rawTags = [
                currentLog.tag1,
                currentLog.tag2,
                currentLog.tag3,
                currentLog.tag4,
                currentLog.tag5,
              ]
                  .where((t) => t != null && t.trim().isNotEmpty)
                  .cast<String>()
                  .toList();
              if (rawTags.isEmpty) return const SizedBox.shrink();

              // Prioritize special tags ('Repetitive', 'Imported') to come before any other tags
              bool isSpecialTag(String t) {
                final l = t.trim().toLowerCase();
                return l == 'repetitive' || l == 'imported' || l == '🔁' || l == '⤓' || l.startsWith('🔁') || l.startsWith('⤓');
              }
              rawTags.sort((a, b) {
                final aSp = isSpecialTag(a);
                final bSp = isSpecialTag(b);
                if (aSp && !bSp) return -1;
                if (!aSp && bSp) return 1;
                return 0;
              });

              TagsBloc? tagsBloc;
              try {
                tagsBloc = context.read<TagsBloc>();
              } catch (_) {}

              if (tagsBloc == null) {
                return Padding(
                  padding: const EdgeInsets.only(top: 12.0),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: rawTags.map((name) {
                      final isImported = name.toLowerCase() == 'imported' || name == '⤓' || name == 'file_download_outlined';
                      final isRepetitive = name.toLowerCase() == 'repetitive' || name == '🔁' || name == 'repeat_rounded' || name == 'repeat';
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        constraints: const BoxConstraints(maxWidth: 160),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                          border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isImported)
                              Icon(Icons.file_download_outlined, size: 13, color: accentColor)
                            else if (isRepetitive)
                              Icon(Icons.repeat_rounded, size: 13, color: accentColor)
                            else
                              const Text('🏷️', style: TextStyle(fontSize: 12)),
                            const SizedBox(width: 4),
                            Flexible(
                              child: CrawlerText(
                                text: name,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.bold,
                                ),
                                autoCrawl: false,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: BlocBuilder<TagsBloc, TagsState>(
                  bloc: tagsBloc,
                  builder: (context, tagsState) {
                    return Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: rawTags.map((name) {
                        final match = tagsState.findByName(currentTemplate.id, name);
                        final isImported = name.toLowerCase() == 'imported' ||
                            name == '⤓' ||
                            match?.icon == 'file_download_outlined' ||
                            match?.icon == '⤓';
                        final isRepetitive = name.toLowerCase() == 'repetitive' ||
                            name == '🔁' ||
                            match?.icon == 'repeat_rounded' ||
                            match?.icon == '🔁';
                        final iconStr = match?.icon ?? '🏷️';
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          constraints: const BoxConstraints(maxWidth: 160),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                            border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isImported)
                                Icon(Icons.file_download_outlined, size: 13, color: accentColor)
                              else if (isRepetitive)
                                Icon(Icons.repeat_rounded, size: 13, color: accentColor)
                              else
                                Text(iconStr, style: const TextStyle(fontSize: 12)),
                              const SizedBox(width: 4),
                              Flexible(
                                child: CrawlerText(
                                  text: name,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  autoCrawl: false,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Builds a card displaying individual numeric fields with their label, value, unit, and formula badge.
  Widget _buildFieldBreakdownCard(
    BuildContext context,
    Log currentLog,
    Template currentTemplate,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final formulas = FormulaEvaluator.parseFormulasFromConfig(currentTemplate.fieldsConfigJson);

    final numValues = [
      currentLog.numeric1,
      currentLog.numeric2,
      currentLog.numeric3,
      currentLog.numeric4,
      currentLog.numeric5,
    ];

    final numLabels = [
      currentTemplate.numeric1Label,
      currentTemplate.numeric2Label,
      currentTemplate.numeric3Label,
      currentTemplate.numeric4Label,
      currentTemplate.numeric5Label,
    ];

    final unitLabels = [
      currentTemplate.unit1Label,
      currentTemplate.unit2Label,
      currentTemplate.unit3Label,
      currentTemplate.unit4Label,
      currentTemplate.unit5Label,
    ];

    final durationFields = FormulaEvaluator.parseDurationNumericsFromConfig(
      currentTemplate.fieldsConfigJson,
    );

    final activeFields = <_LoggedField>[];
    for (int i = 0; i < 5; i++) {
      final val = numValues[i];
      final label = numLabels[i];
      final unit = unitLabels[i];
      final formula = formulas[i + 1];
      final isDuration = durationFields[i + 1] == true;

      if (val != null || (label != null && label.isNotEmpty)) {
        activeFields.add(_LoggedField(
          index: i + 1,
          label: (label != null && label.isNotEmpty) ? label : 'Numeric ${i + 1}',
          value: val != null
              ? (isDuration
                  ? DurationUtils.formatMinutes(val)
                  : DisplayFormatHelper.formatNumber(val))
              : '—',
          unit: isDuration ? '' : (unit ?? ''),
          formula: formula,
        ));
      }
    }

    if (activeFields.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calculate_outlined, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Recorded Values',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...activeFields.map((f) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8.0),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                f.label,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (f.formula != null && f.formula!.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: colorScheme.tertiaryContainer,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'fx',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onTertiaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (f.formula != null && f.formula!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              '= ${f.formula}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.tertiary,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Text(
                      f.value,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    if (f.unit.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Text(
                        f.unit,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  /// Builds the child logs card for grouped parent logs.
  Widget _buildChildLogsCard(BuildContext context, Log currentLog) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final database = context.read<AppDatabase>();
    final templatesBloc = context.read<TemplatesBloc>();
    final templateMap = {for (final t in templatesBloc.state.templates) t.id: t};

    TagsBloc? tagsBloc;
    try {
      tagsBloc = context.read<TagsBloc>();
    } catch (_) {}
    final allTags = tagsBloc?.state.tags;

    return FutureBuilder<List<Log>>(
      future: database.getChildLogsForParent(currentLog.id),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }
        final children = snapshot.data!;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.layers_rounded, size: 20, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Sub-Logs (${children.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...children.map((child) {
                  final childTemplate = templateMap[child.templateId];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: LogCard.fromLog(
                      log: child,
                      template: childTemplate,
                      allTags: allTags,
                      onTap: () {
                        if (GoRouter.maybeOf(context) != null) {
                          context.push('/log-detail', extra: child);
                        } else {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => LogDetailScreen(
                                log: child,
                                template: childTemplate,
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds the notes section displaying multiline notes or an empty prompt.
  Widget _buildNotesCard(BuildContext context, Log currentLog, Template currentTemplate) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final hasNotes = currentLog.string1 != null && currentLog.string1!.trim().isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notes_rounded, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Notes',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (hasNotes)
              Text(
                currentLog.string1!.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                  height: 1.4,
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'No notes added for this entry.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Note'),
                    onPressed: () => _editLog(context, currentLog, currentTemplate),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Builds a subtle metadata card with creation and update timestamps.
  Widget _buildMetadataCard(BuildContext context, Log currentLog) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                'Entry Details',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Created: ${formatFullDateTime(currentLog.createdAt)}',
            style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          if (currentLog.updatedAt != currentLog.createdAt) ...[
            const SizedBox(height: 4),
            Text(
              'Updated: ${formatFullDateTime(currentLog.updatedAt)}',
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }

  /// Builds prominent bottom action buttons for Edit and Delete.
  Widget _buildActionButtons(BuildContext context, Log currentLog, Template currentTemplate) {
    final colorScheme = Theme.of(context).colorScheme;
    final styles = Theme.of(context).extension<AppStyles>();

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            icon: Icon(Icons.delete_outline, color: colorScheme.error),
            label: Text('Delete', style: TextStyle(color: colorScheme.error)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: colorScheme.error.withValues(alpha: 0.6)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
              ),
            ),
            onPressed: () => _confirmDeleteLog(context, currentLog),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit Entry'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
              ),
            ),
            onPressed: () => _editLog(context, currentLog, currentTemplate),
          ),
        ),
      ],
    );
  }
}

class _LoggedField {
  final int index;
  final String label;
  final String value;
  final String unit;
  final String? formula;

  const _LoggedField({
    required this.index,
    required this.label,
    required this.value,
    required this.unit,
    this.formula,
  });
}
