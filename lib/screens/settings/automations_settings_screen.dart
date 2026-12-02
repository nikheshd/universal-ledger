import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../database/database.dart';
import '../../models/automation_rule.dart';
import '../../models/default_templates.dart';
import '../../services/category_order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/formula_evaluator.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/category_picker_modal.dart';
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

  void _showCategoryPickerForNewAutomation(List<Template> templates) async {
    final selected = await CategoryPickerModal.show(
      context,
      templates: templates,
      title: 'Select Trigger Category',
    );
    if (!mounted || selected == null) return;
    _openAutomationModal(context, currentTemplate: selected);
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
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colorScheme.primary,
                      ),
                      child: IconButton(
                        key: const Key('automations_settings_add_button'),
                        icon: Icon(Icons.add, color: colorScheme.onPrimary, size: 20),
                        tooltip: 'Add Automation',
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          AppHaptics.tap();
                          _showAddAutomationOptions(context, allTemplates);
                        },
                      ),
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
              label: const Text('Add Automation'),
              onPressed: () => _showAddAutomationOptions(context, templates),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddAutomationOptions(BuildContext context, List<Template> templates) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(styles?.radiusLarge ?? 24.0)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.85,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Add Automation',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose a preset automation or build a custom rule:',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            key: const Key('custom_automation_option_tile'),
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.add, color: colorScheme.primary),
                            ),
                            title: const Text('Custom Automation', style: TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('Build a custom child-log rule between categories'),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                            onTap: () {
                              Navigator.of(sheetCtx).pop();
                              if (_selectedTemplateId != null) {
                                final template = templates.firstWhere(
                                  (t) => t.id == _selectedTemplateId,
                                  orElse: () => templates.first,
                                );
                                _openAutomationModal(context, currentTemplate: template);
                              } else if (templates.isNotEmpty) {
                                _showCategoryPickerForNewAutomation(templates);
                              }
                            },
                          ),
                          const Divider(height: 24),
                          ...DefaultAutomationPreset.presets.map((preset) {
                            Template? triggerCategory;
                            Template? targetCategory;
                            try {
                              triggerCategory = templates.firstWhere(
                                (t) =>
                                    t.id == preset.triggerCategoryId ||
                                    t.name.trim().toLowerCase() == preset.triggerCategoryName.toLowerCase(),
                              );
                            } catch (_) {}
                            try {
                              targetCategory = templates.firstWhere(
                                (t) =>
                                    t.id == preset.targetCategoryId ||
                                    t.name.trim().toLowerCase() == preset.targetCategoryName.toLowerCase(),
                              );
                            } catch (_) {}

                            final isAvailable = triggerCategory != null && targetCategory != null;
                            final accentColor = isAvailable && triggerCategory.colorSeed != null
                                ? Color(triggerCategory.colorSeed!)
                                : colorScheme.primary;

                            final existingRules = triggerCategory != null
                                ? FormulaEvaluator.parseAutomationsFromConfig(triggerCategory.fieldsConfigJson)
                                : <AutomationRule>[];
                            final isAlreadyAdded = existingRules.any(
                              (r) => r.id == preset.rule.id || r.name.trim().toLowerCase() == preset.rule.name.toLowerCase(),
                            );

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: isAvailable
                                      ? accentColor.withValues(alpha: 0.3)
                                      : colorScheme.outlineVariant.withValues(alpha: 0.3),
                                ),
                              ),
                              color: isAvailable
                                  ? accentColor.withValues(alpha: 0.05)
                                  : colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: isAvailable
                                        ? accentColor.withValues(alpha: 0.15)
                                        : colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      triggerCategory?.icon ?? '⚡',
                                      style: const TextStyle(fontSize: 20),
                                    ),
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Text(
                                      preset.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isAvailable ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    if (isAlreadyAdded) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: colorScheme.primaryContainer,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'Active',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.onPrimaryContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 2),
                                    Text(
                                      preset.description,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    if (!isAvailable) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        "Requires '${preset.triggerCategoryName}' and '${preset.targetCategoryName}' categories",
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: colorScheme.error,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                trailing: isAvailable && !isAlreadyAdded
                                    ? FilledButton.tonal(
                                        onPressed: () {
                                          final ruleWithActualTarget = preset.rule.copyWith(
                                            targetTemplateId: targetCategory!.id,
                                          );
                                          final updatedRules = [...existingRules, ruleWithActualTarget];
                                          _saveAutomations(context, triggerCategory!, updatedRules);
                                          Navigator.of(sheetCtx).pop();
                                          AppNotification.show(context, '${preset.name} added.');
                                        },
                                        style: FilledButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                        ),
                                        child: const Text('Add'),
                                      )
                                    : null,
                              ),
                            );
                          }),
                        ],
                      ),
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
