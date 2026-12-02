import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/preferences/preferences_bloc.dart';
import '../../database/database.dart';
import '../../models/app_preferences.dart';
import '../../models/goal_models.dart';
import '../../services/overview_config_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/goal_period_calculator.dart';
import '../../utils/heatmap_calculator.dart';
import '../../models/overview_period.dart';
import '../../widgets/bootup_animations.dart';
import '../../widgets/streak_fire_widget.dart';

export '../../models/overview_period.dart';

/// Standalone Overview card displaying:
/// - Dropdown selector for Daily, Weekly, Monthly, Yearly (Daily default).
/// - Finished / normal logs count for the chosen period.
/// - Streak count.
/// - Category numeric aggregations respecting category aggregation settings (sum, avg, last, min, max, count).
/// - Non-overflowing scale-down formatting for numbers.
/// - Editable configuration to select default frequency and customize category numeric metrics.
/// - Quick Log & Import side-by-side action buttons.
class HomeOverviewCard extends StatefulWidget {
  final List<Log> logs;
  final List<Template> templates;
  final Map<String, Template> templateMap;
  final String? selectedTemplateId;
  final FirstDayOfWeek firstDayOfWeek;
  final DateTime? todayOverride;
  final bool isEditMode;
  final double animationProgress;
  final bool bootupAnimationsEnabled;
  final VoidCallback? onQuickLog;
  final VoidCallback? onImport;
  final VoidCallback? onOpenInLogs;

  const HomeOverviewCard({
    super.key,
    required this.logs,
    required this.templates,
    required this.templateMap,
    this.selectedTemplateId,
    this.firstDayOfWeek = FirstDayOfWeek.monday,
    this.todayOverride,
    this.isEditMode = false,
    this.animationProgress = 1.0,
    this.bootupAnimationsEnabled = true,
    this.onQuickLog,
    this.onImport,
    this.onOpenInLogs,
  });

  @override
  State<HomeOverviewCard> createState() => _HomeOverviewCardState();
}

class _HomeOverviewCardState extends State<HomeOverviewCard>
    with SingleTickerProviderStateMixin {
  late OverviewPeriod _selectedPeriod;
  late final AnimationController _freqController;
  late final Animation<double> _freqCurved;
  bool _hasFreqAnimated = false;

  bool get _isAutomatedTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test') &&
      !BootupAnimatedCard.debugForceEnableInTests;

  @override
  void initState() {
    super.initState();
    _selectedPeriod = OverviewConfigService.defaultPeriod;
    _freqController = AnimationController(
      vsync: this,
      duration: kBootupAnimationDuration,
    );
    _freqCurved = CurvedAnimation(
      parent: _freqController,
      curve: Curves.easeOutCubic,
    );
    _freqController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _hasFreqAnimated = false;
        });
      }
    });
    OverviewConfigService.changeNotifier.addListener(_onConfigChanged);
  }

  @override
  void dispose() {
    _freqController.dispose();
    OverviewConfigService.changeNotifier.removeListener(_onConfigChanged);
    super.dispose();
  }

  void _onConfigChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  List<Log> _getFilteredLogs(DateTime now, PreferencesState? prefs) {
    final freq = switch (_selectedPeriod) {
      OverviewPeriod.daily => GoalFrequency.daily,
      OverviewPeriod.weekly => GoalFrequency.weekly,
      OverviewPeriod.monthly => GoalFrequency.monthly,
      OverviewPeriod.yearly => GoalFrequency.yearly,
    };
    final window = GoalPeriodCalculator.computeWindowForDate(
      frequency: freq,
      targetDate: now,
      referenceNow: now,
      startOfDay: prefs?.startOfDayTime ?? const TimeOfDay(hour: 0, minute: 0),
      firstDayOfWeek: widget.firstDayOfWeek.isoWeekday,
      startOfMonthDay: prefs?.startOfMonthDay ?? 1,
      startOfYearMonth: prefs?.startOfYearMonth ?? 1,
    );

    return widget.logs.where((l) {
      if (widget.selectedTemplateId != null && l.templateId != widget.selectedTemplateId) {
        return false;
      }
      return !l.logTime.isBefore(window.start) && !l.logTime.isAfter(window.end);
    }).toList();
  }

  String _getPeriodLabel() {
    switch (_selectedPeriod) {
      case OverviewPeriod.daily:
        return "Today's Logs";
      case OverviewPeriod.weekly:
        return 'This Week';
      case OverviewPeriod.monthly:
        return 'This Month';
      case OverviewPeriod.yearly:
        return 'This Year';
    }
  }

  String _getStreakLabel() {
    switch (_selectedPeriod) {
      case OverviewPeriod.daily:
        return 'Streak (days)';
      case OverviewPeriod.weekly:
        return 'Streak (weeks)';
      case OverviewPeriod.monthly:
        return 'Streak (months)';
      case OverviewPeriod.yearly:
        return 'Streak (years)';
    }
  }

  void _openOverviewConfigDialog(Template? selectedTemplate) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _OverviewConfigSheet(
        selectedTemplate: selectedTemplate,
        templates: widget.templates,
        onChanged: () => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    PreferencesState? prefState;
    try {
      prefState = context.watch<PreferencesBloc>().state;
    } catch (_) {}

    final now = widget.todayOverride ?? DateTime.now();
    final periodLogs = _getFilteredLogs(now, prefState);
    final totalCount = periodLogs.length;

    final streak = HeatmapCalculator.calculateStreakForPeriod(
      period: _selectedPeriod,
      logs: widget.logs,
      referenceDate: now,
      templateId: widget.selectedTemplateId,
      firstDayOfWeek: widget.firstDayOfWeek,
    );

    final selectedTemplate = widget.selectedTemplateId != null
        ? widget.templateMap[widget.selectedTemplateId]
        : null;

    final bool animateStreakFire = prefState?.animateStreakFire ?? true;
    final bool bootupEnabled = prefState?.bootupAnimations ?? widget.bootupAnimationsEnabled;

    return AnimatedBuilder(
      animation: _freqCurved,
      builder: (context, _) {
        final effectiveProgress = _hasFreqAnimated
            ? _freqCurved.value.clamp(0.0, 1.0)
            : widget.animationProgress.clamp(0.0, 1.0);
        final animatedStreak = streak <= 0
            ? 0
            : (streak * effectiveProgress).round().clamp(0, streak);

        return Card(
          key: const Key('home_overview_card'),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.all(styles.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row: Title & Period Dropdown Selector (+ Edit Config Button in edit mode)
                Row(
                  children: [
                    Icon(
                      Icons.insights_rounded,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        selectedTemplate != null
                            ? '${selectedTemplate.name} Overview'
                            : 'Overview',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.isEditMode) ...[
                      IconButton(
                        key: const Key('edit_overview_card_button'),
                        icon: const Icon(Icons.tune_rounded, size: 20),
                        tooltip: 'Configure Overview Card',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _openOverviewConfigDialog(selectedTemplate),
                      ),
                      const SizedBox(width: 4),
                    ],
                    const SizedBox(width: 4),
                    // Period Dropdown Menu
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<OverviewPeriod>(
                          key: const Key('overview_period_dropdown'),
                          value: _selectedPeriod,
                          isDense: true,
                          icon: Icon(Icons.arrow_drop_down_rounded, color: colorScheme.onSurfaceVariant),
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          borderRadius: BorderRadius.circular(styles.radiusSmall),
                          dropdownColor: colorScheme.surface,
                          items: const [
                            DropdownMenuItem(
                              value: OverviewPeriod.daily,
                              child: Text('Daily'),
                            ),
                            DropdownMenuItem(
                              value: OverviewPeriod.weekly,
                              child: Text('Weekly'),
                            ),
                            DropdownMenuItem(
                              value: OverviewPeriod.monthly,
                              child: Text('Monthly'),
                            ),
                            DropdownMenuItem(
                              value: OverviewPeriod.yearly,
                              child: Text('Yearly'),
                            ),
                          ],
                          onChanged: (newVal) {
                            if (newVal != null && newVal != _selectedPeriod) {
                              setState(() {
                                _selectedPeriod = newVal;
                                if (bootupEnabled && !_isAutomatedTest) {
                                  _hasFreqAnimated = true;
                                  _freqController.forward(from: 0.0);
                                }
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Overview Metrics Container (Total Logs & Streak)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(styles.radiusMedium),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      // 1. Total Logs for chosen period
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              _getPeriodLabel(),
                              key: const Key('overview_total_logs_label'),
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 32,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.center,
                                child: OdometerCountText(
                                  target: totalCount,
                                  progress: effectiveProgress,
                                  textKey: const Key('overview_total_logs_value'),
                                  style: textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 36,
                        width: 1,
                        color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                      // 2. Active Streak
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              _getStreakLabel(),
                              key: const Key('overview_streak_label'),
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 32,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.center,
                                child: Row(
                                  key: const Key('overview_streak_value'),
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (streak > 0) ...[
                                      StreakFireWidget(
                                        streak: animatedStreak,
                                        animate: animateStreakFire,
                                        bootupProgress: effectiveProgress,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    OdometerCountText(
                                      target: streak,
                                      progress: effectiveProgress,
                                      style: textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Modal sheet for editing Overview Card settings (default frequency & category numerics).
class _OverviewConfigSheet extends StatefulWidget {
  final Template? selectedTemplate;
  final List<Template> templates;
  final VoidCallback onChanged;

  const _OverviewConfigSheet({
    required this.selectedTemplate,
    required this.templates,
    required this.onChanged,
  });

  @override
  State<_OverviewConfigSheet> createState() => _OverviewConfigSheetState();
}

class _OverviewConfigSheetState extends State<_OverviewConfigSheet> {
  late OverviewPeriod _period;
  Template? _activeTemplate;
  late List<int> _selectedNumerics;

  @override
  void initState() {
    super.initState();
    _period = OverviewConfigService.defaultPeriod;
    _activeTemplate = widget.selectedTemplate ?? (widget.templates.isNotEmpty ? widget.templates.first : null);
    _selectedNumerics = _activeTemplate != null
        ? OverviewConfigService.getVisibleNumerics(_activeTemplate!.id)
        : <int>[1];
  }

  void _onTemplateChanged(Template? t) {
    if (t == null) return;
    setState(() {
      _activeTemplate = t;
      _selectedNumerics = OverviewConfigService.getVisibleNumerics(t.id);
    });
  }

  void _toggleNumeric(int index) {
    setState(() {
      if (_selectedNumerics.contains(index)) {
        _selectedNumerics.remove(index);
      } else {
        _selectedNumerics.add(index);
        _selectedNumerics.sort();
      }
    });
    if (_activeTemplate != null) {
      OverviewConfigService.saveVisibleNumerics(_activeTemplate!.id, _selectedNumerics);
      widget.onChanged();
    }
  }

  String? _getLabel(Template t, int index) {
    switch (index) {
      case 1:
        return t.numeric1Label;
      case 2:
        return t.numeric2Label;
      case 3:
        return t.numeric3Label;
      case 4:
        return t.numeric4Label;
      case 5:
        return t.numeric5Label;
      case 6:
        return t.numeric6Label;
      case 7:
        return t.numeric7Label;
      case 8:
        return t.numeric8Label;
      case 9:
        return t.numeric9Label;
      case 10:
        return t.numeric10Label;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final availableNumerics = <int>[];
    if (_activeTemplate != null) {
      for (int i = 1; i <= 10; i++) {
        final label = _getLabel(_activeTemplate!, i);
        if (label != null && label.trim().isNotEmpty) {
          availableNumerics.add(i);
        }
      }
    }

    return Material(
      color: colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Configure Overview',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 1. Default Frequency Selection
              Text(
                'Default Frequency',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<OverviewPeriod>(
                segments: const [
                  ButtonSegment(value: OverviewPeriod.daily, label: Text('Daily', style: TextStyle(fontSize: 12))),
                  ButtonSegment(value: OverviewPeriod.weekly, label: Text('Weekly', style: TextStyle(fontSize: 12))),
                  ButtonSegment(value: OverviewPeriod.monthly, label: Text('Monthly', style: TextStyle(fontSize: 12))),
                  ButtonSegment(value: OverviewPeriod.yearly, label: Text('Yearly', style: TextStyle(fontSize: 12))),
                ],
                selected: {_period},
                onSelectionChanged: (set) {
                  if (set.isNotEmpty) {
                    AppHaptics.selection();
                    setState(() {
                      _period = set.first;
                    });
                    OverviewConfigService.saveDefaultPeriod(_period);
                    widget.onChanged();
                  }
                },
              ),

              const SizedBox(height: 20),

              // 2. Category Numerics Configuration
              if (widget.templates.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Category Numerics',
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    if (widget.templates.length > 1)
                      DropdownButton<Template>(
                        value: _activeTemplate,
                        isDense: true,
                        underline: const SizedBox.shrink(),
                        items: widget.templates.map((t) {
                          return DropdownMenuItem(
                            value: t,
                            child: Text(t.name, style: const TextStyle(fontSize: 13)),
                          );
                        }).toList(),
                        onChanged: _onTemplateChanged,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Select which numeric metrics to display as the third card value:',
                  style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),

                if (availableNumerics.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No numeric fields defined for ${_activeTemplate?.name ?? 'category'}.',
                      style: textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: availableNumerics.map((idx) {
                      final label = _getLabel(_activeTemplate!, idx) ?? 'Numeric $idx';
                      final isSelected = _selectedNumerics.contains(idx);
                      return FilterChip(
                        selected: isSelected,
                        label: Text(label),
                        onSelected: (_) => _toggleNumeric(idx),
                      );
                    }).toList(),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
