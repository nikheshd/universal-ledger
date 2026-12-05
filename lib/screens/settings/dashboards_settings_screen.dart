import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/goals/goals_state.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../database/database.dart';
import '../../models/goal_dashboard_models.dart';
import '../../services/category_order_service.dart';
import '../../services/goal_dashboard_service.dart';
import '../../services/home_layout_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/goal_charts/goal_dashboard_card.dart';
import '../../widgets/info_tooltip_icon.dart';
import '../home/home_goal_card.dart';
import '../templates/goal_detail_screen.dart';
import '../templates/goal_period_drill_down_sheet.dart';

/// Settings screen to view, filter by category, and pin Goal Dashboards across all goals.
class DashboardsSettingsScreen extends StatefulWidget {
  final String? initialTemplateId;

  const DashboardsSettingsScreen({super.key, this.initialTemplateId});

  @override
  State<DashboardsSettingsScreen> createState() =>
      _DashboardsSettingsScreenState();
}

class _DashboardsSettingsScreenState extends State<DashboardsSettingsScreen> {
  String? _selectedTemplateId;

  @override
  void initState() {
    super.initState();
    _selectedTemplateId = widget.initialTemplateId;
    GoalDashboardService.loadDashboards();
    CategoryOrderService.loadOrder().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Dashboards'),
            SizedBox(width: 6),
            InfoTooltipIcon(
              message:
                  'Preview all compatible dashboards per goal and pin your favorites to the Home tab.',
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<GoalsBloc, GoalsState>(
          builder: (context, goalsState) {
            return BlocBuilder<TemplatesBloc, TemplatesState>(
              builder: (context, templatesState) {
                final logs = context.watch<LogsBloc>().state.logs;
                final templates = CategoryOrderService.sortTemplates<Template>(
                  templates: templatesState.templates,
                  getId: (t) => t.id,
                );
                final templateMap = {
                  for (final t in templates) t.id: t,
                };
                final allGoals = goalsState.goals
                    .where((g) => g.status != 'archived')
                    .toList();
                final filteredGoals = _selectedTemplateId == null
                    ? allGoals
                    : allGoals
                        .where((g) => g.templateId == _selectedTemplateId)
                        .toList();

                return Column(
                  children: [
                    if (templates.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(bottom: styles.spacingSmall),
                        child: CategoryFilterBar(
                          keyPrefix: 'dashboards_cat_filter',
                          templates: templates,
                          selectedTemplateId: _selectedTemplateId,
                          onSelectCategory: (id) {
                            setState(() => _selectedTemplateId = id);
                          },
                        ),
                      ),
                    Expanded(
                      child: filteredGoals.isEmpty
                          ? Center(
                              child: Padding(
                                padding: EdgeInsets.all(styles.spacingLarge),
                                child: Text(
                                  allGoals.isEmpty
                                      ? 'No active goals yet. Create a goal in any category to view its dashboards.'
                                      : 'No goals in this category.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          : ValueListenableBuilder<
                              Map<String, List<GoalDashboardConfig>>>(
                              valueListenable:
                                  GoalDashboardService.dashboardsNotifier,
                              builder: (context, _, _) {
                                return ValueListenableBuilder<
                                    List<HomeSectionConfig>>(
                                  valueListenable:
                                      HomeLayoutService.layoutNotifier,
                                  builder: (context, _, _) {
                                    final cards = <Widget>[];
                                    for (final goal in filteredGoals) {
                                      final template =
                                          templateMap[goal.templateId];
                                      if (template == null) continue;
                                      final dashboards =
                                          GoalDashboardService
                                              .getDashboardsForGoal(goal);
                                      for (final cfg in dashboards) {
                                        cards.add(
                                          _buildDashboardCard(
                                            context,
                                            goal: goal,
                                            template: template,
                                            goalsState: goalsState,
                                            logs: logs,
                                            cfg: cfg,
                                          ),
                                        );
                                      }
                                    }

                                    return ListView.separated(
                                      padding: EdgeInsets.fromLTRB(
                                        styles.spacingMedium,
                                        styles.spacingSmall,
                                        styles.spacingMedium,
                                        styles.spacingLarge,
                                      ),
                                      itemCount: cards.length,
                                      separatorBuilder: (_, _) =>
                                          SizedBox(height: styles.spacingMedium),
                                      itemBuilder: (context, idx) => cards[idx],
                                    );
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildDashboardCard(
    BuildContext context, {
    required Goal goal,
    required Template template,
    required GoalsState goalsState,
    required List<Log> logs,
    required GoalDashboardConfig cfg,
  }) {
    final isPinned = HomeLayoutService.isGoalDashboardAdded(goal.id, cfg.id);

    void openGoalDetail() {
      Navigator.of(context).push(
        SlidePageRoute(
          child: GoalDetailScreen(
            initialGoal: goal,
            template: template,
          ),
        ),
      );
    }

    Future<void> togglePin() async {
      if (isPinned) {
        await HomeLayoutService.removeGoalDashboardSection(goal.id, cfg.id);
      } else {
        await HomeLayoutService.addGoalDashboardSection(
          goal.id,
          cfg.id,
          title: cfg.isDefaultCurrent
              ? goal.title
              : '${goal.title} · ${cfg.effectiveTitle}',
        );
      }
    }

    if (cfg.variant == GoalDashboardVariant.currentProgress ||
        cfg.variant == GoalDashboardVariant.ultraCompact) {
      return HomeGoalCard(
        goal: goal,
        template: template,
        goalsState: goalsState,
        logs: logs,
        hideProgressBar: cfg.variant == GoalDashboardVariant.ultraCompact,
        bootupAnimationsEnabled: false,
        isPinned: isPinned,
        onTogglePin: togglePin,
        onOpenGoalDetail: openGoalDetail,
        onTap: () {
          GoalPeriodDrillDownSheet.showFromHome(
            context: context,
            goal: goal,
            template: template,
            logs: logs,
            allVersions: goalsState.getVersions(goal.id),
            activeVersion: goalsState.getActiveVersion(goal.id),
          );
        },
      );
    }

    return GoalDashboardChartCard(
      goal: goal,
      template: template,
      goalsState: goalsState,
      logs: logs,
      config: cfg,
      isPinned: isPinned,
      animationProgress: 1.0,
      onTogglePin: togglePin,
      onOpenGoalDetail: openGoalDetail,
      onTap: () {
        GoalPeriodDrillDownSheet.showFromHome(
          context: context,
          goal: goal,
          template: template,
          logs: logs,
          allVersions: goalsState.getVersions(goal.id),
          activeVersion: goalsState.getActiveVersion(goal.id),
          dashboardConfig: cfg,
        );
      },
    );
  }
}
