import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/logs/logs_state.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/goals/goals_state.dart';
import '../../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_event.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../blocs/templates/templates_state.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../models/custom_dashboard_models.dart';
import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../services/custom_dashboard_service.dart';
import '../../services/goal_dashboard_service.dart';
import '../../widgets/custom_charts/custom_dashboard_card.dart';
import '../../services/home_layout_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/date_header_helper.dart';
import '../../utils/duration_utils.dart';
import '../../utils/display_format_helper.dart';
import '../../utils/formula_evaluator.dart';
import '../../utils/goal_period_calculator.dart';
import '../../utils/goal_evaluator.dart';
import '../../widgets/goal_charts/goal_dashboard_card.dart';
import '../logs/logs_screen.dart';
import '../logs/quick_log_bottom_sheet.dart';
import '../tags/tag_manager_modal.dart';
import '../../widgets/edit_tag_modal.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/info_tooltip_icon.dart';
import '../../widgets/tag_box.dart';
import 'create_template_screen.dart';
import 'create_goal_screen.dart';
import 'goal_detail_screen.dart';
import 'import_logs_modal.dart';
import '../../models/default_templates.dart';
import '../../models/automation_rule.dart';
import '../../services/category_order_service.dart';
import '../../utils/slide_page_route.dart';
import '../settings/dashboards_settings_screen.dart';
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
class TemplateDetailScreen extends StatefulWidget {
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

  @override
  State<TemplateDetailScreen> createState() => _TemplateDetailScreenState();
}

class _TemplateDetailScreenState extends State<TemplateDetailScreen> {
  late bool _showMore;

  bool get isPreview => widget.isPreview;
  Template get template => widget.template;
  List<DefaultTagPreset>? get previewTags => widget.previewTags;

  @override
  void initState() {
    super.initState();
    _showMore = widget.isPreview;
  }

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

  GoalsBloc? _findGoalsBloc(BuildContext context) {
    try {
      return context.read<GoalsBloc>();
    } catch (_) {
      return null;
    }
  }

  /// Navigates to the goal creation screen.
  void _navigateToCreateGoal(BuildContext context, Template currentTemplate) {
    final args = CreateGoalArgs(template: currentTemplate);
    if (GoRouter.maybeOf(context) != null) {
      context.push('/create-goal', extra: args);
    } else {
      final goalsBloc = _findGoalsBloc(context);
      final templatesBloc = context.read<TemplatesBloc>();
      final logsBloc = context.read<LogsBloc>();
      final db = context.read<AppDatabase>();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MultiRepositoryProvider(
            providers: [
              RepositoryProvider<AppDatabase>.value(value: db),
            ],
            child: MultiBlocProvider(
              providers: [
                if (goalsBloc != null) BlocProvider<GoalsBloc>.value(value: goalsBloc),
                BlocProvider<TemplatesBloc>.value(value: templatesBloc),
                BlocProvider<LogsBloc>.value(value: logsBloc),
              ],
              child: CreateGoalScreen(template: currentTemplate),
            ),
          ),
        ),
      );
    }
  }

  /// Navigates to the goal detail screen.
  void _navigateToGoalDetail(BuildContext context, Goal goal, Template currentTemplate) {
    final args = GoalDetailArgs(goal: goal, template: currentTemplate);
    if (GoRouter.maybeOf(context) != null) {
      context.push('/goal-detail', extra: args);
    } else {
      final goalsBloc = _findGoalsBloc(context);
      final templatesBloc = context.read<TemplatesBloc>();
      final logsBloc = context.read<LogsBloc>();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              if (goalsBloc != null) BlocProvider<GoalsBloc>.value(value: goalsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
            ],
            child: GoalDetailScreen(initialGoal: goal, template: currentTemplate),
          ),
        ),
      );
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
                  // 1. Hero Category Banner (Category, Description, Log Entry)
                  _buildHeroBanner(context, currentTemplate, accentColor),
                  const SizedBox(height: 14),

                  if (!isPreview) ...[
                    // 2. Import & Export Cards
                    _buildImportExportSection(context, currentTemplate, accentColor),
                    const SizedBox(height: 16),

                    // 3. Category Dashboards (All Goal Dashboards + Pinned Custom Dashboards + View All)
                    _buildPinnedDashboardsAboveViewMore(
                      context,
                      currentTemplate,
                      accentColor,
                    ),
                    const SizedBox(height: 12),

                    // View More / View Less Toggle
                    Center(
                      child: OutlinedButton.icon(
                        key: const Key('category_view_more_button'),
                        onPressed: () => setState(() => _showMore = !_showMore),
                        icon: Icon(
                          _showMore ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                          size: 18,
                        ),
                        label: Text(_showMore ? 'View Less' : 'View More'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accentColor,
                          side: BorderSide(color: accentColor.withValues(alpha: 0.35)),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (_showMore) ...[
                    // 4. Configured Fields & Log Display Pattern
                    _buildSchemaSection(context, currentTemplate, accentColor),
                    const SizedBox(height: 16),

                    // 5. Allowed Sub-Log Categories
                    _buildAllowedSubLogsSection(context, currentTemplate, accentColor),
                    const SizedBox(height: 16),

                    // 6. Category Tags
                    _buildTagsSection(context, currentTemplate, accentColor),
                    const SizedBox(height: 16),

                    // 7. Tag Slot Guidelines
                    _buildTagDescriptionsSection(context, currentTemplate, accentColor),
                    const SizedBox(height: 16),

                    if (!isPreview) ...[
                      // 8. Goals
                      _buildGoalsSection(context, currentTemplate, accentColor),
                      const SizedBox(height: 16),

                      // 9. Automations
                      _buildAutomationsSection(context, currentTemplate, accentColor),
                      const SizedBox(height: 16),
                    ],
                  ],

                  if (!isPreview) ...[
                    // 9. Recent Activity / Logs (Always at the end)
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
                        maxLines: null,
                        overflow: TextOverflow.visible,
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
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                  ),
                ),
                onPressed: () {
                  AppHaptics.tap();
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
    final durationMap = FormulaEvaluator.parseDurationNumericsFromConfig(currentTemplate.fieldsConfigJson);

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
          isDuration: durationMap[idx] ?? false,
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
                      if (f.isDuration) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.schedule_rounded,
                            size: 16,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ] else if (f.unit != null && f.unit!.isNotEmpty) ...[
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

          final totalCount = categoryLogs.length;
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
              else ...[
                Builder(
                  builder: (context) {
                    final Map<String, List<Log>> grouped = {};
                    for (final log in recentLogs) {
                      final h = DateHeaderHelper.formatDayHeader(log.logTime);
                      (grouped[h] ??= []).add(log);
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final entry in grouped.entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 10.0, bottom: 6.0, left: 4.0),
                            child: Text(
                              entry.key,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          for (final log in entry.value)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: LogCard.fromLog(
                                log: log,
                                template: currentTemplate,
                                allTags: tags,
                                formattedTime: _formatTime(log.logTime),
                                onCategoryTap: () {},
                                onTap: () => EditLogBottomSheet.show(context, log: log, template: currentTemplate),
                              ),
                            ),
                        ],
                      ],
                    );
                  },
                ),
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
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Allowed Sub-Log Categories',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const InfoTooltipIcon(
                        title: 'Allowed Sub-Log Categories',
                        message:
                            'Sub-log categories permitted under this category. Configurable in edit category.',
                      ),
                    ],
                  ),
                ),
              ],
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
                Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.label_outlined, size: 20, color: accentColor),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Tag Slot Guidelines',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const InfoTooltipIcon(
                        title: 'Tag Slot Guidelines',
                        message:
                            'Describe what each tag slot (1 to 5) represents in this category. Used for AI log parsing.',
                      ),
                    ],
                  ),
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

  Widget _buildPinnedDashboardsAboveViewMore(
    BuildContext context,
    Template currentTemplate,
    Color accentColor,
  ) {
    final goalsBloc = _findGoalsBloc(context);
    if (goalsBloc == null) return const SizedBox.shrink();

    final goalsState = context.watch<GoalsBloc>().state;
    final logsState = context.watch<LogsBloc>().state;
    final logs = logsState.logs;
    final scheduledLogs = logsState.scheduledLogs;
    final goals = goalsState
        .goalsForTemplate(currentTemplate.id)
        .where((g) => g.status != 'archived')
        .toList();

    return ValueListenableBuilder<Map<String, List<GoalDashboardConfig>>>(
      valueListenable: GoalDashboardService.dashboardsNotifier,
      builder: (context, _, _) {
        return ValueListenableBuilder<List<CustomDashboardConfig>>(
          valueListenable: CustomDashboardService.dashboardsNotifier,
          builder: (context, _, _) {
            return ValueListenableBuilder<List<HomeSectionConfig>>(
              valueListenable: HomeLayoutService.layoutNotifier,
              builder: (context, layoutSections, _) {
                final items = <({
                  String keyId,
                  Goal? goal,
                  GoalDashboardConfig? goalConfig,
                  CustomDashboardConfig? customConfig,
                  bool isHalfWidth,
                  bool isPinned,
                })>[];
                final goalById = {for (final g in goals) g.id: g};
                final addedGoalIds = <String>{};
                final addedCustomIds = <String>{};

                // First preserve Home layout order for pinned custom & goal cards.
                for (final section in layoutSections) {
                  if (!section.isVisible) continue;

                  final customId = HomeLayoutService.parseCustomSection(section.id);
                  if (customId != null && addedCustomIds.add(customId)) {
                    final cCfg = CustomDashboardService.findById(customId);
                    if (cCfg != null && cCfg.matchesTemplate(currentTemplate.id)) {
                      items.add((
                        keyId: section.id,
                        goal: null,
                        goalConfig: null,
                        customConfig: cCfg,
                        isHalfWidth: (cCfg.variant ==
                                    CustomDashboardVariant.upcoming ||
                                (cCfg.variant ==
                                        CustomDashboardVariant.summary &&
                                    cCfg.effectiveMetrics.length <= 1)) &&
                            section.colSpan < 3,
                        isPinned: true,
                      ));
                    }
                    continue;
                  }

                  final parsed = HomeLayoutService.parseGoalSection(section.id);
                  if (parsed != null && addedGoalIds.add(parsed.goalId)) {
                    final goal = goalById[parsed.goalId];
                    if (goal == null) continue;
                    final isSingleMetric = GoalMetricDefinition.parseList(
                          goal.metricsJson,
                          fallbackTitle: goal.title,
                          fallbackFormula: goal.formula,
                          fallbackUnit: goal.unitLabel,
                          fallbackCondition: goal.targetCondition,
                        ).length ==
                        1;
                    items.add((
                      keyId: 'goal_${goal.id}',
                      goal: goal,
                      goalConfig:
                          GoalDashboardEligibility.defaultCurrentDashboard(goal),
                      customConfig: null,
                      isHalfWidth: isSingleMetric && section.colSpan < 3,
                      isPinned: true,
                    ));
                  }
                }

                // Append all remaining active goals in this category (1 dashboard per goal).
                for (final goal in goals) {
                  if (!addedGoalIds.add(goal.id)) continue;
                  items.add((
                    keyId: 'goal_${goal.id}',
                    goal: goal,
                    goalConfig:
                        GoalDashboardEligibility.defaultCurrentDashboard(goal),
                    customConfig: null,
                    isHalfWidth: false,
                    isPinned: false,
                  ));
                }

                // Append all remaining custom dashboards created under this category.
                for (final cCfg in CustomDashboardService.dashboardsNotifier.value) {
                  if (!cCfg.matchesTemplate(currentTemplate.id)) continue;
                  if (!addedCustomIds.add(cCfg.id)) continue;
                  items.add((
                    keyId: HomeLayoutService.customDashboardSectionId(cCfg.id),
                    goal: null,
                    goalConfig: null,
                    customConfig: cCfg,
                    isHalfWidth: false,
                    isPinned: false,
                  ));
                }

                final now = DateTime.now();
                final rowWidgets = <Widget>[];
                for (int i = 0; i < items.length; i++) {
                  final item = items[i];
                  Widget buildItemWidget(
                    ({
                      String keyId,
                      Goal? goal,
                      GoalDashboardConfig? goalConfig,
                      CustomDashboardConfig? customConfig,
                      bool isHalfWidth,
                      bool isPinned,
                    }) entry,
                  ) {
                    if (entry.customConfig != null) {
                      final c = entry.customConfig!;
                      final allTemplates =
                          context.read<TemplatesBloc>().state.templates;
                      return CustomDashboardSwitcher(
                        key: ValueKey('cat_dash_${entry.keyId}'),
                        config: c,
                        templateMap: {
                          for (final t in allTemplates) t.id: t,
                        },
                        logs: logs,
                        scheduledLogs: scheduledLogs,
                        isHalfWidth: entry.isHalfWidth,
                        nowOverride: now,
                        bootupAnimationsEnabled: false,
                      );
                    }
                    final g = entry.goal!;
                    return HomeGoalDashboardSwitcher(
                      key: ValueKey('cat_dash_${entry.keyId}'),
                      goal: g,
                      template: currentTemplate,
                      goalsState: goalsState,
                      logs: logs,
                      initialConfig: entry.goalConfig,
                      now: now,
                      bootupEpoch: 0,
                      bootupCoordinator: null,
                      scrollController: null,
                      bootupAnimationsEnabled: false,
                      bootupDataReady: true,
                      isHalfWidth: entry.isHalfWidth,
                    );
                  }

                  if (item.isHalfWidth) {
                    final hasPartner =
                        i + 1 < items.length && items[i + 1].isHalfWidth;
                    final partner = hasPartner ? items[i + 1] : null;
                    if (hasPartner) i++;
                    rowWidgets.add(
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: buildItemWidget(item)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: partner != null
                                ? buildItemWidget(partner)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    );
                  } else {
                    rowWidgets.add(buildItemWidget(item));
                  }
                }

                final theme = Theme.of(context);
                final colorScheme = theme.colorScheme;
                final textTheme = theme.textTheme;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Dashboards',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('category_view_all_dashboards_button'),
                          onPressed: () {
                            final logsBloc = context.read<LogsBloc>();
                            final templatesBloc = context.read<TemplatesBloc>();
                            Navigator.of(context).push(
                              SlidePageRoute(
                                child: MultiBlocProvider(
                                  providers: [
                                    BlocProvider<GoalsBloc>.value(
                                      value: goalsBloc,
                                    ),
                                    BlocProvider<LogsBloc>.value(value: logsBloc),
                                    BlocProvider<TemplatesBloc>.value(
                                      value: templatesBloc,
                                    ),
                                  ],
                                  child: DashboardsSettingsScreen(
                                    initialTemplateId: currentTemplate.id,
                                  ),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.dashboard_outlined, size: 16),
                          label: const Text('View All'),
                          style: TextButton.styleFrom(
                            foregroundColor: accentColor,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (rowWidgets.isEmpty)
                      Text(
                        'No dashboards yet for ${currentTemplate.name}.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      )
                    else
                      for (int i = 0; i < rowWidgets.length; i++) ...[
                        rowWidgets[i],
                        if (i < rowWidgets.length - 1) const SizedBox(height: 10),
                      ],
                  ],
                );
              },
            );
          },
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
                Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.bolt_rounded, size: 20, color: accentColor),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Automations',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      InfoTooltipIcon(
                        title: 'Automations',
                        message:
                            'Automatically create and link a child log whenever a log is saved under ${currentTemplate.name}.',
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    AppHaptics.tap();
                    _openAutomationModal(context, currentTemplate: currentTemplate);
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: accentColor,
                  ),
                ),
              ],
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

  /// Builds the Goals section for this category.
  Widget _buildGoalsSection(
    BuildContext context,
    Template currentTemplate,
    Color accentColor,
  ) {
    final goalsBloc = _findGoalsBloc(context);
    if (goalsBloc == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return BlocBuilder<GoalsBloc, GoalsState>(
      builder: (context, goalsState) {
        final goals = goalsState.goalsForTemplate(currentTemplate.id.toString());
        final logs = context.watch<LogsBloc>().state.logs;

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
                        Icon(Icons.flag_outlined, size: 20, color: accentColor),
                        const SizedBox(width: 8),
                        Text(
                          'Goals',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const InfoTooltipIcon(
                          title: 'Goals',
                          message:
                              'Track recurring targets or milestones evaluated against your logs.',
                        ),
                        if (goals.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${goals.length}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: accentColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () {
                        AppHaptics.tap();
                        _navigateToCreateGoal(context, currentTemplate);
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: accentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (goals.isEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.track_changes_outlined,
                          size: 36,
                          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No goals yet for ${currentTemplate.name}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Set daily targets, macros, or progress milestones.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            AppHaptics.tap();
                            _navigateToCreateGoal(context, currentTemplate);
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Set a Goal'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: accentColor,
                            side: BorderSide(color: accentColor.withValues(alpha: 0.5)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  ...goals.map((goal) => _buildGoalSummaryCard(context, goal, goalsState, logs, accentColor, currentTemplate)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGoalSummaryCard(
    BuildContext context,
    Goal goal,
    GoalsState goalsState,
    List<Log> logs,
    Color accentColor,
    Template currentTemplate,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isRecurring = goal.goalType == 'recurring';
    final isPaused = goal.status == 'paused';
    final activeVersion = goalsState.getActiveVersion(goal.id);

    double overallProgress = 0.0;
    String statusLabel = 'In Progress';
    Color statusColor = colorScheme.secondary;
    List<GoalMetricEvaluation> metricEvals = [];

    if (isPaused) {
      statusLabel = 'Paused';
      statusColor = colorScheme.outline;
    } else if (isRecurring) {
      PreferencesState? prefs;
      try {
        prefs = context.watch<PreferencesBloc>().state;
      } catch (_) {}
      final freq = GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;
      final bounds = GoalPeriodCalculator.resolveBoundaries(goal, prefs: prefs);
      final sod = bounds.startOfDay;
      final fdow = bounds.firstDayOfWeek;
      final som = bounds.startOfMonthDay;
      final soy = bounds.startOfYearMonth;

      final currentWindow = GoalPeriodCalculator.computeWindowForDate(
        frequency: freq,
        targetDate: DateTime.now(),
        startOfDay: sod,
        firstDayOfWeek: fdow,
        startOfMonthDay: som,
        startOfYearMonth: soy,
      );

      final filterResult = GoalEvaluator.filterLogsForGoal(
        allLogs: logs,
        goal: goal,
        windowStart: currentWindow.start,
        windowEnd: currentWindow.end,
      );

      final eval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: currentWindow,
        logsInWindow: filterResult.filteredLogs,
        activeVersion: activeVersion,
        excludedChildLogCount: filterResult.excludedChildLogCount,
        fieldLabels: GoalEvaluator.extractFieldLabels(currentTemplate),
      );

      overallProgress = eval.progress;
      statusLabel = eval.status.label;
      metricEvals = eval.metricEvaluations;

      switch (eval.status) {
        case PeriodEvaluationStatus.met:
          statusColor = colorScheme.primary;
          break;
        case PeriodEvaluationStatus.missed:
        case PeriodEvaluationStatus.exceeded:
          statusColor = colorScheme.error;
          break;
        case PeriodEvaluationStatus.inProgress:
          statusColor = colorScheme.secondary;
          break;
        case PeriodEvaluationStatus.paused:
        case PeriodEvaluationStatus.noData:
          statusColor = colorScheme.outline;
          break;
      }

      if (metricEvals.length > 1) {
        final metCount = metricEvals.where((m) => m.status == PeriodEvaluationStatus.met).length;
        statusLabel = '$metCount/${metricEvals.length} Met';
        if (metCount == metricEvals.length) {
          statusColor = colorScheme.primary;
        } else if (metCount > 0 || eval.status == PeriodEvaluationStatus.inProgress) {
          statusColor = colorScheme.secondary;
        } else {
          statusColor = colorScheme.error;
        }
      }
    } else {
      // Milestone
      if (activeVersion != null) {
        final eval = GoalEvaluator.evaluateMilestone(
          goal: goal,
          activeVersion: activeVersion,
          logs: logs,
          fieldLabels: GoalEvaluator.extractFieldLabels(currentTemplate),
        );
        overallProgress = (eval.progressPercentage / 100.0).clamp(0.0, 1.0);
        metricEvals = eval.metricEvaluations;

        if (eval.metricEvaluations.length > 1) {
          final metCount = eval.metricEvaluations.where((m) => m.status == PeriodEvaluationStatus.met).length;
          statusLabel = '$metCount/${eval.metricEvaluations.length} Met';
          if (eval.isCompleted) {
            statusColor = colorScheme.primary;
          } else if (eval.isPastDeadline) {
            statusColor = colorScheme.error;
          } else {
            statusColor = colorScheme.secondary;
          }
        } else {
          if (eval.isCompleted) {
            statusLabel = 'Achieved';
            statusColor = colorScheme.primary;
          } else if (eval.isPastDeadline) {
            statusLabel = 'Past Deadline';
            statusColor = colorScheme.error;
          } else {
            statusLabel = '${eval.daysRemaining}d left';
            statusColor = colorScheme.secondary;
          }
        }
      } else {
        statusLabel = 'No Version';
        statusColor = colorScheme.outline;
      }
    }

    final rawFreq = goal.frequency;
    final freqStr = isRecurring
        ? (rawFreq != null && rawFreq.isNotEmpty
            ? (rawFreq[0].toUpperCase() + rawFreq.substring(1))
            : 'Recurring')
        : 'Milestone';

    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _navigateToGoalDetail(context, goal, currentTemplate),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Title + Type chip + Status badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              goal.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              freqStr,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Metrics Progress Bars
                if (metricEvals.isEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isPaused ? 'Goal is paused' : 'No data for period',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${(overallProgress * 100).toInt()}%',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: overallProgress.clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isPaused ? colorScheme.outlineVariant : accentColor,
                      ),
                    ),
                  ),
                ] else ...[
                  for (int i = 0; i < metricEvals.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    _buildMetricSummaryRow(
                      context,
                      i,
                      metricEvals[i],
                      isPaused,
                      accentColor,
                      totalMetrics: metricEvals.length,
                      template: currentTemplate,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricSummaryRow(
    BuildContext context,
    int index,
    GoalMetricEvaluation mEval,
    bool isPaused,
    Color accentColor, {
    required int totalMetrics,
    Template? template,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final metric = mEval.metric;
    final target = mEval.target;

    final progressClamp = mEval.progress.clamp(0.0, 1.0);
    final percentStr = '${(mEval.progress * 100).toInt()}%';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    if (metric.name.trim().isNotEmpty) ...[
                      Flexible(
                        child: Text(
                          metric.name,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      metric.formatValue(
                        mEval.evaluatedValue,
                        target: target.targetValue,
                        minTarget: target.minTarget,
                        maxTarget: target.maxTarget,
                        isDuration: DurationUtils.isDurationFormula(metric.formula, template),
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                percentStr,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progressClamp,
              minHeight: 4,
              backgroundColor: colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                isPaused
                    ? colorScheme.outlineVariant
                    : (mEval.status == PeriodEvaluationStatus.met
                        ? colorScheme.primary
                        : (mEval.status == PeriodEvaluationStatus.exceeded || mEval.status == PeriodEvaluationStatus.missed
                            ? colorScheme.error
                            : ((mEval.target.condition ?? mEval.metric.targetCondition) == GoalCondition.atMost && mEval.progress > 1.0
                                ? colorScheme.error
                                : accentColor))),
              ),
            ),
          ),
        ],
      ),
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
  final bool isDuration;

  const _FieldConfig({
    required this.index,
    required this.label,
    this.unit,
    this.formula,
    this.aggregation,
    this.isEditable = true,
    this.isDuration = false,
  });
}