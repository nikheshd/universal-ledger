import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:drift/drift.dart' as drift;
import 'package:uuid/uuid.dart';

import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/goals/goals_event.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../models/app_preferences.dart';
import '../../models/default_templates.dart';
import '../../models/goal_models.dart';
import '../../services/preferences/preferences_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_evaluator.dart';
import '../../widgets/app_notification.dart';
import 'goal_detail_screen.dart';
import 'widgets/goal_formula_editor_bottom_sheet.dart';

/// Arguments for navigating to [CreateGoalScreen].
class CreateGoalArgs {
  final Template template;
  final Goal? existingGoal;
  final GoalVersion? activeVersion;
  final DefaultGoalPreset? initialPreset;

  const CreateGoalArgs({
    required this.template,
    this.existingGoal,
    this.activeVersion,
    this.initialPreset,
  });
}

/// In-memory staging model for editing metrics under a goal.
class _MetricStagingItem {
  String id;
  String name;
  String formula;
  String? displayFormat;
  GoalCondition targetCondition;
  double? targetValue;
  double? minTarget;
  double? maxTarget;
  double? milestoneStartValue;

  _MetricStagingItem({
    required this.id,
    required this.name,
    required this.formula,
    this.displayFormat,
    required this.targetCondition,
    this.targetValue,
    this.minTarget,
    this.maxTarget,
    this.milestoneStartValue,
  });

  _MetricStagingItem copyWith({
    String? id,
    String? name,
    String? formula,
    String? displayFormat,
    GoalCondition? targetCondition,
    double? targetValue,
    double? minTarget,
    double? maxTarget,
    double? milestoneStartValue,
  }) {
    return _MetricStagingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      formula: formula ?? this.formula,
      displayFormat: displayFormat ?? this.displayFormat,
      targetCondition: targetCondition ?? this.targetCondition,
      targetValue: targetValue ?? this.targetValue,
      minTarget: minTarget ?? this.minTarget,
      maxTarget: maxTarget ?? this.maxTarget,
      milestoneStartValue: milestoneStartValue ?? this.milestoneStartValue,
    );
  }
}

/// Screen for creating a new goal or editing an existing goal's metadata.
class CreateGoalScreen extends StatefulWidget {
  final Template template;
  final Goal? existingGoal;
  final GoalVersion? activeVersion;
  final DefaultGoalPreset? initialPreset;

  const CreateGoalScreen({
    super.key,
    required this.template,
    this.existingGoal,
    this.activeVersion,
    this.initialPreset,
  });

  @override
  State<CreateGoalScreen> createState() => _CreateGoalScreenState();
}

class _CreateGoalScreenState extends State<CreateGoalScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;

  bool _showDescription = false;
  DateTime _evaluationFrom = DateTime.now();

  late GoalType _goalType;
  GoalFrequency _frequency = GoalFrequency.daily;
  TagFilterMode _tagFilterMode = TagFilterMode.none;
  final Set<String> _selectedTags = {};

  // Custom period boundary overrides
  TimeOfDay? _customStartOfDay;
  int? _customStartOfWeek;
  int? _customStartOfMonth;
  int? _customStartOfYear;

  // Global preference defaults
  TimeOfDay _defaultStartOfDay = const TimeOfDay(hour: 0, minute: 0);
  int _defaultFirstDayOfWeek = DateTime.monday;
  int _defaultStartOfMonth = 1;
  int _defaultStartOfYear = 1;

  // Milestone deadline
  DateTime _targetDeadline = DateTime.now().add(const Duration(days: 90));

  // Multi-metrics staged for this goal
  final List<_MetricStagingItem> _stagedMetrics = [];

  bool _isSaving = false;

  static const List<String> _kMonthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingGoal;
    final version = widget.activeVersion;
    final preset = widget.initialPreset;

    _titleController = TextEditingController(text: existing?.title ?? preset?.title ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? preset?.description ?? '');

    _showDescription = (existing?.notes != null && existing!.notes!.trim().isNotEmpty) ||
        (preset != null && preset.description.isNotEmpty);
    _evaluationFrom = version?.effectiveFrom ?? DateTime.now();

    _goalType = GoalType.fromString(existing?.goalType);
    _frequency = GoalFrequency.fromString(existing?.frequency ?? preset?.frequency) ?? GoalFrequency.daily;
    _tagFilterMode = TagFilterMode.fromString(existing?.tagFilterMode);

    if (existing?.tagFiltersJson != null && existing!.tagFiltersJson!.isNotEmpty) {
      try {
        final decoded = jsonDecode(existing.tagFiltersJson!);
        if (decoded is List) {
          _selectedTags.addAll(decoded.map((e) => e.toString()));
        }
      } catch (_) {}
    }

    if (existing?.customStartOfDay != null && existing!.customStartOfDay!.contains(':')) {
      final parts = existing.customStartOfDay!.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) {
        _customStartOfDay = TimeOfDay(hour: h, minute: m);
      }
    }
    _customStartOfWeek = existing?.customStartOfWeek;
    _customStartOfMonth = existing?.customStartOfMonth;
    _customStartOfYear = existing?.customStartOfYear;

    if (version?.targetDate != null) {
      _targetDeadline = version!.targetDate!;
    }

    if (existing == null && preset != null) {
      for (final m in preset.metrics) {
        _stagedMetrics.add(
          _MetricStagingItem(
            id: m.id,
            name: m.name,
            formula: m.formula,
            displayFormat: m.displayFormat,
            targetCondition: GoalCondition.fromString(m.targetCondition),
            targetValue: m.targetValue,
            minTarget: m.minTarget,
            maxTarget: m.maxTarget,
          ),
        );
      }
    } else {
      _loadExistingMetrics();
    }
    _loadPreferences();
  }

  void _loadExistingMetrics() {
    final existing = widget.existingGoal;
    final version = widget.activeVersion;

    if (existing != null) {
      final metrics = GoalMetricDefinition.parseList(
        existing.metricsJson,
        fallbackTitle: existing.title,
        fallbackFormula: existing.formula,
        fallbackUnit: existing.unitLabel,
        fallbackCondition: existing.targetCondition,
      );

      final targetsMap = GoalMetricTarget.parseMap(
        version?.metricsTargetsJson,
        fallbackTarget: version?.targetValue,
        fallbackMin: version?.minTarget,
        fallbackMax: version?.maxTarget,
        fallbackStart: version?.startValue,
      );

      for (final m in metrics) {
        final target = targetsMap[m.id] ?? targetsMap['default'] ?? const GoalMetricTarget();
        _stagedMetrics.add(
          _MetricStagingItem(
            id: m.id,
            name: m.name,
            formula: m.formula,
            displayFormat: m.displayFormat,
            targetCondition: m.targetCondition,
            targetValue: target.targetValue,
            minTarget: target.minTarget,
            maxTarget: target.maxTarget,
            milestoneStartValue: target.startValue,
          ),
        );
      }
    }
  }

  Future<void> _loadPreferences() async {
    try {
      final sod = await PreferencesService.getStartOfDayTime();
      final fdow = await PreferencesService.getFirstDayOfWeek();
      final som = await PreferencesService.getStartOfMonthDay();
      final soy = await PreferencesService.getStartOfYearMonth();

      if (mounted) {
        setState(() {
          _defaultStartOfDay = sod;
          _defaultFirstDayOfWeek = fdow == FirstDayOfWeek.sunday ? DateTime.sunday : DateTime.monday;
          _defaultStartOfMonth = som;
          _defaultStartOfYear = soy;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatNum(double n) {
    if (n == n.roundToDouble()) return n.toInt().toString();
    return n.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final isToday = dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:$minute $ampm';
    if (isToday) return 'Today, $timeStr';
    return '${_kMonthNames[dt.month - 1].substring(0, 3)} ${dt.day}, $timeStr';
  }

  String _formatDate(DateTime dt) {
    return '${_kMonthNames[dt.month - 1].substring(0, 3)} ${dt.day}, ${dt.year}';
  }

  String _formatDayWithSuffix(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    switch (day % 10) {
      case 1: return '${day}st';
      case 2: return '${day}nd';
      case 3: return '${day}rd';
      default: return '${day}th';
    }
  }

  bool _hasUnsavedChanges() {
    final title = _titleController.text.trim();
    final notes = _notesController.text.trim();
    if (title.isNotEmpty || notes.isNotEmpty || _stagedMetrics.isNotEmpty || _selectedTags.isNotEmpty) {
      return true;
    }
    return false;
  }

  Future<bool> _handleBackPress() async {
    if (!_hasUnsavedChanges()) return true;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('You have unsaved goal configurations. Are you sure you want to discard them?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    return shouldDiscard ?? false;
  }

  Future<void> _pickEvaluationDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _evaluationFrom,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate != null && mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_evaluationFrom),
      );
      if (pickedTime != null && mounted) {
        setState(() {
          _evaluationFrom = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _pickTargetDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDeadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null && mounted) {
      setState(() => _targetDeadline = picked);
    }
  }

  /// Calculates baseline start value for milestone goals from the latest log matching tags.
  Future<double?> _evaluateBaselineForFormula(String formula) async {
    try {
      final db = context.read<AppDatabase>();
      final logs = await (db.select(db.logs)
            ..where((l) => l.templateId.equals(widget.template.id))
            ..orderBy([(l) => drift.OrderingTerm.desc(l.logTime)]))
          .get();

      final filteredLogs = <Log>[];
      for (final log in logs) {
        if (_tagFilterMode != TagFilterMode.none && _selectedTags.isNotEmpty) {
          final logTags = GoalEvaluator.extractLogTags(log);
          final hasAny = logTags.any((t) => _selectedTags.contains(t.toLowerCase()));
          if (_tagFilterMode == TagFilterMode.include && !hasAny) continue;
          if (_tagFilterMode == TagFilterMode.exclude && hasAny) continue;
        }
        filteredLogs.add(log);
      }

      final fieldLabels = GoalEvaluator.extractFieldLabels(widget.template);
      final formulaEval = GoalEvaluator.evaluateFormula(
        formula: formula,
        logs: filteredLogs,
        fieldLabels: fieldLabels,
      );
      return formulaEval.result;
    } catch (_) {
      return null;
    }
  }

  void _resetBoundariesToDefaults() {
    setState(() {
      _customStartOfDay = null;
      _customStartOfWeek = null;
      _customStartOfMonth = null;
      _customStartOfYear = null;
    });
    AppNotification.show(context, 'Reset to app defaults');
  }

  String _generateLiveSummary() {
    if (_stagedMetrics.isEmpty) {
      return 'Add at least one metric to complete your goal.';
    }

    if (_goalType == GoalType.milestone) {
      final dateStr = _formatDate(_targetDeadline);
      final parts = _stagedMetrics.map((m) {
        final start = m.milestoneStartValue != null ? _formatNum(m.milestoneStartValue!) : '0';
        final tgt = m.targetValue != null ? _formatNum(m.targetValue!) : '0';
        return 'Reach $tgt from $start (${m.name})';
      }).join(', and ');
      return '$parts by $dateStr';
    }

    // Recurring
    final freqStr = switch (_frequency) {
      GoalFrequency.daily => 'day',
      GoalFrequency.weekly => 'week',
      GoalFrequency.monthly => 'month',
      GoalFrequency.yearly => 'year',
    };

    final metricParts = _stagedMetrics.map((m) {
      if (m.targetCondition == GoalCondition.between) {
        final min = m.minTarget != null ? _formatNum(m.minTarget!) : '0';
        final max = m.maxTarget != null ? _formatNum(m.maxTarget!) : '0';
        return '${m.name} (${m.formula}) $min – $max';
      }
      final tgt = m.targetValue != null ? _formatNum(m.targetValue!) : '0';
      final condStr = m.targetCondition == GoalCondition.atLeast ? '≥' : '≤';
      return '${m.name} (${m.formula}) $condStr $tgt';
    }).join(', and ');

    return 'Keep $metricParts every $freqStr';
  }

  void _saveGoal() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      AppNotification.show(context, 'Please enter a goal title.');
      return;
    }

    if (_stagedMetrics.isEmpty) {
      AppNotification.show(context, 'Please add at least one metric.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final isEditing = widget.existingGoal != null;
      final notes = _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null;

      final startOfDayStr = _customStartOfDay != null
          ? '${_customStartOfDay!.hour.toString().padLeft(2, '0')}:${_customStartOfDay!.minute.toString().padLeft(2, '0')}'
          : null;

      final tagsJson = _tagFilterMode != TagFilterMode.none && _selectedTags.isNotEmpty
          ? jsonEncode(_selectedTags.toList())
          : null;

      // Primary metric values for top-level schema fallback
      final primary = _stagedMetrics.first;

      final metricsDefinitions = _stagedMetrics.map((m) => GoalMetricDefinition(
        id: m.id,
        name: m.name,
        formula: m.formula,
        displayFormat: m.displayFormat,
        targetCondition: m.targetCondition,
      )).toList();

      final metricsTargets = {
        for (final m in _stagedMetrics)
          m.id: GoalMetricTarget(
            targetValue: m.targetValue,
            minTarget: m.minTarget,
            maxTarget: m.maxTarget,
            startValue: m.milestoneStartValue,
          ),
      };

      final metricsJson = jsonEncode(metricsDefinitions.map((d) => d.toJson()).toList());
      final targetsJson = jsonEncode(metricsTargets.map((k, v) => MapEntry(k, v.toJson())));

      if (isEditing) {
        final updatedGoal = widget.existingGoal!.copyWith(
          title: title,
          notes: drift.Value(notes),
          tagFilterMode: _tagFilterMode.name,
          tagFiltersJson: drift.Value(tagsJson),
          customStartOfDay: drift.Value(startOfDayStr),
          customStartOfWeek: drift.Value(_customStartOfWeek),
          customStartOfMonth: drift.Value(_customStartOfMonth),
          customStartOfYear: drift.Value(_customStartOfYear),
          metricsJson: drift.Value(metricsJson),
          updatedAt: DateTime.now(),
        );

        context.read<GoalsBloc>().add(
          EditGoalMetadataRequested(
            GoalsCompanion(
              id: drift.Value(updatedGoal.id),
              title: drift.Value(updatedGoal.title),
              notes: drift.Value(updatedGoal.notes),
              tagFilterMode: drift.Value(updatedGoal.tagFilterMode),
              tagFiltersJson: drift.Value(updatedGoal.tagFiltersJson),
              customStartOfDay: drift.Value(updatedGoal.customStartOfDay),
              customStartOfWeek: drift.Value(updatedGoal.customStartOfWeek),
              customStartOfMonth: drift.Value(updatedGoal.customStartOfMonth),
              customStartOfYear: drift.Value(updatedGoal.customStartOfYear),
              metricsJson: drift.Value(metricsJson),
            ),
          ),
        );

        if (widget.activeVersion != null) {
          context.read<GoalsBloc>().add(
            EditGoalVersionRequested(
              versionId: widget.activeVersion!.id,
              goalId: updatedGoal.id,
              targetValue: primary.targetValue,
              minTarget: primary.minTarget,
              maxTarget: primary.maxTarget,
              startValue: primary.milestoneStartValue,
              targetDate: _goalType == GoalType.milestone ? _targetDeadline : null,
              effectiveFrom: _evaluationFrom,
              metricsTargetsJson: targetsJson,
            ),
          );
        }

        AppNotification.show(context, 'Goal updated.');
      } else {
        final goalId = const Uuid().v4();
        final versionId = const Uuid().v4();
        final now = DateTime.now();

        final goalComp = GoalsCompanion.insert(
          id: drift.Value(goalId),
          templateId: widget.template.id,
          title: title,
          notes: drift.Value(notes),
          status: const drift.Value('active'),
          goalType: drift.Value(_goalType.name),
          targetCondition: drift.Value(primary.targetCondition.name),
          frequency: drift.Value(_goalType == GoalType.recurring ? _frequency.name : null),
          formula: primary.formula,
          unitLabel: const drift.Value(null),
          metricsJson: drift.Value(metricsJson),
          tagFilterMode: drift.Value(_tagFilterMode.name),
          tagFiltersJson: drift.Value(tagsJson),
          customStartOfDay: drift.Value(startOfDayStr),
          customStartOfWeek: drift.Value(_customStartOfWeek),
          customStartOfMonth: drift.Value(_customStartOfMonth),
          customStartOfYear: drift.Value(_customStartOfYear),
          sortOrder: const drift.Value(0),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        );

        final versionComp = GoalVersionsCompanion.insert(
          id: drift.Value(versionId),
          goalId: goalId,
          effectiveFrom: _evaluationFrom,
          effectiveTo: const drift.Value(null),
          targetValue: drift.Value(primary.targetValue),
          minTarget: drift.Value(primary.minTarget),
          maxTarget: drift.Value(primary.maxTarget),
          startValue: drift.Value(primary.milestoneStartValue),
          targetDate: drift.Value(_goalType == GoalType.milestone ? _targetDeadline : null),
          metricsTargetsJson: drift.Value(targetsJson),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        );

        final createdGoal = Goal(
          id: goalId,
          templateId: widget.template.id,
          title: title,
          notes: notes,
          status: 'active',
          goalType: _goalType.name,
          targetCondition: primary.targetCondition.name,
          frequency: _goalType == GoalType.recurring ? _frequency.name : null,
          formula: primary.formula,
          metricsJson: metricsJson,
          tagFilterMode: _tagFilterMode.name,
          tagFiltersJson: tagsJson,
          customStartOfDay: startOfDayStr,
          customStartOfWeek: _customStartOfWeek,
          customStartOfMonth: _customStartOfMonth,
          customStartOfYear: _customStartOfYear,
          sortOrder: 0,
          createdAt: now,
          updatedAt: now,
        );

        context.read<GoalsBloc>().add(
          CreateGoalRequested(
            goalCompanion: goalComp,
            versionCompanion: versionComp,
          ),
        );

        AppNotification.show(context, 'Goal created.');

        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => GoalDetailScreen(
              initialGoal: createdGoal,
              template: widget.template,
            ),
          ),
        );
        return;
      }

      Navigator.of(context).pop();
    } catch (e) {
      setState(() => _isSaving = false);
      AppNotification.show(context, 'Error saving goal: $e');
    }
  }

  void _showAddOrEditMetricModal([_MetricStagingItem? existingMetric]) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = widget.template.colorSeed != null
        ? Color(widget.template.colorSeed!)
        : colorScheme.primary;

    final nameCtrl = TextEditingController(text: existingMetric?.name ?? '');
    String formula = existingMetric?.formula ?? '';
    GoalCondition condition = existingMetric?.targetCondition ?? GoalCondition.atLeast;
    bool isAtLeast = condition == GoalCondition.atLeast || condition == GoalCondition.between;
    bool isAtMost = condition == GoalCondition.atMost || condition == GoalCondition.between;

    final initialDefaultFormat = condition == GoalCondition.between
        ? '{value} / {target_low} - {target_high}'
        : (condition == GoalCondition.atMost
            ? '{value} / ≤ {target_low}'
            : '{value} / ≥ {target_low}');
    final formatCtrl = TextEditingController(
      text: existingMetric?.displayFormat ?? initialDefaultFormat,
    );
    final minTargetCtrl = TextEditingController(
      text: existingMetric?.minTarget != null
          ? _formatNum(existingMetric!.minTarget!)
          : (existingMetric?.targetCondition == GoalCondition.atLeast && existingMetric?.targetValue != null
              ? _formatNum(existingMetric!.targetValue!)
              : ''),
    );
    final maxTargetCtrl = TextEditingController(
      text: existingMetric?.maxTarget != null
          ? _formatNum(existingMetric!.maxTarget!)
          : (existingMetric?.targetCondition == GoalCondition.atMost && existingMetric?.targetValue != null
              ? _formatNum(existingMetric!.targetValue!)
              : ''),
    );
    final baselineCtrl = TextEditingController(
      text: existingMetric?.milestoneStartValue != null ? _formatNum(existingMetric!.milestoneStartValue!) : '',
    );

    // In milestone mode, if formula is set and baseline is empty, auto-evaluate from latest matching log
    if (_goalType == GoalType.milestone && formula.isNotEmpty && baselineCtrl.text.isEmpty) {
      _evaluateBaselineForFormula(formula).then((val) {
        if (val != null && baselineCtrl.text.isEmpty) {
          baselineCtrl.text = _formatNum(val);
        }
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final bottomInset = MediaQuery.of(modalCtx).viewInsets.bottom;
            final isMilestone = _goalType == GoalType.milestone;

            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: bottomInset + 20,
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
                          existingMetric == null ? 'Add Metric' : 'Edit Metric',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (existingMetric != null)
                              IconButton(
                                icon: Icon(Icons.delete_outline, size: 20, color: colorScheme.error),
                                tooltip: 'Delete Metric',
                                onPressed: () {
                                  Navigator.pop(modalCtx);
                                  setState(() => _stagedMetrics.removeWhere((m) => m.id == existingMetric.id));
                                },
                              ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () => Navigator.pop(modalCtx),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Metric Name Field
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Metric Name',
                        hintText: 'e.g. Calories, Protein, Weight',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Query Formula Selector Card
                    Text(
                      'Metric Query',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final newFormula = await GoalFormulaEditorBottomSheet.show(
                          context: modalCtx,
                          template: widget.template,
                          initialFormula: formula,
                          accentColor: accent,
                        );
                        if (newFormula != null) {
                          setModalState(() {
                            formula = newFormula;
                          });
                          if (isMilestone) {
                            final val = await _evaluateBaselineForFormula(newFormula);
                            if (val != null) {
                              setModalState(() {
                                baselineCtrl.text = _formatNum(val);
                              });
                            }
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (formula.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  formula,
                                  style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              )
                            else
                              Row(
                                children: [
                                  Icon(Icons.functions_rounded, size: 18, color: accent),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Tap to select metric query',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            Icon(Icons.edit_outlined, size: 18, color: accent),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // If Milestone: Baseline Start Value Input
                    if (isMilestone) ...[
                      TextField(
                        controller: baselineCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Milestone Baseline Start Value',
                          hintText: 'Evaluated from latest matching log',
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Target Condition Toggles: ≥ and ≤
                    Text(
                      'Target Condition',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setModalState(() {
                                if (isAtLeast) {
                                  if (isAtMost) isAtLeast = false;
                                } else {
                                  isAtLeast = true;
                                }
                                condition = (isAtLeast && isAtMost)
                                    ? GoalCondition.between
                                    : (isAtLeast ? GoalCondition.atLeast : GoalCondition.atMost);
                                if (existingMetric == null) {
                                  if (condition == GoalCondition.between) {
                                    formatCtrl.text = '{value} / {target_low} - {target_high}';
                                  } else if (condition == GoalCondition.atMost) {
                                    formatCtrl.text = '{value} / ≤ {target_low}';
                                  } else {
                                    formatCtrl.text = '{value} / ≥ {target_low}';
                                  }
                                }
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: isAtLeast
                                    ? accent.withValues(alpha: 0.18)
                                    : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isAtLeast ? accent : colorScheme.outlineVariant.withValues(alpha: 0.4),
                                  width: isAtLeast ? 1.5 : 1,
                                ),
                              ),
                              child: Center(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isAtLeast ? Icons.check_circle_rounded : Icons.circle_outlined,
                                      size: 16,
                                      color: isAtLeast ? accent : colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Target min',
                                      style: TextStyle(
                                        color: isAtLeast ? accent : colorScheme.onSurface,
                                        fontWeight: isAtLeast ? FontWeight.bold : FontWeight.w500,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setModalState(() {
                                if (isAtMost) {
                                  if (isAtLeast) isAtMost = false;
                                } else {
                                  isAtMost = true;
                                }
                                condition = (isAtLeast && isAtMost)
                                    ? GoalCondition.between
                                    : (isAtLeast ? GoalCondition.atLeast : GoalCondition.atMost);
                                if (existingMetric == null) {
                                  if (condition == GoalCondition.between) {
                                    formatCtrl.text = '{value} / {target_low} - {target_high}';
                                  } else if (condition == GoalCondition.atMost) {
                                    formatCtrl.text = '{value} / ≤ {target_low}';
                                  } else {
                                    formatCtrl.text = '{value} / ≥ {target_low}';
                                  }
                                }
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: isAtMost
                                    ? accent.withValues(alpha: 0.18)
                                    : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isAtMost ? accent : colorScheme.outlineVariant.withValues(alpha: 0.4),
                                  width: isAtMost ? 1.5 : 1,
                                ),
                              ),
                              child: Center(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isAtMost ? Icons.check_circle_rounded : Icons.circle_outlined,
                                      size: 16,
                                      color: isAtMost ? accent : colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Target max',
                                      style: TextStyle(
                                        color: isAtMost ? accent : colorScheme.onSurface,
                                        fontWeight: isAtMost ? FontWeight.bold : FontWeight.w500,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Dynamic Target Inputs
                    if (condition == GoalCondition.between) ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: minTargetCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Target min',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: maxTargetCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Target max',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else if (condition == GoalCondition.atLeast) ...[
                      TextField(
                        controller: minTargetCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Target min',
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: maxTargetCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Target max',
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Interactive Metric Display Format Builder
                    _MetricDisplayFormatBuilder(
                      key: ValueKey('format_builder_${condition.name}_${formatCtrl.text}'),
                      initialFormat: formatCtrl.text,
                      accentColor: accent,
                      condition: condition,
                      sampleTargetLow: double.tryParse(minTargetCtrl.text) ?? 2000,
                      sampleTargetHigh: double.tryParse(maxTargetCtrl.text) ?? 3000,
                      sampleTarget: (condition == GoalCondition.atMost ? double.tryParse(maxTargetCtrl.text) : double.tryParse(minTargetCtrl.text)) ?? 2000,
                      sampleValue: double.tryParse(baselineCtrl.text) ?? 650,
                      onFormatChanged: (newFormat) {
                        formatCtrl.text = newFormat;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Confirm Metric Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          final name = nameCtrl.text.trim();
                          if (name.isEmpty) {
                            AppNotification.show(modalCtx, 'Please enter a metric name.');
                            return;
                          }

                          if (formula.trim().isEmpty) {
                            AppNotification.show(modalCtx, 'Please select a metric query formula.');
                            return;
                          }

                          final minVal = double.tryParse(minTargetCtrl.text.trim());
                          final maxVal = double.tryParse(maxTargetCtrl.text.trim());
                          final targetVal = condition == GoalCondition.atLeast ? minVal : maxVal;
                          final baseVal = double.tryParse(baselineCtrl.text.trim());

                          if (condition == GoalCondition.between) {
                            if (minVal == null || maxVal == null) {
                              AppNotification.show(modalCtx, 'Please enter Target min and Target max.');
                              return;
                            }
                          } else if (condition == GoalCondition.atLeast) {
                            if (minVal == null) {
                              AppNotification.show(modalCtx, 'Please enter Target min.');
                              return;
                            }
                          } else {
                            if (maxVal == null) {
                              AppNotification.show(modalCtx, 'Please enter Target max.');
                              return;
                            }
                          }

                          final newItem = _MetricStagingItem(
                            id: existingMetric?.id ?? const Uuid().v4(),
                            name: name,
                            formula: formula,
                            displayFormat: formatCtrl.text.trim().isNotEmpty
                                ? formatCtrl.text.trim()
                                : '{value} / {target}',
                            targetCondition: condition,
                            targetValue: condition == GoalCondition.between ? null : targetVal,
                            minTarget: condition == GoalCondition.between ? minVal : null,
                            maxTarget: condition == GoalCondition.between ? maxVal : null,
                            milestoneStartValue: baseVal,
                          );

                          setState(() {
                            if (existingMetric != null) {
                              final idx = _stagedMetrics.indexWhere((m) => m.id == existingMetric.id);
                              if (idx != -1) _stagedMetrics[idx] = newItem;
                            } else {
                              _stagedMetrics.add(newItem);
                            }
                          });

                          Navigator.pop(modalCtx);
                        },
                        child: Text(
                          existingMetric == null ? 'Add Metric' : 'Save Metric',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = widget.template.colorSeed != null
        ? Color(widget.template.colorSeed!)
        : colorScheme.primary;

    final isEditing = widget.existingGoal != null;
    final isPrerequisitesSet = _titleController.text.trim().isNotEmpty;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _handleBackPress();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEditing ? 'Edit Goal' : 'Create Goal'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () async {
              final shouldPop = await _handleBackPress();
              if (shouldPop && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: _isSaving ? null : _saveGoal,
              child: Text(
                'Save',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: styles?.spacingMedium ?? 16.0,
              vertical: styles?.spacingSmall ?? 8.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Goal Title & Current DateTime Card
                _buildGoalTitleAndDateTimeSection(context, accent),
                const SizedBox(height: 14),

                // 2. Description (Expandable)
                _buildDescriptionSection(context, accent),
                const SizedBox(height: 14),

                // 3. Tag Filter Section
                _buildTagFilterSection(context, accent),
                const SizedBox(height: 14),

                // 4. Goal Type (Recurring vs Milestone) & Boundaries
                _buildGoalTypeSection(context, accent, isLocked: isEditing),
                const SizedBox(height: 16),

                // 5. Metrics Section (Gated on Prerequisites)
                _buildMetricsSection(context, accent, isPrerequisitesSet: isPrerequisitesSet),
                const SizedBox(height: 16),

                // 6. Live Goal Summary Banner
                _buildLiveSummaryBanner(context, accent),
                const SizedBox(height: 24),

                // Primary Save Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isSaving ? null : _saveGoal,
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            isEditing ? 'Save Changes' : 'Create Goal',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Builds Title input and Evaluation From timestamp card.
  Widget _buildGoalTitleAndDateTimeSection(BuildContext context, Color accent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _titleController,
                    onChanged: (_) => setState(() {}),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      labelText: 'Goal Title',
                      hintText: 'e.g. Daily Nutrition, Target Weight',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
              onTap: _pickEvaluationDateTime,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                  border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time_rounded, size: 18, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active From (Goal Version 1)',
                            style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                          Text(
                            _formatTime(_evaluationFrom),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.edit_calendar_outlined, size: 18, color: colorScheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds expandable description text field.
  Widget _buildDescriptionSection(BuildContext context, Color accent) {
    final theme = Theme.of(context);

    if (!_showDescription) {
      return TextButton.icon(
        onPressed: () => setState(() => _showDescription = true),
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Add description'),
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          foregroundColor: accent,
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Description',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _notesController.clear();
                    setState(() => _showDescription = false);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              minLines: 1,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                hintText: 'Notes or motivation for this goal...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds tag filtering strategy selector and uniform tag boxes.
  Widget _buildTagFilterSection(BuildContext context, Color accent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tagsBloc = context.watch<TagsBloc?>();
    final allCategoryTags = tagsBloc?.state
            .tagsForTemplate(widget.template.id)
            .where((t) {
              final nameLower = t.name.trim().toLowerCase();
              return nameLower != 'imported' &&
                  nameLower != 'repetitive' &&
                  nameLower != 'automation' &&
                  nameLower != 'no tag' &&
                  nameLower != 'notag';
            })
            .map((t) => t.name)
            .toList() ??
        const <String>[];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tag Filter',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              _tagFilterMode == TagFilterMode.none
                  ? 'All logs under this category will be considered.'
                  : (_tagFilterMode == TagFilterMode.include
                      ? 'Only logs with any selected tag will be considered.'
                      : 'Logs containing any selected tag will be excluded.'),
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),

            // 3-way toggle: All, Include, Exclude
            Row(
              children: [
                _buildTagModeOption('All', TagFilterMode.none, accent),
                const SizedBox(width: 8),
                _buildTagModeOption('Include', TagFilterMode.include, accent),
                const SizedBox(width: 8),
                _buildTagModeOption('Exclude', TagFilterMode.exclude, accent),
              ],
            ),

            if (_tagFilterMode != TagFilterMode.none) ...[
              const SizedBox(height: 14),
              if (allCategoryTags.isEmpty)
                Text(
                  'No tags configured for ${widget.template.name}.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 2.4,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: allCategoryTags.length,
                  itemBuilder: (ctx, idx) {
                    final tag = allCategoryTags[idx];
                    final isSelected = _selectedTags.contains(tag);
                    final isExclude = _tagFilterMode == TagFilterMode.exclude;
                    final activeColor = isExclude ? colorScheme.error : accent;

                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedTags.remove(tag);
                          } else {
                            _selectedTags.add(tag);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? activeColor.withValues(alpha: 0.18)
                              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? activeColor : colorScheme.outlineVariant.withValues(alpha: 0.4),
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? (isExclude ? Icons.close_rounded : Icons.check_circle_rounded)
                                  : Icons.tag_rounded,
                              size: 13,
                              color: isSelected ? activeColor : colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                tag,
                                style: TextStyle(
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTagModeOption(String label, TagFilterMode mode, Color accent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSelected = _tagFilterMode == mode;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          setState(() {
            if (_tagFilterMode != mode) {
              _selectedTags.clear();
              _tagFilterMode = mode;
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? accent.withValues(alpha: 0.18) : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? accent : colorScheme.outlineVariant.withValues(alpha: 0.4),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? accent : colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Builds Goal Type selector, Frequency or Milestone deadline, and boundary overrides.
  Widget _buildGoalTypeSection(BuildContext context, Color accent, {required bool isLocked}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Goal Type',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                if (isLocked)
                  Text('(Locked for consistency)', style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 10),

            // Segmented Button: Recurring vs Milestone
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: isLocked ? null : () => setState(() => _goalType = GoalType.recurring),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _goalType == GoalType.recurring
                            ? accent.withValues(alpha: 0.18)
                            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _goalType == GoalType.recurring ? accent : colorScheme.outlineVariant.withValues(alpha: 0.4),
                          width: _goalType == GoalType.recurring ? 1.5 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'Recurring',
                          style: TextStyle(
                            color: _goalType == GoalType.recurring ? accent : colorScheme.onSurface,
                            fontWeight: _goalType == GoalType.recurring ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: isLocked ? null : () => setState(() => _goalType = GoalType.milestone),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _goalType == GoalType.milestone
                            ? accent.withValues(alpha: 0.18)
                            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _goalType == GoalType.milestone ? accent : colorScheme.outlineVariant.withValues(alpha: 0.4),
                          width: _goalType == GoalType.milestone ? 1.5 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'Milestone',
                          style: TextStyle(
                            color: _goalType == GoalType.milestone ? accent : colorScheme.onSurface,
                            fontWeight: _goalType == GoalType.milestone ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (_goalType == GoalType.recurring) ...[
              // Frequency Selector
              Text(
                'Frequency',
                style: theme.textTheme.labelMedium?.copyWith(color: colorScheme.onSurfaceVariant, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Row(
                children: GoalFrequency.values.map((f) {
                  final isSelected = _frequency == f;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: isLocked ? null : () => setState(() => _frequency = f),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accent.withValues(alpha: 0.16)
                                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected ? accent : colorScheme.outlineVariant.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              f.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? accent : colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Boundary overrides - only show up to selected frequency
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Period Boundary Overrides',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetBoundariesToDefaults,
                    icon: const Icon(Icons.refresh_rounded, size: 14),
                    label: const Text('Reset Defaults'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),

              // 1. Start of Day (always shown for recurring)
              _buildBoundaryRow(
                icon: Icons.access_time_rounded,
                title: 'Start of Day',
                valueText: _customStartOfDay != null
                    ? '${_customStartOfDay!.hour.toString().padLeft(2, '0')}:${_customStartOfDay!.minute.toString().padLeft(2, '0')}'
                    : '${_defaultStartOfDay.hour.toString().padLeft(2, '0')}:${_defaultStartOfDay.minute.toString().padLeft(2, '0')} (Default)',
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _customStartOfDay ?? _defaultStartOfDay,
                  );
                  if (picked != null) setState(() => _customStartOfDay = picked);
                },
                accent: accent,
              ),

              // 2. Start of Week (shown only for weekly)
              if (_frequency == GoalFrequency.weekly) ...[
                Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 8),
                _buildBoundaryRow(
                  icon: Icons.calendar_view_week_rounded,
                  title: 'Start of Week',
                  valueText: _customStartOfWeek != null
                      ? _weekdayLabel(_customStartOfWeek!)
                      : '${_weekdayLabel(_defaultFirstDayOfWeek)} (Default)',
                  onTap: () {
                    _showStartOfWeekPicker(context, accent);
                  },
                  accent: accent,
                ),
              ],

              // 3. Start of Month (shown for monthly, yearly)
              if (_frequency == GoalFrequency.monthly || _frequency == GoalFrequency.yearly) ...[
                Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 8),
                _buildBoundaryRow(
                  icon: Icons.date_range_rounded,
                  title: 'Start of Month',
                  valueText: _customStartOfMonth != null
                      ? _formatDayWithSuffix(_customStartOfMonth!)
                      : '${_formatDayWithSuffix(_defaultStartOfMonth)} (Default)',
                  onTap: () {
                    _showStartOfMonthPicker(context, accent);
                  },
                  accent: accent,
                ),
              ],

              // 4. Start of Year (shown only for yearly)
              if (_frequency == GoalFrequency.yearly) ...[
                Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 8),
                _buildBoundaryRow(
                  icon: Icons.calendar_today_rounded,
                  title: 'Start of Year',
                  valueText: _customStartOfYear != null
                      ? _kMonthNames[_customStartOfYear! - 1]
                      : '${_kMonthNames[_defaultStartOfYear - 1]} (Default)',
                  onTap: () {
                    _showStartOfYearPicker(context, accent);
                  },
                  accent: accent,
                ),
              ],
            ] else ...[
              // Milestone Deadline Card
              Text(
                'Target Deadline',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                onTap: _pickTargetDeadline,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined, size: 20, color: accent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _formatDate(_targetDeadline),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Icon(Icons.calendar_month_outlined, size: 18, color: colorScheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBoundaryRow({
    required IconData icon,
    required String title,
    required String valueText,
    required VoidCallback onTap,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return InkWell(
      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: accent, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 8.0),
                border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    valueText,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_drop_down, size: 16, color: accent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _weekdayLabel(int day) {
    switch (day) {
      case DateTime.monday: return 'Monday';
      case DateTime.tuesday: return 'Tuesday';
      case DateTime.wednesday: return 'Wednesday';
      case DateTime.thursday: return 'Thursday';
      case DateTime.friday: return 'Friday';
      case DateTime.saturday: return 'Saturday';
      case DateTime.sunday: return 'Sunday';
      default: return 'Monday';
    }
  }

  void _showStartOfWeekPicker(BuildContext context, Color accent) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Select Start of Week', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ...[
              (DateTime.monday, 'Monday'),
              (DateTime.tuesday, 'Tuesday'),
              (DateTime.wednesday, 'Wednesday'),
              (DateTime.thursday, 'Thursday'),
              (DateTime.friday, 'Friday'),
              (DateTime.saturday, 'Saturday'),
              (DateTime.sunday, 'Sunday'),
            ].map((entry) {
              final isSel = (_customStartOfWeek ?? _defaultFirstDayOfWeek) == entry.$1;
              return ListTile(
                leading: Icon(
                  isSel ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                  color: isSel ? accent : colorScheme.onSurfaceVariant,
                ),
                title: Text(entry.$2),
                onTap: () {
                  setState(() => _customStartOfWeek = entry.$1);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showStartOfMonthPicker(BuildContext context, Color accent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Start of Month Day'),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Select which day of the month starts your monthly tracking period (1–28).',
                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                  ),
                  itemCount: 28,
                  itemBuilder: (ctx, idx) {
                    final d = idx + 1;
                    final isSel = (_customStartOfMonth ?? _defaultStartOfMonth) == d;
                    return InkResponse(
                      radius: 18,
                      onTap: () {
                        setState(() => _customStartOfMonth = d);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSel ? accent : Colors.transparent,
                        ),
                        child: Text(
                          '$d',
                          style: TextStyle(
                            fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                            color: isSel ? Colors.white : colorScheme.onSurface,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStartOfYearPicker(BuildContext context, Color accent) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Select Start of Year Month', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _kMonthNames.length,
                itemBuilder: (ctx, idx) {
                  final m = idx + 1;
                  final isSel = (_customStartOfYear ?? _defaultStartOfYear) == m;
                  return ListTile(
                    leading: Icon(
                      isSel ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                      color: isSel ? accent : colorScheme.onSurfaceVariant,
                    ),
                    title: Text(_kMonthNames[idx]),
                    onTap: () {
                      setState(() => _customStartOfYear = m);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the Metrics section with cards and "+ Add Metric" button.
  Widget _buildMetricsSection(BuildContext context, Color accent, {required bool isPrerequisitesSet}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
                    Text(
                      'Metrics',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    if (_stagedMetrics.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${_stagedMetrics.length}',
                          style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ),
                    ],
                  ],
                ),
                if (isPrerequisitesSet)
                  TextButton.icon(
                    onPressed: () => _showAddOrEditMetricModal(),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Metric'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: accent,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),

            if (!isPrerequisitesSet) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'Enter a goal title above to configure metrics.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
            ] else if (_stagedMetrics.isEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Icon(Icons.bar_chart_rounded, size: 32, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
                    const SizedBox(height: 8),
                    Text(
                      'No metrics added yet',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _showAddOrEditMetricModal(),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add First Metric'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accent,
                        side: BorderSide(color: accent.withValues(alpha: 0.5)),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              ...List.generate(_stagedMetrics.length, (index) {
                final metric = _stagedMetrics[index];
                return _buildMetricCard(context, metric, index + 1, accent);
              }),
            ],
          ],
        ),
      ),
    );
  }

  /// Builds an individual metric card matching the Goal View layout, tappable for edit/delete.
  Widget _buildMetricCard(BuildContext context, _MetricStagingItem metric, int index, Color accent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMilestone = _goalType == GoalType.milestone;

    String targetStr = '';
    if (isMilestone && metric.milestoneStartValue != null) {
      final baseFormatted = _formatNum(metric.milestoneStartValue!);
      final targetFormatted = _formatTargetDisplay(metric);
      targetStr = '$baseFormatted to $targetFormatted';
    } else if (metric.targetCondition == GoalCondition.between) {
      final minFormatted = metric.minTarget != null ? _formatNum(metric.minTarget!) : '—';
      final maxFormatted = metric.maxTarget != null ? _formatNum(metric.maxTarget!) : '—';
      targetStr = '$minFormatted to $maxFormatted';
    } else {
      final targetFormatted = _formatTargetDisplay(metric);
      targetStr = targetFormatted;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _showAddOrEditMetricModal(metric),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (_stagedMetrics.length > 1) ...[
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Text(
                        '#$index',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Row 1: Title (left), Formula (right)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),

                      // Row 2: Display pattern cards (left), Target & basevalue (bottom right)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            child: _buildDisplayPatternCards(context, metric, accent),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            targetStr,
                            textAlign: TextAlign.right,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTargetDisplay(_MetricStagingItem metric) {
    if (metric.targetCondition == GoalCondition.between) {
      final minStr = metric.minTarget != null ? _formatNum(metric.minTarget!) : '?';
      final maxStr = metric.maxTarget != null ? _formatNum(metric.maxTarget!) : '?';
      return '$minStr – $maxStr';
    }
    final prefix = metric.targetCondition == GoalCondition.atMost ? '≤ ' : '≥ ';
    final val = metric.targetValue ?? (metric.targetCondition == GoalCondition.atMost ? metric.maxTarget : metric.minTarget);
    final valStr = val != null ? _formatNum(val) : '?';
    return '$prefix$valStr';
  }

  Widget _buildDisplayPatternCards(BuildContext context, _MetricStagingItem metric, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    String raw = metric.displayFormat?.trim() ?? '';
    if (raw.contains('[') || raw.contains(']')) {
      raw = raw
          .replaceAll(RegExp(r'\[(?:SUM|AVG|COUNT|MIN|MAX)\([^\]]+\)\]'), '{value}')
          .replaceAll('[value]', '{value}')
          .replaceAll('[maxTarget]', '{target_high}')
          .replaceAll('[minTarget]', '{target_low}')
          .replaceAll('[target]', '{target_low}')
          .replaceAll('[target_low]', '{target_low}')
          .replaceAll('[target_high]', '{target_high}')
          .replaceAll('<=', '≤')
          .replaceAll('>=', '≥');
      raw = raw.replaceAll(RegExp(r'\[[^\]]*\]'), '');
      raw = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (!raw.contains('{value}')) {
        raw = '{value} $raw'.trim();
      }
    }
    if (raw.isEmpty) {
      if (metric.targetCondition == GoalCondition.between) {
        raw = '{value} / {target_low} - {target_high}';
      } else if (metric.targetCondition == GoalCondition.atMost) {
        raw = '{value} / ≤ {target_low}';
      } else {
        raw = '{value} / ≥ {target_low}';
      }
    }

    final matches = RegExp(r'\{value\}|\{target_low\}|\{target_min\}|\{target\}|\{target_high\}|\{target_max\}').allMatches(raw);
    final chips = <Widget>[];
    int lastEnd = 0;

    for (final m in matches) {
      if (m.start > lastEnd) {
        final text = raw.substring(lastEnd, m.start);
        chips.add(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }

      final matchStr = m.group(0);
      Color bgColor;
      Color borderColor;
      Color fgColor;
      String label;

      if (matchStr == '{value}') {
        bgColor = accentColor.withValues(alpha: 0.14);
        borderColor = accentColor.withValues(alpha: 0.4);
        fgColor = accentColor;
        label = 'Metric';
      } else if (matchStr == '{target_high}' || matchStr == '{target_max}') {
        bgColor = colorScheme.tertiaryContainer.withValues(alpha: 0.4);
        borderColor = colorScheme.outlineVariant.withValues(alpha: 0.4);
        fgColor = colorScheme.onTertiaryContainer;
        label = 'Target High';
      } else {
        bgColor = colorScheme.secondaryContainer.withValues(alpha: 0.4);
        borderColor = colorScheme.outlineVariant.withValues(alpha: 0.4);
        fgColor = colorScheme.onSecondaryContainer;
        label = 'Target Low';
      }

      chips.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor, width: 0.8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: fgColor,
            ),
          ),
        ),
      );
      lastEnd = m.end;
    }

    if (lastEnd < raw.length) {
      final text = raw.substring(lastEnd);
      chips.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 3,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: chips,
    );
  }

  /// Builds live plain-English goal summary banner.
  Widget _buildLiveSummaryBanner(BuildContext context, Color accent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final summary = _generateLiveSummary();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 14.0),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              summary,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _MetricTokenType {
  metric,
  targetLow,
  targetHigh,
  text,
}

class _MetricFormatToken {
  final String id;
  final _MetricTokenType type;
  String text;

  _MetricFormatToken({
    required this.id,
    required this.type,
    this.text = '',
  });
}

class _MetricDisplayFormatBuilder extends StatefulWidget {
  final String? initialFormat;
  final ValueChanged<String> onFormatChanged;
  final Color accentColor;
  final GoalCondition condition;
  final double? sampleTargetLow;
  final double? sampleTargetHigh;
  final double? sampleTarget;
  final double? sampleValue;

  const _MetricDisplayFormatBuilder({
    super.key,
    required this.initialFormat,
    required this.onFormatChanged,
    required this.accentColor,
    this.condition = GoalCondition.atLeast,
    this.sampleTargetLow,
    this.sampleTargetHigh,
    this.sampleTarget,
    this.sampleValue,
  });

  @override
  State<_MetricDisplayFormatBuilder> createState() => _MetricDisplayFormatBuilderState();
}

class _MetricDisplayFormatBuilderState extends State<_MetricDisplayFormatBuilder> {
  final List<_MetricFormatToken> _tokens = [];
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, FocusNode> _focusNodes = {};

  @override
  void initState() {
    super.initState();
    _parseInitialTokens(widget.initialFormat);
  }

  void _parseInitialTokens(String? format) {
    _disposeControllers();
    _tokens.clear();

    String raw = format?.trim() ?? '';
    if (raw.contains('[') || raw.contains(']')) {
      raw = raw
          .replaceAll(RegExp(r'\[(?:SUM|AVG|COUNT|MIN|MAX)\([^\]]+\)\]'), '{value}')
          .replaceAll('[value]', '{value}')
          .replaceAll('[maxTarget]', '{target_high}')
          .replaceAll('[minTarget]', '{target_low}')
          .replaceAll('[target]', '{target_low}')
          .replaceAll('[target_low]', '{target_low}')
          .replaceAll('[target_high]', '{target_high}')
          .replaceAll('<=', '≤')
          .replaceAll('>=', '≥');
      raw = raw.replaceAll(RegExp(r'\[[^\]]*\]'), '');
      raw = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (!raw.contains('{value}')) {
        raw = '{value} $raw'.trim();
      }
    }
    if (raw.isEmpty) {
      if (widget.condition == GoalCondition.between) {
        raw = '{value} / {target_low} - {target_high}';
      } else if (widget.condition == GoalCondition.atMost) {
        raw = '{value} / ≤ {target_low}';
      } else {
        raw = '{value} / ≥ {target_low}';
      }
    }

    final matches = RegExp(r'\{value\}|\{target_low\}|\{target_min\}|\{target\}|\{target_high\}|\{target_max\}').allMatches(raw);
    int lastEnd = 0;
    int idCounter = 0;

    for (final m in matches) {
      if (m.start > lastEnd) {
        final text = raw.substring(lastEnd, m.start);
        final id = 'text_${idCounter++}_${DateTime.now().microsecondsSinceEpoch}';
        _tokens.add(_MetricFormatToken(id: id, type: _MetricTokenType.text, text: text));
        _controllers[id] = TextEditingController(text: text);
        _focusNodes[id] = FocusNode();
      }
      final matchStr = m.group(0);
      if (matchStr == '{value}') {
        _tokens.add(_MetricFormatToken(
          id: 'metric_${idCounter++}_${DateTime.now().microsecondsSinceEpoch}',
          type: _MetricTokenType.metric,
        ));
      } else if (matchStr == '{target_high}' || matchStr == '{target_max}') {
        _tokens.add(_MetricFormatToken(
          id: 'target_high_${idCounter++}_${DateTime.now().microsecondsSinceEpoch}',
          type: _MetricTokenType.targetHigh,
        ));
      } else {
        _tokens.add(_MetricFormatToken(
          id: 'target_low_${idCounter++}_${DateTime.now().microsecondsSinceEpoch}',
          type: _MetricTokenType.targetLow,
        ));
      }
      lastEnd = m.end;
    }

    if (lastEnd < raw.length) {
      final text = raw.substring(lastEnd);
      final id = 'text_${idCounter++}_${DateTime.now().microsecondsSinceEpoch}';
      _tokens.add(_MetricFormatToken(id: id, type: _MetricTokenType.text, text: text));
      _controllers[id] = TextEditingController(text: text);
      _focusNodes[id] = FocusNode();
    }
  }

  void _disposeControllers() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    for (final f in _focusNodes.values) {
      f.dispose();
    }
    _controllers.clear();
    _focusNodes.clear();
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _notifyChange() {
    final serialized = _serialize();
    widget.onFormatChanged(serialized);
    setState(() {});
  }

  String _serialize() {
    return _tokens.map((t) {
      switch (t.type) {
        case _MetricTokenType.metric:
          return '{value}';
        case _MetricTokenType.targetLow:
          return '{target_low}';
        case _MetricTokenType.targetHigh:
          return '{target_high}';
        case _MetricTokenType.text:
          return t.text;
      }
    }).join('');
  }

  void _addMetricToken() {
    final id = 'metric_${DateTime.now().microsecondsSinceEpoch}';
    _tokens.add(_MetricFormatToken(id: id, type: _MetricTokenType.metric));
    _notifyChange();
  }

  void _addTargetLowToken() {
    final id = 'target_low_${DateTime.now().microsecondsSinceEpoch}';
    _tokens.add(_MetricFormatToken(id: id, type: _MetricTokenType.targetLow));
    _notifyChange();
  }

  void _addTargetHighToken() {
    final id = 'target_high_${DateTime.now().microsecondsSinceEpoch}';
    _tokens.add(_MetricFormatToken(id: id, type: _MetricTokenType.targetHigh));
    _notifyChange();
  }

  void _insertTextTokenAt(int index, [String initialText = '']) {
    final id = 'text_${DateTime.now().microsecondsSinceEpoch}';
    final token = _MetricFormatToken(id: id, type: _MetricTokenType.text, text: initialText);
    final ctrl = TextEditingController(text: initialText);
    final node = FocusNode();
    _controllers[id] = ctrl;
    _focusNodes[id] = node;

    final clamped = index.clamp(0, _tokens.length);
    _tokens.insert(clamped, token);
    _notifyChange();
    // Do NOT automatically call node.requestFocus() so keyboard does not unexpectedly open.
  }

  void _removeTokenAt(int index) {
    if (index < 0 || index >= _tokens.length) return;
    final token = _tokens.removeAt(index);
    if (token.type == _MetricTokenType.text) {
      _controllers.remove(token.id)?.dispose();
      _focusNodes.remove(token.id)?.dispose();
    }
    _notifyChange();
  }

  void _resetToDefault() {
    _disposeControllers();
    _tokens.clear();
    final now = DateTime.now().microsecondsSinceEpoch;

    _tokens.add(_MetricFormatToken(id: 'metric_$now', type: _MetricTokenType.metric));

    if (widget.condition == GoalCondition.between) {
      final idText1 = 'text_${now + 1}';
      final idTargetLow = 'target_low_${now + 2}';
      final idText2 = 'text_${now + 3}';
      final idTargetHigh = 'target_high_${now + 4}';

      _tokens.add(_MetricFormatToken(id: idText1, type: _MetricTokenType.text, text: ' / '));
      _controllers[idText1] = TextEditingController(text: ' / ');
      _focusNodes[idText1] = FocusNode();

      _tokens.add(_MetricFormatToken(id: idTargetLow, type: _MetricTokenType.targetLow));

      _tokens.add(_MetricFormatToken(id: idText2, type: _MetricTokenType.text, text: ' - '));
      _controllers[idText2] = TextEditingController(text: ' - ');
      _focusNodes[idText2] = FocusNode();

      _tokens.add(_MetricFormatToken(id: idTargetHigh, type: _MetricTokenType.targetHigh));
    } else if (widget.condition == GoalCondition.atMost) {
      final idText = 'text_${now + 1}';
      final idTargetLow = 'target_low_${now + 2}';

      _tokens.add(_MetricFormatToken(id: idText, type: _MetricTokenType.text, text: ' / ≤ '));
      _controllers[idText] = TextEditingController(text: ' / ≤ ');
      _focusNodes[idText] = FocusNode();

      _tokens.add(_MetricFormatToken(id: idTargetLow, type: _MetricTokenType.targetLow));
    } else {
      // atLeast
      final idText = 'text_${now + 1}';
      final idTargetLow = 'target_low_${now + 2}';

      _tokens.add(_MetricFormatToken(id: idText, type: _MetricTokenType.text, text: ' / ≥ '));
      _controllers[idText] = TextEditingController(text: ' / ≥ ');
      _focusNodes[idText] = FocusNode();

      _tokens.add(_MetricFormatToken(id: idTargetLow, type: _MetricTokenType.targetLow));
    }

    _notifyChange();
  }

  void _clearAll() {
    _disposeControllers();
    _tokens.clear();
    _notifyChange();
  }

  String _formatPreview() {
    final val = widget.sampleValue ?? 650;
    final tLow = widget.sampleTargetLow ?? widget.sampleTarget ?? 2000;
    final tHigh = widget.sampleTargetHigh ?? 3000;
    final formattedVal = (val % 1 == 0) ? val.toInt().toString() : val.toStringAsFixed(1);
    final formattedTLow = (tLow % 1 == 0) ? tLow.toInt().toString() : tLow.toStringAsFixed(1);
    final formattedTHigh = (tHigh % 1 == 0) ? tHigh.toInt().toString() : tHigh.toStringAsFixed(1);

    var res = _serialize();
    res = res.replaceAll('{value}', formattedVal);
    res = res.replaceAll('{target_low}', formattedTLow);
    res = res.replaceAll('{target_min}', formattedTLow);
    res = res.replaceAll('{target}', formattedTLow);
    res = res.replaceAll('{target_high}', formattedTHigh);
    res = res.replaceAll('{target_max}', formattedTHigh);
    return res.isEmpty ? '—' : res;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent = widget.accentColor;

    final chips = <Widget>[];

    if (_tokens.isEmpty) {
      chips.add(
        _buildInsertButton(
          atIndex: 0,
          tooltip: 'Add text',
        ),
      );
    } else {
      // 1. Insertion button at the beginning if first token is not text
      if (_tokens.first.type != _MetricTokenType.text) {
        chips.add(
          _buildInsertButton(
            atIndex: 0,
            tooltip: 'Add text at beginning',
          ),
        );
      }

      // 2. Iterate tokens
      for (int i = 0; i < _tokens.length; i++) {
        final token = _tokens[i];
        if (token.type == _MetricTokenType.text) {
          chips.add(_buildEditableTextChip(token, i));
        } else {
          chips.add(_buildTokenChip(token, i));
        }

        // Insert "+" button between tokens if not consecutive text tokens
        if (token.type != _MetricTokenType.text &&
            i < _tokens.length - 1 &&
            _tokens[i + 1].type != _MetricTokenType.text) {
          chips.add(
            _buildInsertButton(
              atIndex: i + 1,
              tooltip: 'Insert text',
            ),
          );
        }
      }

      // 3. Insertion button at the end if last token is not text
      if (_tokens.last.type != _MetricTokenType.text) {
        chips.add(
          _buildInsertButton(
            atIndex: _tokens.length,
            tooltip: 'Add text at end',
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Display Format',
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: _resetToDefault,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: Text('Default', style: TextStyle(fontSize: 12, color: accent)),
                ),
                TextButton(
                  onPressed: _clearAll,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: Text('Clear', style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Available Tokens Tray: Metric, Target Low, Target High
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Row(
            children: [
              Icon(Icons.touch_app_outlined, size: 14, color: accent),
              const SizedBox(width: 4),
              Text(
                'Tokens:',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: _addMetricToken,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accent.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 12, color: accent),
                      const SizedBox(width: 3),
                      Text(
                        'Metric',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              InkWell(
                onTap: _addTargetLowToken,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 12, color: colorScheme.onSecondaryContainer),
                      const SizedBox(width: 3),
                      Text(
                        'Target Low',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              InkWell(
                onTap: _addTargetHighToken,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 12, color: colorScheme.onTertiaryContainer),
                      const SizedBox(width: 3),
                      Text(
                        'Target High',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Format Pattern Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: chips,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Live Preview Row
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.visibility_outlined, size: 15, color: colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                'Preview: ',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Expanded(
                child: Text(
                  _formatPreview(),
                  style: textTheme.bodySmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInsertButton({required int atIndex, String? tooltip}) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = widget.accentColor;

    return Tooltip(
      message: tooltip ?? 'Add text',
      child: InkWell(
        onTap: () => _insertTextTokenAt(atIndex),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              width: 1,
            ),
          ),
          child: Icon(
            Icons.add,
            size: 13,
            color: accent,
          ),
        ),
      ),
    );
  }

  Widget _buildTokenChip(_MetricFormatToken token, int index) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = widget.accentColor;

    Color bgColor;
    Color borderColor;
    Color fgColor;
    String label;
    IconData icon;

    switch (token.type) {
      case _MetricTokenType.metric:
        bgColor = accent.withValues(alpha: 0.16);
        borderColor = accent.withValues(alpha: 0.5);
        fgColor = accent;
        label = 'Metric';
        icon = Icons.show_chart_rounded;
        break;
      case _MetricTokenType.targetLow:
        bgColor = colorScheme.secondaryContainer.withValues(alpha: 0.5);
        borderColor = colorScheme.outlineVariant.withValues(alpha: 0.6);
        fgColor = colorScheme.onSecondaryContainer;
        label = 'Target Low';
        icon = Icons.flag_outlined;
        break;
      case _MetricTokenType.targetHigh:
        bgColor = colorScheme.tertiaryContainer.withValues(alpha: 0.5);
        borderColor = colorScheme.outlineVariant.withValues(alpha: 0.6);
        fgColor = colorScheme.onTertiaryContainer;
        label = 'Target High';
        icon = Icons.outlined_flag_rounded;
        break;
      case _MetricTokenType.text:
        return const SizedBox.shrink();
    }

    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 14,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: fgColor,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () => _removeTokenAt(index),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: Icon(
                Icons.close,
                size: 13,
                color: fgColor.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableTextChip(_MetricFormatToken token, int index) {
    final colorScheme = Theme.of(context).colorScheme;
    final controller = _controllers[token.id] ??= TextEditingController(text: token.text);
    final focusNode = _focusNodes[token.id] ??= FocusNode();

    final textLen = controller.text.length;
    final estimatedWidth = (textLen * 8.5 + 44.0).clamp(44.0, 200.0);

    return Container(
      height: 32,
      constraints: BoxConstraints(minWidth: estimatedWidth),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: focusNode.hasFocus ? widget.accentColor : colorScheme.outlineVariant.withValues(alpha: 0.7),
          width: focusNode.hasFocus ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          IntrinsicWidth(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                filled: false,
                fillColor: Colors.transparent,
                hintText: 'text',
                hintStyle: TextStyle(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              ),
              onChanged: (val) {
                token.text = val;
                _notifyChange();
              },
            ),
          ),
          const SizedBox(width: 2),
          InkWell(
            onTap: () => _removeTokenAt(index),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: Icon(
                Icons.close,
                size: 13,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
