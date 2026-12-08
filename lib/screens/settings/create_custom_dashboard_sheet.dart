import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../models/custom_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../services/custom_dashboard_service.dart';
import '../../services/home_layout_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/custom_dashboard_calculator.dart';
import '../../utils/goal_evaluator.dart';
import '../../widgets/info_tooltip_icon.dart';

class _MetricDraft {
  String id;
  String name;
  String op;
  String? fieldLabel;

  _MetricDraft({
    required this.id,
    this.name = '',
    this.op = 'COUNT',
    this.fieldLabel,
  });
}

/// Modal bottom sheet for creating or editing a goal-free [CustomDashboardConfig].
class CreateCustomDashboardSheet extends StatefulWidget {
  final CustomDashboardConfig? existing;
  final String? initialTemplateId;
  final List<String> initialTemplateIds;

  const CreateCustomDashboardSheet({
    super.key,
    this.existing,
    this.initialTemplateId,
    this.initialTemplateIds = const [],
  });

  /// Opens the sheet and returns the saved [CustomDashboardConfig], if any.
  static Future<CustomDashboardConfig?> show(
    BuildContext context, {
    CustomDashboardConfig? existing,
    String? initialTemplateId,
    List<String> initialTemplateIds = const [],
  }) {
    final templatesBloc = context.read<TemplatesBloc>();
    TagsBloc? tagsBloc;
    try {
      tagsBloc = context.read<TagsBloc>();
    } catch (_) {}

    return showModalBottomSheet<CustomDashboardConfig>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
        ],
        child: CreateCustomDashboardSheet(
          existing: existing,
          initialTemplateId: initialTemplateId,
          initialTemplateIds: initialTemplateIds,
        ),
      ),
    );
  }

  @override
  State<CreateCustomDashboardSheet> createState() =>
      _CreateCustomDashboardSheetState();
}

class _CreateCustomDashboardSheetState
    extends State<CreateCustomDashboardSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late CustomDashboardVariant _variant;
  late final List<String> _templateIds;
  GoalFrequency? _frequency;
  late TagMultiMode _tagMultiMode;
  late List<String> _selectedTags;
  late bool _includeOverdue;
  bool _pinToHome = true;
  late List<_MetricDraft> _metricDrafts;

  late final String _initialTitle;
  late final CustomDashboardVariant _initialVariant;
  late final GoalFrequency? _initialFrequency;
  late final TagMultiMode _initialTagMultiMode;
  late final Set<String> _initialSelectedTags;
  late final bool _initialIncludeOverdue;
  late final bool _initialPinToHome;
  late final String _initialMetricsSignature;
  bool _lastDirtyState = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _templateIds = ex.effectiveTemplateIds;
    } else if (widget.initialTemplateIds.isNotEmpty) {
      _templateIds = List<String>.from(widget.initialTemplateIds);
    } else if (widget.initialTemplateId != null) {
      _templateIds = [widget.initialTemplateId!];
    } else {
      _templateIds = const [];
    }

    _variant = ex?.variant ?? CustomDashboardVariant.composition;
    _frequency = ex != null ? ex.frequency : GoalFrequency.monthly;
    _tagMultiMode = ex?.tagMultiMode ?? TagMultiMode.primaryOnly;
    _selectedTags = List<String>.from(ex?.selectedTags ?? const []);
    _includeOverdue = ex?.includeOverdue ?? true;
    _pinToHome = ex == null
        ? true
        : HomeLayoutService.isCustomDashboardAdded(ex.id);

    String defaultTitle = ex?.title ?? '';
    if (ex == null) {
      final templates = context.read<TemplatesBloc>().state.templates;
      defaultTitle = _defaultTitleForTemplates(_templateIds, templates);
    }
    _titleCtrl = TextEditingController(text: defaultTitle);

    final initialMetrics = ex?.effectiveMetrics ??
        [
          const GoalMetricDefinition(
            id: 'm1',
            name: '',
            formula: 'COUNT',
            targetCondition: GoalCondition.atLeast,
          ),
        ];
    _metricDrafts = initialMetrics.map(_draftFromMetric).toList();
    if (_templateIds.length != 1) {
      _metricDrafts = [_MetricDraft(id: 'm1', op: 'COUNT')];
    }

    _initialTitle = defaultTitle.trim();
    _initialVariant = _variant;
    _initialFrequency = _frequency;
    _initialTagMultiMode = _tagMultiMode;
    _initialSelectedTags = Set<String>.from(_selectedTags);
    _initialIncludeOverdue = _includeOverdue;
    _initialPinToHome = _pinToHome;
    _initialMetricsSignature = _metricsSignature();
    _titleCtrl.addListener(_onTitleChanged);
  }

  void _onTitleChanged() {
    final dirty = _hasUnsavedChanges;
    if (dirty != _lastDirtyState && mounted) {
      setState(() => _lastDirtyState = dirty);
    }
  }

  String _metricsSignature() {
    return _metricDrafts
        .map((d) => '${d.id}|${d.name.trim()}|${d.op}|${d.fieldLabel ?? ''}')
        .join(';;');
  }

  bool get _hasUnsavedChanges {
    if (_titleCtrl.text.trim() != _initialTitle) return true;
    if (_variant != _initialVariant) return true;
    if (_frequency != _initialFrequency) return true;
    if (_tagMultiMode != _initialTagMultiMode) return true;
    if (_includeOverdue != _initialIncludeOverdue) return true;
    if (_pinToHome != _initialPinToHome) return true;
    if (_selectedTags.length != _initialSelectedTags.length ||
        !_selectedTags.every(_initialSelectedTags.contains)) {
      return true;
    }
    if (_metricsSignature() != _initialMetricsSignature) return true;
    return false;
  }

  Future<void> _handleClose() async {
    if (!_hasUnsavedChanges) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard changes?'),
        content: Text(
          widget.existing == null
              ? 'Your new dashboard has not been created yet.'
              : 'Your changes to this dashboard will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (shouldDiscard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _titleCtrl.removeListener(_onTitleChanged);
    _titleCtrl.dispose();
    super.dispose();
  }

  String _defaultTitleForTemplates(List<String> tids, List<Template> templates) {
    if (tids.isEmpty) return 'Multi-Category';
    final names = <String>[];
    for (final id in tids) {
      for (final t in templates) {
        if (t.id == id) {
          names.add(t.name);
          break;
        }
      }
    }
    if (names.isEmpty) return 'Custom Dashboard';
    if (names.length <= 2) return names.join(' + ');
    return '${names.length} Categories';
  }

  _MetricDraft _draftFromMetric(GoalMetricDefinition m) {
    final f = m.formula.trim();
    if (f.toUpperCase() == 'COUNT') {
      return _MetricDraft(id: m.id, name: m.name, op: 'COUNT');
    }
    final open = f.indexOf('(');
    final close = f.lastIndexOf(')');
    if (open > 0 && close > open) {
      return _MetricDraft(
        id: m.id,
        name: m.name,
        op: f.substring(0, open).trim().toUpperCase(),
        fieldLabel: f.substring(open + 1, close).trim(),
      );
    }
    return _MetricDraft(id: m.id, name: m.name, op: 'SUM');
  }

  List<({String label, String? unit})> _numericFields(Template? template) {
    if (template == null) return const [];
    final labels = GoalEvaluator.extractFieldLabels(template);
    final units = <int, String?>{
      1: template.unit1Label,
      2: template.unit2Label,
      3: template.unit3Label,
      4: template.unit4Label,
      5: template.unit5Label,
      6: template.unit6Label,
      7: template.unit7Label,
      8: template.unit8Label,
      9: template.unit9Label,
      10: template.unit10Label,
    };
    return [
      for (final entry in labels.entries)
        (label: entry.value, unit: units[entry.key]),
    ];
  }

  String _formulaForDraft(
    _MetricDraft d,
    List<({String label, String? unit})> fields,
  ) {
    if (_templateIds.length != 1 || d.op == 'COUNT' || fields.isEmpty) {
      return 'COUNT';
    }
    final field = d.fieldLabel != null &&
            fields.any((f) => f.label == d.fieldLabel)
        ? d.fieldLabel!
        : fields.first.label;
    return '${d.op}($field)';
  }

  String? _unitForDraft(
    _MetricDraft d,
    List<({String label, String? unit})> fields,
  ) {
    if (_templateIds.length != 1 || d.op == 'COUNT' || fields.isEmpty) {
      return null;
    }
    final field = d.fieldLabel != null &&
            fields.any((f) => f.label == d.fieldLabel)
        ? d.fieldLabel!
        : fields.first.label;
    for (final f in fields) {
      if (f.label == field) return f.unit;
    }
    return null;
  }

  Future<void> _save(List<Template> templates) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    Template? singleTemplate;
    if (_templateIds.length == 1) {
      for (final t in templates) {
        if (t.id == _templateIds.first) {
          singleTemplate = t;
          break;
        }
      }
    }
    final fields = _numericFields(singleTemplate);
    final draftsToSave = _templateIds.length != 1
        ? [_MetricDraft(id: 'm1', op: 'COUNT')]
        : _metricDrafts;

    final metrics = <GoalMetricDefinition>[
      for (int i = 0; i < draftsToSave.length; i++)
        GoalMetricDefinition(
          id: draftsToSave[i].id,
          name: draftsToSave[i].name.trim(),
          formula: _formulaForDraft(draftsToSave[i], fields),
          targetCondition: GoalCondition.atLeast,
          displayFormat: _unitForDraft(draftsToSave[i], fields),
        ),
    ];

    final isEdit = widget.existing != null;
    final cfg = CustomDashboardConfig(
      id: widget.existing?.id ?? CustomDashboardService.generateId(),
      title: _titleCtrl.text.trim(),
      templateId: _templateIds.length == 1 ? _templateIds.first : null,
      templateIds: _templateIds,
      variant: _variant,
      formula: metrics.first.formula,
      unitLabel: metrics.first.displayFormat,
      metrics: metrics,
      frequency: _frequency,
      tagMultiMode: _tagMultiMode,
      selectedTags: _variant == CustomDashboardVariant.composition
          ? _selectedTags
          : const [],
      includeOverdue: _includeOverdue,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    if (isEdit) {
      await CustomDashboardService.updateDashboard(cfg);
    } else {
      await CustomDashboardService.addDashboard(cfg);
    }

    if (_pinToHome) {
      await HomeLayoutService.addCustomDashboardSection(
        cfg.id,
        title: cfg.title,
      );
    } else if (isEdit) {
      await HomeLayoutService.removeCustomDashboardSection(cfg.id);
    }

    if (mounted) Navigator.of(context).pop(cfg);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final templates = context.watch<TemplatesBloc>().state.templates;

    Template? primaryTemplate;
    if (_templateIds.isNotEmpty) {
      for (final t in templates) {
        if (t.id == _templateIds.first) {
          primaryTemplate = t;
          break;
        }
      }
    }
    final isMultiCategory = _templateIds.length != 1;
    final accentColor = (!isMultiCategory && primaryTemplate?.colorSeed != null)
        ? Color(primaryTemplate!.colorSeed!)
        : cs.primary;

    final fields =
        isMultiCategory ? const <({String label, String? unit})>[] : _numericFields(primaryTemplate);
    final availableOps = isMultiCategory
        ? const ['COUNT']
        : <String>[
            'COUNT',
            if (fields.isNotEmpty) ...[
              'SUM',
              if (_variant == CustomDashboardVariant.summary) ...[
                'AVG',
                'LATEST',
              ],
            ],
          ];

    // Collect non-system tags across all selected categories, deduplicated.
    final categoryTags = <String>[];
    final seenLower = <String>{};
    try {
      final tagsState = context.watch<TagsBloc>().state;
      final idsToScan = _templateIds.isNotEmpty
          ? _templateIds
          : templates.map((t) => t.id).toList();
      for (final tid in idsToScan) {
        for (final t in tagsState.tagsForTemplate(tid)) {
          final name = t.name.trim();
          if (name.isEmpty || CustomDashboardCalculator.isSystemTag(name)) {
            continue;
          }
          if (seenLower.add(name.toLowerCase())) {
            categoryTags.add(name);
          }
        }
      }
    } catch (_) {}

    final subtitleLabel = _defaultTitleForTemplates(_templateIds, templates);

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleClose();
        }
      },
      child: Material(
        color: cs.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(styles.radiusLarge),
        ),
        clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            styles.spacingMedium,
            styles.spacingMedium,
            styles.spacingMedium,
            MediaQuery.viewInsetsOf(context).bottom + styles.spacingMedium,
          ),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: accentColor.withValues(alpha: 0.16),
                        child: (!isMultiCategory &&
                                primaryTemplate?.icon != null)
                            ? Text(
                                primaryTemplate!.icon!,
                                style: const TextStyle(fontSize: 16),
                              )
                            : Icon(
                                isMultiCategory
                                    ? Icons.layers_outlined
                                    : Icons.dashboard_customize_outlined,
                                size: 18,
                                color: accentColor,
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.existing == null
                                  ? 'New Custom Dashboard'
                                  : 'Edit Custom Dashboard',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: cs.onSurface,
                              ),
                            ),
                            Text(
                              subtitleLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: accentColor,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('custom_dash_close_button'),
                        onPressed: _handleClose,
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  SizedBox(height: styles.spacingMedium),
                  TextFormField(
                    key: const Key('custom_dash_title_field'),
                    controller: _titleCtrl,
                    decoration: InputDecoration(
                      labelText: 'Dashboard Name',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(styles.radiusMedium),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(styles.radiusMedium),
                        borderSide: BorderSide(color: accentColor, width: 1.6),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                  ),
                  SizedBox(height: styles.spacingMedium),
                  Text(
                    'Type',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final v in CustomDashboardVariant.values)
                        ChoiceChip(
                          label: Text(v.label),
                          selected: _variant == v,
                          selectedColor: accentColor.withValues(alpha: 0.2),
                          onSelected: (_) => setState(() => _variant = v),
                        ),
                    ],
                  ),
                  SizedBox(height: styles.spacingMedium),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isMultiCategory ? 'Metric' : 'Metrics',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                      if (!isMultiCategory)
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: accentColor),
                          onPressed: () {
                            setState(() {
                              _metricDrafts.add(
                                _MetricDraft(
                                  id: 'm${_metricDrafts.length + 1}',
                                  op: availableOps.contains('SUM')
                                      ? 'SUM'
                                      : 'COUNT',
                                ),
                              );
                            });
                          },
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add Metric'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (isMultiCategory)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(styles.radiusMedium),
                        border: Border.all(
                          color: cs.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.functions_rounded, size: 18, color: accentColor),
                          const SizedBox(width: 8),
                          Text(
                            'COUNT (Multi-Category)',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (int i = 0; i < _metricDrafts.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _buildMetricDraftRow(
                        _metricDrafts[i],
                        index: i,
                        showNameAndRemove: _metricDrafts.length > 1,
                        availableOps: availableOps,
                        fields: fields,
                        styles: styles,
                      ),
                    ],
                  SizedBox(height: styles.spacingMedium),
                  Text(
                    'Period',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final freq in GoalFrequency.values)
                        ChoiceChip(
                          label: Text(freq.label),
                          selected: _frequency == freq,
                          selectedColor: accentColor.withValues(alpha: 0.2),
                          onSelected: (_) => setState(() => _frequency = freq),
                        ),
                      if (_variant != CustomDashboardVariant.upcoming)
                        ChoiceChip(
                          label: const Text('All Time'),
                          selected: _frequency == null,
                          selectedColor: accentColor.withValues(alpha: 0.2),
                          onSelected: (_) => setState(() => _frequency = null),
                        ),
                    ],
                  ),
                  if (_variant == CustomDashboardVariant.composition) ...[
                    if (categoryTags.isNotEmpty) ...[
                      SizedBox(height: styles.spacingMedium),
                      Row(
                        children: [
                          Text(
                            'Tags',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const InfoTooltipIcon(
                            message:
                                'Leave unselected to include all non-system tags.',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final tag in categoryTags)
                            FilterChip(
                              label: Text(tag),
                              selected: _selectedTags.contains(tag),
                              selectedColor: accentColor.withValues(alpha: 0.2),
                              visualDensity: VisualDensity.compact,
                              onSelected: (sel) {
                                setState(() {
                                  if (sel) {
                                    _selectedTags.add(tag);
                                  } else {
                                    _selectedTags.remove(tag);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ],
                    SizedBox(height: styles.spacingMedium),
                    Row(
                      children: [
                        Text(
                          'Multi-Tag Mode',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const InfoTooltipIcon(
                          message:
                              'Primary Tag counts each log once using tag order priority. Each Tag counts the log in every selected tag.',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final m in TagMultiMode.values)
                          ChoiceChip(
                            label: Text(m.label),
                            selected: _tagMultiMode == m,
                            selectedColor: accentColor.withValues(alpha: 0.2),
                            onSelected: (_) =>
                                setState(() => _tagMultiMode = m),
                          ),
                      ],
                    ),
                  ],
                  if (_variant == CustomDashboardVariant.upcoming) ...[
                    SizedBox(height: styles.spacingSmall),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: accentColor,
                      title: const Text('Include Overdue'),
                      value: _includeOverdue,
                      onChanged: (v) => setState(() => _includeOverdue = v),
                    ),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: accentColor,
                    title: const Text('Pin to Home'),
                    value: _pinToHome,
                    onChanged: (v) => setState(() => _pinToHome = v),
                  ),
                  SizedBox(height: styles.spacingMedium),
                  FilledButton(
                    key: const Key('custom_dash_save_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accentColor,
                    ),
                    onPressed: () => _save(templates),
                    child: Text(
                      widget.existing == null
                          ? 'Create Dashboard'
                          : 'Save Changes',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildMetricDraftRow(
    _MetricDraft draft, {
    required int index,
    required bool showNameAndRemove,
    required List<String> availableOps,
    required List<({String label, String? unit})> fields,
    required AppStyles styles,
  }) {
    if (!availableOps.contains(draft.op)) {
      draft.op = availableOps.first;
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .outlineVariant
              .withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showNameAndRemove) ...[
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: draft.name,
                    decoration: InputDecoration(
                      labelText: 'Metric ${index + 1} Label',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (v) => draft.name = v,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    setState(() => _metricDrafts.removeAt(index));
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: draft.op,
                  decoration: const InputDecoration(
                    labelText: 'Function',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final op in availableOps)
                      DropdownMenuItem(value: op, child: Text(op)),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => draft.op = val);
                  },
                ),
              ),
              if (draft.op != 'COUNT' && fields.isNotEmpty) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: draft.fieldLabel != null &&
                            fields.any((f) => f.label == draft.fieldLabel)
                        ? draft.fieldLabel
                        : fields.first.label,
                    decoration: const InputDecoration(
                      labelText: 'Field',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final f in fields)
                        DropdownMenuItem(value: f.label, child: Text(f.label)),
                    ],
                    onChanged: (val) => setState(() => draft.fieldLabel = val),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
