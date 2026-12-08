import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/goals/goals_state.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../database/database.dart';
import '../../models/custom_dashboard_models.dart';
import '../../models/goal_dashboard_models.dart';
import '../../services/category_order_service.dart';
import '../../services/custom_dashboard_service.dart';
import '../../services/goal_dashboard_service.dart';
import '../../services/home_layout_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/category_picker_modal.dart';
import '../../widgets/custom_charts/custom_dashboard_card.dart';
import '../../widgets/custom_charts/custom_dashboard_drill_down_sheet.dart';
import '../../widgets/goal_charts/goal_dashboard_card.dart';
import '../../widgets/info_tooltip_icon.dart';
import '../templates/goal_period_drill_down_sheet.dart';
import 'create_custom_dashboard_sheet.dart';

/// Settings screen to view, filter by category, and pin Goal Dashboards across all goals.
class DashboardsSettingsScreen extends StatefulWidget {
  final String? initialTemplateId;
  final String? focusGoalId;
  final String? focusDashboardId;
  final String? focusCustomId;

  const DashboardsSettingsScreen({
    super.key,
    this.initialTemplateId,
    this.focusGoalId,
    this.focusDashboardId,
    this.focusCustomId,
  });

  @override
  State<DashboardsSettingsScreen> createState() =>
      _DashboardsSettingsScreenState();
}

class _DashboardsSettingsScreenState extends State<DashboardsSettingsScreen> {
  String? _selectedTemplateId;
  String _sourceFilter = 'all'; // 'all' | 'goals' | 'custom'
  String _pinFilter = 'all'; // 'all' | 'pinned' | 'unpinned'
  String? _variantFilter; // null | 'custom:<name>'
  final GlobalKey _focusedCardKey = GlobalKey();
  bool _handledInitialFocus = false;

  @override
  void initState() {
    super.initState();
    _selectedTemplateId = widget.initialTemplateId;
    GoalDashboardService.loadDashboards();
    CustomDashboardService.loadDashboards();
    CategoryOrderService.loadOrder().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _resetFiltersAndRefresh() async {
    setState(() {
      _selectedTemplateId = null;
      _sourceFilter = 'all';
      _pinFilter = 'all';
      _variantFilter = null;
    });
    await Future.wait([
      GoalDashboardService.loadDashboards(),
      CustomDashboardService.loadDashboards(),
    ]);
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
                  'Preview goal and custom dashboards, filter by type or pin state, and pin your favorites to Home.',
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.primary,
              ),
              child: IconButton(
                key: const Key('dashboards_add_custom_button'),
                tooltip: 'New Custom Dashboard',
                padding: EdgeInsets.zero,
                icon: Icon(Icons.add, color: cs.onPrimary, size: 20),
                onPressed: () async {
                  final templates = CategoryOrderService.sortTemplates<Template>(
                    templates: context.read<TemplatesBloc>().state.templates,
                    getId: (t) => t.id,
                  );
                  final picked = await CategoryPickerModal.showForDashboard(
                    context,
                    templates: templates,
                  );
                  if (picked.cancelled || !context.mounted) return;
                  await CreateCustomDashboardSheet.show(
                    context,
                    initialTemplateIds:
                        picked.templates.map((t) => t.id).toList(),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<GoalsBloc, GoalsState>(
          builder: (context, goalsState) {
            return BlocBuilder<TemplatesBloc, TemplatesState>(
              builder: (context, templatesState) {
                final logsState = context.watch<LogsBloc>().state;
                final logs = logsState.logs;
                final scheduledLogs = logsState.scheduledLogs;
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
                        padding: EdgeInsets.only(bottom: styles.spacingSmall * 0.5),
                        child: CategoryFilterBar(
                          keyPrefix: 'dashboards_cat_filter',
                          templates: templates,
                          selectedTemplateId: _selectedTemplateId,
                          onSelectCategory: (id) {
                            setState(() {
                              _selectedTemplateId = id;
                            });
                          },
                        ),
                      ),
                    _buildFilterBar(
                      context,
                      cs: cs,
                      theme: theme,
                      styles: styles,
                    ),
                    Expanded(
                      child: ValueListenableBuilder<
                          Map<String, List<GoalDashboardConfig>>>(
                        valueListenable:
                            GoalDashboardService.dashboardsNotifier,
                        builder: (context, _, _) {
                          return ValueListenableBuilder<
                              List<CustomDashboardConfig>>(
                            valueListenable:
                                CustomDashboardService.dashboardsNotifier,
                            builder: (context, customDashboards, _) {
                              return ValueListenableBuilder<
                                  List<HomeSectionConfig>>(
                                valueListenable:
                                    HomeLayoutService.layoutNotifier,
                                builder: (context, _, _) {
                                  final cards = <Widget>[];
                                  bool hasFocusedCard = false;
                                  VoidCallback? openFocusedSheet;

                                  if (_sourceFilter != 'goals') {
                                    for (final c in customDashboards) {
                                      if (_selectedTemplateId != null &&
                                          !c.matchesTemplate(
                                            _selectedTemplateId!,
                                          )) {
                                        continue;
                                      }
                                      final isPinned =
                                          HomeLayoutService.isCustomDashboardAdded(
                                        c.id,
                                      );
                                      if (_pinFilter == 'pinned' && !isPinned) {
                                        continue;
                                      }
                                      if (_pinFilter == 'unpinned' && isPinned) {
                                        continue;
                                      }
                                      if (_variantFilter != null &&
                                          _variantFilter !=
                                              'custom:${c.variant.name}') {
                                        continue;
                                      }
                                      final isFocused = widget.focusCustomId != null &&
                                          c.id == widget.focusCustomId;
                                      final card = CustomDashboardSwitcher(
                                        config: c,
                                        templateMap: templateMap,
                                        logs: logs,
                                        scheduledLogs: scheduledLogs,
                                        isPinned: isPinned,
                                        bootupAnimationsEnabled: false,
                                        onTogglePin: () async {
                                          if (isPinned) {
                                            await HomeLayoutService
                                                .removeCustomDashboardSection(
                                              c.id,
                                            );
                                          } else {
                                            await HomeLayoutService
                                                .addCustomDashboardSection(
                                              c.id,
                                              title: c.title,
                                            );
                                          }
                                        },
                                      );
                                      if (isFocused) {
                                        hasFocusedCard = true;
                                        openFocusedSheet = () {
                                          CustomDashboardDrillDownSheet.show(
                                            context,
                                            config: c,
                                            templateMap: templateMap,
                                          );
                                        };
                                        cards.add(
                                          KeyedSubtree(
                                            key: _focusedCardKey,
                                            child: card,
                                          ),
                                        );
                                      } else {
                                        cards.add(card);
                                      }
                                    }
                                  }

                                  if (_sourceFilter != 'custom') {
                                    for (final goal in filteredGoals) {
                                      final template =
                                          templateMap[goal.templateId];
                                      if (template == null) continue;
                                      final defaultCfg =
                                          GoalDashboardEligibility
                                              .defaultCurrentDashboard(goal);
                                      final isPinned =
                                          HomeLayoutService.isGoalAdded(
                                        goal.id,
                                      );
                                      if (_pinFilter == 'pinned' && !isPinned) {
                                        continue;
                                      }
                                      if (_pinFilter == 'unpinned' && isPinned) {
                                        continue;
                                      }
                                      if (_variantFilter != null &&
                                          _variantFilter !=
                                              'goal:${defaultCfg.variant.name}') {
                                        continue;
                                      }
                                      final isFocused = widget.focusGoalId != null &&
                                          goal.id == widget.focusGoalId;
                                      final effectiveDashCfg = (isFocused &&
                                              widget.focusDashboardId != null)
                                          ? (GoalDashboardService.findDashboard(
                                                goal,
                                                widget.focusDashboardId!,
                                              ) ??
                                              defaultCfg)
                                          : defaultCfg;
                                      final card = HomeGoalDashboardSwitcher(
                                        goal: goal,
                                        template: template,
                                        goalsState: goalsState,
                                        logs: logs,
                                        initialConfig: effectiveDashCfg,
                                        now: DateTime.now(),
                                        bootupEpoch: 0,
                                        bootupCoordinator: null,
                                        scrollController: null,
                                        bootupAnimationsEnabled: false,
                                        bootupDataReady: true,
                                        isPinned: isPinned,
                                        onTogglePin: () async {
                                          if (isPinned) {
                                            await HomeLayoutService
                                                .removeGoalSection(goal.id);
                                          } else {
                                            await HomeLayoutService
                                                .addGoalSection(
                                              goal.id,
                                              goalTitle: goal.title,
                                            );
                                          }
                                        },
                                      );
                                      if (isFocused) {
                                        hasFocusedCard = true;
                                        openFocusedSheet = () {
                                          GoalPeriodDrillDownSheet.showFromHome(
                                            context: context,
                                            goal: goal,
                                            template: template,
                                            logs: logs,
                                            allVersions:
                                                goalsState.getVersions(goal.id),
                                            activeVersion:
                                                goalsState.getActiveVersion(
                                              goal.id,
                                            ),
                                            dashboardConfig: effectiveDashCfg,
                                          );
                                        };
                                        cards.add(
                                          KeyedSubtree(
                                            key: _focusedCardKey,
                                            child: card,
                                          ),
                                        );
                                      } else {
                                        cards.add(card);
                                      }
                                    }
                                  }

                                  if (!_handledInitialFocus && hasFocusedCard) {
                                    _handledInitialFocus = true;
                                    WidgetsBinding.instance.addPostFrameCallback(
                                      (_) {
                                        if (!mounted) return;
                                        final ctx =
                                            _focusedCardKey.currentContext;
                                        if (ctx != null) {
                                          Scrollable.ensureVisible(
                                            ctx,
                                            duration: const Duration(
                                              milliseconds: 350,
                                            ),
                                            curve: Curves.easeOutCubic,
                                            alignment: 0.15,
                                          );
                                        }
                                        openFocusedSheet?.call();
                                      },
                                    );
                                  }

                                  return RefreshIndicator(
                                    onRefresh: _resetFiltersAndRefresh,
                                    child: cards.isEmpty
                                        ? LayoutBuilder(
                                            builder: (ctx, box) =>
                                                SingleChildScrollView(
                                              physics:
                                                  const AlwaysScrollableScrollPhysics(),
                                              child: ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  minHeight: box.maxHeight,
                                                ),
                                                child: Center(
                                                  child: Padding(
                                                    padding: EdgeInsets.all(
                                                      styles.spacingLarge,
                                                    ),
                                                    child: Text(
                                                      'No dashboards match the selected filters.',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: theme
                                                          .textTheme.bodyMedium
                                                          ?.copyWith(
                                                        color:
                                                            cs.onSurfaceVariant,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : SingleChildScrollView(
                                            physics:
                                                const AlwaysScrollableScrollPhysics(),
                                            padding: EdgeInsets.fromLTRB(
                                              styles.spacingMedium,
                                              styles.spacingSmall,
                                              styles.spacingMedium,
                                              styles.spacingLarge,
                                            ),
                                            child: Column(
                                              children: [
                                                for (int i = 0;
                                                    i < cards.length;
                                                    i++) ...[
                                                  if (i > 0)
                                                    SizedBox(
                                                      height:
                                                          styles.spacingMedium,
                                                    ),
                                                  cards[i],
                                                ],
                                              ],
                                            ),
                                          ),
                                  );
                                },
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

  Widget _buildFilterBar(
    BuildContext context, {
    required ColorScheme cs,
    required ThemeData theme,
    required AppStyles styles,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(
        horizontal: styles.spacingMedium,
        vertical: 4,
      ),
      child: Row(
        children: [
          for (final entry in const [
            (id: 'all', label: 'All'),
            (id: 'goals', label: 'Goals'),
            (id: 'custom', label: 'Custom'),
          ]) ...[
            ChoiceChip(
              label: Text(entry.label),
              selected: _sourceFilter == entry.id,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(() => _sourceFilter = entry.id),
            ),
            const SizedBox(width: 6),
          ],
          for (final entry in const [
            (id: 'pinned', label: 'Pinned'),
            (id: 'unpinned', label: 'Unpinned'),
          ]) ...[
            FilterChip(
              label: Text(entry.label),
              selected: _pinFilter == entry.id,
              visualDensity: VisualDensity.compact,
              onSelected: (sel) => setState(
                () => _pinFilter = sel ? entry.id : 'all',
              ),
            ),
            const SizedBox(width: 6),
          ],
          if (_sourceFilter != 'goals')
            PopupMenuButton<String?>(
              tooltip: 'Filter by custom dashboard type',
              initialValue: _variantFilter,
              onSelected: (val) => setState(() => _variantFilter = val),
              itemBuilder: (_) => [
                const PopupMenuItem<String?>(
                  value: null,
                  child: Text('All Types'),
                ),
                for (final v in CustomDashboardVariant.values)
                  PopupMenuItem<String?>(
                    value: 'custom:${v.name}',
                    child: Text(v.label),
                  ),
              ],
              child: Chip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  _variantFilter == null
                      ? 'Type: All'
                      : CustomDashboardVariant.fromString(
                          _variantFilter!.split(':').last,
                        ).label,
                ),
                avatar: const Icon(Icons.dashboard_outlined, size: 15),
              ),
            ),
        ],
      ),
    );
  }
}
