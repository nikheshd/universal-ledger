import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/goals/goals_event.dart';
import '../../blocs/goals/goals_state.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../models/default_templates.dart';
import '../../models/goal_models.dart';
import '../../services/category_order_service.dart';
import '../../services/home_layout_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/goal_evaluator.dart';
import '../../utils/goal_period_calculator.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/category_picker_modal.dart';
import '../templates/create_goal_screen.dart';
import '../templates/goal_detail_screen.dart';
import '../templates/template_detail_screen.dart';

/// Dedicated Settings screen for managing Goals across all categories.
///
/// Features a category filter bar matching the home tab aesthetics, status filtering,
/// live progress evaluation for each goal, and full view/edit/status control.
class GoalsSettingsScreen extends StatefulWidget {
  const GoalsSettingsScreen({super.key});

  @override
  State<GoalsSettingsScreen> createState() => _GoalsSettingsScreenState();
}

class _GoalsSettingsScreenState extends State<GoalsSettingsScreen> {
  String? _selectedTemplateId;
  String _selectedStatusFilter = 'all'; // 'all', 'active', 'paused', 'archived'

  @override
  void initState() {
    super.initState();
    CategoryOrderService.loadOrder().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _navigateToCreateGoal(BuildContext context, Template template) {
    Navigator.of(context).push(
      SlidePageRoute(
        child: CreateGoalScreen(template: template),
      ),
    );
  }

  void _navigateToEditGoal(
    BuildContext context,
    Goal goal,
    Template template,
    GoalVersion? activeVersion,
  ) {
    Navigator.of(context).push(
      SlidePageRoute(
        child: CreateGoalScreen(
          template: template,
          existingGoal: goal,
          activeVersion: activeVersion,
        ),
      ),
    );
  }

  void _navigateToGoalDetail(BuildContext context, Goal goal, Template template) {
    Navigator.of(context).push(
      SlidePageRoute(
        child: GoalDetailScreen(
          initialGoal: goal,
          template: template,
        ),
      ),
    );
  }

  void _showCategoryPickerForNewGoal(List<Template> templates) async {
    final selected = await CategoryPickerModal.show(
      context,
      templates: templates,
      title: 'Select Category for Goal',
    );
    if (!mounted || selected == null) return;
    _navigateToCreateGoal(context, selected);
  }

  void _confirmDeleteGoal(BuildContext context, Goal goal) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Goal?'),
          content: Text(
            'Are you sure you want to permanently delete "${goal.title}" and all its target versions? This action cannot be undone.',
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
                context.read<GoalsBloc>().add(DeleteGoalRequested(goal.id));
                AppNotification.show(context, 'Goal deleted');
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
    final templates = CategoryOrderService.sortTemplates<Template>(
      templates: rawTemplates,
      getId: (t) => t.id,
    );

    GoalsBloc? goalsBloc;
    try {
      goalsBloc = context.watch<GoalsBloc>();
    } catch (_) {}
    final goalsState = goalsBloc?.state ?? const GoalsState();

    LogsBloc? logsBloc;
    try {
      logsBloc = context.watch<LogsBloc>();
    } catch (_) {}
    final logs = logsBloc?.state.logs ?? <Log>[];

    // Filter goals by category
    var filteredGoals = _selectedTemplateId != null
        ? goalsState.goalsForTemplate(_selectedTemplateId!)
        : goalsState.goals;

    // Filter goals by status
    if (_selectedStatusFilter != 'all') {
      filteredGoals = filteredGoals.where((g) => g.status == _selectedStatusFilter).toList();
    }

    final activeCount = goalsState.goals.where((g) => g.status == 'active').length;
    final pausedCount = goalsState.goals.where((g) => g.status == 'paused').length;
    final archivedCount = goalsState.goals.where((g) => g.status == 'archived').length;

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
                        'Goals',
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
                        key: const Key('goals_settings_add_button'),
                        icon: Icon(Icons.add, color: colorScheme.onPrimary, size: 20),
                        tooltip: 'Add Goal',
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          AppHaptics.tap();
                          _showAddGoalOptions(context, templates);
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
              keyPrefix: 'goals_cat_filter',
              templates: templates,
              selectedTemplateId: _selectedTemplateId,
              onSelectCategory: (id) {
                setState(() {
                  _selectedTemplateId = id;
                });
              },
            ),
            const SizedBox(height: 8),

            // Status Filter Chips
            Padding(
              padding: EdgeInsets.symmetric(horizontal: styles.spacingMedium),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildStatusChip(
                      context,
                      label: 'All (${goalsState.goals.length})',
                      value: 'all',
                    ),
                    const SizedBox(width: 6),
                    _buildStatusChip(
                      context,
                      label: 'Active ($activeCount)',
                      value: 'active',
                    ),
                    const SizedBox(width: 6),
                    _buildStatusChip(
                      context,
                      label: 'Paused ($pausedCount)',
                      value: 'paused',
                    ),
                    const SizedBox(width: 6),
                    _buildStatusChip(
                      context,
                      label: 'Archived ($archivedCount)',
                      value: 'archived',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Goals List
            Expanded(
              child: filteredGoals.isEmpty
                  ? _buildEmptyState(context)
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        styles.spacingMedium,
                        styles.spacingSmall,
                        styles.spacingMedium,
                        styles.spacingLarge,
                      ),
                      itemCount: filteredGoals.length,
                      itemBuilder: (context, index) {
                        final goal = filteredGoals[index];
                        final template = templates.firstWhere(
                          (t) => t.id == goal.templateId,
                          orElse: () => Template(
                            id: goal.templateId,
                            name: 'Category',
                            templateType: 'standard',
                            allowsSelfGrouping: false,
                            isPinnedToDashboard: false,
                          ),
                        );

                        return _buildGoalCard(
                          context,
                          goal: goal,
                          template: template,
                          goalsState: goalsState,
                          logs: logs,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = _selectedStatusFilter == value;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
      ),
      selectedColor: colorScheme.primary,
      backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      showCheckmark: false,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(
        color: isSelected
            ? Colors.transparent
            : colorScheme.outlineVariant.withValues(alpha: 0.3),
      ),
      onSelected: (_) {
        setState(() {
          _selectedStatusFilter = value;
        });
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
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
                Icons.track_changes_rounded,
                size: 40,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No goals found',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _selectedTemplateId != null
                  ? 'No goals found for this category with status "$_selectedStatusFilter".'
                  : 'Set targets, habits, or milestones to monitor your progress over time.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Goal'),
              onPressed: () {
                final templatesBloc = context.read<TemplatesBloc>();
                _showAddGoalOptions(context, templatesBloc.state.templates);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddGoalOptions(BuildContext context, List<Template> templates) {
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
                        'Add Goal',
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
                    'Choose a preset goal or create a custom one:',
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
                            key: const Key('custom_goal_option_tile'),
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
                            title: const Text('Custom Goal', style: TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('Start from scratch with custom metrics and targets'),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                            onTap: () {
                              Navigator.of(sheetCtx).pop();
                              if (_selectedTemplateId != null) {
                                final template = templates.firstWhere(
                                  (t) => t.id == _selectedTemplateId,
                                  orElse: () => templates.first,
                                );
                                _navigateToCreateGoal(context, template);
                              } else if (templates.isNotEmpty) {
                                _showCategoryPickerForNewGoal(templates);
                              }
                            },
                          ),
                          const Divider(height: 24),
                          ...DefaultGoalPreset.presets.map((preset) {
                            Template? matchingCategory;
                            try {
                              matchingCategory = templates.firstWhere(
                                (t) =>
                                    t.id == preset.categoryId ||
                                    t.name.trim().toLowerCase() == preset.categoryName.toLowerCase(),
                              );
                            } catch (_) {}

                            final isAvailable = matchingCategory != null;
                            final accentColor = isAvailable && matchingCategory.colorSeed != null
                                ? Color(matchingCategory.colorSeed!)
                                : colorScheme.primary;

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
                                      matchingCategory?.icon ?? '🎯',
                                      style: const TextStyle(fontSize: 20),
                                    ),
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Text(
                                      preset.title,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isAvailable ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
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
                                        preset.frequency.isNotEmpty
                                            ? '${preset.frequency[0].toUpperCase()}${preset.frequency.substring(1)}'
                                            : '',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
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
                                        "Requires '${preset.categoryName}' category",
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: colorScheme.error,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                trailing: isAvailable
                                    ? Icon(Icons.arrow_forward_ios, size: 14, color: accentColor)
                                    : null,
                                onTap: isAvailable
                                    ? () {
                                        Navigator.of(sheetCtx).pop();
                                        Navigator.of(context).push(
                                          SlidePageRoute(
                                            child: CreateGoalScreen(
                                              template: matchingCategory!,
                                              initialPreset: preset,
                                            ),
                                          ),
                                        );
                                      }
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

  Widget _buildGoalCard(
    BuildContext context, {
    required Goal goal,
    required Template template,
    required GoalsState goalsState,
    required List<Log> logs,
  }) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final isRecurring = goal.goalType == 'recurring';
    final isPaused = goal.status == 'paused';
    final isArchived = goal.status == 'archived';
    final activeVersion = goalsState.getActiveVersion(goal.id);

    final catColor = template.colorSeed != null
        ? Color(template.colorSeed!)
        : colorScheme.primary;

    double overallProgress = 0.0;
    String statusLabel = 'In Progress';
    Color statusColor = colorScheme.secondary;
    List<GoalMetricEvaluation> metricEvals = [];

    if (isArchived) {
      statusLabel = 'Archived';
      statusColor = colorScheme.outline;
    } else if (isPaused) {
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
        fieldLabels: GoalEvaluator.extractFieldLabels(template),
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
          fieldLabels: GoalEvaluator.extractFieldLabels(template),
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
        color: catColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        border: Border.all(
          color: catColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(styles.radiusMedium),
          onTap: () => _navigateToGoalDetail(context, goal, template),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Category Badge + Title + Frequency + Status Badge + Popup Menu
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Category icon pill (tappable to navigate to category view)
                    InkWell(
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                      onTap: () {
                        Navigator.of(context).push(
                          SlidePageRoute(
                            child: TemplateDetailScreen(template: template),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: catColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(styles.radiusSmall),
                          border: Border.all(color: catColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (template.icon != null) ...[
                              Text(template.icon!, style: const TextStyle(fontSize: 12)),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              template.name,
                              style: textTheme.labelSmall?.copyWith(
                                color: catColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Frequency badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                      ),
                      child: Text(
                        freqStr,
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),

                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        statusLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Actions Menu
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        onSelected: (value) async {
                          switch (value) {
                            case 'toggle_home':
                              final isPinned = HomeLayoutService.isGoalAdded(goal.id);
                              if (isPinned) {
                                await HomeLayoutService.removeGoalSection(goal.id);
                                if (context.mounted) {
                                  AppNotification.show(context, 'Removed from Home');
                                }
                              } else {
                                await HomeLayoutService.addGoalSection(goal.id, goalTitle: goal.title);
                                if (context.mounted) {
                                  AppNotification.show(context, 'Pinned to Home');
                                }
                              }
                              break;
                            case 'view':
                              _navigateToGoalDetail(context, goal, template);
                              break;
                            case 'edit':
                              _navigateToEditGoal(context, goal, template, activeVersion);
                              break;
                            case 'pause':
                              context.read<GoalsBloc>().add(ToggleGoalPauseRequested(goal.id));
                              AppNotification.show(
                                context,
                                isPaused ? 'Goal resumed' : 'Goal paused',
                              );
                              break;
                            case 'archive':
                              context.read<GoalsBloc>().add(ArchiveGoalRequested(goal.id));
                              AppNotification.show(context, 'Goal archived');
                              break;
                            case 'delete':
                              _confirmDeleteGoal(context, goal);
                              break;
                          }
                        },
                      itemBuilder: (menuContext) {
                        final isPinned = HomeLayoutService.isGoalAdded(goal.id);
                        return [
                          PopupMenuItem(
                            value: 'toggle_home',
                            child: Row(
                              children: [
                                Icon(
                                  isPinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(isPinned ? 'Remove from Home' : 'Pin to Home'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'view',
                            child: Row(
                              children: [
                                Icon(Icons.visibility_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('View Details'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Edit Goal'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'pause',
                            child: Row(
                              children: [
                                Icon(
                                  isPaused ? Icons.play_arrow_outlined : Icons.pause_outlined,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(isPaused ? 'Resume Goal' : 'Pause Goal'),
                              ],
                            ),
                          ),
                          if (!isArchived)
                            const PopupMenuItem(
                              value: 'archive',
                              child: Row(
                                children: [
                                  Icon(Icons.archive_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Archive Goal'),
                                ],
                              ),
                            ),
                          const PopupMenuDivider(),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline_rounded, size: 18, color: colorScheme.error),
                                const SizedBox(width: 8),
                                Text('Delete Goal', style: TextStyle(color: colorScheme.error)),
                              ],
                            ),
                          ),
                        ];
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

                // Title
                Text(
                  goal.title,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                if (goal.notes != null && goal.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    goal.notes!,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),

                // Metrics Progress Bars
                if (metricEvals.isEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isPaused ? 'Goal is paused' : (isArchived ? 'Goal is archived' : 'No data for period'),
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${(overallProgress * 100).toInt()}%',
                        style: textTheme.bodySmall?.copyWith(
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
                        isPaused || isArchived ? colorScheme.outlineVariant : catColor,
                      ),
                    ),
                  ),
                ] else ...[
                  for (int i = 0; i < metricEvals.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    _buildMetricRow(
                      context,
                      i,
                      metricEvals[i],
                      isPaused || isArchived,
                      catColor,
                      totalMetrics: metricEvals.length,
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

  Widget _buildMetricRow(
    BuildContext context,
    int index,
    GoalMetricEvaluation mEval,
    bool isInactive,
    Color catColor, {
    required int totalMetrics,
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
              if (metric.name.trim().isNotEmpty) ...[
                Expanded(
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
              ] else ...[
                const Spacer(),
              ],
              Text(
                '${metric.formatValue(mEval.evaluatedValue, target: target.targetValue, minTarget: target.minTarget, maxTarget: target.maxTarget)} ($percentStr)',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isInactive ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progressClamp,
              minHeight: 4,
              backgroundColor: colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                isInactive
                    ? colorScheme.outlineVariant
                    : (mEval.status == PeriodEvaluationStatus.met
                        ? colorScheme.primary
                        : (mEval.status == PeriodEvaluationStatus.exceeded || mEval.status == PeriodEvaluationStatus.missed
                            ? colorScheme.error
                            : ((mEval.target.condition ?? mEval.metric.targetCondition) == GoalCondition.atMost && mEval.progress > 1.0
                                ? colorScheme.error
                                : catColor))),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
