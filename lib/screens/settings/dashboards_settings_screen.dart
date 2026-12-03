import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/goals/goals_state.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../database/database.dart';
import '../../models/goal_dashboard_models.dart';
import '../../services/goal_dashboard_service.dart';
import '../../services/home_layout_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/goal_charts/goal_dashboard_card.dart';
import '../../widgets/info_tooltip_icon.dart';
import '../templates/goal_detail_screen.dart';

/// Settings screen to manage, configure, and pin Goal Dashboards across all goals.
class DashboardsSettingsScreen extends StatefulWidget {
  const DashboardsSettingsScreen({super.key});

  @override
  State<DashboardsSettingsScreen> createState() =>
      _DashboardsSettingsScreenState();
}

class _DashboardsSettingsScreenState extends State<DashboardsSettingsScreen> {
  @override
  void initState() {
    super.initState();
    GoalDashboardService.loadDashboards();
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
                  'Create multiple chart views per goal and pin your favorites to the Home tab.',
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<GoalsBloc, GoalsState>(
          builder: (context, goalsState) {
            return BlocBuilder<TemplatesBloc, TemplatesState>(
              builder: (context, templatesState) {
                final templateMap = {
                  for (final t in templatesState.templates) t.id: t,
                };
                final goals = goalsState.goals
                    .where((g) => g.status != 'archived')
                    .toList();

                if (goals.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(styles.spacingLarge),
                      child: Text(
                        'No active goals yet. Create a goal in any category to build dashboards.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                return ValueListenableBuilder<
                    Map<String, List<GoalDashboardConfig>>>(
                  valueListenable: GoalDashboardService.dashboardsNotifier,
                  builder: (context, _, _) {
                    return ValueListenableBuilder<List<HomeSectionConfig>>(
                      valueListenable: HomeLayoutService.layoutNotifier,
                      builder: (context, _, _) {
                        return ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            styles.spacingMedium,
                            styles.spacingSmall,
                            styles.spacingMedium,
                            styles.spacingLarge,
                          ),
                          itemCount: goals.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: styles.spacingMedium),
                          itemBuilder: (context, idx) {
                            final goal = goals[idx];
                            final template = templateMap[goal.templateId];
                            return _buildGoalGroup(
                              context,
                              goal: goal,
                              template: template,
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildGoalGroup(
    BuildContext context, {
    required Goal goal,
    required Template? template,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final catColor =
        template?.colorSeed != null ? Color(template!.colorSeed!) : cs.primary;
    final dashboards = GoalDashboardService.getDashboardsForGoal(goal);

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.symmetric(
              horizontal: styles.spacingMedium,
              vertical: 2,
            ),
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: catColor.withValues(alpha: 0.15),
              child: template?.icon != null
                  ? Text(template!.icon!, style: const TextStyle(fontSize: 14))
                  : Icon(Icons.track_changes_rounded, color: catColor, size: 16),
            ),
            title: Text(
              goal.title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            trailing: IconButton(
              tooltip: 'Add dashboard',
              icon: Icon(Icons.add_circle_outline_rounded, color: catColor),
              onPressed: () => _showAddVariantSheet(context, goal, catColor),
            ),
            onTap: template == null
                ? null
                : () {
                    Navigator.of(context).push(
                      SlidePageRoute(
                        child: GoalDetailScreen(
                          initialGoal: goal,
                          template: template,
                        ),
                      ),
                    );
                  },
          ),
          Divider(
            height: 1,
            color: cs.outlineVariant.withValues(alpha: 0.25),
          ),
          for (final dash in dashboards)
            _buildDashboardRow(
              context,
              goal: goal,
              dash: dash,
              catColor: catColor,
            ),
        ],
      ),
    );
  }

  Widget _buildDashboardRow(
    BuildContext context, {
    required Goal goal,
    required GoalDashboardConfig dash,
    required Color catColor,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isPinned = HomeLayoutService.isGoalDashboardAdded(goal.id, dash.id);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: Text(
        dash.effectiveTitle,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: isPinned ? 'Unpin from Home' : 'Pin to Home',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              size: 18,
              color: isPinned ? catColor : cs.onSurfaceVariant,
            ),
            onPressed: () async {
              AppHaptics.selection();
              if (isPinned) {
                await HomeLayoutService.removeGoalDashboardSection(
                  goal.id,
                  dash.id,
                );
              } else {
                await HomeLayoutService.addGoalDashboardSection(
                  goal.id,
                  dash.id,
                  title: dash.isDefaultCurrent
                      ? goal.title
                      : '${goal.title} · ${dash.effectiveTitle}',
                );
              }
            },
          ),
          if (!dash.isDefaultCurrent) ...[
            IconButton(
              tooltip: 'Settings',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.tune_rounded,
                size: 18,
                color: cs.onSurfaceVariant,
              ),
              onPressed: () {
                showGoalDashboardSettingsSheet(
                  context: context,
                  goal: goal,
                  config: dash,
                  accentColor: catColor,
                );
              },
            ),
            IconButton(
              tooltip: 'Delete',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: cs.error,
              ),
              onPressed: () async {
                AppHaptics.tap();
                await HomeLayoutService.removeGoalDashboardSection(
                  goal.id,
                  dash.id,
                );
                await GoalDashboardService.deleteDashboard(goal, dash.id);
              },
            ),
          ],
        ],
      ),
    );
  }

  void _showAddVariantSheet(
    BuildContext context,
    Goal goal,
    Color accentColor,
  ) {
    final variants = GoalDashboardEligibility.eligibleVariants(goal)
        .where((v) => v != GoalDashboardVariant.currentProgress)
        .toList();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add Dashboard for ${goal.title}',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            for (final variant in variants)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: accentColor.withValues(alpha: 0.14),
                  child: Icon(
                    variant == GoalDashboardVariant.pacingBurnUp
                        ? Icons.trending_up_rounded
                        : (variant == GoalDashboardVariant.historicSeries
                            ? Icons.bar_chart_rounded
                            : Icons.show_chart_rounded),
                    color: accentColor,
                    size: 20,
                  ),
                ),
                title: Text(
                  variant.label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing:
                    Icon(Icons.add_circle_outline_rounded, color: cs.primary),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final created = await GoalDashboardService.addDashboard(
                    goal,
                    GoalDashboardEligibility.createWithDefaults(
                      id: GoalDashboardService.generateDashboardId(),
                      goal: goal,
                      variant: variant,
                    ),
                  );
                  if (context.mounted) {
                    showGoalDashboardSettingsSheet(
                      context: context,
                      goal: goal,
                      config: created,
                      accentColor: accentColor,
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
