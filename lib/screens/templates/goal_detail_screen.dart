import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/goals/goals_event.dart';
import '../../blocs/goals/goals_state.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../models/app_preferences.dart';
import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_evaluator.dart';
import '../../utils/goal_period_calculator.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/app_notification.dart';
import '../logs/logs_screen.dart';
import 'create_goal_screen.dart';
import 'template_detail_screen.dart';

/// Arguments for navigating to [GoalDetailScreen].
class GoalDetailArgs {
  final Goal goal;
  final Template template;

  const GoalDetailArgs({
    required this.goal,
    required this.template,
  });
}

/// Detailed Goal View displaying category-like hero banner, description,
/// tag filter configuration, period boundary settings, configured metrics,
/// and segmented tabs for Status History and Target Versions.
class GoalDetailScreen extends StatefulWidget {
  final Goal initialGoal;
  final Template template;

  const GoalDetailScreen({
    super.key,
    required this.initialGoal,
    required this.template,
  });

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  int _selectedTabIndex = 0; // 0: Status History, 1: Target Versions

  String _formatNumber(double? val) {
    if (val == null) return '—';
    if (val == val.roundToDouble()) return val.toInt().toString();
    return val.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  String _formatDateTime(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} $hour:$minute $ampm';
  }

  Future<DateTime?> _pickDateTime(BuildContext context, DateTime current, {DateTime? firstDate, DateTime? lastDate}) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: firstDate ?? DateTime(2020),
      lastDate: lastDate ?? DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !context.mounted) return null;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (pickedTime == null) {
      return DateTime(pickedDate.year, pickedDate.month, pickedDate.day, current.hour, current.minute);
    }
    return DateTime(pickedDate.year, pickedDate.month, pickedDate.day, pickedTime.hour, pickedTime.minute);
  }

  String _formatTargetDisplay(GoalMetricTarget target, GoalCondition condition, String? unit) {
    if (condition == GoalCondition.between) {
      final minStr = target.minTarget != null ? _formatNumber(target.minTarget) : '?';
      final maxStr = target.maxTarget != null ? _formatNumber(target.maxTarget) : '?';
      return '$minStr – $maxStr';
    }
    final prefix = condition == GoalCondition.atMost ? '≤ ' : '≥ ';
    final valStr = target.targetValue != null ? _formatNumber(target.targetValue) : '?';
    return '$prefix$valStr';
  }

  // ==================== UPDATE GOAL TARGET MODAL ====================

  void _showUpdateTargetModal(
    BuildContext context,
    Goal goal,
    GoalVersion? activeVersion,
    List<GoalMetricDefinition> metrics,
    Color accent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMilestone = goal.goalType == 'milestone';

    final activeTargets = GoalMetricTarget.parseMap(
      activeVersion?.metricsTargetsJson,
      fallbackTarget: activeVersion?.targetValue,
      fallbackMin: activeVersion?.minTarget,
      fallbackMax: activeVersion?.maxTarget,
      fallbackStart: activeVersion?.startValue,
    );

    // Controllers keyed by metric.id
    final targetControllers = <String, TextEditingController>{};
    final minControllers = <String, TextEditingController>{};
    final maxControllers = <String, TextEditingController>{};
    final startControllers = <String, TextEditingController>{};

    for (final m in metrics) {
      final t = activeTargets[m.id] ?? activeTargets['default'] ?? const GoalMetricTarget();
      targetControllers[m.id] = TextEditingController(
        text: t.targetValue != null ? _formatNumber(t.targetValue) : '',
      );
      minControllers[m.id] = TextEditingController(
        text: t.minTarget != null ? _formatNumber(t.minTarget) : '',
      );
      maxControllers[m.id] = TextEditingController(
        text: t.maxTarget != null ? _formatNumber(t.maxTarget) : '',
      );
      startControllers[m.id] = TextEditingController(
        text: t.startValue != null ? _formatNumber(t.startValue) : '',
      );
    }

    DateTime effectiveDate = DateTime.now();
    DateTime milestoneTargetDate = activeVersion?.targetDate ?? DateTime.now().add(const Duration(days: 30));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              top: 20,
              left: 20,
              right: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Update Goal Target',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Applies from the selected effective date forward. Past history remains evaluated against historical targets.',
                    style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),

                  // Effective Date Picker
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Effective From'),
                    subtitle: Text(_formatDateTime(effectiveDate)),
                    trailing: OutlinedButton(
                      child: const Text('Change Date & Time'),
                      onPressed: () async {
                        final picked = await _pickDateTime(
                          ctx,
                          effectiveDate,
                        );
                        if (picked != null) {
                          setModalState(() => effectiveDate = picked);
                        }
                      },
                    ),
                  ),

                  if (isMilestone) ...[
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Target Deadline'),
                      subtitle: Text(_formatDateTime(milestoneTargetDate)),
                      trailing: OutlinedButton(
                        child: const Text('Change Deadline'),
                        onPressed: () async {
                          final picked = await _pickDateTime(
                            ctx,
                            milestoneTargetDate,
                            firstDate: effectiveDate,
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setModalState(() => milestoneTargetDate = picked);
                          }
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  Text(
                    'Metric Targets',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  for (int i = 0; i < metrics.length; i++) ...[
                    _buildMetricTargetInputBlock(
                      ctx,
                      metrics[i],
                      i,
                      isMilestone,
                      targetControllers[metrics[i].id]!,
                      minControllers[metrics[i].id]!,
                      maxControllers[metrics[i].id]!,
                      startControllers[metrics[i].id]!,
                      accent,
                    ),
                    if (i < metrics.length - 1) const SizedBox(height: 12),
                  ],

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        final newTargetsMap = <String, GoalMetricTarget>{};
                        double? primaryTarget;
                        double? primaryMin;
                        double? primaryMax;
                        double? primaryStart;

                        for (int i = 0; i < metrics.length; i++) {
                          final m = metrics[i];
                          final tVal = double.tryParse(targetControllers[m.id]?.text.trim() ?? '');
                          final minVal = double.tryParse(minControllers[m.id]?.text.trim() ?? '');
                          final maxVal = double.tryParse(maxControllers[m.id]?.text.trim() ?? '');
                          final startVal = isMilestone
                              ? double.tryParse(startControllers[m.id]?.text.trim() ?? '')
                              : null;

                          final tObj = GoalMetricTarget(
                            targetValue: m.targetCondition == GoalCondition.between ? null : tVal,
                            minTarget: m.targetCondition == GoalCondition.between ? minVal : null,
                            maxTarget: m.targetCondition == GoalCondition.between ? maxVal : null,
                            startValue: startVal,
                          );

                          newTargetsMap[m.id] = tObj;

                          if (i == 0) {
                            primaryTarget = tObj.targetValue;
                            primaryMin = tObj.minTarget;
                            primaryMax = tObj.maxTarget;
                            primaryStart = tObj.startValue;
                          }
                        }

                        // Check if any target value actually changed compared to active version
                        bool isUnchanged = true;
                        for (final m in metrics) {
                          final oldT = activeTargets[m.id] ?? activeTargets['default'] ?? const GoalMetricTarget();
                          final newT = newTargetsMap[m.id];
                          if (newT == null) continue;

                          if (m.targetCondition == GoalCondition.between) {
                            if (oldT.minTarget != newT.minTarget || oldT.maxTarget != newT.maxTarget) {
                              isUnchanged = false;
                              break;
                            }
                          } else {
                            if (oldT.targetValue != newT.targetValue) {
                              isUnchanged = false;
                              break;
                            }
                          }
                          if (isMilestone && oldT.startValue != newT.startValue) {
                            isUnchanged = false;
                            break;
                          }
                        }

                        if (isMilestone && activeVersion?.targetDate != null) {
                          if (!milestoneTargetDate.isAtSameMomentAs(activeVersion!.targetDate!)) {
                            isUnchanged = false;
                          }
                        }

                        if (isUnchanged) {
                          AppNotification.showError(
                            context,
                            'No changes made. Target values must be modified to create a new version.',
                          );
                          return;
                        }

                        context.read<GoalsBloc>().add(
                              UpdateGoalTargetRequested(
                                goalId: goal.id,
                                effectiveFrom: effectiveDate,
                                targetValue: primaryTarget,
                                minTarget: primaryMin,
                                maxTarget: primaryMax,
                                startValue: primaryStart,
                                targetDate: isMilestone ? milestoneTargetDate : null,
                                metricsTargetsJson: jsonEncode(newTargetsMap),
                              ),
                            );

                        Navigator.pop(ctx);
                        AppNotification.show(context, 'Goal target updated successfully.');
                      },
                      child: const Text('Update Target', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ==================== IN-PLACE EDIT MODAL ====================

  void _showInPlaceEditModal(
    BuildContext context,
    GoalVersion version,
    Goal goal,
    List<GoalMetricDefinition> metrics,
    Color accent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMilestone = goal.goalType == 'milestone';

    final versionTargets = GoalMetricTarget.parseMap(
      version.metricsTargetsJson,
      fallbackTarget: version.targetValue,
      fallbackMin: version.minTarget,
      fallbackMax: version.maxTarget,
      fallbackStart: version.startValue,
    );

    final targetControllers = <String, TextEditingController>{};
    final minControllers = <String, TextEditingController>{};
    final maxControllers = <String, TextEditingController>{};
    final startControllers = <String, TextEditingController>{};

    for (final m in metrics) {
      final t = versionTargets[m.id] ?? versionTargets['default'] ?? const GoalMetricTarget();
      targetControllers[m.id] = TextEditingController(
        text: t.targetValue != null ? _formatNumber(t.targetValue) : '',
      );
      minControllers[m.id] = TextEditingController(
        text: t.minTarget != null ? _formatNumber(t.minTarget) : '',
      );
      maxControllers[m.id] = TextEditingController(
        text: t.maxTarget != null ? _formatNumber(t.maxTarget) : '',
      );
      startControllers[m.id] = TextEditingController(
        text: t.startValue != null ? _formatNumber(t.startValue) : '',
      );
    }

    DateTime effectiveFromDate = version.effectiveFrom;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Text('Edit Version (Fix Typo)'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Directly modifies targets or start date for this period without creating a new version.',
                    style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Effective From'),
                    subtitle: Text(_formatDateTime(effectiveFromDate)),
                    trailing: OutlinedButton(
                      child: const Text('Change Date & Time'),
                      onPressed: () async {
                        final picked = await _pickDateTime(ctx, effectiveFromDate);
                        if (picked != null) {
                          setDialogState(() => effectiveFromDate = picked);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (int i = 0; i < metrics.length; i++) ...[
                    _buildMetricTargetInputBlock(
                      ctx,
                      metrics[i],
                      i,
                      isMilestone,
                      targetControllers[metrics[i].id]!,
                      minControllers[metrics[i].id]!,
                      maxControllers[metrics[i].id]!,
                      startControllers[metrics[i].id]!,
                      accent,
                    ),
                    if (i < metrics.length - 1) const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: colorScheme.onPrimary),
                onPressed: () {
                  final newTargetsMap = <String, GoalMetricTarget>{};
                  double? primaryTarget;
                  double? primaryMin;
                  double? primaryMax;
                  double? primaryStart;

                  for (int i = 0; i < metrics.length; i++) {
                    final m = metrics[i];
                    final tVal = double.tryParse(targetControllers[m.id]?.text.trim() ?? '');
                    final minVal = double.tryParse(minControllers[m.id]?.text.trim() ?? '');
                    final maxVal = double.tryParse(maxControllers[m.id]?.text.trim() ?? '');
                    final startVal = isMilestone
                        ? double.tryParse(startControllers[m.id]?.text.trim() ?? '')
                        : null;

                    final tObj = GoalMetricTarget(
                      targetValue: m.targetCondition == GoalCondition.between ? null : tVal,
                      minTarget: m.targetCondition == GoalCondition.between ? minVal : null,
                      maxTarget: m.targetCondition == GoalCondition.between ? maxVal : null,
                      startValue: startVal,
                    );

                    newTargetsMap[m.id] = tObj;

                    if (i == 0) {
                      primaryTarget = tObj.targetValue;
                      primaryMin = tObj.minTarget;
                      primaryMax = tObj.maxTarget;
                      primaryStart = tObj.startValue;
                    }
                  }

                  context.read<GoalsBloc>().add(
                        EditGoalVersionRequested(
                          versionId: version.id,
                          goalId: goal.id,
                          targetValue: primaryTarget,
                          minTarget: primaryMin,
                          maxTarget: primaryMax,
                          startValue: primaryStart,
                          effectiveFrom: effectiveFromDate,
                          metricsTargetsJson: jsonEncode(newTargetsMap),
                        ),
                      );

                  Navigator.pop(ctx);
                  AppNotification.show(context, 'Version updated.');
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMetricTargetInputBlock(
    BuildContext context,
    GoalMetricDefinition metric,
    int index,
    bool isMilestone,
    TextEditingController targetCtrl,
    TextEditingController minCtrl,
    TextEditingController maxCtrl,
    TextEditingController startCtrl,
    Color accent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final condition = metric.targetCondition;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${index + 1} ${metric.name}',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  condition.symbol,
                  style: theme.textTheme.labelSmall?.copyWith(color: accent, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (condition == GoalCondition.between) ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: minCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Min Target',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: maxCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Max Target',
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            TextField(
              controller: targetCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Target Value',
              ),
            ),
          ],
          if (isMilestone) ...[
            const SizedBox(height: 8),
            TextField(
              controller: startCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Milestone Baseline Start',
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==================== PERIOD DRILL DOWN SHEET ====================

  void _viewLogsForPeriod(BuildContext context, GoalPeriodEvaluation eval, Goal goal) {
    Set<String>? tags;
    if (goal.tagFilterMode == 'include' && goal.tagFiltersJson != null && goal.tagFiltersJson!.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(goal.tagFiltersJson!);
        if (decoded is List) {
          tags = decoded.map((e) => e.toString().trim()).toSet();
        }
      } catch (_) {}
    } else if (goal.tagFilterMode == 'exclude' && goal.tagFiltersJson != null && goal.tagFiltersJson!.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(goal.tagFiltersJson!);
        if (decoded is List) {
          final excluded = decoded.map((e) => e.toString().trim().toLowerCase()).toSet();
          TagsBloc? tagsBloc;
          try {
            tagsBloc = context.read<TagsBloc>();
          } catch (_) {}
          final allCategoryTags = tagsBloc?.state.tagsForTemplate(widget.template.id).map((t) => t.name).toList() ?? const <String>[];
          tags = allCategoryTags.where((t) => !excluded.contains(t.toLowerCase())).toSet();
        }
      } catch (_) {}
    }
    LogsScreen.applyExternalFilter(
      dateRange: DateTimeRange(start: eval.period.start, end: eval.period.end),
      categoryId: widget.template.id,
      selectedTags: tags,
    );
    if (GoRouter.maybeOf(context) != null) {
      context.push('/logs', extra: {
        'templateId': widget.template.id,
      });
    } else {
      final logsBloc = context.read<LogsBloc>();
      final templatesBloc = context.read<TemplatesBloc>();
      TagsBloc? tagsBloc;
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}

      Navigator.of(context).push(
        SlidePageRoute(
          child: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: LogsScreen(
              initialTemplateId: widget.template.id,
            ),
          ),
        ),
      );
    }
  }

  void _showPeriodDrillDownSheet(
    BuildContext context,
    int initialIndex,
    List<GoalPeriodEvaluation> allEvals,
    Goal goal,
    Color accent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        int currentIndex = initialIndex;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final eval = allEvals[currentIndex.clamp(0, allEvals.length - 1)];
            final isMet = eval.status == PeriodEvaluationStatus.met;
            final isInProgress = eval.status == PeriodEvaluationStatus.inProgress;
            Color statusColor;
            if (isMet) {
              statusColor = colorScheme.primary;
            } else if (isInProgress) {
              statusColor = accent;
            } else if (eval.status == PeriodEvaluationStatus.paused) {
              statusColor = colorScheme.onSurfaceVariant;
            } else {
              statusColor = colorScheme.error;
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.4,
              maxChildSize: 0.92,
              expand: false,
              builder: (ctx, scrollController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: ListView(
                    controller: scrollController,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Navigation Row with < and >
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left_rounded),
                            tooltip: 'Previous Period',
                            onPressed: currentIndex < allEvals.length - 1
                                ? () => setSheetState(() => currentIndex++)
                                : null,
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        eval.period.label,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                                      ),
                                      child: Text(
                                        eval.status.label,
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_formatDate(eval.period.start)} – ${_formatDate(eval.period.end)}',
                                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right_rounded),
                            tooltip: 'Next Period',
                            onPressed: currentIndex > 0
                                ? () => setSheetState(() => currentIndex--)
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Metrics Breakdown Cards (Compact with #index badges like Category View)
                      if (eval.metricEvaluations.isNotEmpty) ...[
                        for (int i = 0; i < eval.metricEvaluations.length; i++)
                          _buildDrillDownMetricCard(
                            theme,
                            colorScheme,
                            styles,
                            eval.metricEvaluations[i],
                            i,
                            accent,
                          ),
                      ],

                      if (eval.excludedChildLogCount > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${eval.excludedChildLogCount} sub-logs excluded from aggregation to prevent double-counting.',
                                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Contributing Logs (${eval.contributingLogs.length})',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          TextButton.icon(
                            onPressed: () {
                          Navigator.of(ctx).pop();
                          _viewLogsForPeriod(context, eval, goal);
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 14),
                        label: const Text('Show All Logs'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (eval.contributingLogs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'No contributing logs in this window.',
                          style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    )
                  else
                    ...eval.contributingLogs.map((log) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: LogCard.fromLog(
                          log: log,
                          template: widget.template,
                          onTap: () {
                            EditLogBottomSheet.show(
                              context,
                              log: log,
                              template: widget.template,
                            );
                          },
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        );
      },
    );
  },
);
  }

  Widget _buildDrillDownMetricCard(
    ThemeData theme,
    ColorScheme colorScheme,
    AppStyles? styles,
    GoalMetricEvaluation mEval,
    int index,
    Color accent,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Center(
              child: Text(
                '#${index + 1}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        mEval.metric.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        mEval.status.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Formula: ${mEval.metric.formula}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Value: ${_formatNumber(mEval.evaluatedValue)} / ${_formatTargetDisplay(mEval.target, mEval.metric.targetCondition, null)}',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (mEval.breakdown.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 2,
                    children: mEval.breakdown.entries.map((entry) {
                      return Chip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(
                          '${entry.key}: ${_formatNumber(entry.value)}',
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteGoal(BuildContext context, Goal goal) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Goal?'),
        content: Text('Are you sure you want to delete "${goal.title}" and all of its target history? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<GoalsBloc>().add(DeleteGoalRequested(goal.id));
              AppNotification.show(context, 'Goal deleted.');
              Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // ==================== MAIN BUILD METHOD ====================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = widget.template.colorSeed != null
        ? Color(widget.template.colorSeed!)
        : colorScheme.primary;

    return BlocBuilder<GoalsBloc, GoalsState>(
      builder: (context, goalsState) {
        final goal = goalsState.goals.firstWhere(
          (g) => g.id == widget.initialGoal.id,
          orElse: () => widget.initialGoal,
        );

        final activeVersion = goalsState.getActiveVersion(goal.id);
        final allVersions = goalsState.getVersions(goal.id);

        final isRecurring = goal.goalType == 'recurring';
        final isPaused = goal.status == 'paused';

        final metrics = GoalMetricDefinition.parseList(
          goal.metricsJson,
          fallbackTitle: goal.title,
          fallbackFormula: goal.formula,
          fallbackUnit: goal.unitLabel,
          fallbackCondition: goal.targetCondition,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(
              goal.title,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (val) {
                  if (val == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateGoalScreen(
                          template: widget.template,
                          existingGoal: goal,
                          activeVersion: activeVersion,
                        ),
                      ),
                    );
                  } else if (val == 'pause') {
                    context.read<GoalsBloc>().add(ToggleGoalPauseRequested(goal.id));
                    AppNotification.show(context, isPaused ? 'Goal resumed.' : 'Goal paused.');
                  } else if (val == 'archive') {
                    context.read<GoalsBloc>().add(ArchiveGoalRequested(goal.id));
                    AppNotification.show(context, 'Goal archived.');
                  } else if (val == 'delete') {
                    _confirmDeleteGoal(context, goal);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 20),
                        SizedBox(width: 8),
                        Text('Edit Metadata'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'pause',
                    child: Row(
                      children: [
                        Icon(isPaused ? Icons.play_arrow_outlined : Icons.pause_outlined, size: 20),
                        SizedBox(width: 8),
                        Text(isPaused ? 'Resume Goal' : 'Pause Goal'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'archive',
                    child: Row(
                      children: [
                        Icon(Icons.archive_outlined, size: 20),
                        SizedBox(width: 8),
                        Text('Archive Goal'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 20, color: colorScheme.error),
                        SizedBox(width: 8),
                        Text('Delete Goal', style: TextStyle(color: colorScheme.error)),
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
                // 1. Hero Goal Banner
                _buildHeroBanner(context, goal, accent, isPaused),
                const SizedBox(height: 14),

                // 2. Tag Settings Card
                _buildTagsSettingsCard(context, goal, accent),
                const SizedBox(height: 14),

                // 3. Goal Type Settings Card
                _buildGoalTypeSettingsCard(context, goal, activeVersion, accent),
                const SizedBox(height: 14),

                // 4. Configured Metrics Card
                _buildMetricsCard(context, goal, metrics, activeVersion, accent),
                const SizedBox(height: 18),

                // 5. Segmented Tabs: Status History | Target Versions
                _buildSegmentedTabBar(context, accent),
                const SizedBox(height: 14),

                // 6. Active Tab Content
                if (_selectedTabIndex == 0)
                  _buildStatusHistoryContent(context, goal, activeVersion, allVersions, accent, isRecurring)
                else
                  _buildTargetVersionsContent(context, goal, activeVersion, allVersions, metrics, accent),

                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==================== 1. HERO GOAL BANNER ====================

  Widget _buildHeroBanner(
    BuildContext context,
    Goal goal,
    Color accentColor,
    bool isPaused,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final isMilestone = goal.goalType == 'milestone';

    final hasDescription = goal.notes != null && goal.notes!.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                ),
                child: Center(
                  child: Icon(
                    isMilestone ? Icons.track_changes_outlined : Icons.flag_outlined,
                    color: accentColor,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            goal.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isPaused
                                ? colorScheme.outlineVariant.withValues(alpha: 0.4)
                                : colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isPaused ? 'Paused' : 'Active',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isPaused
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              SlidePageRoute(
                                child: TemplateDetailScreen(template: widget.template),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${widget.template.icon ?? '📁'} ${widget.template.name}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('•', style: TextStyle(color: colorScheme.outlineVariant)),
                        const SizedBox(width: 8),
                        Text(
                          isMilestone ? 'Milestone' : (goal.frequency != null ? '${goal.frequency![0].toUpperCase()}${goal.frequency!.substring(1)}' : 'Recurring'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasDescription) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.notes_rounded,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      goal.notes!.trim(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                      maxLines: null,
                      overflow: TextOverflow.visible,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==================== 2. TAG SETTINGS CARD ====================

  Widget _buildTagsSettingsCard(
    BuildContext context,
    Goal goal,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final tagFilterMode = TagFilterMode.fromString(goal.tagFilterMode);
    final tags = goal.tagFiltersJson != null && goal.tagFiltersJson!.isNotEmpty
        ? (jsonDecode(goal.tagFiltersJson!) as List).cast<String>()
        : <String>[];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.label_outlined, size: 18, color: accentColor),
                const SizedBox(width: 8),
                Text(
                  'Tag Filters',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tagFilterMode.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (tagFilterMode == TagFilterMode.none)
              Text(
                'Evaluates against all logs in this category without tag restrictions.',
                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              )
            else if (tagFilterMode == TagFilterMode.include) ...[
              Text(
                'Only logs with at least one of these tags are included:',
                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: tags.map((tag) {
                  return Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(tag, style: const TextStyle(fontSize: 12)),
                  );
                }).toList(),
              ),
            ] else ...[
              Text(
                'Logs with any of these tags are excluded:',
                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: tags.map((tag) {
                  return Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(tag, style: const TextStyle(fontSize: 12)),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Anti-Double-Counting: Child logs of the same category are automatically excluded.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== 3. GOAL TYPE SETTINGS CARD ====================

  Widget _buildGoalTypeSettingsCard(
    BuildContext context,
    Goal goal,
    GoalVersion? activeVersion,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isRecurring = goal.goalType == 'recurring';
    final targetDate = activeVersion?.targetDate;
    final hasEffectiveFrom = activeVersion != null;

    PreferencesState prefState = const PreferencesState();
    try {
      prefState = context.watch<PreferencesBloc>().state;
    } catch (_) {}
    final defaultSod = prefState.isLoaded ? prefState.startOfDayTime : const TimeOfDay(hour: 0, minute: 0);
    final defaultFdow = prefState.isLoaded
        ? (prefState.firstDayOfWeek == FirstDayOfWeek.sunday ? DateTime.sunday : DateTime.monday)
        : DateTime.monday;
    final defaultSom = prefState.isLoaded ? prefState.startOfMonthDay : 1;
    final defaultSoy = prefState.isLoaded ? prefState.startOfYearMonth : 1;

    final resolvedSodStr = goal.customStartOfDay != null
        ? '${goal.customStartOfDay!.padLeft(2, '0')}:00'
        : '${defaultSod.hour.toString().padLeft(2, '0')}:${defaultSod.minute.toString().padLeft(2, '0')}';
    final resolvedFdowStr = goal.customStartOfWeek != null
        ? _weekdayName(goal.customStartOfWeek!)
        : _weekdayName(defaultFdow);
    final resolvedSomStr = goal.customStartOfMonth != null
        ? 'Day ${goal.customStartOfMonth}'
        : 'Day $defaultSom';
    final resolvedSoyStr = goal.customStartOfYear != null
        ? _monthName(goal.customStartOfYear!)
        : _monthName(defaultSoy);

    return Column(
      children: [
        // Dates Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 18, color: accentColor),
                    const SizedBox(width: 8),
                    Text(
                      'Dates & Timeline',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildBoundaryChip(
                      context,
                      label: 'Created',
                      value: _formatDate(goal.createdAt),
                      isCustom: false,
                    ),
                    if (hasEffectiveFrom)
                      _buildBoundaryChip(
                        context,
                        label: 'Effective From',
                        value: _formatDateTime(activeVersion.effectiveFrom),
                        isCustom: true,
                      ),
                    if (!isRecurring && activeVersion?.targetDate != null)
                      _buildBoundaryChip(
                        context,
                        label: 'Deadline',
                        value: _formatDate(activeVersion!.targetDate!),
                        isCustom: true,
                      ),
                  ],
                ),
                if (!isRecurring && targetDate != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    targetDate.isBefore(DateTime.now())
                        ? 'Past Deadline'
                        : '${targetDate.difference(DateTime.now()).inDays} days remaining',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: targetDate.isBefore(DateTime.now())
                          ? colorScheme.error
                          : accentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Boundaries / Goal Type Card
        if (isRecurring)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.repeat, size: 18, color: accentColor),
                      const SizedBox(width: 8),
                      Text(
                        'Recurring Schedule & Boundaries',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildBoundaryChip(
                        context,
                        label: 'Start of Day',
                        value: resolvedSodStr,
                        isCustom: goal.customStartOfDay != null,
                      ),
                      if (goal.frequency == 'weekly')
                        _buildBoundaryChip(
                          context,
                          label: 'Start of Week',
                          value: resolvedFdowStr,
                          isCustom: goal.customStartOfWeek != null,
                        ),
                      if (goal.frequency == 'monthly' || goal.frequency == 'yearly')
                        _buildBoundaryChip(
                          context,
                          label: 'Start of Month',
                          value: resolvedSomStr,
                          isCustom: goal.customStartOfMonth != null,
                        ),
                      if (goal.frequency == 'yearly')
                        _buildBoundaryChip(
                          context,
                          label: 'Start of Year',
                          value: resolvedSoyStr,
                          isCustom: goal.customStartOfYear != null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBoundaryChip(
    BuildContext context, {
    required String label,
    required String value,
    required bool isCustom,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCustom
              ? colorScheme.primary.withValues(alpha: 0.5)
              : colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: isCustom ? colorScheme.primary : colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  String _weekdayName(int day) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    if (day >= 1 && day <= 7) return days[day - 1];
    return 'Day $day';
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    if (month >= 1 && month <= 12) return months[month - 1];
    return 'Month $month';
  }

  // ==================== 4. CONFIGURED METRICS CARD ====================

  Widget _buildMetricsCard(
    BuildContext context,
    Goal goal,
    List<GoalMetricDefinition> metrics,
    GoalVersion? activeVersion,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final isMilestone = goal.goalType == 'milestone';

    final activeTargets = GoalMetricTarget.parseMap(
      activeVersion?.metricsTargetsJson,
      fallbackTarget: activeVersion?.targetValue,
      fallbackMin: activeVersion?.minTarget,
      fallbackMax: activeVersion?.maxTarget,
      fallbackStart: activeVersion?.startValue,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.query_stats_outlined, size: 18, color: accentColor),
                const SizedBox(width: 8),
                Text(
                  'Configured Metrics',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${metrics.length}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < metrics.length; i++) ...[
              _buildMetricCardItem(
                context,
                metrics[i],
                i,
                activeTargets[metrics[i].id] ?? activeTargets['default'] ?? const GoalMetricTarget(),
                isMilestone,
                accentColor,
              ),
              if (i < metrics.length - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCardItem(
    BuildContext context,
    GoalMetricDefinition metric,
    int index,
    GoalMetricTarget target,
    bool isMilestone,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '#${index + 1}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        metric.name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        metric.targetCondition.symbol,
                        style: TextStyle(
                          color: accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        metric.formula,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (metric.displayFormat != null && metric.displayFormat!.trim().isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          metric.displayFormat!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Text(
                      'Target: ${_formatTargetDisplay(target, metric.targetCondition, null)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                        fontSize: 11,
                      ),
                    ),
                    if (isMilestone && target.startValue != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '(Base: ${_formatNumber(target.startValue)})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 5. SEGMENTED TAB BAR ====================

  Widget _buildSegmentedTabBar(BuildContext context, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => setState(() => _selectedTabIndex = 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _selectedTabIndex == 0 ? colorScheme.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: _selectedTabIndex == 0
                      ? [
                          BoxShadow(
                            color: colorScheme.shadow.withValues(alpha: 0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'Status History',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: _selectedTabIndex == 0 ? FontWeight.bold : FontWeight.w500,
                    color: _selectedTabIndex == 0 ? accentColor : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => setState(() => _selectedTabIndex = 1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _selectedTabIndex == 1 ? colorScheme.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: _selectedTabIndex == 1
                      ? [
                          BoxShadow(
                            color: colorScheme.shadow.withValues(alpha: 0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'Target Versions',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: _selectedTabIndex == 1 ? FontWeight.bold : FontWeight.w500,
                    color: _selectedTabIndex == 1 ? accentColor : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 6A. STATUS HISTORY CONTENT ====================

  Widget _buildStatusHistoryContent(
    BuildContext context,
    Goal goal,
    GoalVersion? activeVersion,
    List<GoalVersion> allVersions,
    Color accent,
    bool isRecurring,
  ) {
    if (!isRecurring) {
      return _buildMilestoneStatusContent(context, goal, activeVersion, accent);
    }

    final logs = context.watch<LogsBloc>().state.logs;
    final freq = GoalFrequency.fromString(goal.frequency) ?? GoalFrequency.daily;

    final sod = GoalPeriodCalculator.resolveStartOfDay(goalCustomStartOfDay: goal.customStartOfDay);
    final fdow = GoalPeriodCalculator.resolveFirstDayOfWeek(goalCustomStartOfWeek: goal.customStartOfWeek);
    final som = GoalPeriodCalculator.resolveStartOfMonthDay(goalCustomStartOfMonth: goal.customStartOfMonth);
    final soy = GoalPeriodCalculator.resolveStartOfYearMonth(goalCustomStartOfYear: goal.customStartOfYear);

    DateTime earliestStart = goal.createdAt;
    for (final v in allVersions) {
      if (v.effectiveFrom.isBefore(earliestStart)) {
        earliestStart = v.effectiveFrom;
      }
    }

    final windows = GoalPeriodCalculator.computePeriodWindows(
      frequency: freq,
      startDate: earliestStart,
      endDate: DateTime.now(),
      startOfDay: sod,
      firstDayOfWeek: fdow,
      startOfMonthDay: som,
      startOfYearMonth: soy,
      maxPeriods: 1000,
    );

    if (windows.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('No evaluation periods recorded yet.')),
      );
    }

    final allEvals = <GoalPeriodEvaluation>[];
    for (final win in windows) {
      final matchingVersion = allVersions.firstWhere(
        (v) => !v.effectiveFrom.isAfter(win.end) && (v.effectiveTo == null || !v.effectiveTo!.isBefore(win.start)),
        orElse: () => activeVersion ?? (allVersions.isNotEmpty ? allVersions.first : GoalVersion(
          id: 'fallback',
          goalId: goal.id,
          effectiveFrom: goal.createdAt,
          createdAt: goal.createdAt,
          updatedAt: goal.createdAt,
        )),
      );

      final filterResult = GoalEvaluator.filterLogsForGoal(
        allLogs: logs,
        goal: goal,
        windowStart: win.start,
        windowEnd: win.end,
      );

      final eval = GoalEvaluator.evaluatePeriod(
        goal: goal,
        period: win,
        logsInWindow: filterResult.filteredLogs,
        activeVersion: matchingVersion,
        excludedChildLogCount: filterResult.excludedChildLogCount,
        fieldLabels: GoalEvaluator.extractFieldLabels(widget.template),
      );
      allEvals.add(eval);
    }

    return Column(
      children: [
        for (int i = 0; i < allEvals.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: _buildPeriodHistoryCard(context, allEvals[i], i, allEvals, goal, accent),
          ),
      ],
    );
  }

  Widget _buildPeriodHistoryCard(
    BuildContext context,
    GoalPeriodEvaluation eval,
    int index,
    List<GoalPeriodEvaluation> allEvals,
    Goal goal,
    Color accent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final isMet = eval.status == PeriodEvaluationStatus.met;
    final isInProgress = eval.status == PeriodEvaluationStatus.inProgress;

    Color statusColor;
    if (isMet) {
      statusColor = colorScheme.primary;
    } else if (isInProgress) {
      statusColor = accent;
    } else if (eval.status == PeriodEvaluationStatus.paused) {
      statusColor = colorScheme.onSurfaceVariant;
    } else {
      statusColor = colorScheme.error;
    }

    return InkWell(
      onTap: () => _showPeriodDrillDownSheet(context, index, allEvals, goal, accent),
      borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 14.0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 14.0),
          border: Border.all(
            color: eval.period.isCurrent ? accent.withValues(alpha: 0.5) : colorScheme.outlineVariant.withValues(alpha: 0.3),
            width: eval.period.isCurrent ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  eval.period.label,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    eval.status.label,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Render each metric in this period
            if (eval.metricEvaluations.isEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('No evaluation data', style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
                  Text('${(eval.progress * 100).toInt()}%', style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
                ],
              ),
            ] else ...[
              for (int i = 0; i < eval.metricEvaluations.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _buildMetricPeriodRow(context, eval.metricEvaluations[i], statusColor, index: i),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricPeriodRow(
    BuildContext context,
    GoalMetricEvaluation mEval,
    Color statusColor, {
    int? index,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final metric = mEval.metric;
    final target = mEval.target;

    final valStr = mEval.evaluatedValue != null ? _formatNumber(mEval.evaluatedValue) : '0';
    final targetStr = _formatTargetDisplay(target, metric.targetCondition, null);
    final progressClamp = mEval.progress.clamp(0.0, 1.0);
    final percentStr = '${(mEval.progress * 100).toInt()}%';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (index != null) ...[
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '#${index + 1}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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
                  Text(
                    '$valStr / $targetStr',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    percentStr,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progressClamp,
                  minHeight: 4,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMilestoneStatusContent(
    BuildContext context,
    Goal goal,
    GoalVersion? activeVersion,
    Color accent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final logs = context.watch<LogsBloc>().state.logs;

    if (activeVersion == null) {
      return const Center(child: Text('No active milestone target found.'));
    }

    final eval = GoalEvaluator.evaluateMilestone(
      goal: goal,
      activeVersion: activeVersion,
      logs: logs,
      fieldLabels: GoalEvaluator.extractFieldLabels(widget.template),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Milestone Progress',
                style: theme.textTheme.labelMedium?.copyWith(color: accent, fontWeight: FontWeight.bold),
              ),
              Text(
                eval.isCompleted
                    ? 'COMPLETED 🎉'
                    : (eval.isPastDeadline ? 'DEADLINE PASSED' : '${eval.daysRemaining} days left'),
                style: TextStyle(
                  color: eval.isCompleted ? colorScheme.primary : (eval.isPastDeadline ? colorScheme.error : accent),
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < eval.metricEvaluations.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildMetricPeriodRow(
                context,
                eval.metricEvaluations[i],
                eval.isCompleted ? colorScheme.primary : accent,
                index: i,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==================== 6B. TARGET VERSIONS CONTENT ====================

  Widget _buildTargetVersionsContent(
    BuildContext context,
    Goal goal,
    GoalVersion? activeVersion,
    List<GoalVersion> allVersions,
    List<GoalMetricDefinition> metrics,
    Color accent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Primary Action: Update Target
        SizedBox(
          width: double.infinity,
          height: 42,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: colorScheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Update Target', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => _showUpdateTargetModal(context, goal, activeVersion, metrics, accent),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Target Timeline',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (allVersions.isEmpty)
          const Text('No target versions recorded.')
        else
          ...allVersions.map((v) {
            final isActive = v.effectiveTo == null;
            final dateRange = isActive
                ? '${_formatDateTime(v.effectiveFrom)} – Present'
                : '${_formatDateTime(v.effectiveFrom)} – ${_formatDateTime(v.effectiveTo!)}';

            final vTargets = GoalMetricTarget.parseMap(
              v.metricsTargetsJson,
              fallbackTarget: v.targetValue,
              fallbackMin: v.minTarget,
              fallbackMax: v.maxTarget,
              fallbackStart: v.startValue,
            );

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 14.0),
                border: Border.all(
                  color: isActive ? accent.withValues(alpha: 0.6) : colorScheme.outlineVariant.withValues(alpha: 0.3),
                  width: isActive ? 1.5 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              dateRange,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            if (isActive) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'ACTIVE',
                                  style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (final m in metrics) ...[
                          Row(
                            children: [
                              Text(
                                '${m.name}: ',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                _formatTargetDisplay(
                                  vTargets[m.id] ?? vTargets['default'] ?? const GoalMetricTarget(),
                                  m.targetCondition,
                                  null,
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                        ],
                      ],
                    ),
                  ),
                  if (isActive)
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      tooltip: 'Fix Typo (In-Place)',
                      onPressed: () => _showInPlaceEditModal(context, v, goal, metrics, accent),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
