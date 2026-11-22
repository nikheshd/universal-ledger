import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../database/database.dart';
import '../../models/automation_rule.dart';
import '../../services/category_order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formula_evaluator.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/category_filter_bar.dart';
import '../templates/automation_bottom_sheet.dart';
import '../templates/template_detail_screen.dart';

/// An automation entry combining a rule with its source parent template.
class _AutomationEntry {
  final Template sourceTemplate;
  final AutomationRule rule;

  const _AutomationEntry({
    required this.sourceTemplate,
    required this.rule,
  });
}

/// Dedicated Settings screen for managing Automations across all categories.
///
/// Features a category filter bar matching the home tab aesthetics, enabling/disabling rules,
/// editing field mappings & conditions, and creating new cross-category automations.
class AutomationsSettingsScreen extends StatefulWidget {
  const AutomationsSettingsScreen({super.key});

  @override
  State<AutomationsSettingsScreen> createState() => _AutomationsSettingsScreenState();
}

class _AutomationsSettingsScreenState extends State<AutomationsSettingsScreen> {
  String? _selectedTemplateId;

  @override
  void initState() {
    super.initState();
    CategoryOrderService.loadOrder().then((_) {
      if (mounted) setState(() {});
    });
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

  void _showCategoryPickerForNewAutomation(BuildContext context, List<Template> templates) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(styles.radiusLarge)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.all(styles.spacingMedium),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Select Trigger Category',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(bottomSheetContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (templates.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Text(
                        'No categories found. Create a category first.',
                        style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: templates.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (_, index) {
                        final template = templates[index];
                        final catColor = template.colorSeed != null
                            ? Color(template.colorSeed!)
                            : colorScheme.primary;

                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(styles.radiusMedium),
                            side: BorderSide(
                              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                          ),
                          tileColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                template.icon ?? '📁',
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                          title: Text(
                            template.name,
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            'Automation triggers on new ${template.name} logs',
                            style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          onTap: () {
                            Navigator.of(bottomSheetContext).pop();
                            _openAutomationModal(context, currentTemplate: template);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmDeleteAutomation(
    BuildContext context,
    Template sourceTemplate,
    AutomationRule rule,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Automation?'),
          content: Text(
            'Are you sure you want to delete the automation "${rule.name.isNotEmpty ? rule.name : 'Untitled Automation'}" from ${sourceTemplate.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                final existingList = FormulaEvaluator.parseAutomationsFromConfig(sourceTemplate.fieldsConfigJson);
                final updated = existingList.where((r) => r.id != rule.id).toList();
                _saveAutomations(context, sourceTemplate, updated);
                AppNotification.show(context, 'Automation deleted');
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.watch<TemplatesBloc>();
    } catch (_) {}
    final rawTemplates = templatesBloc?.state.templates ?? <Template>[];
    final allTemplates = CategoryOrderService.sortTemplates<Template>(
      templates: rawTemplates,
      getId: (t) => t.id,
    );

    // Collect all automations across all templates
    final allEntries = <_AutomationEntry>[];
    for (final template in allTemplates) {
      final rules = FormulaEvaluator.parseAutomationsFromConfig(template.fieldsConfigJson);
      for (final rule in rules) {
        allEntries.add(_AutomationEntry(sourceTemplate: template, rule: rule));
      }
    }

    // Filter by category if selected
    final filteredEntries = _selectedTemplateId != null
        ? allEntries.where((e) => e.sourceTemplate.id == _selectedTemplateId).toList()
        : allEntries;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top App Bar
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: styles.spacingMedium,
                vertical: styles.spacingSmall,
              ),
              child: SizedBox(
                height: 48.0,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Automations',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    FilledButton.icon(
                      key: const Key('automations_settings_add_button'),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: () {
                        if (_selectedTemplateId != null) {
                          final template = allTemplates.firstWhere(
                            (t) => t.id == _selectedTemplateId,
                            orElse: () => allTemplates.first,
                          );
                          _openAutomationModal(context, currentTemplate: template);
                        } else if (allTemplates.isNotEmpty) {
                          _showCategoryPickerForNewAutomation(context, allTemplates);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),

            // Category Filter Bar matching Home Tab
            CategoryFilterBar(
              keyPrefix: 'automations_cat_filter',
              templates: allTemplates,
              selectedTemplateId: _selectedTemplateId,
              onSelectCategory: (id) {
                setState(() {
                  _selectedTemplateId = id;
                });
              },
            ),
            const SizedBox(height: 8),

            // Automations List
            Expanded(
              child: filteredEntries.isEmpty
                  ? _buildEmptyState(context, allTemplates)
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        styles.spacingMedium,
                        styles.spacingSmall,
                        styles.spacingMedium,
                        styles.spacingLarge,
                      ),
                      itemCount: filteredEntries.length,
                      itemBuilder: (context, index) {
                        final entry = filteredEntries[index];
                        final targetTemplate = allTemplates.firstWhere(
                          (t) => t.id == entry.rule.targetTemplateId,
                          orElse: () => Template(
                            id: entry.rule.targetTemplateId,
                            name: 'Category',
                            templateType: 'standard',
                            allowsSelfGrouping: false,
                            isPinnedToDashboard: false,
                            icon: '📁',
                          ),
                        );

                        return _buildAutomationCard(
                          context,
                          sourceTemplate: entry.sourceTemplate,
                          targetTemplate: targetTemplate,
                          rule: entry.rule,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, List<Template> templates) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingLarge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bolt_rounded,
                size: 40,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No automations found',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _selectedTemplateId != null
                  ? 'No automation rules configured for this trigger category.'
                  : 'Automations let you automatically generate and link child logs whenever a log is saved under a category.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create an Automation'),
              onPressed: () {
                if (_selectedTemplateId != null) {
                  final template = templates.firstWhere(
                    (t) => t.id == _selectedTemplateId,
                    orElse: () => templates.first,
                  );
                  _openAutomationModal(context, currentTemplate: template);
                } else if (templates.isNotEmpty) {
                  _showCategoryPickerForNewAutomation(context, templates);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAutomationCard(
    BuildContext context, {
    required Template sourceTemplate,
    required Template targetTemplate,
    required AutomationRule rule,
  }) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final sourceColor = sourceTemplate.colorSeed != null
        ? Color(sourceTemplate.colorSeed!)
        : colorScheme.primary;

    final targetColor = targetTemplate.colorSeed != null
        ? Color(targetTemplate.colorSeed!)
        : colorScheme.secondary;

    final mappingCount = rule.numericFormulas.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(
        color: rule.isEnabled
            ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.4)
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        border: Border.all(
          color: rule.isEnabled
              ? sourceColor.withValues(alpha: 0.3)
              : colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Flow badges (Source -> Target) + Enable switch
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Source badge (tappable to navigate to source category)
                InkWell(
                  borderRadius: BorderRadius.circular(styles.radiusSmall),
                  onTap: () {
                    Navigator.of(context).push(
                      SlidePageRoute(
                        child: TemplateDetailScreen(template: sourceTemplate),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: sourceColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                      border: Border.all(color: sourceColor.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (sourceTemplate.icon != null) ...[
                          Text(sourceTemplate.icon!, style: const TextStyle(fontSize: 12)),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          sourceTemplate.name,
                          style: textTheme.labelSmall?.copyWith(
                            color: sourceColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),

                // Target badge (tappable to navigate to target category)
                InkWell(
                  borderRadius: BorderRadius.circular(styles.radiusSmall),
                  onTap: () {
                    Navigator.of(context).push(
                      SlidePageRoute(
                        child: TemplateDetailScreen(template: targetTemplate),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: targetColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                      border: Border.all(color: targetColor.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (targetTemplate.icon != null) ...[
                          Text(targetTemplate.icon!, style: const TextStyle(fontSize: 12)),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          targetTemplate.name,
                          style: textTheme.labelSmall?.copyWith(
                            color: targetColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),

                // Enable/Disable switch
                SizedBox(
                  height: 28,
                  child: Switch.adaptive(
                    value: rule.isEnabled,
                    activeTrackColor: sourceColor,
                    onChanged: (val) {
                      final existingList = FormulaEvaluator.parseAutomationsFromConfig(sourceTemplate.fieldsConfigJson);
                      final updatedList = existingList.map((r) {
                        if (r.id == rule.id) return r.copyWith(isEnabled: val);
                        return r;
                      }).toList();
                      _saveAutomations(context, sourceTemplate, updatedList);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Automation rule title & details
            Text(
              rule.name.isNotEmpty ? rule.name : 'Auto-create ${targetTemplate.name}',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: rule.isEnabled ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Triggers on every new log in ${sourceTemplate.name}',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),

            // Footer row: metadata tags + edit/delete buttons
            Row(
              children: [
                if (mappingCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                    ),
                    child: Text(
                      '$mappingCount mapped field${mappingCount == 1 ? '' : 's'}',
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                  ),
                const Spacer(),
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  onPressed: () => _openAutomationModal(
                    context,
                    currentTemplate: sourceTemplate,
                    existingRule: rule,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: colorScheme.error),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: () => _confirmDeleteAutomation(context, sourceTemplate, rule),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
