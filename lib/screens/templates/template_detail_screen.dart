import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/logs/logs_state.dart';
import '../../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_event.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../blocs/templates/templates_state.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/display_format_helper.dart';
import '../../utils/formula_evaluator.dart';
import '../logs/logs_screen.dart';
import '../logs/quick_log_bottom_sheet.dart';
import '../tags/tag_manager_modal.dart';
import '../../widgets/edit_tag_modal.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/tag_box.dart';
import 'create_template_screen.dart';
import 'import_logs_modal.dart';
import '../../models/default_templates.dart';
import '../../models/automation_rule.dart';
import '../../services/category_order_service.dart';
import 'automation_bottom_sheet.dart';

/// Arguments passed when navigating to [TemplateDetailScreen].
class TemplateDetailArgs {
  final Template template;
  final bool isPreview;
  final List<DefaultTagPreset>? previewTags;

  const TemplateDetailArgs({
    required this.template,
    this.isPreview = false,
    this.previewTags,
  });
}

/// A dedicated view page for a Category / Template.
///
/// Displays category metadata, configured tracking schema, formulas,
/// recent activity/logs, quick-log entry triggers, and modular placeholder
/// sections for upcoming Goals and Dashboards.
class TemplateDetailScreen extends StatelessWidget {
  /// The initial template entity to display.
  final Template template;

  /// Whether this screen is opened in read-only preview mode (e.g. from starter setup page).
  final bool isPreview;

  /// Optional preview tags to display when [isPreview] is true and category has not been saved yet.
  final List<DefaultTagPreset>? previewTags;

  /// Creates a [TemplateDetailScreen] for [template].
  const TemplateDetailScreen({
    super.key,
    required this.template,
    this.isPreview = false,
    this.previewTags,
  });

  /// Formats [dt] into human-readable 12-hour time (e.g. `'2:30 PM'`).
  String _formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  String _formatDateOnly(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}';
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
      createdAt: s.createdAt,
      updatedAt: s.updatedAt,
      metadataJson: s.metadataJson,
    );
  }

  TagsBloc? _findTagsBloc(BuildContext context) {
    try {
      return context.read<TagsBloc>();
    } catch (_) {
      return null;
    }
  }

  /// Opens the edit category flow.
  void _editCategory(BuildContext context, Template currentTemplate) {
    if (GoRouter.maybeOf(context) != null) {
      context.push('/create-template', extra: currentTemplate);
    } else {
      final templatesBloc = context.read<TemplatesBloc>();
      final tagsBloc = _findTagsBloc(context);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: CreateTemplateScreen(existingTemplate: currentTemplate),
          ),
        ),
      );
    }
  }

  /// Shows a confirmation dialog to delete the category.
  Future<void> _confirmDeleteCategory(BuildContext context, Template currentTemplate) async {
    final colorScheme = Theme.of(context).colorScheme;
    int logCount = 0;
    int repCount = 0;
    int schedCount = 0;

    try {
      final db = context.read<AppDatabase>();
      logCount = await (db.select(db.logs)..where((l) => l.templateId.equals(currentTemplate.id))).get().then((r) => r.length);
      repCount = await (db.select(db.repetitiveLogs)..where((r) => r.templateId.equals(currentTemplate.id))).get().then((r) => r.length);
      schedCount = await (db.select(db.scheduledLogs)..where((s) => s.templateId.equals(currentTemplate.id))).get().then((r) => r.length);
    } catch (_) {}

    final totalCount = logCount + repCount + schedCount;

    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Delete "${currentTemplate.name}"?'),
        content: Text(
          'Are you sure you want to delete this category?\n\n'
          'This will permanently delete:\n'
          '• $logCount log${logCount == 1 ? '' : 's'}\n'
          '• $repCount repetitive schedule${repCount == 1 ? '' : 's'}\n'
          '• $schedCount scheduled log${schedCount == 1 ? '' : 's'}\n'
          '(Total: $totalCount records)\n\n'
          'Any child logs belonging to other categories will remain and be detached as standalone logs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: colorScheme.error),
            onPressed: () {
              context.read<TemplatesBloc>().add(DeleteTemplateRequested(currentTemplate.id));
              try {
                context.read<LogsBloc>().add(const LoadLogsRequested());
              } catch (_) {}
              try {
                context.read<RepetitiveLogsBloc>().add(const LoadRepetitiveLogsRequested());
              } catch (_) {}
              Navigator.of(dialogCtx).pop();
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
              AppNotification.show(context, 'Category deleted');
            },
            child: const Text('Delete Category'),
          ),
        ],
      ),
    );
  }

  /// Navigates to the full logs list filtered by this category.
  void _viewAllLogs(BuildContext context, Template currentTemplate, {bool initialMultiSelect = false}) {
    if (GoRouter.maybeOf(context) != null) {
      context.push('/logs', extra: {
        'templateId': currentTemplate.id,
        'initialMultiSelect': initialMultiSelect,
      });
    } else {
      final logsBloc = context.read<LogsBloc>();
      final templatesBloc = context.read<TemplatesBloc>();
      final tagsBloc = _findTagsBloc(context);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: LogsScreen(
              initialTemplateId: currentTemplate.id,
              initialMultiSelect: initialMultiSelect,
            ),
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

    return BlocListener<TemplatesBloc, TemplatesState>(
      listener: (context, state) {
        if (!isPreview &&
            state.status == TemplatesStatus.success &&
            !state.templates.any((t) => t.id == template.id)) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        }
      },
      child: BlocBuilder<TemplatesBloc, TemplatesState>(
        builder: (context, templatesState) {
          final currentTemplate = templatesState.templates.firstWhere(
            (t) => t.id == template.id,
            orElse: () => template,
          );

          final accentColor = currentTemplate.colorSeed != null
              ? Color(currentTemplate.colorSeed!)
              : colorScheme.primary;

          return Scaffold(
            appBar: AppBar(
              title: isPreview ? Text(currentTemplate.name) : null,
              actions: isPreview
                  ? const []
                  : [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit Category',
                        onPressed: () => _editCategory(context, currentTemplate),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        onSelected: (val) {
                          if (val == 'delete') {
                            _confirmDeleteCategory(context, currentTemplate);
                          } else if (val == 'logs') {
                            _viewAllLogs(context, currentTemplate);
                          } else if (val == 'import') {
                            ImportLogsModal.show(context, template: currentTemplate);
                          } else if (val == 'export') {
                            _viewAllLogs(context, currentTemplate, initialMultiSelect: true);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'logs',
                            child: Row(
                              children: [
                                Icon(Icons.list_alt, size: 20),
                                SizedBox(width: 8),
                                Text('View All Logs'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'import',
                            child: Row(
                              children: [
                                Icon(Icons.file_download_outlined, size: 20),
                                SizedBox(width: 8),
                                Text('Import Logs'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'export',
                            child: Row(
                              children: [
                                Icon(Icons.file_upload_outlined, size: 20),
                                SizedBox(width: 8),
                                Text('Export Logs'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline, size: 20, color: colorScheme.error),
                                const SizedBox(width: 8),
                                Text('Delete Category', style: TextStyle(color: colorScheme.error)),
                              ],
                            ),
                          ),
                        ],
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
                  // 1. Hero Category Banner
                  _buildHeroBanner(context, currentTemplate, accentColor),
                  const SizedBox(height: 14),

                  if (!isPreview) ...[
                    // 2. Import & Export Cards
                    _buildImportExportSection(context, currentTemplate, accentColor),
                    const SizedBox(height: 16),
                  ],

                  // 3. Category Tags
                  _buildTagsSection(context, currentTemplate, accentColor),
                  const SizedBox(height: 16),

                  // 4. Configured Fields & Schema
                  _buildSchemaSection(context, currentTemplate, accentColor),
                  const SizedBox(height: 16),

                  // 5. Allowed Sub-Log Categories (Read-Only)
                  _buildAllowedSubLogsSection(context, currentTemplate, accentColor),
                  const SizedBox(height: 16),

                  // 6. Tag Slot Guidelines
                  _buildTagDescriptionsSection(context, currentTemplate, accentColor),
                  const SizedBox(height: 16),

                  if (!isPreview) ...[
                    // 7. Automations
                    _buildAutomationsSection(context, currentTemplate, accentColor),
                    const SizedBox(height: 16),

                    // 8. Recent Activity / Logs
                    _buildRecentLogsSection(context, currentTemplate),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Builds the top hero banner with category icon, name, description, tags, and quick log button.
  Widget _buildHeroBanner(BuildContext context, Template currentTemplate, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final cardBg = accentColor.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 18.0),
        border: Border.all(color: accentColor.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Box
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                ),
                child: Center(
                  child: Text(
                    currentTemplate.icon ?? '📁',
                    style: const TextStyle(fontSize: 22.0),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Category Name, Pinned Badge & Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: CrawlerText(
                            text: currentTemplate.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                            autoCrawl: true,
                          ),
                        ),
                        if (currentTemplate.isPinnedToDashboard) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.push_pin, size: 10, color: colorScheme.onPrimaryContainer),
                                const SizedBox(width: 3),
                                Text(
                                  'Pinned',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (currentTemplate.description != null &&
                        currentTemplate.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        currentTemplate.description!.trim(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
                          fontSize: 12,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          if (!isPreview) ...[
            const SizedBox(height: 12),

            // Primary Quick Action: + Log Entry
            SizedBox(
              width: double.infinity,
              height: 38,
              child: FilledButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Log Entry', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                  ),
                ),
                onPressed: () {
                  QuickLogBottomSheet.show(context, template: currentTemplate);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Builds the dedicated Import and Export cards section for the category.
  Widget _buildImportExportSection(BuildContext context, Template currentTemplate, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return Row(
      children: [
        // Import Card
        Expanded(
          child: Card(
            key: const Key('category_import_card'),
            elevation: 0,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
              side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
              onTap: () => ImportLogsModal.show(context, template: currentTemplate),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.file_download_outlined, color: accentColor, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Import',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Export Card
        Expanded(
          child: Card(
            key: const Key('category_export_card'),
            elevation: 0,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
              side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
              onTap: () => _viewAllLogs(context, currentTemplate, initialMultiSelect: true),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.file_upload_outlined, color: accentColor, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Export',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Builds the Category Tags section with compact chip list, edit support, and "+ Add Tag" button.
  Widget _buildTagsSection(BuildContext context, Template currentTemplate, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isPreview) {
      if (previewTags == null || previewTags!.isEmpty) {
        return const SizedBox.shrink();
      }
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.label_outline_rounded, size: 18, color: accentColor),
                  const SizedBox(width: 8),
                  Text(
                    'Category Tags',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              UniformTagGrid(
                minItemWidth: 104.0,
                itemHeight: 36.0,
                children: previewTags!.map((tag) {
                  return TagBox(
                    name: tag.name,
                    icon: tag.icon,
                    accentColor: accentColor,
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      );
    }

    final tagsBloc = _findTagsBloc(context);
    if (tagsBloc == null) return const SizedBox.shrink();

    return BlocBuilder<TagsBloc, TagsState>(
      bloc: tagsBloc,
      builder: (context, tagsState) {
        final categoryTags = tagsState.tagsForTemplate(currentTemplate.id).where((tag) {
          final nameLower = tag.name.trim().toLowerCase();
          return nameLower != 'imported' &&
              nameLower != 'repetitive' &&
              nameLower != 'no tag' &&
              nameLower != 'notag' &&
              tag.icon != 'file_download_outlined' &&
              tag.icon != 'repeat_rounded' &&
              tag.icon != '⤓' &&
              tag.icon != '🔁';
        }).toList();

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.label_outline_rounded, size: 18, color: accentColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Category Tags',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      key: const Key('edit_tags_button'),
                      tooltip: 'Edit Tags',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      style: IconButton.styleFrom(
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        foregroundColor: colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                        ),
                        minimumSize: const Size(36, 32),
                        maximumSize: const Size(36, 32),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        TagManagerModal.show(
                          context,
                          templateId: currentTemplate.id,
                          templateName: currentTemplate.name,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (categoryTags.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Text(
                      'No tags configured yet. Add tags to organize and contextualize logs for ${currentTemplate.name}.',
                      style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  )
                else
                  UniformTagGrid(
                    minItemWidth: 104.0,
                    itemHeight: 36.0,
                    children: categoryTags.map((tag) {
                      return TagBox(
                        name: tag.name,
                        icon: tag.icon,
                        accentColor: accentColor,
                        onTap: () {
                          EditTagModal.show(
                            context,
                            templateId: currentTemplate.id,
                            tag: tag,
                            accentColor: accentColor,
                          );
                        },
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds the section showing configured numeric fields, labels, units, and formulas.
  Widget _buildSchemaSection(BuildContext context, Template currentTemplate, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final formulas = FormulaEvaluator.parseFormulasFromConfig(currentTemplate.fieldsConfigJson);
    final aggregations = FormulaEvaluator.parseAggregationsFromConfig(currentTemplate.fieldsConfigJson);
    final editableMap = FormulaEvaluator.parseEditableFromConfig(currentTemplate.fieldsConfigJson);

    // Collect all active fields
    final fields = <_FieldConfig>[];
    void addField(int idx, String? label, String? unit) {
      if (label != null && label.isNotEmpty) {
        fields.add(_FieldConfig(
          index: idx,
          label: label,
          unit: unit,
          formula: formulas[idx],
          aggregation: aggregations[idx],
          isEditable: editableMap[idx] ?? true,
        ));
      }
    }

    addField(1, currentTemplate.numeric1Label, currentTemplate.unit1Label);
    addField(2, currentTemplate.numeric2Label, currentTemplate.unit2Label);
    addField(3, currentTemplate.numeric3Label, currentTemplate.unit3Label);
    addField(4, currentTemplate.numeric4Label, currentTemplate.unit4Label);
    addField(5, currentTemplate.numeric5Label, currentTemplate.unit5Label);
    addField(6, currentTemplate.numeric6Label, currentTemplate.unit6Label);
    addField(7, currentTemplate.numeric7Label, currentTemplate.unit7Label);
    addField(8, currentTemplate.numeric8Label, currentTemplate.unit8Label);
    addField(9, currentTemplate.numeric9Label, currentTemplate.unit9Label);
    addField(10, currentTemplate.numeric10Label, currentTemplate.unit10Label);

    final fieldLabelsMap = {for (final f in fields) f.index: f.label};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Configured Fields',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${fields.length} ${fields.length == 1 ? 'field' : 'fields'}',
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (fields.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  'No numeric fields configured for this category.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              )
            else
              ...fields.map((f) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8.0),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '#${f.index}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              f.label,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (f.aggregation != null && f.aggregation!.trim().toUpperCase() != 'SUM') ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'agg',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    f.aggregation!.toUpperCase(),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.secondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (f.formula != null && f.formula!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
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
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '= ${FormulaEvaluator.formatFormulaForDisplay(f.formula!, fieldLabelsMap)}',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.tertiary,
                                        fontFamily: 'monospace',
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (f.unit != null && f.unit!.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            f.unit!,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (!f.isEditable)
                        Tooltip(
                          message: 'Auto-calculated (non-editable)',
                          child: Icon(
                            Icons.lock_outline,
                            size: 16,
                            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                        ),
                    ],
                  ),
                );
              }),

            // Display format pattern rendered with chips (identical to creation, without + or edit options)
            if (currentTemplate.displayFormat != null &&
                currentTemplate.displayFormat!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Display Format Pattern',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final formatChips = DisplayFormatHelper.parseFormatChips(
                        format: currentTemplate.displayFormat!,
                        numericLabels: [
                          currentTemplate.numeric1Label,
                          currentTemplate.numeric2Label,
                          currentTemplate.numeric3Label,
                          currentTemplate.numeric4Label,
                          currentTemplate.numeric5Label,
                          currentTemplate.numeric6Label,
                          currentTemplate.numeric7Label,
                          currentTemplate.numeric8Label,
                          currentTemplate.numeric9Label,
                          currentTemplate.numeric10Label,
                        ],
                        unitLabels: [
                          currentTemplate.unit1Label,
                          currentTemplate.unit2Label,
                          currentTemplate.unit3Label,
                          currentTemplate.unit4Label,
                          currentTemplate.unit5Label,
                          currentTemplate.unit6Label,
                          currentTemplate.unit7Label,
                          currentTemplate.unit8Label,
                          currentTemplate.unit9Label,
                          currentTemplate.unit10Label,
                        ],
                      );

                      return Wrap(
                        spacing: 6,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: formatChips.map((chip) {
                          switch (chip.type) {
                            case FormatChipType.numeric:
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                  border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4), width: 1),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.tag, size: 14, color: colorScheme.onPrimaryContainer),
                                    const SizedBox(width: 5),
                                    Text(
                                      chip.label,
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: colorScheme.onPrimaryContainer,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            case FormatChipType.unit:
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                  border: Border.all(color: colorScheme.secondary.withValues(alpha: 0.4), width: 1),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.straighten, size: 14, color: colorScheme.onSecondaryContainer),
                                    const SizedBox(width: 5),
                                    Text(
                                      chip.label,
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: colorScheme.onSecondaryContainer,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            case FormatChipType.text:
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                  border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.7), width: 1),
                                ),
                                child: Text(
                                  chip.label,
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              );
                          }
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Builds the recent activity section showing the latest logs recorded for this category.
  Widget _buildRecentLogsSection(BuildContext context, Template currentTemplate) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tagsBloc = _findTagsBloc(context);

    Widget buildLogsColumn(List<Tag> tags) {
      return BlocBuilder<LogsBloc, LogsState>(
        builder: (context, logsState) {
          final categoryLogs = logsState.logs
              .where((l) => l.templateId == currentTemplate.id)
              .toList();

          final categoryScheduled = logsState.scheduledLogs
              .where((s) => s.templateId == currentTemplate.id)
              .toList()
            ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));

          final totalCount = categoryLogs.length + categoryScheduled.length;
          final recentLogs = categoryLogs.take(5).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.history_rounded, size: 20, color: colorScheme.primary),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Recent Activity',
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (totalCount > 0) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => _viewAllLogs(context, currentTemplate),
                      child: Text('View All ($totalCount)'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (recentLogs.isEmpty && categoryScheduled.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.note_alt_outlined, size: 36, color: colorScheme.onSurfaceVariant),
                          const SizedBox(height: 8),
                          Text(
                            'No logs recorded yet for ${currentTemplate.name}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.add),
                            label: const Text('Add First Entry'),
                            onPressed: () {
                              QuickLogBottomSheet.show(context, template: currentTemplate);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                ...categoryScheduled.map((s) {
                  final now = DateTime.now();
                  final isDue = !s.scheduledDate.isAfter(DateTime(now.year, now.month, now.day, 23, 59, 59));
                  final desc = isDue
                      ? (s.scheduledDate.isAfter(now)
                          ? 'Scheduled at ${_formatTime(s.scheduledDate)}'
                          : 'Due Today')
                      : 'Scheduled • ${_formatDateOnly(s.scheduledDate)}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: LogCard.fromLog(
                      log: _scheduledLogToTempLog(s),
                      template: currentTemplate,
                      allTags: tags,
                      formattedTime: desc,
                      leading: Material(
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
                          onTap: () {
                            context.read<LogsBloc>().add(ConfirmScheduledLogRequested(s.id));
                            AppNotification.show(context, '1 log created');
                          },
                          child: const SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(Icons.check, size: 18),
                          ),
                        ),
                      ),
                      onCategoryTap: () {},
                      onTap: () => QuickLogBottomSheet.show(
                        context,
                        template: currentTemplate,
                        existingScheduledLog: s,
                      ),
                    ),
                  );
                }),
                ...recentLogs.map((log) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: LogCard.fromLog(
                      log: log,
                      template: currentTemplate,
                      allTags: tags,
                      formattedTime: _formatTime(log.logTime),
                      onCategoryTap: () {},
                      onTap: () => EditLogBottomSheet.show(context, log: log, template: currentTemplate),
                    ),
                  );
                }),
              ],
            ],
          );
        },
      );
    }

    if (tagsBloc == null) {
      return buildLogsColumn(const []);
    }

    return BlocBuilder<TagsBloc, TagsState>(
      bloc: tagsBloc,
      builder: (context, tagsState) => buildLogsColumn(tagsState.tags),
    );
  }

  Widget _buildAllowedSubLogsSection(
    BuildContext context,
    Template currentTemplate,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final templatesBloc = context.watch<TemplatesBloc>();
    final allTemplates = templatesBloc.state.templates;
    final allowedIds = FormulaEvaluator.parseAllowedChildCategoriesFromConfig(currentTemplate.fieldsConfigJson);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_tree_outlined, size: 20, color: accentColor),
                const SizedBox(width: 8),
                Text(
                  'Allowed Sub-Log Categories',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Sub-log categories permitted under this category. Configurable in edit category.',
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            if (allowedIds == null)
              Chip(
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                avatar: const Icon(Icons.all_inclusive, size: 14),
                label: const Text('All Categories Allowed'),
              )
            else if (allowedIds.isEmpty)
              Text(
                'No sub-log categories allowed',
                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              )
            else
              Builder(
                builder: (ctx) {
                  final allowedTemplates = allTemplates
                      .where((t) => allowedIds.contains(t.id))
                      .toList();
                  final sorted = CategoryOrderService.sortTemplates<Template>(
                    templates: allowedTemplates,
                    getId: (t) => t.id,
                  );
                  return Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: sorted.map((t) {
                      return Chip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                        avatar: Text(t.icon ?? '📁', style: const TextStyle(fontSize: 14)),
                        label: Text(t.name),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTagDescriptionsSection(
    BuildContext context,
    Template currentTemplate,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tagDescriptions = FormulaEvaluator.parseTagDescriptionsFromConfig(currentTemplate.fieldsConfigJson);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.label_outlined, size: 20, color: accentColor),
                    const SizedBox(width: 8),
                    Text(
                      'Tag Slot Guidelines',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  tooltip: 'Configure Tag Guidelines',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: () => _openTagDescriptionsModal(context, currentTemplate, accentColor),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Describe what each tag slot (1 to 5) represents in this category. Used for AI log parsing.',
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            if (tagDescriptions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Text(
                  'No tag slot guidelines configured yet. Tap edit to configure descriptions.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              )
            else
              Column(
                children: [
                  for (int i = 1; i <= 5; i++)
                    if (tagDescriptions.containsKey(i) && tagDescriptions[i]!.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Tag $i',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tagDescriptions[i]!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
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

  void _openTagDescriptionsModal(
    BuildContext context,
    Template currentTemplate,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tagDescriptions = FormulaEvaluator.parseTagDescriptionsFromConfig(currentTemplate.fieldsConfigJson);
    final controllers = <int, TextEditingController>{};
    for (int i = 1; i <= 5; i++) {
      controllers[i] = TextEditingController(text: tagDescriptions[i] ?? '');
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tag Slot Guidelines',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Describe what each tag slot (1 to 5) represents.',
                    style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  for (int i = 1; i <= 5; i++) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10.0),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Tag $i',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: controllers[i],
                              style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                hintText: 'Tag $i description',
                                hintStyle: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final newMap = <int, String>{};
                        for (int i = 1; i <= 5; i++) {
                          final text = controllers[i]!.text.trim();
                          if (text.isNotEmpty) {
                            newMap[i] = text;
                          }
                        }
                        final updatedConfig = FormulaEvaluator.encodeTagDescriptionsToConfig(
                          tagDescriptions: newMap,
                          existingJson: currentTemplate.fieldsConfigJson,
                        );
                        context.read<TemplatesBloc>().add(
                          UpdateTemplateRequested(
                            id: currentTemplate.id,
                            name: currentTemplate.name,
                            description: currentTemplate.description,
                            templateType: currentTemplate.templateType,
                            allowsSelfGrouping: currentTemplate.allowsSelfGrouping,
                            icon: currentTemplate.icon,
                            colorSeed: currentTemplate.colorSeed,
                            numeric1Label: currentTemplate.numeric1Label,
                            unit1Label: currentTemplate.unit1Label,
                            numeric2Label: currentTemplate.numeric2Label,
                            unit2Label: currentTemplate.unit2Label,
                            numeric3Label: currentTemplate.numeric3Label,
                            unit3Label: currentTemplate.unit3Label,
                            numeric4Label: currentTemplate.numeric4Label,
                            unit4Label: currentTemplate.unit4Label,
                            numeric5Label: currentTemplate.numeric5Label,
                            unit5Label: currentTemplate.unit5Label,
                            numeric6Label: currentTemplate.numeric6Label,
                            unit6Label: currentTemplate.unit6Label,
                            numeric7Label: currentTemplate.numeric7Label,
                            unit7Label: currentTemplate.unit7Label,
                            numeric8Label: currentTemplate.numeric8Label,
                            unit8Label: currentTemplate.unit8Label,
                            numeric9Label: currentTemplate.numeric9Label,
                            unit9Label: currentTemplate.unit9Label,
                            numeric10Label: currentTemplate.numeric10Label,
                            unit10Label: currentTemplate.unit10Label,
                            displayFormat: currentTemplate.displayFormat,
                            fieldsConfigJson: updatedConfig,
                            isPinnedToDashboard: currentTemplate.isPinnedToDashboard,
                          ),
                        );
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Save Guidelines'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAutomationsSection(
    BuildContext context,
    Template currentTemplate,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final automations = FormulaEvaluator.parseAutomationsFromConfig(currentTemplate.fieldsConfigJson);
    final templatesBloc = context.watch<TemplatesBloc>();
    final allTemplates = templatesBloc.state.templates;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.bolt_rounded, size: 20, color: accentColor),
                    const SizedBox(width: 8),
                    Text(
                      'Automations',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => _openAutomationModal(context, currentTemplate: currentTemplate),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: accentColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Automatically create and link a child log whenever a log is saved under ${currentTemplate.name}.',
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            if (automations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  'No automations configured yet. Tap "+ Add" to create an auto-linked child log rule.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              )
            else
              Column(
                children: automations.map((rule) {
                  final target = allTemplates.firstWhere(
                    (t) => t.id == rule.targetTemplateId,
                    orElse: () => Template(
                      id: rule.targetTemplateId,
                      name: 'Unknown Category',
                      templateType: 'standard',
                      allowsSelfGrouping: false,
                      isPinnedToDashboard: false,
                      icon: '📁',
                      colorSeed: 0xFFFFFFFF,
                    ),
                  );

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8.0),
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                    decoration: BoxDecoration(
                      color: rule.isEnabled
                          ? accentColor.withValues(alpha: 0.08)
                          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
                      border: Border.all(
                        color: rule.isEnabled
                            ? accentColor.withValues(alpha: 0.3)
                            : colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          target.icon ?? '📁',
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                target.name,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                rule.name.isNotEmpty ? rule.name : 'Untitled Automation',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: rule.isEnabled,
                          onChanged: (val) {
                            final updatedList = automations.map((r) {
                              if (r.id == rule.id) return r.copyWith(isEnabled: val);
                              return r;
                            }).toList();
                            _saveAutomations(context, currentTemplate, updatedList);
                          },
                          activeTrackColor: accentColor,
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () => _openAutomationModal(
                            context,
                            currentTemplate: currentTemplate,
                            existingRule: rule,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline, size: 18, color: colorScheme.error),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () {
                            final updatedList = automations.where((r) => r.id != rule.id).toList();
                            _saveAutomations(context, currentTemplate, updatedList);
                          },
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  void _saveAutomations(
    BuildContext context,
    Template currentTemplate,
    List<AutomationRule> updatedList,
  ) {
    final updatedConfig = FormulaEvaluator.encodeAutomationsToConfig(
      automations: updatedList,
      existingJson: currentTemplate.fieldsConfigJson,
    );
    context.read<TemplatesBloc>().add(
          UpdateTemplateRequested(
            id: currentTemplate.id,
            name: currentTemplate.name,
            description: currentTemplate.description,
            templateType: currentTemplate.templateType,
            allowsSelfGrouping: currentTemplate.allowsSelfGrouping,
            icon: currentTemplate.icon,
            colorSeed: currentTemplate.colorSeed,
            numeric1Label: currentTemplate.numeric1Label,
            unit1Label: currentTemplate.unit1Label,
            numeric2Label: currentTemplate.numeric2Label,
            unit2Label: currentTemplate.unit2Label,
            numeric3Label: currentTemplate.numeric3Label,
            unit3Label: currentTemplate.unit3Label,
            numeric4Label: currentTemplate.numeric4Label,
            unit4Label: currentTemplate.unit4Label,
            numeric5Label: currentTemplate.numeric5Label,
            unit5Label: currentTemplate.unit5Label,
            numeric6Label: currentTemplate.numeric6Label,
            unit6Label: currentTemplate.unit6Label,
            numeric7Label: currentTemplate.numeric7Label,
            unit7Label: currentTemplate.unit7Label,
            numeric8Label: currentTemplate.numeric8Label,
            unit8Label: currentTemplate.unit8Label,
            numeric9Label: currentTemplate.numeric9Label,
            unit9Label: currentTemplate.unit9Label,
            numeric10Label: currentTemplate.numeric10Label,
            unit10Label: currentTemplate.unit10Label,
            displayFormat: currentTemplate.displayFormat,
            fieldsConfigJson: updatedConfig,
            isPinnedToDashboard: currentTemplate.isPinnedToDashboard,
          ),
        );
  }

  void _openAutomationModal(
    BuildContext context, {
    required Template currentTemplate,
    AutomationRule? existingRule,
  }) {
    final templatesBloc = context.read<TemplatesBloc>();
    final allTemplates = templatesBloc.state.templates;

    final allowedIds = FormulaEvaluator.parseAllowedChildCategoriesFromConfig(currentTemplate.fieldsConfigJson);
    final rawAvailable = allowedIds != null
        ? allTemplates.where((t) => allowedIds.contains(t.id)).toList()
        : allTemplates;
    final availableTemplates = CategoryOrderService.sortTemplates<Template>(
      templates: rawAvailable,
      getId: (t) => t.id,
    );

    if (availableTemplates.isEmpty) {
      AppNotification.showError(context, 'No allowed categories available for automation');
      return;
    }

    AutomationBottomSheet.show(
      context,
      currentTemplate: currentTemplate,
      existingRule: existingRule,
      availableTemplates: availableTemplates,
      onSave: (rule) {
        final existingList = FormulaEvaluator.parseAutomationsFromConfig(currentTemplate.fieldsConfigJson);
        final updated = existingList.where((r) => r.id != rule.id).toList()..add(rule);
        _saveAutomations(context, currentTemplate, updated);
        AppNotification.show(context, 'Automation saved');
      },
      onDelete: existingRule != null
          ? () {
              final existingList = FormulaEvaluator.parseAutomationsFromConfig(currentTemplate.fieldsConfigJson);
              final updated = existingList.where((r) => r.id != existingRule.id).toList();
              _saveAutomations(context, currentTemplate, updated);
              AppNotification.show(context, 'Automation deleted');
            }
          : null,
    );
  }
}

class _FieldConfig {
  final int index;
  final String label;
  final String? unit;
  final String? formula;
  final String? aggregation;
  final bool isEditable;

  const _FieldConfig({
    required this.index,
    required this.label,
    this.unit,
    this.formula,
    this.aggregation,
    this.isEditable = true,
  });
}