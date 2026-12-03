import 'dart:math';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_event.dart';
import '../../database/database.dart';
import '../../models/default_templates.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/display_format_helper.dart';
import '../../utils/formula_evaluator.dart';
import '../../services/category_order_service.dart';
import '../logs/log_card.dart';
import '../tags/tag_manager_modal.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/icon_picker_modal.dart';
import '../../widgets/info_tooltip_icon.dart';
import 'widgets/formula_editor_bottom_sheet.dart';

const List<int> kTemplateColorPalette = [
  0xFF4CAF50, // Green
  0xFF2E7D32, // Dark Green
  0xFF009688, // Teal
  0xFF00BCD4, // Cyan
  0xFF03A9F4, // Light Blue
  0xFF2196F3, // Blue
  0xFF3F51B5, // Indigo
  0xFF673AB7, // Deep Purple
  0xFF9C27B0, // Purple
  0xFFE91E63, // Pink
  0xFFF44336, // Red
  0xFFFF5722, // Deep Orange
  0xFFFF9800, // Orange
  0xFFFFC107, // Amber
  0xFF8BC34A, // Lime
  0xFF607D8B, // Blue Grey
  0xFF795548, // Brown
  0xFFB39DDB, // Lavender
];

enum FormatTokenType {
  numeric,
  unit,
  separator,
}

class FormatToken {
  final String id;
  final FormatTokenType type;
  final int fieldIndex; // 0, 1, 2, 3 for numeric and unit controllers
  final String text; // For separator text or custom token fallback

  const FormatToken({
    required this.id,
    required this.type,
    this.fieldIndex = 0,
    this.text = '',
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormatToken &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type &&
          fieldIndex == other.fieldIndex &&
          text == other.text;

  @override
  int get hashCode => id.hashCode ^ type.hashCode ^ fieldIndex.hashCode ^ text.hashCode;
}

class TokenDragPayload {
  final FormatToken token;
  final int? fromIndex; // null if from available tray, non-null if reordering inside pattern

  const TokenDragPayload({
    required this.token,
    this.fromIndex,
  });
}

class CreateTemplateScreen extends StatefulWidget {
  final Template? existingTemplate;
  final DefaultTemplatePreset? initialPreset;

  const CreateTemplateScreen({
    super.key,
    this.existingTemplate,
    this.initialPreset,
  });

  @override
  State<CreateTemplateScreen> createState() => _CreateTemplateScreenState();
}

class _CreateTemplateScreenState extends State<CreateTemplateScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  final List<TextEditingController> _numLabelControllers = List.generate(
    10,
    (_) => TextEditingController(),
  );

  final List<TextEditingController> _unitLabelControllers = List.generate(
    10,
    (_) => TextEditingController(),
  );
  String _templateType = 'standard';
  bool _allowsSelfGrouping = false;
  int _activeNumerics = 0; 
  String _icon = '📁';
  int _colorSeed = kTemplateColorPalette.first;

  bool _isAuto = true;
  List<FormatToken> _patternTokens = [];
  final Map<String, TextEditingController> _tokenControllers = {};
  final Map<String, FocusNode> _tokenFocusNodes = {};
  Map<int, String> _numFormulas = {};
  Map<int, String> _numAggregations = {};
  Map<int, bool> _numEditable = {};
  Map<int, bool> _numDuration = {};
  List<int?> _slotOriginalIndices = [];
  final Set<int> _deletedOriginalIndices = {};
  Map<int, String> _originalFieldLabels = {};
  List<String>? _allowedChildCategories;
  Map<int, String> _tagDescriptions = {};
  final Map<int, TextEditingController> _tagDescControllers = {};
  List<PresetTag> _categoryTags = [];
  bool _initializedTags = false;
  bool _showDescription = false;

  late final String _initialName;
  late final String _initialDesc;
  late final String _initialIcon;
  late final int _initialColorSeed;
  late final int _initialActiveNumerics;
  late final List<String> _initialNumLabels;
  late final List<String> _initialUnitLabels;
  late final bool _initialAllowsSelfGrouping;
  late final Map<int, String> _initialFormulas;
  late final Map<int, String> _initialAggregations;
  late final Map<int, bool> _initialEditable;
  late final Map<int, bool> _initialDuration;
  late final List<String>? _initialAllowedChildCategories;
  late final Map<int, String> _initialTagDescriptions;
  late List<String> _initialCategoryTagNames;
  late final String _initialPatternString;
  bool _canPopNow = false;

  void _onFieldChanged() {
    if (_isAuto) {
      _syncAutoPattern();
    }
    if (mounted) setState(() {});
  }

  String? _presetFieldsConfig;

  void _applyPreset(DefaultTemplatePreset preset) {
    _presetFieldsConfig = preset.fieldsConfigJson;
    _nameController.text = preset.name;
    _descController.text = preset.description;
    _showDescription = preset.description.trim().isNotEmpty;
    _icon = preset.icon;
    _colorSeed = preset.colorSeed;
    _templateType = preset.templateType;
    _allowsSelfGrouping = preset.allowsSelfGrouping;

    for (var c in _numLabelControllers) {
      c.text = '';
    }
    for (var c in _unitLabelControllers) {
      c.text = '';
    }

    final numericLabels = [
      preset.numeric1Label,
      preset.numeric2Label,
      preset.numeric3Label,
      preset.numeric4Label,
      preset.numeric5Label,
      preset.numeric6Label,
      preset.numeric7Label,
      preset.numeric8Label,
      preset.numeric9Label,
      preset.numeric10Label,
    ];
    final unitLabels = [
      preset.unit1Label,
      preset.unit2Label,
      preset.unit3Label,
      preset.unit4Label,
      preset.unit5Label,
      preset.unit6Label,
      preset.unit7Label,
      preset.unit8Label,
      preset.unit9Label,
      preset.unit10Label,
    ];

    int active = 0;
    for (int i = 0; i < 10; i++) {
      final nLabel = numericLabels[i];
      final uLabel = unitLabels[i];
      if (nLabel != null && nLabel.isNotEmpty) {
        active = i + 1;
        _numLabelControllers[i].text = nLabel;
        _unitLabelControllers[i].text = uLabel ?? '';
      }
    }
    _activeNumerics = active;

    // Apply formulas, aggregations, editable, allowedChildCategories, tagDescriptions
    if (preset.fieldsConfigJson != null && preset.fieldsConfigJson!.trim().isNotEmpty) {
      _numFormulas = FormulaEvaluator.parseFormulasFromConfig(preset.fieldsConfigJson);
      _numAggregations = FormulaEvaluator.parseAggregationsFromConfig(preset.fieldsConfigJson);
      _numEditable = FormulaEvaluator.parseEditableFromConfig(preset.fieldsConfigJson);
      _allowedChildCategories = FormulaEvaluator.parseAllowedChildCategoriesFromConfig(preset.fieldsConfigJson);
      _tagDescriptions = FormulaEvaluator.parseTagDescriptionsFromConfig(preset.fieldsConfigJson);
    } else {
      _numFormulas = preset.formulas != null ? Map<int, String>.from(preset.formulas!) : {};
      _numAggregations = {};
      _numEditable = {};
      _allowedChildCategories = null;
      _tagDescriptions = {};
    }

    for (int i = 1; i <= 5; i++) {
      if (_tagDescControllers.containsKey(i)) {
        _tagDescControllers[i]!.text = _tagDescriptions[i] ?? '';
      }
    }

    _categoryTags = preset.defaultTags
        .map((t) => PresetTag(t.name, t.icon))
        .toList();

    if (preset.displayFormat != null && preset.displayFormat!.trim().isNotEmpty) {
      final autoFormat = DisplayFormatHelper.generateDefaultFormat(
        numericLabels: _numLabelControllers.map((c) => c.text.trim()).toList(),
        unitLabels: _unitLabelControllers.map((c) => c.text.trim()).toList(),
        activeCount: _activeNumerics,
      );
      if (preset.displayFormat!.trim() == autoFormat.trim()) {
        _isAuto = true;
        _syncAutoPattern();
      } else {
        _isAuto = false;
        _parseFormatToTokens(preset.displayFormat!);
      }
    } else {
      _isAuto = true;
      _syncAutoPattern();
    }

    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onFieldChanged);
    for (var c in _numLabelControllers) {
      c.addListener(_onFieldChanged);
    }
    for (var c in _unitLabelControllers) {
      c.addListener(_onFieldChanged);
    }

    if (widget.existingTemplate != null) {
      final t = widget.existingTemplate!;
      _nameController.text = t.name;
      _descController.text = t.description ?? '';
      _showDescription = (t.description ?? '').trim().isNotEmpty;
      _templateType = t.templateType;
      _allowsSelfGrouping = t.allowsSelfGrouping;
      _icon = t.icon ?? '📁';
      _colorSeed = t.colorSeed ?? kTemplateColorPalette.first;
      
      if (t.numeric1Label != null) { _activeNumerics = 1; _numLabelControllers[0].text = t.numeric1Label!; _unitLabelControllers[0].text = t.unit1Label ?? ''; }
      if (t.numeric2Label != null) { _activeNumerics = 2; _numLabelControllers[1].text = t.numeric2Label!; _unitLabelControllers[1].text = t.unit2Label ?? ''; }
      if (t.numeric3Label != null) { _activeNumerics = 3; _numLabelControllers[2].text = t.numeric3Label!; _unitLabelControllers[2].text = t.unit3Label ?? ''; }
      if (t.numeric4Label != null) { _activeNumerics = 4; _numLabelControllers[3].text = t.numeric4Label!; _unitLabelControllers[3].text = t.unit4Label ?? ''; }
      if (t.numeric5Label != null) { _activeNumerics = 5; _numLabelControllers[4].text = t.numeric5Label!; _unitLabelControllers[4].text = t.unit5Label ?? ''; }
      if (t.numeric6Label != null) { _activeNumerics = 6; _numLabelControllers[5].text = t.numeric6Label!; _unitLabelControllers[5].text = t.unit6Label ?? ''; }
      if (t.numeric7Label != null) { _activeNumerics = 7; _numLabelControllers[6].text = t.numeric7Label!; _unitLabelControllers[6].text = t.unit7Label ?? ''; }
      if (t.numeric8Label != null) { _activeNumerics = 8; _numLabelControllers[7].text = t.numeric8Label!; _unitLabelControllers[7].text = t.unit8Label ?? ''; }
      if (t.numeric9Label != null) { _activeNumerics = 9; _numLabelControllers[8].text = t.numeric9Label!; _unitLabelControllers[8].text = t.unit9Label ?? ''; }
      if (t.numeric10Label != null) { _activeNumerics = 10; _numLabelControllers[9].text = t.numeric10Label!; _unitLabelControllers[9].text = t.unit10Label ?? ''; }

      _slotOriginalIndices = List.generate(_activeNumerics, (i) => i + 1);
      _originalFieldLabels = {
        for (int i = 0; i < _activeNumerics; i++)
          if (_numLabelControllers[i].text.trim().isNotEmpty) i + 1: _numLabelControllers[i].text.trim()
      };

      _numFormulas = FormulaEvaluator.parseFormulasFromConfig(t.fieldsConfigJson);
      _numAggregations = FormulaEvaluator.parseAggregationsFromConfig(t.fieldsConfigJson);
      _numEditable = FormulaEvaluator.parseEditableFromConfig(t.fieldsConfigJson);
      _numDuration = FormulaEvaluator.parseDurationNumericsFromConfig(t.fieldsConfigJson);
      _allowedChildCategories = FormulaEvaluator.parseAllowedChildCategoriesFromConfig(t.fieldsConfigJson);
      _tagDescriptions = FormulaEvaluator.parseTagDescriptionsFromConfig(t.fieldsConfigJson);

      final existingFormat = t.displayFormat;
      if (existingFormat != null && existingFormat.trim().isNotEmpty) {
        final autoFormat = DisplayFormatHelper.generateDefaultFormat(
          numericLabels: _numLabelControllers.map((c) => c.text.trim()).toList(),
          unitLabels: _unitLabelControllers.map((c) => c.text.trim()).toList(),
          activeCount: _activeNumerics,
        );
        if (existingFormat.trim() == autoFormat.trim()) {
          _isAuto = true;
          _syncAutoPattern();
        } else {
          _isAuto = false;
          _parseFormatToTokens(existingFormat);
        }
      } else {
        _isAuto = true;
        _syncAutoPattern();
      }
    } else if (widget.initialPreset != null) {
      _applyPreset(widget.initialPreset!);
    } else {
      _colorSeed = kTemplateColorPalette[Random().nextInt(kTemplateColorPalette.length)];
      _isAuto = true;
      _syncAutoPattern();
    }

    _initialName = _nameController.text.trim();
    _initialDesc = _descController.text.trim();
    _initialIcon = _icon;
    _initialColorSeed = _colorSeed;
    _initialActiveNumerics = _activeNumerics;
    _initialNumLabels = _numLabelControllers.map((c) => c.text.trim()).toList();
    _initialUnitLabels = _unitLabelControllers.map((c) => c.text.trim()).toList();
    _initialAllowsSelfGrouping = _allowsSelfGrouping;
    _initialFormulas = Map.from(_numFormulas);
    _initialAggregations = Map.from(_numAggregations);
    _initialEditable = Map.from(_numEditable);
    _initialDuration = Map.from(_numDuration);
    _initialAllowedChildCategories = _allowedChildCategories != null ? List.from(_allowedChildCategories!) : null;
    _initialTagDescriptions = Map.from(_tagDescriptions);
    for (int i = 1; i <= 5; i++) {
      _tagDescControllers[i] = TextEditingController(text: _tagDescriptions[i] ?? '');
      _tagDescControllers[i]!.addListener(() {
        final text = _tagDescControllers[i]!.text.trim();
        if (text.isNotEmpty) {
          _tagDescriptions[i] = text;
        } else {
          _tagDescriptions.remove(i);
        }
      });
    }
    _initialCategoryTagNames = _categoryTags.map((t) => t.name.trim().toLowerCase()).toList();
    _initialPatternString = _serializePattern();
  }

  TagsBloc? _findTagsBloc(BuildContext context) {
    try {
      return context.read<TagsBloc>();
    } catch (_) {
      return null;
    }
  }

  static bool _isSystemTagName(String name) {
    final nameLower = name.trim().toLowerCase();
    return nameLower == 'imported' ||
        nameLower == 'repetitive' ||
        nameLower == 'no tag' ||
        nameLower == 'notag';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedTags) {
      _initializedTags = true;
      if (widget.existingTemplate != null) {
        final tagsBloc = _findTagsBloc(context);
        if (tagsBloc != null) {
          final existingDbTags = tagsBloc.state
              .tagsForTemplate(widget.existingTemplate!.id)
              .where((t) => !_isSystemTagName(t.name))
              .toList();
          _categoryTags = existingDbTags.map((t) => PresetTag(t.name, t.icon ?? '🏷️')).toList();
          _initialCategoryTagNames = _categoryTags.map((t) => t.name.trim().toLowerCase()).toList();
        }
      }
    }
  }

  bool _hasUserModifiedInput() {
    if (_nameController.text.trim() != _initialName) return true;
    if (_descController.text.trim() != _initialDesc) return true;
    if (_icon != _initialIcon) return true;
    if (_colorSeed != _initialColorSeed) return true;
    if (_activeNumerics != _initialActiveNumerics) return true;
    for (int i = 0; i < _numLabelControllers.length; i++) {
      if (_numLabelControllers[i].text.trim() != _initialNumLabels[i]) return true;
      if (_unitLabelControllers[i].text.trim() != _initialUnitLabels[i]) return true;
    }
    if (_allowsSelfGrouping != _initialAllowsSelfGrouping) return true;
    if (_serializePattern() != _initialPatternString) return true;
    if (_numFormulas.length != _initialFormulas.length) return true;
    for (final e in _numFormulas.entries) {
      if (_initialFormulas[e.key] != e.value) return true;
    }
    if (_numAggregations.length != _initialAggregations.length) return true;
    for (final e in _numAggregations.entries) {
      if (_initialAggregations[e.key] != e.value) return true;
    }
    if (_numEditable.length != _initialEditable.length) return true;
    for (final e in _numEditable.entries) {
      if (_initialEditable[e.key] != e.value) return true;
    }
    if (_numDuration.length != _initialDuration.length) return true;
    for (final e in _numDuration.entries) {
      if (_initialDuration[e.key] != e.value) return true;
    }
    final currentTagNames = _categoryTags.map((t) => t.name.trim().toLowerCase()).toList();
    if (currentTagNames.length != _initialCategoryTagNames.length ||
        !currentTagNames.every((t) => _initialCategoryTagNames.contains(t))) {
      return true;
    }
    final initialAllowed = _initialAllowedChildCategories;
    final currentAllowed = _allowedChildCategories;
    if (initialAllowed == null && currentAllowed != null) return true;
    if (initialAllowed != null && currentAllowed == null) return true;
    if (initialAllowed != null && currentAllowed != null) {
      if (initialAllowed.length != currentAllowed.length || !initialAllowed.every((id) => currentAllowed.contains(id))) {
        return true;
      }
    }
    if (_tagDescriptions.length != _initialTagDescriptions.length) return true;
    for (final e in _tagDescriptions.entries) {
      if (_initialTagDescriptions[e.key] != e.value) return true;
    }
    return false;
  }

  Future<void> _handleBackPress() async {
    if (!_hasUserModifiedInput()) {
      if (mounted) {
        setState(() => _canPopNow = true);
        Navigator.of(context).pop();
      }
      return;
    }

    final isEditing = widget.existingTemplate != null;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(isEditing ? 'Discard changes?' : 'Discard category?'),
        content: Text(isEditing
            ? 'You have unsaved changes. Discard changes?'
            : 'You have unsaved changes. Discard category?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Keep Editing'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogCtx).colorScheme.error,
              foregroundColor: Theme.of(dialogCtx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    if (discard == true && mounted) {
      setState(() => _canPopNow = true);
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFieldChanged);
    for (var c in _numLabelControllers) {
      c.removeListener(_onFieldChanged);
      c.dispose();
    }
    for (var c in _unitLabelControllers) {
      c.removeListener(_onFieldChanged);
      c.dispose();
    }
    for (var c in _tokenControllers.values) {
      c.dispose();
    }
    for (var f in _tokenFocusNodes.values) {
      f.dispose();
    }
    for (var c in _tagDescControllers.values) {
      c.dispose();
    }
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  double? _getLogNumeric(Log log, int k) {
    switch (k) {
      case 1: return log.numeric1;
      case 2: return log.numeric2;
      case 3: return log.numeric3;
      case 4: return log.numeric4;
      case 5: return log.numeric5;
      case 6: return log.numeric6;
      case 7: return log.numeric7;
      case 8: return log.numeric8;
      case 9: return log.numeric9;
      case 10: return log.numeric10;
      default: return null;
    }
  }

  double? _getRepNumeric(RepetitiveLog rep, int k) {
    switch (k) {
      case 1: return rep.numeric1;
      case 2: return rep.numeric2;
      case 3: return rep.numeric3;
      case 4: return rep.numeric4;
      case 5: return rep.numeric5;
      case 6: return rep.numeric6;
      case 7: return rep.numeric7;
      case 8: return rep.numeric8;
      case 9: return rep.numeric9;
      case 10: return rep.numeric10;
      default: return null;
    }
  }

  double? _getSchedNumeric(ScheduledLog sched, int k) {
    switch (k) {
      case 1: return sched.numeric1;
      case 2: return sched.numeric2;
      case 3: return sched.numeric3;
      case 4: return sched.numeric4;
      case 5: return sched.numeric5;
      case 6: return sched.numeric6;
      case 7: return sched.numeric7;
      case 8: return sched.numeric8;
      case 9: return sched.numeric9;
      case 10: return sched.numeric10;
      default: return null;
    }
  }

  Future<void> _save() async {
    final enteredName = _nameController.text.trim();
    if (enteredName.isEmpty) {
      AppNotification.showError(context, 'Name required');
      return;
    }

    final templatesBloc = context.read<TemplatesBloc>();
    final tagsBloc = _findTagsBloc(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    LogsBloc? logsBloc;
    try {
      logsBloc = context.read<LogsBloc>();
    } catch (_) {}
    RepetitiveLogsBloc? repBloc;
    try {
      repBloc = context.read<RepetitiveLogsBloc>();
    } catch (_) {}

    // Uniqueness validation: Ensure category name doesn't exist before (case-insensitive)
    final existingTemplates = templatesBloc.state.templates;
    final isDuplicate = existingTemplates.any((t) =>
        t.name.trim().toLowerCase() == enteredName.toLowerCase() &&
        t.id != widget.existingTemplate?.id);

    if (isDuplicate) {
      AppNotification.showError(
        context,
        'Name already exists',
      );
      return;
    }

    // 1. Re-evaluate all formulas and validate calculation function rules
    final labels = <int, String>{};
    for (int i = 0; i < _activeNumerics; i++) {
      final l = _numLabelControllers[i].text.trim();
      labels[i + 1] = l.isNotEmpty ? l : 'Numeric ${i + 1}';
    }

    final editableIndices = [
      for (int i = 1; i <= _activeNumerics; i++)
        if (_numEditable[i] ?? true) i,
    ];

    for (int i = 1; i <= _activeNumerics; i++) {
      final isEdit = _numEditable[i] ?? true;
      if (!isEdit) {
        final formula = _numFormulas[i]?.trim();
        if (formula == null || formula.isEmpty) {
          AppNotification.showError(
            context,
            'Field #$i (${labels[i]}) is non-editable and requires a calculation formula.',
          );
          _openNumericFieldModal(context, index: i, isNew: false);
          return;
        }
        final available = editableIndices.where((idx) => idx != i).toList();
        final err = FormulaEvaluator.validateFormula(
          formula: formula,
          targetIndex: i,
          availableIndices: available,
          fieldLabels: labels,
        );
        if (err != null) {
          AppNotification.showError(
            context,
            'Field #$i (${labels[i]}): $err',
          );
          _openNumericFieldModal(context, index: i, isNew: false);
          return;
        }
      } else {
        _numFormulas.remove(i);
      }
    }

    String? getNum(int i) => _activeNumerics > i && _numLabelControllers[i].text.trim().isNotEmpty ? _numLabelControllers[i].text.trim() : null;
    String? getUnit(int i) => _activeNumerics > i && _unitLabelControllers[i].text.trim().isNotEmpty ? _unitLabelControllers[i].text.trim() : null;

    // 2. Check compatibility with existing logs if editing an existing template
    if (widget.existingTemplate != null) {
      final oldTemplate = widget.existingTemplate!;
      final oldLabels = [
        oldTemplate.numeric1Label,
        oldTemplate.numeric2Label,
        oldTemplate.numeric3Label,
        oldTemplate.numeric4Label,
        oldTemplate.numeric5Label,
        oldTemplate.numeric6Label,
        oldTemplate.numeric7Label,
        oldTemplate.numeric8Label,
        oldTemplate.numeric9Label,
        oldTemplate.numeric10Label,
      ];
      _originalFieldLabels = <int, String>{};
      for (int i = 0; i < 10; i++) {
        if (oldLabels[i] != null && oldLabels[i]!.trim().isNotEmpty) {
          _originalFieldLabels[i + 1] = oldLabels[i]!.trim();
        }
      }

      AppDatabase? db;
      try {
        db = context.read<AppDatabase>();
      } catch (_) {
        try {
          db = context.read<LogsBloc>().database;
        } catch (_) {}
      }

      // Check which original fields were deleted
      final deletedOrigSlots = <int>{..._deletedOriginalIndices};
      for (final orig in _originalFieldLabels.keys) {
        if (!_slotOriginalIndices.contains(orig)) {
          deletedOrigSlots.add(orig);
        }
      }

      if (deletedOrigSlots.isNotEmpty && db != null) {
        final logs = await (db.select(db.logs)..where((l) => l.templateId.equals(oldTemplate.id))).get();
        final repLogs = await (db.select(db.repetitiveLogs)..where((r) => r.templateId.equals(oldTemplate.id))).get();
        final schedLogs = await (db.select(db.scheduledLogs)..where((s) => s.templateId.equals(oldTemplate.id))).get();

        // Check if any deleted slot has non-null logged values
        final breakingBySlot = <int, ({List<Log> logs, List<RepetitiveLog> repLogs, List<ScheduledLog> schedLogs})>{};
        final allBreakingLogIds = <String>{};
        final allBreakingRepIds = <String>{};
        final allBreakingSchedIds = <String>{};

        for (final slot in deletedOrigSlots) {
          final bLogs = logs.where((l) => _getLogNumeric(l, slot) != null).toList();
          final bReps = repLogs.where((r) => _getRepNumeric(r, slot) != null).toList();
          final bScheds = schedLogs.where((s) => _getSchedNumeric(s, slot) != null).toList();

          if (bLogs.isNotEmpty || bReps.isNotEmpty || bScheds.isNotEmpty) {
            breakingBySlot[slot] = (logs: bLogs, repLogs: bReps, schedLogs: bScheds);
            allBreakingLogIds.addAll(bLogs.map((l) => l.id));
            allBreakingRepIds.addAll(bReps.map((r) => r.id));
            allBreakingSchedIds.addAll(bScheds.map((s) => s.id));
          }
        }

        if (breakingBySlot.isNotEmpty) {
          if (!mounted) return;
          final lines = <String>[];
          final totalBreakingCount = allBreakingLogIds.length + allBreakingRepIds.length + allBreakingSchedIds.length;

          for (final entry in breakingBySlot.entries) {
            final slotNum = entry.key;
            final label = _originalFieldLabels[slotNum] ?? 'Numeric #$slotNum';
            final counts = entry.value;
            final breakdown = <String>[];
            if (counts.logs.isNotEmpty) breakdown.add('${counts.logs.length} ${counts.logs.length == 1 ? 'log' : 'logs'}');
            if (counts.repLogs.isNotEmpty) breakdown.add('${counts.repLogs.length} repetitive schedule${counts.repLogs.length == 1 ? '' : 's'}');
            if (counts.schedLogs.isNotEmpty) breakdown.add('${counts.schedLogs.length} scheduled log${counts.schedLogs.length == 1 ? '' : 's'}');

            final verb = (counts.logs.length + counts.repLogs.length + counts.schedLogs.length == 1) ? 'has' : 'have';
            lines.add('• Field #$slotNum (\'$label\') deleted:\n  ${breakdown.join(', ')} $verb logged values');
          }

          final action = await showDialog<String>(
            context: context,
            builder: (dialogCtx) {
              final colorScheme = Theme.of(dialogCtx).colorScheme;
              return AlertDialog(
                title: const Text('Incompatible Schema Changes'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'The following deleted field(s) contain logged data that will be lost:\n',
                        style: Theme.of(dialogCtx).textTheme.bodyMedium,
                      ),
                      Text(
                        lines.join('\n\n'),
                        style: Theme.of(dialogCtx).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Total breaking records: $totalBreakingCount\n\nHow would you like to resolve this conflict?',
                        style: Theme.of(dialogCtx).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop('cancel'),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colorScheme.error,
                      foregroundColor: colorScheme.onError,
                    ),
                    onPressed: () => Navigator.of(dialogCtx).pop('clear'),
                    child: const Text('Clear Field Values'),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.error,
                      side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
                    ),
                    onPressed: () => Navigator.of(dialogCtx).pop('delete'),
                    child: const Text('Delete Breaking Records'),
                  ),
                ],
              );
            },
          );

          if (action == null || action == 'cancel') {
            return;
          }

          if (!mounted) return;

          try {
            if (action == 'delete') {
              await db.deleteSpecificTemplateRecords(
                logIds: allBreakingLogIds,
                repetitiveLogIds: allBreakingRepIds,
                scheduledLogIds: allBreakingSchedIds,
              );
              await db.remapTemplateNumerics(
                templateId: oldTemplate.id,
                slotOriginalIndices: _slotOriginalIndices,
              );
              logsBloc?.add(const LoadLogsRequested());
              repBloc?.add(const LoadRepetitiveLogsRequested());
            } else if (action == 'clear') {
              await db.remapTemplateNumerics(
                templateId: oldTemplate.id,
                slotOriginalIndices: _slotOriginalIndices,
              );
              logsBloc?.add(const LoadLogsRequested());
              repBloc?.add(const LoadRepetitiveLogsRequested());
            }
          } catch (e) {
            if (mounted) {
              AppNotification.showError(context, 'Failed to resolve breaking records: $e');
            }
            return;
          }
        } else {
          // No records break! Remap any shifted columns
          try {
            await db.remapTemplateNumerics(
              templateId: oldTemplate.id,
              slotOriginalIndices: _slotOriginalIndices,
            );
            logsBloc?.add(const LoadLogsRequested());
            repBloc?.add(const LoadRepetitiveLogsRequested());
          } catch (_) {}
        }
      } else {
        // No fields deleted! Remap any shifted or newly added columns
        try {
          if (db != null) {
            await db.remapTemplateNumerics(
              templateId: oldTemplate.id,
              slotOriginalIndices: _slotOriginalIndices,
            );
          }
          logsBloc?.add(const LoadLogsRequested());
          repBloc?.add(const LoadRepetitiveLogsRequested());
        } catch (_) {}
      }

      // When a numeric with function is created/updated, auto-populate all existing logs with calculation results
      if (_numFormulas.isNotEmpty && db != null) {
        final fieldLabels = <int, String>{};
        for (int i = 0; i < 10; i++) {
          final lbl = getNum(i);
          if (lbl != null && lbl.isNotEmpty) {
            fieldLabels[i + 1] = lbl;
          }
        }
        try {
          await db.populateFormulasForTemplateLogs(
            templateId: oldTemplate.id,
            formulas: _numFormulas,
            fieldLabels: fieldLabels,
          );
          logsBloc?.add(const LoadLogsRequested());
          repBloc?.add(const LoadRepetitiveLogsRequested());
        } catch (_) {}
      }

      // Check if restricting child categories creates conflicts with existing child logs
      if (_allowedChildCategories != null && db != null) {
        final disallowedChildren = await db.getDisallowedChildLogs(
          oldTemplate.id,
          _allowedChildCategories!,
        );
        if (disallowedChildren.isNotEmpty) {
          if (!mounted) return;
          final colorScheme = Theme.of(context).colorScheme;
          final disallowedByCategory = <String, int>{};
          for (final c in disallowedChildren) {
            final tName = templatesBloc.state.templates
                .firstWhere(
                  (t) => t.id == c.templateId,
                  orElse: () => Template(
                    id: c.templateId,
                    name: c.templateId,
                    templateType: 'standard',
                    allowsSelfGrouping: false,
                    isPinnedToDashboard: false,
                    icon: '📁',
                    colorSeed: 0xFFFFFFFF,
                  ),
                )
                .name;
            disallowedByCategory[tName] = (disallowedByCategory[tName] ?? 0) + 1;
          }

          final detailLines = disallowedByCategory.entries
              .map((e) => '• ${e.key}: ${e.value} child log${e.value == 1 ? '' : 's'}')
              .join('\n');

          final childAction = await showDialog<String>(
            context: context,
            builder: (dialogCtx) {
              return AlertDialog(
                title: const Text('Incompatible Schema Changes'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Restricting child categories affects existing child logs from now-disallowed categories:\n',
                        style: Theme.of(dialogCtx).textTheme.bodyMedium,
                      ),
                      Text(
                        detailLines,
                        style: Theme.of(dialogCtx).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Total breaking child logs: ${disallowedChildren.length}\n\nDetach child logs to preserve them safely as standalone logs, or delete them.',
                        style: Theme.of(dialogCtx).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop('cancel'),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                    ),
                    onPressed: () => Navigator.of(dialogCtx).pop('detach'),
                    child: const Text('Detach Child Logs'),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.error,
                      side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
                    ),
                    onPressed: () => Navigator.of(dialogCtx).pop('delete'),
                    child: const Text('Delete Breaking Records'),
                  ),
                ],
              );
            },
          );

          if (childAction == null || childAction == 'cancel') {
            return;
          }

          if (childAction == 'detach') {
            await db.detachSpecificChildLogs(disallowedChildren.map((c) => c.id).toList());
            logsBloc?.add(const LoadLogsRequested());
          } else if (childAction == 'delete') {
            await db.deleteSpecificTemplateRecords(
              logIds: disallowedChildren.map((c) => c.id).toSet(),
              repetitiveLogIds: const {},
              scheduledLogIds: const {},
            );
            logsBloc?.add(const LoadLogsRequested());
          }
        }
      }
    }

    final savedFormat = _serializePattern();
    final baseConfig = widget.existingTemplate?.fieldsConfigJson ?? _presetFieldsConfig;
    var savedFieldsConfig = FormulaEvaluator.encodeFormulasToConfig(
      formulas: _numFormulas,
      existingJson: baseConfig,
    );
    savedFieldsConfig = FormulaEvaluator.encodeAggregationsToConfig(
      aggregations: _numAggregations,
      existingJson: savedFieldsConfig,
    );
    savedFieldsConfig = FormulaEvaluator.encodeEditableToConfig(
      editable: _numEditable,
      existingJson: savedFieldsConfig,
    );
    savedFieldsConfig = FormulaEvaluator.encodeDurationNumericsToConfig(
      durationNumerics: _numDuration,
      existingJson: savedFieldsConfig,
    );
    savedFieldsConfig = FormulaEvaluator.encodeAllowedChildCategoriesToConfig(
      allowedCategoryIds: _allowedChildCategories,
      existingJson: savedFieldsConfig,
    );
    savedFieldsConfig = FormulaEvaluator.encodeTagDescriptionsToConfig(
      tagDescriptions: _tagDescriptions,
      existingJson: savedFieldsConfig,
    );

    final initialTags = _categoryTags.map((t) => TagsCompanion.insert(
      templateId: '',
      name: t.name,
      icon: Value(t.icon),
    )).toList();

    final event = widget.existingTemplate == null
        ? SaveTemplateRequested(
            name: enteredName,
            description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
            templateType: _templateType,
            allowsSelfGrouping: _allowsSelfGrouping,
            icon: _icon,
            colorSeed: _colorSeed,
            numeric1Label: getNum(0), unit1Label: getUnit(0),
            numeric2Label: getNum(1), unit2Label: getUnit(1),
            numeric3Label: getNum(2), unit3Label: getUnit(2),
            numeric4Label: getNum(3), unit4Label: getUnit(3),
            numeric5Label: getNum(4), unit5Label: getUnit(4),
            numeric6Label: getNum(5), unit6Label: getUnit(5),
            numeric7Label: getNum(6), unit7Label: getUnit(6),
            numeric8Label: getNum(7), unit8Label: getUnit(7),
            numeric9Label: getNum(8), unit9Label: getUnit(8),
            numeric10Label: getNum(9), unit10Label: getUnit(9),
            displayFormat: savedFormat.isEmpty ? null : savedFormat,
            fieldsConfigJson: savedFieldsConfig,
            isPinnedToDashboard: false,
            initialTags: initialTags,
          )
        : UpdateTemplateRequested(
            id: widget.existingTemplate!.id,
            name: enteredName,
            description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
            templateType: _templateType,
            allowsSelfGrouping: _allowsSelfGrouping,
            icon: _icon,
            colorSeed: _colorSeed,
            numeric1Label: getNum(0), unit1Label: getUnit(0),
            numeric2Label: getNum(1), unit2Label: getUnit(1),
            numeric3Label: getNum(2), unit3Label: getUnit(2),
            numeric4Label: getNum(3), unit4Label: getUnit(3),
            numeric5Label: getNum(4), unit5Label: getUnit(4),
            numeric6Label: getNum(5), unit6Label: getUnit(5),
            numeric7Label: getNum(6), unit7Label: getUnit(6),
            numeric8Label: getNum(7), unit8Label: getUnit(7),
            numeric9Label: getNum(8), unit9Label: getUnit(8),
            numeric10Label: getNum(9), unit10Label: getUnit(9),
            displayFormat: savedFormat.isEmpty ? null : savedFormat,
            fieldsConfigJson: savedFieldsConfig,
            isPinnedToDashboard: widget.existingTemplate!.isPinnedToDashboard,
          );

    templatesBloc.add(event);
    if (tagsBloc != null) {
      Future.delayed(const Duration(milliseconds: 100), () {
        tagsBloc.add(const LoadTagsRequested());
      });
    }
    final isNew = widget.existingTemplate == null;
    _canPopNow = true;
    navigator.pop();

    if (mounted) {
      if (isNew) {
        AppNotification.show(context, 'Category created', messenger: messenger);
      } else {
        AppNotification.show(context, 'Category updated', messenger: messenger);
      }
    }
  }

  void _navigateToCategoryLogs() {
    final template = widget.existingTemplate;
    if (template == null) return;
    context.push('/logs', extra: template.id);
  }

  Future<void> _cloneCategory() async {
    final template = widget.existingTemplate;
    if (template == null) return;

    final templates = context.read<TemplatesBloc>().state.templates;
    final existingNames = templates.map((t) => t.name.trim().toLowerCase()).toSet();
    String defaultCloneName = '${_nameController.text.trim()} (Copy)';
    int counter = 2;
    while (existingNames.contains(defaultCloneName.toLowerCase())) {
      defaultCloneName = '${_nameController.text.trim()} (Copy $counter)';
      counter++;
    }

    final cloneNameController = TextEditingController(text: defaultCloneName);
    String? errorMessage;

    final bloc = context.read<TemplatesBloc>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Clone Category'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Enter a name for the cloned category:'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: cloneNameController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Category Name',
                      errorText: errorMessage,
                    ),
                    onChanged: (_) {
                      if (errorMessage != null) {
                        setDialogState(() => errorMessage = null);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final entered = cloneNameController.text.trim();
                    if (entered.isEmpty) {
                      setDialogState(() => errorMessage = 'Name is required.');
                      return;
                    }
                    if (existingNames.contains(entered.toLowerCase())) {
                      setDialogState(() => errorMessage = 'A category named "$entered" already exists.');
                      return;
                    }
                    Navigator.of(ctx).pop(true);
                  },
                  child: const Text('Clone'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      final finalName = cloneNameController.text.trim();
      String? getNum(int i) => _activeNumerics > i && _numLabelControllers[i].text.trim().isNotEmpty ? _numLabelControllers[i].text.trim() : null;
      String? getUnit(int i) => _activeNumerics > i && _unitLabelControllers[i].text.trim().isNotEmpty ? _unitLabelControllers[i].text.trim() : null;
      final savedFormat = _serializePattern();
      var clonedFieldsConfig = FormulaEvaluator.encodeFormulasToConfig(
        formulas: _numFormulas,
        existingJson: template.fieldsConfigJson,
      );
      clonedFieldsConfig = FormulaEvaluator.encodeAggregationsToConfig(
        aggregations: _numAggregations,
        existingJson: clonedFieldsConfig,
      );
      clonedFieldsConfig = FormulaEvaluator.encodeEditableToConfig(
        editable: _numEditable,
        existingJson: clonedFieldsConfig,
      );
      clonedFieldsConfig = FormulaEvaluator.encodeDurationNumericsToConfig(
        durationNumerics: _numDuration,
        existingJson: clonedFieldsConfig,
      );
      clonedFieldsConfig = FormulaEvaluator.encodeAllowedChildCategoriesToConfig(
        allowedCategoryIds: _allowedChildCategories,
        existingJson: clonedFieldsConfig,
      );
      clonedFieldsConfig = FormulaEvaluator.encodeTagDescriptionsToConfig(
        tagDescriptions: _tagDescriptions,
        existingJson: clonedFieldsConfig,
      );

      bloc.add(SaveTemplateRequested(
        name: finalName,
        description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
        templateType: _templateType,
        allowsSelfGrouping: _allowsSelfGrouping,
        icon: _icon,
        colorSeed: _colorSeed,
        numeric1Label: getNum(0), unit1Label: getUnit(0),
        numeric2Label: getNum(1), unit2Label: getUnit(1),
        numeric3Label: getNum(2), unit3Label: getUnit(2),
        numeric4Label: getNum(3), unit4Label: getUnit(3),
        numeric5Label: getNum(4), unit5Label: getUnit(4),
        numeric6Label: getNum(5), unit6Label: getUnit(5),
        numeric7Label: getNum(6), unit7Label: getUnit(6),
        numeric8Label: getNum(7), unit8Label: getUnit(7),
        numeric9Label: getNum(8), unit9Label: getUnit(8),
        numeric10Label: getNum(9), unit10Label: getUnit(9),
        displayFormat: savedFormat.isEmpty ? null : savedFormat,
        fieldsConfigJson: clonedFieldsConfig,
        isPinnedToDashboard: false,
      ));

      _canPopNow = true;
      navigator.pop();
      if (!mounted) return;
      AppNotification.show(
        context,
        'Category cloned',
        messenger: messenger,
      );
    }
  }

  Future<void> _delete() async {
    final template = widget.existingTemplate;
    if (template == null) return;

    final bloc = context.read<TemplatesBloc>();
    final navigator = Navigator.of(context);
    final logsBloc = context.read<LogsBloc>();
    RepetitiveLogsBloc? repBloc;
    try {
      repBloc = context.read<RepetitiveLogsBloc>();
    } catch (_) {}
    int logCount = 0;
    int repCount = 0;
    int schedCount = 0;

    try {
      final db = context.read<AppDatabase>();
      logCount = await (db.select(db.logs)..where((l) => l.templateId.equals(template.id))).get().then((r) => r.length);
      repCount = await (db.select(db.repetitiveLogs)..where((r) => r.templateId.equals(template.id))).get().then((r) => r.length);
      schedCount = await (db.select(db.scheduledLogs)..where((s) => s.templateId.equals(template.id))).get().then((r) => r.length);
    } catch (_) {}

    final totalCount = logCount + repCount + schedCount;

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        final errorColor = Theme.of(dialogCtx).colorScheme.error;
        return AlertDialog(
          title: Text('Delete "${template.name}"?'),
          content: Text(
            'Are you sure you want to delete this category?\n\n'
            'This will permanently delete:\n'
            '• $logCount log${logCount == 1 ? '' : 's'}\n'
            '• $repCount repetitive schedule${repCount == 1 ? '' : 's'}\n'
            '• $schedCount scheduled log${schedCount == 1 ? '' : 's'}\n'
            '(Total: $totalCount records)\n\n'
            'Any child logs belonging to other categories will remain and be detached as standalone logs.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: errorColor),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Delete Category'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      bloc.add(DeleteTemplateRequested(template.id));
      logsBloc.add(const LoadLogsRequested());
      repBloc?.add(const LoadRepetitiveLogsRequested());
      _canPopNow = true;
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>();
    final isEditing = widget.existingTemplate != null;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return PopScope(
      canPop: _canPopNow,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.all(Theme.of(context).extension<AppStyles>()!.spacingMedium),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_ios_new, size: 20, color: colorScheme.onSurface),
                      onPressed: _handleBackPress,
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isEditing ? 'Edit Category' : 'Create Category',
                      style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (isEditing)
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert, color: colorScheme.onSurface),
                      onSelected: (value) {
                        switch (value) {
                          case 'logs':
                            _navigateToCategoryLogs();
                            break;
                          case 'clone':
                            _cloneCategory();
                            break;
                          case 'delete':
                            _delete();
                            break;
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'logs',
                          child: Row(
                            children: [
                              Icon(Icons.history, size: 20),
                              SizedBox(width: 12),
                              Text('Logs'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'clone',
                          child: Row(
                            children: [
                              Icon(Icons.copy, size: 20),
                              SizedBox(width: 12),
                              Text('Clone'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, size: 20, color: colorScheme.error),
                              SizedBox(width: 12),
                              Text('Delete', style: TextStyle(color: colorScheme.error)),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            
            // Scrollable Form Content
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                children: [
                  if (widget.existingTemplate == null) ...[
                    _buildStarterPresetsSection(context, styles),
                    const SizedBox(height: 16),
                  ],
                  // Hero Card matching Category View (TemplateDetailScreen)
                  Container(
                    padding: const EdgeInsets.all(14.0),
                    decoration: BoxDecoration(
                      color: Color(_colorSeed).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 18.0),
                      border: Border.all(color: Color(_colorSeed).withValues(alpha: 0.25), width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _buildIconSelector(context),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _nameController,
                                autofocus: widget.existingTemplate == null && widget.initialPreset == null,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: 'Category Name (e.g. Weight)',
                                  hintStyle: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.normal,
                                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                ),
                                onChanged: (_) {
                                  if (_isAuto) _syncAutoPattern();
                                  setState(() {});
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildColorSelector(context),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Description Card (matches CreateGoalScreen)
                  _buildDescriptionSection(context),
                  const SizedBox(height: 16),

                  // Configured Fields Section Card (matches TemplateDetailScreen)
                  _buildConfiguredFieldsSection(context),
                  const SizedBox(height: 16),

                  // Allowed Sub-Log Categories
                  _buildAllowedChildCategoriesSection(context),
                  const SizedBox(height: 16),

                  // Display Format Settings (directly displayed, no advanced options toggle)
                  _buildDisplayFormatSection(context),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            // Bottom Anchor: Save Button (docked at bottom, hidden while typing or using keyboard)
            if (!isKeyboardOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _save,
                    child: Text(isEditing ? 'Save Changes' : 'Save Category'),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  ),
);
}

  /// Builds expandable description card matching CreateGoalScreen.
  Widget _buildDescriptionSection(BuildContext context) {
    final theme = Theme.of(context);
    final accent = Color(_colorSeed);

    if (!_showDescription && _descController.text.trim().isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => setState(() => _showDescription = true),
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Add description'),
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            foregroundColor: accent,
          ),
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
                  tooltip: 'Remove description',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    setState(() {
                      _descController.clear();
                      _showDescription = false;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descController,
              minLines: 1,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                hintText: 'Notes or description for this category...',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfiguredFieldsSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final fieldLabelsMap = <int, String>{};
    for (int i = 0; i < _activeNumerics; i++) {
      final text = _numLabelControllers[i].text.trim();
      if (text.isNotEmpty) {
        fieldLabelsMap[i + 1] = text;
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Configured Fields',
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '($_activeNumerics)',
                        style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (_activeNumerics < 10) ...[
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    key: const Key('add_numeric_field_button'),
                    tooltip: 'Add Numeric Field',
                    icon: const Icon(Icons.add_rounded, size: 18),
                    style: IconButton.styleFrom(
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      foregroundColor: colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      minimumSize: const Size(36, 32),
                      maximumSize: const Size(36, 32),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () => _openNumericFieldModal(context, index: _activeNumerics + 1, isNew: true),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (_activeNumerics == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  'No numeric fields configured for this category.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              )
            else
              for (int i = 0; i < _activeNumerics; i++)
                _buildConfiguredFieldCard(
                  context,
                  index: i + 1,
                  fieldLabelsMap: fieldLabelsMap,
                  colorScheme: colorScheme,
                  styles: styles,
                  theme: theme,
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfiguredFieldCard(
    BuildContext context, {
    required int index,
    required Map<int, String> fieldLabelsMap,
    required ColorScheme colorScheme,
    required AppStyles? styles,
    required ThemeData theme,
  }) {
    final numIndex = index;
    final label = _numLabelControllers[numIndex - 1].text.trim();
    final unit = _unitLabelControllers[numIndex - 1].text.trim();
    final isEditable = _numEditable[numIndex] ?? true;
    final isDuration = _numDuration[numIndex] == true;
    final aggregation = (_numAggregations[numIndex] ?? 'SUM').toUpperCase();
    final formula = _numFormulas[numIndex];
    final displayFormula = (formula != null && formula.isNotEmpty)
        ? FormulaEvaluator.formatFormulaForDisplay(formula, fieldLabelsMap)
        : null;

    final displayLabel = label.isNotEmpty ? label : 'Numeric $numIndex';

    return Container(
      key: Key('configured_numeric_card_$numIndex'),
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
          onTap: () => _openNumericFieldModal(context, index: numIndex, isNew: false),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '#$numIndex',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (aggregation != 'SUM') ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'agg',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              aggregation,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.secondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (displayFormula != null) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: colorScheme.tertiaryContainer,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'fx',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onTertiaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '= $displayFormula',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.tertiary,
                                  fontFamily: 'monospace',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (isDuration) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                  ),
                ] else if (unit.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      unit,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (!isEditable)
                  Tooltip(
                    message: 'Auto-calculated (non-editable)',
                    child: Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openNumericFieldModal(BuildContext context, {required int index, required bool isNew}) async {
    final numIndex = index;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Working copies for the modal; DO NOT mutate screen state until "Add Field" / "Done" is pressed
    final modalLabelController = TextEditingController(
      text: isNew ? '' : _numLabelControllers[numIndex - 1].text,
    );
    final modalUnitController = TextEditingController(
      text: isNew ? '' : _unitLabelControllers[numIndex - 1].text,
    );

    bool isEditable = isNew ? true : (_numEditable[numIndex] ?? true);
    bool isDuration = isNew ? false : (_numDuration[numIndex] ?? false);
    String selectedAgg = _numAggregations[numIndex] ?? 'SUM';
    String currentFormula = isEditable ? '' : (_numFormulas[numIndex] ?? '');
    String? formulaError;

    final initialLabel = modalLabelController.text;
    final initialUnit = modalUnitController.text;
    final initialEditable = isEditable;
    final initialDuration = isDuration;
    final initialAgg = selectedAgg;
    final initialFormula = currentFormula;

    bool isDirty() {
      return modalLabelController.text != initialLabel ||
          modalUnitController.text != initialUnit ||
          isEditable != initialEditable ||
          isDuration != initialDuration ||
          selectedAgg != initialAgg ||
          currentFormula != initialFormula;
    }

    Future<bool> handleModalClose(BuildContext ctx) async {
      if (!isDirty()) return true;
      final discard = await showDialog<bool>(
        context: ctx,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Discard field changes?'),
          content: const Text('You have unsaved changes to this numeric field. Discard changes?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: colorScheme.error),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      return discard == true;
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final fieldLabels = <int, String>{};
            final totalCount = isNew ? max(_activeNumerics, numIndex) : _activeNumerics;
            for (int i = 0; i < totalCount; i++) {
              if (i + 1 == numIndex) {
                final text = modalLabelController.text.trim();
                if (text.isNotEmpty) fieldLabels[i + 1] = text;
              } else if (i < _activeNumerics && _numLabelControllers[i].text.trim().isNotEmpty) {
                fieldLabels[i + 1] = _numLabelControllers[i].text.trim();
              }
            }
            final displayFormula = currentFormula.isNotEmpty
                ? FormulaEvaluator.formatFormulaForDisplay(currentFormula, fieldLabels)
                : '';

            bool isModalPopped = false;

            void safeModalPop() {
              if (isModalPopped || !ctx.mounted) return;
              isModalPopped = true;
              if (Navigator.of(ctx).canPop()) {
                Navigator.of(ctx).pop();
              }
            }

            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) async {
                if (didPop || isModalPopped) return;
                final shouldClose = await handleModalClose(ctx);
                if (shouldClose && ctx.mounted && !isModalPopped) {
                  safeModalPop();
                }
              },
              child: Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
                child: Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    '#$numIndex',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  isNew ? 'Add Numeric Field #$numIndex' : 'Edit Numeric Field #$numIndex',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () async {
                                  final shouldClose = await handleModalClose(ctx);
                                  if (shouldClose && ctx.mounted && !isModalPopped) {
                                    safeModalPop();
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          TextField(
                            controller: modalLabelController,
                            autofocus: isNew,
                            decoration: InputDecoration(
                              labelText: 'Numeric $numIndex Label',
                              hintText: 'e.g. Weight, Distance, Price',
                              prefixIcon: const Icon(Icons.title_rounded),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onChanged: (_) {
                              setModalState(() {});
                            },
                          ),
                          const SizedBox(height: 12),

                          // Field Type Selector: Number vs Duration (hr:min)
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<bool>(
                              key: const Key('numeric_field_type_segmented'),
                              segments: const [
                                ButtonSegment<bool>(
                                  value: false,
                                  icon: Icon(Icons.numbers_rounded, size: 18),
                                  label: Text('Number'),
                                ),
                                ButtonSegment<bool>(
                                  value: true,
                                  icon: Icon(Icons.schedule_rounded, size: 18),
                                  label: Text('Duration (hr:min)'),
                                ),
                              ],
                              selected: {isDuration},
                              onSelectionChanged: (selection) {
                                if (selection.isNotEmpty) {
                                  AppHaptics.selection();
                                  setModalState(() {
                                    isDuration = selection.first;
                                    if (isDuration) {
                                      isEditable = true;
                                      currentFormula = '';
                                      formulaError = null;
                                    }
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 12),

                          if (!isDuration) ...[
                            TextField(
                              controller: modalUnitController,
                              decoration: InputDecoration(
                                labelText: 'Unit',
                                hintText: 'e.g. kg, km, \$',
                                prefixIcon: const Icon(Icons.straighten_rounded),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onChanged: (_) {
                                setModalState(() {});
                              },
                            ),
                            const SizedBox(height: 16),
                          ],

                          Material(
                            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(12),
                            clipBehavior: Clip.antiAlias,
                            child: SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                              title: const Text('Editable Field', style: TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                isDuration
                                    ? 'Duration fields are always editable'
                                    : (isEditable
                                        ? 'User can enter value directly during logging'
                                        : 'Non-editable: auto-calculated via formula'),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              value: isDuration ? true : isEditable,
                              onChanged: isDuration
                                  ? null
                                  : (val) {
                                      setModalState(() {
                                        isEditable = val;
                                        if (isEditable) {
                                          // If edit is enabled, whatever function is there, it should be removed
                                          currentFormula = '';
                                          formulaError = null;
                                        }
                                      });
                                    },
                            ),
                          ),
                          const SizedBox(height: 16),

                          if (!isEditable) ...[
                            const SizedBox(height: 16),
                            Text(
                              'Calculation Function',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Required because this field is non-editable. Can only be derived from editable fields.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (currentFormula.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.functions, size: 16, color: colorScheme.tertiary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '= $displayFormula',
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          fontFamily: 'monospace',
                                          color: colorScheme.tertiary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      tooltip: 'Edit formula',
                                      onPressed: () async {
                                        final newFormula = await _openFormulaEditor(
                                          context,
                                          numIndex,
                                          initialFormula: currentFormula,
                                          currentEditable: {
                                            ..._numEditable,
                                            numIndex: false,
                                          },
                                          currentFieldLabel: modalLabelController.text.trim(),
                                        );
                                        if (newFormula != null) {
                                          setModalState(() {
                                            currentFormula = newFormula;
                                            formulaError = null;
                                          });
                                        }
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 18),
                                      tooltip: 'Clear formula',
                                      onPressed: () {
                                        setModalState(() {
                                          currentFormula = '';
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              )
                            else
                              OutlinedButton.icon(
                                icon: const Icon(Icons.functions, size: 18),
                                label: const Text('Add Function / Formula'),
                                onPressed: () async {
                                  final newFormula = await _openFormulaEditor(
                                    context,
                                    numIndex,
                                    initialFormula: currentFormula,
                                    currentEditable: {
                                      ..._numEditable,
                                      numIndex: false,
                                    },
                                    currentFieldLabel: modalLabelController.text.trim(),
                                  );
                                  if (newFormula != null) {
                                    setModalState(() {
                                      currentFormula = newFormula;
                                      formulaError = null;
                                    });
                                  }
                                },
                              ),
                            if (formulaError != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                formulaError!,
                                style: TextStyle(
                                  color: colorScheme.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ],

                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Child Log Aggregation',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Roll-up rule for child logs',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    key: const Key('child_log_aggregation_dropdown'),
                                    value: selectedAgg,
                                    isDense: true,
                                    borderRadius: BorderRadius.circular(10),
                                    items: ['SUM', 'AVG', 'MIN', 'MAX', 'COUNT', 'LAST'].map((agg) {
                                      return DropdownMenuItem(
                                        value: agg,
                                        child: Text(
                                          agg,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setModalState(() {
                                          selectedAgg = val;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          Row(
                            children: [
                              if (!isNew) ...[
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: colorScheme.error,
                                    side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
                                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                  ),
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                  label: const Text('Delete'),
                                  onPressed: () {
                                    safeModalPop();
                                    _confirmDeleteField(context, numIndex);
                                  },
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: FilledButton(
                                  key: const Key('save_numeric_modal_button'),
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  child: Text(isNew ? 'Add Field' : 'Done'),
                                  onPressed: () {
                                    if (!isEditable) {
                                      if (currentFormula.trim().isEmpty) {
                                        setModalState(() {
                                          formulaError = 'Calculation function is required for non-editable fields';
                                        });
                                        return;
                                      }
                                      // Validate formula against editable-only fields
                                      final available = [
                                        for (int i = 1; i <= (isNew ? max(_activeNumerics, numIndex) : _activeNumerics); i++)
                                          if (i != numIndex && (_numEditable[i] ?? true)) i,
                                      ];
                                      final err = FormulaEvaluator.validateFormula(
                                        formula: currentFormula,
                                        targetIndex: numIndex,
                                        availableIndices: available,
                                        fieldLabels: fieldLabels,
                                      );
                                      if (err != null) {
                                        setModalState(() {
                                          formulaError = err;
                                        });
                                        return;
                                      }
                                    } else {
                                      currentFormula = '';
                                    }

                                    _numLabelControllers[numIndex - 1].text = modalLabelController.text.trim();
                                    _unitLabelControllers[numIndex - 1].text =
                                        isDuration ? '' : modalUnitController.text.trim();
                                    _numEditable[numIndex] = isEditable;
                                    if (isDuration) {
                                      _numDuration[numIndex] = true;
                                    } else {
                                      _numDuration.remove(numIndex);
                                    }
                                    _numAggregations[numIndex] = selectedAgg;
                                    if (currentFormula.isNotEmpty) {
                                      _numFormulas[numIndex] = currentFormula;
                                    } else {
                                      _numFormulas.remove(numIndex);
                                    }
                                    if (isNew) {
                                      _activeNumerics = numIndex;
                                      _slotOriginalIndices.add(null);
                                    }
                                    if (_isAuto) _syncAutoPattern();
                                    setState(() {});
                                    safeModalPop();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
},
);
}

  Future<void> _confirmDeleteField(BuildContext context, int numIndex) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Delete Numeric Field #$numIndex?'),
        content: const Text('This will remove this field and re-order the remaining fields.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      _deleteNumericField(numIndex);
    }
  }

  void _deleteNumericField(int numIndex) {
    setState(() {
      if (numIndex - 1 < _slotOriginalIndices.length) {
        final orig = _slotOriginalIndices.removeAt(numIndex - 1);
        if (orig != null) {
          _deletedOriginalIndices.add(orig);
        }
      }
      for (int i = numIndex; i < _activeNumerics; i++) {
        _numLabelControllers[i - 1].text = _numLabelControllers[i].text;
        _unitLabelControllers[i - 1].text = _unitLabelControllers[i].text;
        _numEditable[i] = _numEditable[i + 1] ?? true;
        if (_numDuration[i + 1] == true) {
          _numDuration[i] = true;
        } else {
          _numDuration.remove(i);
        }
        if (_numAggregations.containsKey(i + 1)) {
          _numAggregations[i] = _numAggregations[i + 1]!;
        } else {
          _numAggregations.remove(i);
        }
        if (_numFormulas.containsKey(i + 1)) {
          _numFormulas[i] = _numFormulas[i + 1]!;
        } else {
          _numFormulas.remove(i);
        }
      }
      _numLabelControllers[_activeNumerics - 1].clear();
      _unitLabelControllers[_activeNumerics - 1].clear();
      _numEditable.remove(_activeNumerics);
      _numDuration.remove(_activeNumerics);
      _numAggregations.remove(_activeNumerics);
      _numFormulas.remove(_activeNumerics);
      _activeNumerics--;

      if (_isAuto) {
        _syncAutoPattern();
      }
    });
  }

  /// Opens the modal bottom sheet allowing users to author, test, and save an arithmetic formula for [numericIndex].
  Future<String?> _openFormulaEditor(
    BuildContext context,
    int numericIndex, {
    String? initialFormula,
    Map<int, bool>? currentEditable,
    String? currentFieldLabel,
  }) async {
    final fieldLabel = (currentFieldLabel != null && currentFieldLabel.trim().isNotEmpty)
        ? currentFieldLabel.trim()
        : (_numLabelControllers[numericIndex - 1].text.trim().isNotEmpty
            ? _numLabelControllers[numericIndex - 1].text.trim()
            : 'Numeric $numericIndex');

    final maxCount = max(_activeNumerics, numericIndex);
    final effectiveEditable = currentEditable ?? _numEditable;

    // Map of active labels
    final labels = <int, String>{};
    for (int i = 0; i < maxCount; i++) {
      if (i + 1 == numericIndex) {
        labels[i + 1] = fieldLabel;
      } else {
        final l = i < _numLabelControllers.length ? _numLabelControllers[i].text.trim() : '';
        labels[i + 1] = l.isNotEmpty ? l : 'num${i + 1}';
      }
    }

    final availableIndices = [
      for (int i = 1; i <= maxCount; i++)
        if (i != numericIndex && (effectiveEditable[i] ?? true)) i,
    ];

    final formulaToUse = initialFormula ?? (_numFormulas[numericIndex] ?? '');

    final result = await FormulaEditorBottomSheet.show(
      context: context,
      fieldLabel: fieldLabel,
      subtitle: 'Auto-calculates from other fields',
      initialFormula: formulaToUse,
      fieldLabels: labels,
      availableIndices: availableIndices,
      targetIndex: numericIndex,
      accentColor: Color(_colorSeed),
      isAutomation: false,
    );

    if (result != null) {
      setState(() {
        _numFormulas[numericIndex] = result;
      });
    }

    return result;
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Text(
        title, 
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.bold,
        )
      ),
    );
  }

  void _syncAutoPattern() {
    if (!_isAuto) return;
    _patternTokens = _generateAutoTokens();
    for (final token in _patternTokens) {
      if (token.type == FormatTokenType.separator) {
        final c = _tokenControllers[token.id];
        if (c != null && c.text != token.text) {
          c.text = token.text;
        }
      }
    }
  }

  List<FormatToken> _generateAutoTokens() {
    final tokens = <FormatToken>[];
    if (_activeNumerics == 0) return tokens;

    const sepChar = '•';

    for (int i = 0; i < _activeNumerics && i < 10; i++) {
      if (i > 0) {
        tokens.add(FormatToken(
          id: 'sep_auto_$i',
          type: FormatTokenType.separator,
          text: ' $sepChar ',
        ));
      }
      tokens.add(FormatToken(
        id: 'num_auto_$i',
        type: FormatTokenType.numeric,
        fieldIndex: i,
      ));

      final unit = _unitLabelControllers[i].text.trim();
      if (unit.isNotEmpty) {
        tokens.add(FormatToken(
          id: 'unit_auto_$i',
          type: FormatTokenType.unit,
          fieldIndex: i,
        ));
      }
    }

    return tokens;
  }

  String _serializePattern() {
    if (_isAuto) {
      final numLabels = _numLabelControllers.map((c) => c.text.trim()).toList();
      final unitLabels = _unitLabelControllers.map((c) => c.text.trim()).toList();
      return DisplayFormatHelper.generateDefaultFormat(
        numericLabels: numLabels,
        unitLabels: unitLabels,
        activeCount: _activeNumerics,
      );
    }

    if (_patternTokens.isEmpty) {
      return '';
    }

    final sb = StringBuffer();
    for (int i = 0; i < _patternTokens.length; i++) {
      final token = _patternTokens[i];
      switch (token.type) {
        case FormatTokenType.numeric:
          final label = token.fieldIndex < _numLabelControllers.length &&
                  _numLabelControllers[token.fieldIndex].text.trim().isNotEmpty
              ? _numLabelControllers[token.fieldIndex].text.trim()
              : (token.text.isNotEmpty ? token.text : 'Num ${token.fieldIndex + 1}');
          sb.write('[$label]');
          break;
        case FormatTokenType.unit:
          final unit = token.fieldIndex < _unitLabelControllers.length &&
                  _unitLabelControllers[token.fieldIndex].text.trim().isNotEmpty
              ? _unitLabelControllers[token.fieldIndex].text.trim()
              : token.text;
          if (unit.isNotEmpty) {
            sb.write('[$unit]');
          }
          break;
        case FormatTokenType.separator:
          sb.write(token.text);
          break;
      }
    }
    return sb.toString();
  }

  void _parseFormatToTokens(String format) {
    _patternTokens.clear();
    final tokenRegex = RegExp(r'\[([^\]]+)\]');
    int lastEnd = 0;

    for (final match in tokenRegex.allMatches(format)) {
      if (match.start > lastEnd) {
        final sepText = format.substring(lastEnd, match.start);
        if (sepText.isNotEmpty) {
          _patternTokens.add(FormatToken(
            id: 'sep_${_patternTokens.length}_${DateTime.now().microsecondsSinceEpoch}',
            type: FormatTokenType.separator,
            text: sepText,
          ));
        }
      }

      final insideToken = match.group(1)!.trim();
      int matchedNumIndex = -1;
      for (int i = 0; i < _numLabelControllers.length; i++) {
        final label = i < _numLabelControllers.length ? _numLabelControllers[i].text.trim() : '';
        if (label.isNotEmpty && label.toLowerCase() == insideToken.toLowerCase()) {
          matchedNumIndex = i;
          break;
        }
        if (insideToken.toLowerCase() == 'num ${i + 1}' || insideToken.toLowerCase() == 'numeric ${i + 1}') {
          matchedNumIndex = i;
          break;
        }
      }

      int matchedUnitIndex = -1;
      // If preceding token was numeric, prefer matching its unit if compatible
      if (_patternTokens.isNotEmpty && _patternTokens.last.type == FormatTokenType.numeric) {
        final prevIdx = _patternTokens.last.fieldIndex;
        if (prevIdx < _unitLabelControllers.length) {
          final u = _unitLabelControllers[prevIdx].text.trim();
          if (u.isNotEmpty && u.toLowerCase() == insideToken.toLowerCase()) {
            matchedUnitIndex = prevIdx;
          }
        }
      }
      if (matchedUnitIndex == -1) {
        for (int i = 0; i < _unitLabelControllers.length; i++) {
          final unit = i < _unitLabelControllers.length ? _unitLabelControllers[i].text.trim() : '';
          if (unit.isNotEmpty && unit.toLowerCase() == insideToken.toLowerCase()) {
            matchedUnitIndex = i;
            break;
          }
          if (insideToken.toLowerCase() == 'unit ${i + 1}') {
            matchedUnitIndex = i;
            break;
          }
        }
      }

      // If both numeric and unit matched (e.g. kmpl), check if a numeric token for this index already exists
      if (matchedNumIndex != -1 && matchedUnitIndex != -1) {
        final alreadyHasNum = _patternTokens.any(
          (t) => t.type == FormatTokenType.numeric && t.fieldIndex == matchedNumIndex,
        );
        if (alreadyHasNum) {
          matchedNumIndex = -1;
        }
      }

      if (matchedNumIndex != -1) {
        _patternTokens.add(FormatToken(
          id: 'num_${_patternTokens.length}_${DateTime.now().microsecondsSinceEpoch}',
          type: FormatTokenType.numeric,
          fieldIndex: matchedNumIndex,
          text: insideToken,
        ));
      } else if (matchedUnitIndex != -1) {
        _patternTokens.add(FormatToken(
          id: 'unit_${_patternTokens.length}_${DateTime.now().microsecondsSinceEpoch}',
          type: FormatTokenType.unit,
          fieldIndex: matchedUnitIndex,
          text: insideToken,
        ));
      } else {
        _patternTokens.add(FormatToken(
          id: 'custom_${_patternTokens.length}_${DateTime.now().microsecondsSinceEpoch}',
          type: FormatTokenType.separator,
          text: '[$insideToken]',
        ));
      }

      lastEnd = match.end;
    }

    if (lastEnd < format.length) {
      final trailing = format.substring(lastEnd);
      if (trailing.trim().isNotEmpty) {
        _patternTokens.add(FormatToken(
          id: 'sep_${_patternTokens.length}_${DateTime.now().microsecondsSinceEpoch}',
          type: FormatTokenType.separator,
          text: trailing,
        ));
      }
    }
  }

  void _addToken(FormatToken token, {int? atIndex}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _isAuto = false;
      if (atIndex != null && atIndex >= 0 && atIndex <= _patternTokens.length) {
        _patternTokens.insert(atIndex, token);
      } else {
        _patternTokens.add(token);
      }
    });
  }

  TextEditingController _getControllerForToken(FormatToken token) {
    var controller = _tokenControllers[token.id];
    if (controller == null) {
      controller = TextEditingController(text: token.text);
      _tokenControllers[token.id] = controller;
    } else if (controller.text != token.text && !(_tokenFocusNodes[token.id]?.hasFocus ?? false)) {
      controller.text = token.text;
    }
    return controller;
  }

  FocusNode _getFocusNodeForToken(FormatToken token) {
    return _tokenFocusNodes.putIfAbsent(token.id, () => FocusNode());
  }

  void _insertTextTokenAt(int index, {String initialText = ''}) {
    final newId = 'text_${DateTime.now().microsecondsSinceEpoch}';
    final newToken = FormatToken(
      id: newId,
      type: FormatTokenType.separator,
      text: initialText,
    );
    final controller = TextEditingController(text: initialText);
    final focusNode = FocusNode();
    _tokenControllers[newId] = controller;
    _tokenFocusNodes[newId] = focusNode;

    setState(() {
      _isAuto = false;
      final clamped = index.clamp(0, _patternTokens.length);
      _patternTokens.insert(clamped, newToken);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        focusNode.requestFocus();
      }
    });
  }

  void _removeTokenAt(int index) {
    if (index >= 0 && index < _patternTokens.length) {
      setState(() {
        final removed = _patternTokens.removeAt(index);
        _tokenControllers[removed.id]?.dispose();
        _tokenControllers.remove(removed.id);
        _tokenFocusNodes[removed.id]?.dispose();
        _tokenFocusNodes.remove(removed.id);
        _isAuto = false;
      });
    }
  }

  void _removeLastToken() {
    if (_patternTokens.isNotEmpty) {
      _removeTokenAt(_patternTokens.length - 1);
    }
  }

  void _clearPattern() {
    setState(() {
      for (final c in _tokenControllers.values) {
        c.dispose();
      }
      _tokenControllers.clear();
      for (final f in _tokenFocusNodes.values) {
        f.dispose();
      }
      _tokenFocusNodes.clear();
      _patternTokens.clear();
      _isAuto = false;
    });
  }

  void _handleDrop(TokenDragPayload payload, {int? toIndex}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _isAuto = false;
      if (payload.fromIndex != null) {
        final oldIndex = payload.fromIndex!;
        if (oldIndex >= 0 && oldIndex < _patternTokens.length) {
          final token = _patternTokens.removeAt(oldIndex);
          final targetIndex = toIndex ?? _patternTokens.length;
          final clampedIndex = targetIndex.clamp(0, _patternTokens.length);
          _patternTokens.insert(clampedIndex, token);
        }
      } else {
        final targetIndex = toIndex ?? _patternTokens.length;
        final clampedIndex = targetIndex.clamp(0, _patternTokens.length);
        _patternTokens.insert(clampedIndex, payload.token);
      }
    });
  }

  Widget _buildAllowedChildCategoriesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final templatesBloc = context.watch<TemplatesBloc>();
    final allTemplates = CategoryOrderService.sortTemplates<Template>(
      templates: templatesBloc.state.templates,
      getId: (t) => t.id,
    );
    final isRestricted = _allowedChildCategories != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_tree_outlined, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Allowed Sub-Log Categories',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const InfoTooltipIcon(
                        title: 'Allowed Sub-Log Categories',
                        message:
                            'Restrict which categories can be created or attached as child logs under this category.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('All Categories')),
                    selected: !isRestricted,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _allowedChildCategories = null;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Restricted')),
                    selected: isRestricted,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _allowedChildCategories = _allowedChildCategories ?? [];
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            if (isRestricted) ...[
              const SizedBox(height: 12),
              if (allTemplates.isEmpty)
                Text(
                  'No categories available',
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: allTemplates.map((t) {
                    final isSelected = _allowedChildCategories!.contains(t.id);
                    return FilterChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                      avatar: Text(t.icon ?? '📁', style: const TextStyle(fontSize: 14)),
                      label: Text(t.name),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            if (!_allowedChildCategories!.contains(t.id)) {
                              _allowedChildCategories!.add(t.id);
                            }
                          } else {
                            _allowedChildCategories!.remove(t.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDisplayFormatSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>();

    final activeTokens = <Widget>[];

    for (int i = 0; i < _activeNumerics; i++) {
      final numLabel = _numLabelControllers[i].text.trim().isNotEmpty
          ? _numLabelControllers[i].text.trim()
          : 'Num ${i + 1}';
      final unitLabel = _unitLabelControllers[i].text.trim();

      activeTokens.add(
        _buildDraggableTokenChip(
          context: context,
          label: numLabel,
          icon: Icons.tag,
          isUnit: false,
          fieldIndex: i,
        ),
      );

      if (unitLabel.isNotEmpty) {
        activeTokens.add(
          _buildDraggableTokenChip(
            context: context,
            label: unitLabel,
            icon: Icons.straighten,
            isUnit: true,
            fieldIndex: i,
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, 'Log Display Format'),

        // Available Fields Tray
        if (activeTokens.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Row(
              children: [
                Icon(Icons.touch_app_outlined, size: 14, color: colorScheme.primary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Available Fields (drag or tap to add):',
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: activeTokens,
          ),
          const SizedBox(height: 14),
        ] else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
              border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Add numeric fields above to use them here as draggable tokens.',
                    style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Format Pattern Container
        DragTarget<TokenDragPayload>(
          onWillAcceptWithDetails: (details) => true,
          onAcceptWithDetails: (details) => _handleDrop(details.data),
          builder: (context, candidateData, rejectedData) {
            final isHovering = candidateData.isNotEmpty;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusScope.of(context).unfocus(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: isHovering
                      ? colorScheme.primary.withValues(alpha: 0.12)
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                  border: Border.all(
                    color: isHovering ? colorScheme.primary : colorScheme.outlineVariant,
                    width: isHovering ? 2.0 : 1.0,
                  ),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isHovering ? Icons.add_circle : Icons.format_paint_outlined,
                              size: 16,
                              color: isHovering ? colorScheme.primary : colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isHovering ? 'Drop token here' : 'Format Pattern',
                              style: textTheme.labelMedium?.copyWith(
                                color: isHovering ? colorScheme.primary : colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ChoiceChip(
                              label: const Text('Auto', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              selected: _isAuto,
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              onSelected: (selected) {
                                setState(() {
                                  _isAuto = true;
                                  _syncAutoPattern();
                                });
                              },
                            ),
                            if (_patternTokens.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              IconButton(
                                icon: const Icon(Icons.backspace_outlined, size: 16),
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Delete last chip',
                                onPressed: _removeLastToken,
                              ),
                              IconButton(
                                icon: const Icon(Icons.clear, size: 16),
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Clear pattern',
                                onPressed: _clearPattern,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Pattern Chips Wrap & Inline Text Input
                    _buildPatternContent(context),
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 16),

        // Live Ledger Preview Card
        _buildLivePreviewCard(context),
      ],
    );
  }

  Widget _buildPatternContent(BuildContext context) {
    final chips = <Widget>[];

    if (_patternTokens.isEmpty) {
      chips.add(
        _buildInsertTextButton(
          context: context,
          atIndex: 0,
          tooltip: 'Add text',
        ),
      );
    } else {
      // 1. Insertion button at the beginning (if first token is not already a separator)
      if (_patternTokens.first.type != FormatTokenType.separator) {
        chips.add(
          _buildInsertTextButton(
            context: context,
            atIndex: 0,
            tooltip: 'Add text at beginning',
          ),
        );
      }

      // 2. Iterate through pattern tokens
      for (int i = 0; i < _patternTokens.length; i++) {
        final token = _patternTokens[i];

        // Render token chip (either field chip or editable text)
        chips.add(_buildPatternChip(context: context, token: token, index: i));

        // If current token is not a separator, and next token exists and is also not a separator:
        // insert a compact "+" button between them!
        if (token.type != FormatTokenType.separator &&
            i < _patternTokens.length - 1 &&
            _patternTokens[i + 1].type != FormatTokenType.separator) {
          chips.add(
            _buildInsertTextButton(
              context: context,
              atIndex: i + 1,
              tooltip: 'Insert text or drop chip here',
            ),
          );
        }
      }

      // 3. Insertion button at the end (if last token is not already a separator)
      if (_patternTokens.last.type != FormatTokenType.separator) {
        chips.add(
          _buildInsertTextButton(
            context: context,
            atIndex: _patternTokens.length,
            tooltip: 'Add text at end',
          ),
        );
      }
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 6,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: chips,
      ),
    );
  }

  Widget _buildInsertTextButton({
    required BuildContext context,
    required int atIndex,
    String? tooltip,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final styles = Theme.of(context).extension<AppStyles>();

    final buttonWidget = Tooltip(
      message: tooltip ??
          (atIndex == 0
              ? 'Add text at beginning'
              : (atIndex == _patternTokens.length ? 'Add text at end' : 'Insert text')),
      child: InkWell(
        onTap: () => _insertTextTokenAt(atIndex),
        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              width: 1,
            ),
          ),
          child: Icon(
            Icons.add,
            size: 13,
            color: colorScheme.primary,
          ),
        ),
      ),
    );

    return DragTarget<TokenDragPayload>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) => _handleDrop(details.data, toIndex: atIndex),
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
            border: isHovering
                ? Border.all(color: colorScheme.primary, width: 2)
                : null,
          ),
          child: buttonWidget,
        );
      },
    );
  }

  Widget _buildEditableTextTokenChip({
    required BuildContext context,
    required FormatToken token,
    required int index,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final controller = _getControllerForToken(token);
    final focusNode = _getFocusNodeForToken(token);

    final textLen = controller.text.length;
    final estimatedWidth = (textLen * 8.5 + 46.0).clamp(48.0, 220.0);

    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.backspace ||
                event.logicalKey == LogicalKeyboardKey.delete)) {
          if (controller.text.isEmpty) {
            _removeTokenAt(index);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Container(
        height: 32,
        constraints: BoxConstraints(minWidth: estimatedWidth),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
          border: Border.all(
            color: focusNode.hasFocus ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.7),
            width: focusNode.hasFocus ? 1.5 : 1.0,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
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
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                  ),
                  onChanged: (val) {
                    _patternTokens[index] = FormatToken(
                      id: token.id,
                      type: FormatTokenType.separator,
                      text: val,
                    );
                    _isAuto = false;
                    setState(() {});
                  },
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
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPatternChip({
    required BuildContext context,
    required FormatToken token,
    required int index,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final chipPayload = TokenDragPayload(token: token, fromIndex: index);

    Widget chipContent;

    switch (token.type) {
      case FormatTokenType.numeric:
        final label = token.fieldIndex < _numLabelControllers.length &&
                _numLabelControllers[token.fieldIndex].text.trim().isNotEmpty
            ? _numLabelControllers[token.fieldIndex].text.trim()
            : (token.text.isNotEmpty ? token.text : 'Num ${token.fieldIndex + 1}');

        chipContent = Focus(
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.backspace ||
                    event.logicalKey == LogicalKeyboardKey.delete)) {
              _removeTokenAt(index);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Container(
            padding: const EdgeInsets.only(left: 10, right: 6, top: 6, bottom: 6),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
              border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.tag, size: 14, color: colorScheme.onPrimaryContainer),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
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
                      size: 14,
                      color: colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        break;

      case FormatTokenType.unit:
        final unit = token.fieldIndex < _unitLabelControllers.length &&
                _unitLabelControllers[token.fieldIndex].text.trim().isNotEmpty
            ? _unitLabelControllers[token.fieldIndex].text.trim()
            : token.text;

        chipContent = Focus(
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.backspace ||
                    event.logicalKey == LogicalKeyboardKey.delete)) {
              _removeTokenAt(index);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Container(
            padding: const EdgeInsets.only(left: 10, right: 6, top: 6, bottom: 6),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
              border: Border.all(color: colorScheme.secondary.withValues(alpha: 0.4), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.straighten, size: 14, color: colorScheme.onSecondaryContainer),
                const SizedBox(width: 5),
                Text(
                  unit,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.bold,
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
                      size: 14,
                      color: colorScheme.onSecondaryContainer.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        break;

      case FormatTokenType.separator:
        chipContent = _buildEditableTextTokenChip(
          context: context,
          token: token,
          index: index,
        );
        break;
    }

    return DragTarget<TokenDragPayload>(
      onWillAcceptWithDetails: (details) => details.data.fromIndex != index,
      onAcceptWithDetails: (details) => _handleDrop(details.data, toIndex: index),
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return Draggable<TokenDragPayload>(
          data: chipPayload,
          feedback: Material(
            color: Colors.transparent,
            child: Opacity(opacity: 0.85, child: chipContent),
          ),
          childWhenDragging: Opacity(opacity: 0.25, child: chipContent),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
              border: isHovering
                  ? Border.all(color: colorScheme.primary, width: 2)
                  : null,
            ),
            child: chipContent,
          ),
        );
      },
    );
  }

  Widget _buildDraggableTokenChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool isUnit,
    required int fieldIndex,
  }) {
    final token = FormatToken(
      id: '${isUnit ? "unit" : "num"}_${fieldIndex}_${DateTime.now().microsecondsSinceEpoch}',
      type: isUnit ? FormatTokenType.unit : FormatTokenType.numeric,
      fieldIndex: fieldIndex,
      text: label,
    );
    final payload = TokenDragPayload(token: token, fromIndex: null);

    return Draggable<TokenDragPayload>(
      data: payload,
      feedback: Material(
        color: Colors.transparent,
        child: _buildTokenChip(
          context: context,
          label: label,
          icon: icon,
          isUnit: isUnit,
          isDragging: true,
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.35,
        child: _buildTokenChip(
          context: context,
          label: label,
          icon: icon,
          isUnit: isUnit,
        ),
      ),
      child: InkWell(
        onTap: () => _addToken(token),
        borderRadius: BorderRadius.circular(12),
        child: _buildTokenChip(
          context: context,
          label: label,
          icon: icon,
          isUnit: isUnit,
        ),
      ),
    );
  }

  Widget _buildTokenChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool isUnit,
    bool isDragging = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final bgColor = isUnit
        ? colorScheme.secondaryContainer
        : colorScheme.primaryContainer;
    final fgColor = isUnit
        ? colorScheme.onSecondaryContainer
        : colorScheme.onPrimaryContainer;
    final borderColor = isUnit
        ? colorScheme.secondary.withValues(alpha: 0.4)
        : colorScheme.primary.withValues(alpha: 0.4);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: isDragging
            ? [
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fgColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLivePreviewCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accentColor = Color(_colorSeed);

    final numLabels = _numLabelControllers.map((c) => c.text.trim()).toList();
    final unitLabels = _unitLabelControllers.map((c) => c.text.trim()).toList();

    final previewText = DisplayFormatHelper.generatePreview(
      format: _serializePattern(),
      numericLabels: numLabels,
      unitLabels: unitLabels,
      activeCount: _activeNumerics,
    );

    final title = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'Category Preview';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
          child: Row(
            children: [
              Icon(Icons.remove_red_eye_outlined, size: 14, color: colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                'LIVE LEDGER PREVIEW',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        LogCard(
          icon: _icon,
          title: title,
          formattedValue: previewText,
          timeText: 'Just now',
          accentColor: accentColor,
        ),
      ],
    );
  }

  Widget _buildStarterPresetsSection(BuildContext context, AppStyles? styles) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      key: const Key('starter_presets_section'),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.category_outlined, size: 16, color: colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                'Default Categories',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                'Tap to pre-fill',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: DefaultTemplatePreset.presets.map((preset) {
                final isSelected = _nameController.text.trim().toLowerCase() == preset.name.toLowerCase();
                final accentColor = Color(preset.colorSeed);
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    key: Key('preset_chip_${preset.name.toLowerCase()}'),
                    avatar: Text(preset.icon, style: const TextStyle(fontSize: 14)),
                    label: Text(preset.name),
                    selected: isSelected,
                    selectedColor: accentColor.withValues(alpha: 0.18),
                    backgroundColor: colorScheme.surface,
                    showCheckmark: false,
                    side: BorderSide(
                      color: isSelected
                          ? accentColor
                          : colorScheme.outlineVariant.withValues(alpha: 0.5),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? accentColor : colorScheme.onSurface,
                      fontSize: 12.5,
                    ),
                    onSelected: (selected) {
                      _applyPreset(preset);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconSelector(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>();
    final radius = styles?.radiusSmall ?? 12.0;
    final activeColor = Color(_colorSeed);

    return SizedBox(
      height: 44,
      width: 44,
      child: Material(
        color: activeColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: () => _showIconPicker(context),
          child: Center(
            child: Text(
              _icon,
              style: const TextStyle(fontSize: 22),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildColorSelector(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>();
    final radius = styles?.radiusSmall ?? 12.0;
    final activeColor = Color(_colorSeed);
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 44,
      width: 44,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: () => _showColorPicker(context),
          child: Center(
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: activeColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.outline.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.palette_outlined,
                size: 15,
                color: activeColor.computeLuminance() > 0.5
                    ? colorScheme.surface
                    : colorScheme.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showIconPicker(BuildContext context) {
    IconPickerModal.show(
      context,
      initialIcon: _icon,
      title: 'Select Category Icon',
      accentColor: Color(_colorSeed),
      onSelected: (emoji) {
        setState(() => _icon = emoji);
      },
    );
  }

  void _showColorPicker(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    int selectedColorSeed = _colorSeed;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(styles?.radiusLarge ?? 28.0)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final activeColor = Color(selectedColorSeed);
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.all(styles?.spacingMedium ?? 16.0),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title row
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Select Category Color',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant),
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Card Live Preview
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: activeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 24.0),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: activeColor.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                              ),
                              child: Center(
                                child: Text(_icon, style: const TextStyle(fontSize: 22)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _nameController.text.trim().isEmpty ? 'Category Name' : _nameController.text.trim(),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Preview of category theme color',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Swatch Grid
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        alignment: WrapAlignment.center,
                        children: kTemplateColorPalette.map((seed) {
                          final isSelected = selectedColorSeed == seed;
                          final swatchColor = Color(seed);
                          return InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () {
                              setModalState(() {
                                selectedColorSeed = seed;
                              });
                            },
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: swatchColor,
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(color: colorScheme.onSurface, width: 3)
                                    : null,
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: swatchColor.withValues(alpha: 0.5),
                                          blurRadius: 8,
                                          spreadRadius: 1,
                                        )
                                      ]
                                    : null,
                            ),
                            child: isSelected
                                ? Icon(
                                    Icons.check,
                                    size: 22,
                                    color: swatchColor.computeLuminance() > 0.5
                                        ? colorScheme.surface
                                        : colorScheme.onPrimary,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    // Save Color Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() => _colorSeed = selectedColorSeed);
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Save Color'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
  }


}
