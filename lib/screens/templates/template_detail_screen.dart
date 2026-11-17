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
import 'create_template_screen.dart';
import 'import_logs_modal.dart';
import '../../models/default_templates.dart';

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
  void _confirmDeleteCategory(BuildContext context, Template currentTemplate) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Category?'),
        content: Text(
          'Are you sure you want to delete "${currentTemplate.name}"? '
          'Logs recorded with this category will remain, but the category itself will be removed.',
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
              Navigator.of(dialogCtx).pop();
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Category "${currentTemplate.name}" deleted')),
              );
            },
            child: const Text('Delete'),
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

                  if (!isPreview) ...[
                    // 5. Recent Activity / Logs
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
    final styles = theme.extension<AppStyles>();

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
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: previewTags!.map((tag) {
                  return Chip(
                    avatar: Text(
                      tag.icon,
                      style: const TextStyle(fontSize: 13),
                    ),
                    label: Text(
                      tag.name,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    labelPadding: const EdgeInsets.only(left: 2, right: 2),
                    backgroundColor: accentColor.withValues(alpha: 0.1),
                    side: BorderSide(color: accentColor.withValues(alpha: 0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 8.0),
                    ),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(Icons.label_outline_rounded, size: 18, color: accentColor),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Category Tags',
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
                    const SizedBox(width: 8),
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add Tag'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: categoryTags.map((tag) {
                      final isImported = tag.name.toLowerCase() == 'imported' || tag.icon == 'file_download_outlined' || tag.icon == '⤓';
                      final isRepetitive = tag.name.toLowerCase() == 'repetitive' || tag.icon == 'repeat_rounded' || tag.icon == '🔁';
                      return InputChip(
                        avatar: isImported
                            ? Icon(Icons.file_download_outlined, size: 14, color: accentColor)
                            : (isRepetitive
                                ? Icon(Icons.repeat_rounded, size: 14, color: accentColor)
                                : Text(
                                    tag.icon ?? '🏷️',
                                    style: const TextStyle(fontSize: 13),
                                  )),
                        label: Text(
                          tag.name,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        deleteIcon: const Icon(Icons.close, size: 13),
                        onDeleted: () {
                          context.read<TagsBloc>().add(
                                DeleteTagRequested(
                                  tagId: tag.id,
                                  templateId: currentTemplate.id,
                                ),
                              );
                          try {
                            context.read<LogsBloc>().add(const LoadLogsRequested());
                          } catch (_) {}
                          try {
                            context.read<RepetitiveLogsBloc>().add(const LoadRepetitiveLogsRequested());
                          } catch (_) {}
                        },
                        onPressed: () {
                          EditTagModal.show(
                            context,
                            templateId: currentTemplate.id,
                            tag: tag,
                            accentColor: accentColor,
                          );
                        },
                        tooltip: 'Tap to edit tag',
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        labelPadding: const EdgeInsets.only(left: 2, right: 2),
                        backgroundColor: accentColor.withValues(alpha: 0.1),
                        side: BorderSide(color: accentColor.withValues(alpha: 0.3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 8.0),
                        ),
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

    // Collect all active fields
    final fields = <_FieldConfig>[];
    if (currentTemplate.numeric1Label != null && currentTemplate.numeric1Label!.isNotEmpty) {
      fields.add(_FieldConfig(
        index: 1,
        label: currentTemplate.numeric1Label!,
        unit: currentTemplate.unit1Label,
        formula: formulas[1],
        aggregation: aggregations[1],
      ));
    }
    if (currentTemplate.numeric2Label != null && currentTemplate.numeric2Label!.isNotEmpty) {
      fields.add(_FieldConfig(
        index: 2,
        label: currentTemplate.numeric2Label!,
        unit: currentTemplate.unit2Label,
        formula: formulas[2],
        aggregation: aggregations[2],
      ));
    }
    if (currentTemplate.numeric3Label != null && currentTemplate.numeric3Label!.isNotEmpty) {
      fields.add(_FieldConfig(
        index: 3,
        label: currentTemplate.numeric3Label!,
        unit: currentTemplate.unit3Label,
        formula: formulas[3],
        aggregation: aggregations[3],
      ));
    }
    if (currentTemplate.numeric4Label != null && currentTemplate.numeric4Label!.isNotEmpty) {
      fields.add(_FieldConfig(
        index: 4,
        label: currentTemplate.numeric4Label!,
        unit: currentTemplate.unit4Label,
        formula: formulas[4],
        aggregation: aggregations[4],
      ));
    }
    if (currentTemplate.numeric5Label != null && currentTemplate.numeric5Label!.isNotEmpty) {
      fields.add(_FieldConfig(
        index: 5,
        label: currentTemplate.numeric5Label!,
        unit: currentTemplate.unit5Label,
        formula: formulas[5],
        aggregation: aggregations[5],
      ));
    }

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
                      if (f.unit != null && f.unit!.isNotEmpty)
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
                        ],
                        unitLabels: [
                          currentTemplate.unit1Label,
                          currentTemplate.unit2Label,
                          currentTemplate.unit3Label,
                          currentTemplate.unit4Label,
                          currentTemplate.unit5Label,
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
                  if (categoryLogs.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => _viewAllLogs(context, currentTemplate),
                      child: Text('View All (${categoryLogs.length})'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (recentLogs.isEmpty)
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
              else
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
}

class _FieldConfig {
  final int index;
  final String label;
  final String? unit;
  final String? formula;
  final String? aggregation;

  const _FieldConfig({
    required this.index,
    required this.label,
    this.unit,
    this.formula,
    this.aggregation,
  });
}
