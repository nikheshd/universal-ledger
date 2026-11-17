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
import '../../utils/display_format_helper.dart';
import '../../utils/formula_evaluator.dart';
import '../logs/log_card.dart';
import '../tags/tag_manager_modal.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/icon_picker_modal.dart';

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

/// Represents a token within an arithmetic formula expression.
class FormulaToken {
  /// Unique identifier for this token instance (used for keys and drag tracking).
  final String id;

  /// Human-readable label displayed on the token chip (e.g. 'Weight', '×', '100').
  final String displayText;

  /// The raw string representation used for mathematical evaluation (e.g. 'num1', '*', '100').
  final String rawText;

  /// Whether this token represents a numeric field variable reference.
  final bool isVariable;

  /// The 1-based numeric field slot index (1..4) if [isVariable] is true.
  final int? fieldIndex;

  /// Creates a [FormulaToken].
  const FormulaToken({
    required this.id,
    required this.displayText,
    required this.rawText,
    this.isVariable = false,
    this.fieldIndex,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormulaToken &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          displayText == other.displayText &&
          rawText == other.rawText &&
          isVariable == other.isVariable &&
          fieldIndex == other.fieldIndex;

  @override
  int get hashCode =>
      id.hashCode ^
      displayText.hashCode ^
      rawText.hashCode ^
      isVariable.hashCode ^
      fieldIndex.hashCode;
}

/// Payload for dragging formula tokens either from the available fields tray or to reorder within the formula container.
class FormulaTokenDragPayload {
  /// The token being dragged.
  final FormulaToken token;

  /// The original index in the formula tokens list, or null if dragged from the available tray.
  final int? fromIndex;

  /// Creates a payload with the dragged [token] and optional [fromIndex].
  const FormulaTokenDragPayload({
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
  bool _showAdvanced = false;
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
  List<PresetTag> _categoryTags = [];
  bool _initializedTags = false;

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
  late List<String> _initialCategoryTagNames;
  late final String _initialPatternString;
  bool _canPopNow = false;

  void _onFieldChanged() {
    if (_isAuto) {
      _syncAutoPattern();
    }
    if (mounted) setState(() {});
  }

  void _applyPreset(DefaultTemplatePreset preset) {
    _nameController.text = preset.name;
    _descController.text = preset.description;
    _icon = preset.icon;
    _colorSeed = preset.colorSeed;

    for (var c in _numLabelControllers) {
      c.text = '';
    }
    for (var c in _unitLabelControllers) {
      c.text = '';
    }

    int active = 0;
    if (preset.numeric1Label != null && preset.numeric1Label!.isNotEmpty) {
      active = 1;
      _numLabelControllers[0].text = preset.numeric1Label!;
      _unitLabelControllers[0].text = preset.unit1Label ?? '';
    }
    if (preset.numeric2Label != null && preset.numeric2Label!.isNotEmpty) {
      active = 2;
      _numLabelControllers[1].text = preset.numeric2Label!;
      _unitLabelControllers[1].text = preset.unit2Label ?? '';
    }
    if (preset.numeric3Label != null && preset.numeric3Label!.isNotEmpty) {
      active = 3;
      _numLabelControllers[2].text = preset.numeric3Label!;
      _unitLabelControllers[2].text = preset.unit3Label ?? '';
    }
    if (preset.numeric4Label != null && preset.numeric4Label!.isNotEmpty) {
      active = 4;
      _numLabelControllers[3].text = preset.numeric4Label!;
      _unitLabelControllers[3].text = preset.unit4Label ?? '';
    }
    if (preset.numeric5Label != null && preset.numeric5Label!.isNotEmpty) {
      active = 5;
      _numLabelControllers[4].text = preset.numeric5Label!;
      _unitLabelControllers[4].text = preset.unit5Label ?? '';
    }
    _activeNumerics = active;

    // Apply formulas from preset if any
    _numFormulas = preset.formulas != null ? Map<int, String>.from(preset.formulas!) : {};

    _categoryTags = preset.defaultTags
        .map((t) => PresetTag(t.name, t.icon))
        .toList();

    final autoFormat = DisplayFormatHelper.generateDefaultFormat(
      numericLabels: _numLabelControllers.map((c) => c.text.trim()).toList(),
      unitLabels: _unitLabelControllers.map((c) => c.text.trim()).toList(),
      activeCount: _activeNumerics,
    );
    if (preset.displayFormat.trim() == autoFormat.trim()) {
      _isAuto = true;
      _syncAutoPattern();
    } else {
      _isAuto = false;
      _parseFormatToTokens(preset.displayFormat);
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

      _numFormulas = FormulaEvaluator.parseFormulasFromConfig(t.fieldsConfigJson);
      _numAggregations = FormulaEvaluator.parseAggregationsFromConfig(t.fieldsConfigJson);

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedTags) {
      _initializedTags = true;
      if (widget.existingTemplate != null) {
        final tagsBloc = _findTagsBloc(context);
        if (tagsBloc != null) {
          final existingDbTags = tagsBloc.state.tagsForTemplate(widget.existingTemplate!.id);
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
    for (int i = 0; i < 5; i++) {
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
    final currentTagNames = _categoryTags.map((t) => t.name.trim().toLowerCase()).toList();
    if (currentTagNames.length != _initialCategoryTagNames.length ||
        !currentTagNames.every((t) => _initialCategoryTagNames.contains(t))) {
      return true;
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
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _save() {
    final enteredName = _nameController.text.trim();
    if (enteredName.isEmpty) {
      AppNotification.showError(context, 'Name is required.');
      return;
    }

    // Uniqueness validation: Ensure category name doesn't exist before (case-insensitive)
    final existingTemplates = context.read<TemplatesBloc>().state.templates;
    final isDuplicate = existingTemplates.any((t) =>
        t.name.trim().toLowerCase() == enteredName.toLowerCase() &&
        t.id != widget.existingTemplate?.id);

    if (isDuplicate) {
      AppNotification.showError(
        context,
        'A category named "$enteredName" already exists.',
      );
      return;
    }

    String? getNum(int i) => _activeNumerics > i && _numLabelControllers[i].text.trim().isNotEmpty ? _numLabelControllers[i].text.trim() : null;
    String? getUnit(int i) => _activeNumerics > i && _unitLabelControllers[i].text.trim().isNotEmpty ? _unitLabelControllers[i].text.trim() : null;

    final savedFormat = _serializePattern();
    var savedFieldsConfig = FormulaEvaluator.encodeFormulasToConfig(
      formulas: _numFormulas,
      existingJson: widget.existingTemplate?.fieldsConfigJson,
    );
    savedFieldsConfig = FormulaEvaluator.encodeAggregationsToConfig(
      aggregations: _numAggregations,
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

    final tagsBloc = _findTagsBloc(context);
    context.read<TemplatesBloc>().add(event);
    if (tagsBloc != null) {
      Future.delayed(const Duration(milliseconds: 100), () {
        tagsBloc.add(const LoadTagsRequested());
      });
    }
    final messenger = ScaffoldMessenger.of(context);
    final isNew = widget.existingTemplate == null;
    _canPopNow = true;
    Navigator.of(context).pop();

    if (isNew) {
      AppNotification.show(context, 'Category "$enteredName" created', messenger: messenger);
    } else {
      AppNotification.show(context, 'Category "$enteredName" updated', messenger: messenger);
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
        'Category "$finalName" cloned',
        messenger: messenger,
      );
    }
  }

  Future<void> _delete() async {
    final template = widget.existingTemplate;
    if (template == null) return;

    final bloc = context.read<TemplatesBloc>();
    final navigator = Navigator.of(context);
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final errorColor = Theme.of(ctx).colorScheme.error;
        return AlertDialog(
          title: const Text('Delete Category'),
          content: const Text('Are you sure? This will delete the category and any associated records.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('Delete', style: TextStyle(color: errorColor)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      bloc.add(DeleteTemplateRequested(template.id));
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
                  // Line 1: Icon, Name, Color
                  Row(
                    children: [
                      _buildIconSelector(context),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextInput(
                          context,
                          'Category Name (e.g. Weight)',
                          controller: _nameController,
                          autofocus: widget.existingTemplate == null && widget.initialPreset == null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildColorSelector(context),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Line 2: Description
                  _buildTextInput(context, 'Description (Optional)', controller: _descController),
                  const SizedBox(height: 16),

                  // Line 3: Category Tags
                  _buildTagsSection(context),
                  const SizedBox(height: 16),

                  // Active Numerics
                  for (int i = 0; i < _activeNumerics; i++) ...[
                    _buildNumericRow(context, index: i),
                    const SizedBox(height: 16),
                  ],

                  // Add Numeric Button
                  if (_activeNumerics < 10)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Add Numeric Field'),
                        onPressed: () {
                          setState(() {
                            _activeNumerics++;
                            if (_isAuto) {
                              _syncAutoPattern();
                            }
                          });
                        },
                      ),
                    ),
                  const SizedBox(height: 8),

                  // Line 5: Advanced Options Toggle
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
                      child: Text(
                        _showAdvanced ? 'Hide Advanced Options' : 'Show Advanced Options',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: colorScheme.primary, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  
                  // Line 6+: Advanced Features
                  if (_showAdvanced) ...[
                    const SizedBox(height: 16),
                    _buildDisplayFormatSection(context),
                    const SizedBox(height: 16),
                    _buildAggregationRulesSection(context),
                  ],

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

  /// Builds the row editor for a numeric field, including label, unit, delete button, and formula chip.
  Widget _buildNumericRow(BuildContext context, {required int index}) {
    final colorScheme = Theme.of(context).colorScheme;
    final numIndex = index + 1;
    final hasFormula = _numFormulas.containsKey(numIndex) && _numFormulas[numIndex]!.isNotEmpty;
    final formulaText = _numFormulas[numIndex] ?? '';

    final fieldLabels = <int, String>{};
    for (int i = 0; i < _activeNumerics; i++) {
      final l = _numLabelControllers[i].text.trim();
      fieldLabels[i + 1] = l.isNotEmpty ? l : 'num${i + 1}';
    }
    final displayFormulaText = FormulaEvaluator.formatFormulaForDisplay(formulaText, fieldLabels);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: _buildTextInput(context, 'Numeric $numIndex Label', controller: _numLabelControllers[index]),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: _buildTextInput(context, 'Unit', controller: _unitLabelControllers[index]),
            ),
            const SizedBox(width: 8),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Theme.of(context).extension<AppStyles>()!.radiusSmall),
              ),
              child: IconButton(
                icon: const Icon(Icons.close),
                color: colorScheme.error,
                onPressed: () {
                  setState(() {
                    _numLabelControllers[index].clear();
                    _unitLabelControllers[index].clear();
                    _numFormulas.remove(numIndex);
                    _activeNumerics = index; 
                    if (_isAuto) {
                      _syncAutoPattern();
                    }
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Formula Row
        Row(
          children: [
            if (hasFormula) ...[
              InputChip(
                avatar: Icon(Icons.functions, size: 16, color: colorScheme.primary),
                label: Text(
                  'fx = $displayFormulaText',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                    fontSize: 12,
                  ),
                ),
                backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.5),
                side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.5)),
                onPressed: () => _openFormulaEditor(context, numIndex),
                deleteIcon: const Icon(Icons.cancel, size: 16),
                deleteButtonTooltipMessage: 'Remove formula',
                onDeleted: () {
                  setState(() {
                    _numFormulas.remove(numIndex);
                  });
                },
              ),
            ] else ...[
              ActionChip(
                avatar: Icon(Icons.functions, size: 14, color: colorScheme.onSurfaceVariant),
                label: Text(
                  'Add fx',
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                onPressed: () => _openFormulaEditor(context, numIndex),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// Formats a test preview number without excess trailing zeroes.
  String _formatPreviewNumber(double val) {
    if (val == val.roundToDouble()) return val.toInt().toString();
    String s = val.toStringAsFixed(3);
    while (s.contains('.') && (s.endsWith('0') || s.endsWith('.'))) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  /// Parses a stored raw formula string into interactive [FormulaToken]s.
  List<FormulaToken> _parseFormulaStringToTokens(String formula, Map<int, String> fieldLabels) {
    final tokens = <FormulaToken>[];
    if (formula.trim().isEmpty) return tokens;

    final regExp = RegExp(r'(\d+\.?\d*|\.\d+)|([+\-*/×÷−^()])|(\[[^\]]+\])|([a-zA-Z0-9_]+)');
    final matches = regExp.allMatches(formula);
    int tokenId = 0;

    for (final m in matches) {
      final str = m.group(0)!;
      tokenId++;
      final id = 'ftoken_${tokenId}_${DateTime.now().microsecondsSinceEpoch}';

      if (str == '+' || str == '-' || str == '−' || str == '*' || str == '×' || str == '/' || str == '÷' || str == '^') {
        final opDisplay = str == '*' ? '×' : (str == '/' ? '÷' : (str == '-' ? '−' : str));
        final opRaw = str == '×' ? '*' : (str == '÷' ? '/' : (str == '−' ? '-' : str));
        tokens.add(FormulaToken(id: id, displayText: opDisplay, rawText: opRaw));
      } else if (str == '(' || str == ')') {
        tokens.add(FormulaToken(id: id, displayText: str, rawText: str));
      } else if (double.tryParse(str) != null) {
        tokens.add(FormulaToken(id: id, displayText: str, rawText: str));
      } else {
        String cleanName = str;
        if (cleanName.startsWith('[') && cleanName.endsWith(']')) {
          cleanName = cleanName.substring(1, cleanName.length - 1).trim();
        }
        final numMatch = RegExp(r'^num(eric)?([1-4])$', caseSensitive: false).firstMatch(cleanName);
        if (numMatch != null) {
          final idx = int.parse(numMatch.group(2)!);
          final label = fieldLabels[idx]?.trim();
          final display = (label != null && label.isNotEmpty) ? label : 'num$idx';
          tokens.add(FormulaToken(
            id: id,
            displayText: display,
            rawText: 'num$idx',
            isVariable: true,
            fieldIndex: idx,
          ));
        } else {
          int? matchedIdx;
          for (int i = 1; i <= 4; i++) {
            if (fieldLabels[i]?.trim().toLowerCase() == cleanName.toLowerCase()) {
              matchedIdx = i;
              break;
            }
          }
          if (matchedIdx != null) {
            final label = fieldLabels[matchedIdx]?.trim();
            final display = (label != null && label.isNotEmpty) ? label : 'num$matchedIdx';
            tokens.add(FormulaToken(
              id: id,
              displayText: display,
              rawText: 'num$matchedIdx',
              isVariable: true,
              fieldIndex: matchedIdx,
            ));
          } else {
            tokens.add(FormulaToken(id: id, displayText: cleanName, rawText: cleanName));
          }
        }
      }
    }
    return tokens;
  }

  /// Converts a sequence of [FormulaToken]s into a space-delimited raw formula string for parsing/evaluating.
  String _tokensToRawFormula(List<FormulaToken> tokens) {
    return tokens.map((t) => t.rawText).join(' ');
  }

  /// Builds a rendered formula token chip for the pattern container.
  Widget _buildFormulaTokenChip({
    required BuildContext context,
    required FormulaToken token,
    required int index,
    required VoidCallback onRemove,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    if (token.isVariable) {
      final chipWidget = Container(
        padding: const EdgeInsets.only(left: 8, right: 4, top: 4, bottom: 4),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tag, size: 13, color: colorScheme.onPrimaryContainer),
            const SizedBox(width: 4),
            Text(
              token.displayText,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 2),
            InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.all(2.0),
                child: Icon(
                  Icons.close,
                  size: 13,
                  color: colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
                ),
              ),
            ),
          ],
        ),
      );

      return LongPressDraggable<FormulaTokenDragPayload>(
        data: FormulaTokenDragPayload(token: token, fromIndex: index),
        feedback: Material(
          color: Colors.transparent,
          child: chipWidget,
        ),
        childWhenDragging: Opacity(
          opacity: 0.35,
          child: chipWidget,
        ),
        child: chipWidget,
      );
    }

    final isOp = token.rawText == '+' ||
        token.rawText == '-' ||
        token.rawText == '*' ||
        token.rawText == '/' ||
        token.rawText == '^';

    final isParen = token.rawText == '(' || token.rawText == ')';

    return InkWell(
      onTap: onRemove,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isOp
              ? colorScheme.primary.withValues(alpha: 0.15)
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
        ),
        child: Text(
          token.displayText,
          style: TextStyle(
            color: isOp ? colorScheme.primary : colorScheme.onSurface,
            fontWeight: isOp || isParen ? FontWeight.bold : FontWeight.w600,
            fontSize: isOp || isParen ? 14 : 13,
          ),
        ),
      ),
    );
  }

  /// Opens the modal bottom sheet allowing users to author, test, and save an arithmetic formula for [numericIndex].
  Future<void> _openFormulaEditor(BuildContext context, int numericIndex) async {
    final styles = Theme.of(context).extension<AppStyles>();
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final fieldLabel = _numLabelControllers[numericIndex - 1].text.trim().isNotEmpty
        ? _numLabelControllers[numericIndex - 1].text.trim()
        : 'Numeric $numericIndex';

    // Map of active labels
    final labels = <int, String>{};
    for (int i = 0; i < _activeNumerics; i++) {
      final l = _numLabelControllers[i].text.trim();
      labels[i + 1] = l.isNotEmpty ? l : 'num${i + 1}';
    }

    final initialFormula = _numFormulas[numericIndex] ?? '';
    final formulaTokens = _parseFormulaStringToTokens(initialFormula, labels);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(styles?.radiusLarge ?? 28.0)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final viewInsets = MediaQuery.of(ctx).viewInsets;
            final rawFormula = _tokensToRawFormula(formulaTokens);
            final validationError = rawFormula.isNotEmpty
                ? FormulaEvaluator.validateFormula(
                    formula: rawFormula,
                    targetIndex: numericIndex,
                    fieldLabels: labels,
                  )
                : null;

            double? previewResult;
            if (rawFormula.isNotEmpty && validationError == null) {
              final mockValues = <int, double?>{};
              for (int i = 1; i <= 4; i++) {
                mockValues[i] = (i * 10).toDouble(); // num1=10, num2=20, num3=30, num4=40
              }
              previewResult = FormulaEvaluator.evaluate(
                formula: rawFormula,
                numericValues: mockValues,
                fieldLabels: labels,
              );
            }

            // Build human-friendly preview string using field labels
            String testPreviewDescription = '';
            if (previewResult != null) {
              final used = FormulaEvaluator.extractVariables(rawFormula);
              final parts = <String>[];
              for (int i = 1; i <= 4; i++) {
                if (used.contains('num$i') ||
                    used.contains('numeric$i') ||
                    (labels[i] != null && used.contains(labels[i]!.toLowerCase()))) {
                  final displayVar = labels[i] ?? 'num$i';
                  final val = (i * 10).toInt();
                  parts.add('$displayVar=$val');
                }
              }
              final paramStr = parts.isNotEmpty ? parts.join(', ') : 'constants';
              testPreviewDescription = 'Test ($paramStr) ➔ ${_formatPreviewNumber(previewResult)}';
            }

            void addFieldToken(int idx, {int? atIndex}) {
              final display = labels[idx] ?? 'num$idx';
              final token = FormulaToken(
                id: 'ftoken_${idx}_${DateTime.now().microsecondsSinceEpoch}',
                displayText: display,
                rawText: 'num$idx',
                isVariable: true,
                fieldIndex: idx,
              );
              if (atIndex != null && atIndex >= 0 && atIndex <= formulaTokens.length) {
                formulaTokens.insert(atIndex, token);
              } else {
                formulaTokens.add(token);
              }
              setModalState(() {});
            }

            void onKeyPress(String key) {
              HapticFeedback.lightImpact();
              if (key == 'C') {
                formulaTokens.clear();
              } else if (key == '⌫') {
                if (formulaTokens.isNotEmpty) {
                  final last = formulaTokens.last;
                  if (!last.isVariable && double.tryParse(last.rawText) != null && last.rawText.length > 1) {
                    final newText = last.rawText.substring(0, last.rawText.length - 1);
                    formulaTokens[formulaTokens.length - 1] = FormulaToken(
                      id: last.id,
                      displayText: newText,
                      rawText: newText,
                    );
                  } else {
                    formulaTokens.removeLast();
                  }
                }
              } else if (key == '+' || key == '−' || key == '×' || key == '÷' || key == '^') {
                final rawOp = key == '×' ? '*' : (key == '÷' ? '/' : (key == '−' ? '-' : key));
                if (formulaTokens.isNotEmpty) {
                  final last = formulaTokens.last;
                  final isLastOp = last.rawText == '+' || last.rawText == '-' || last.rawText == '*' || last.rawText == '/' || last.rawText == '^';
                  if (isLastOp) {
                    formulaTokens[formulaTokens.length - 1] = FormulaToken(
                      id: last.id,
                      displayText: key,
                      rawText: rawOp,
                    );
                    setModalState(() {});
                    return;
                  }
                }
                formulaTokens.add(FormulaToken(
                  id: 'op_${DateTime.now().microsecondsSinceEpoch}',
                  displayText: key,
                  rawText: rawOp,
                ));
              } else if (key == '(' || key == ')') {
                formulaTokens.add(FormulaToken(
                  id: 'paren_${DateTime.now().microsecondsSinceEpoch}',
                  displayText: key,
                  rawText: key,
                ));
              } else if (key == '.') {
                if (formulaTokens.isNotEmpty) {
                  final last = formulaTokens.last;
                  if (!last.isVariable && double.tryParse(last.rawText) != null) {
                    if (!last.rawText.contains('.')) {
                      final newText = '${last.rawText}.';
                      formulaTokens[formulaTokens.length - 1] = FormulaToken(
                        id: last.id,
                        displayText: newText,
                        rawText: newText,
                      );
                    }
                    setModalState(() {});
                    return;
                  }
                }
                formulaTokens.add(FormulaToken(
                  id: 'num_${DateTime.now().microsecondsSinceEpoch}',
                  displayText: '0.',
                  rawText: '0.',
                ));
              } else {
                // Digit '0'..'9'
                if (formulaTokens.isNotEmpty) {
                  final last = formulaTokens.last;
                  if (!last.isVariable && (double.tryParse(last.rawText) != null || last.rawText.endsWith('.'))) {
                    final newText = last.rawText == '0' ? key : '${last.rawText}$key';
                    formulaTokens[formulaTokens.length - 1] = FormulaToken(
                      id: last.id,
                      displayText: newText,
                      rawText: newText,
                    );
                    setModalState(() {});
                    return;
                  }
                }
                formulaTokens.add(FormulaToken(
                  id: 'num_${DateTime.now().microsecondsSinceEpoch}',
                  displayText: key,
                  rawText: key,
                ));
              }
              setModalState(() {});
            }

            final keypadLayout = [
              ['(', ')', '^', '÷'],
              ['7', '8', '9', '×'],
              ['4', '5', '6', '−'],
              ['1', '2', '3', '+'],
              ['C', '0', '.', '⌫'],
            ];

            return Padding(
              padding: EdgeInsets.only(bottom: viewInsets.bottom),
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    styles?.spacingMedium ?? 16.0,
                    styles?.spacingSmall ?? 8.0,
                    styles?.spacingMedium ?? 16.0,
                    styles?.spacingMedium ?? 16.0,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Drag handle
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),

                        // Header: Icon + Title + Subtitle + Close
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
                              ),
                              child: Icon(Icons.functions, size: 20, color: colorScheme.onPrimaryContainer),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Formula for $fieldLabel',
                                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'Auto-calculates from other fields',
                                    style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Available Fields Tray Header
                        Padding(
                          padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
                          child: Row(
                            children: [
                              Icon(Icons.touch_app_outlined, size: 14, color: colorScheme.primary),
                              const SizedBox(width: 4),
                              Text(
                                'Available Fields (drag or tap to add):',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Available Fields Tray Chips
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (int i = 0; i < _activeNumerics; i++)
                              if (i + 1 != numericIndex)
                                Draggable<FormulaTokenDragPayload>(
                                  data: FormulaTokenDragPayload(
                                    token: FormulaToken(
                                      id: 'ftoken_${i + 1}_${DateTime.now().microsecondsSinceEpoch}',
                                      displayText: labels[i + 1] ?? 'num${i + 1}',
                                      rawText: 'num${i + 1}',
                                      isVariable: true,
                                      fieldIndex: i + 1,
                                    ),
                                    fromIndex: null,
                                  ),
                                  feedback: Material(
                                    color: Colors.transparent,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: colorScheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.15),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.tag, size: 14, color: colorScheme.onPrimaryContainer),
                                          const SizedBox(width: 4),
                                          Text(
                                            labels[i + 1] ?? 'num${i + 1}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.onPrimaryContainer,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  childWhenDragging: Opacity(
                                    opacity: 0.35,
                                    child: Chip(
                                      avatar: const Icon(Icons.tag, size: 14),
                                      label: Text(labels[i + 1] ?? 'num${i + 1}', style: const TextStyle(fontSize: 12)),
                                      padding: EdgeInsets.zero,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                  child: ActionChip(
                                    avatar: Icon(Icons.tag, size: 14, color: colorScheme.onSurfaceVariant),
                                    label: Text(
                                      labels[i + 1] ?? 'num${i + 1}',
                                      style: TextStyle(fontSize: 12, color: colorScheme.onSurface),
                                    ),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => addFieldToken(i + 1),
                                  ),
                                ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Formula Pattern Container (DragTarget)
                        DragTarget<FormulaTokenDragPayload>(
                          onWillAcceptWithDetails: (details) => true,
                          onAcceptWithDetails: (details) {
                            final payload = details.data;
                            if (payload.fromIndex != null) {
                              final item = formulaTokens.removeAt(payload.fromIndex!);
                              formulaTokens.add(item);
                            } else {
                              formulaTokens.add(payload.token);
                            }
                            setModalState(() {});
                          },
                          builder: (context, candidateData, rejectedData) {
                            final isHovering = candidateData.isNotEmpty;
                            return Container(
                              width: double.infinity,
                              constraints: const BoxConstraints(minHeight: 52),
                              padding: const EdgeInsets.all(10),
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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            isHovering ? Icons.add_circle : Icons.functions,
                                            size: 16,
                                            color: isHovering ? colorScheme.primary : colorScheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isHovering ? 'Drop field here' : 'Formula Pattern',
                                            style: theme.textTheme.labelMedium?.copyWith(
                                              color: isHovering ? colorScheme.primary : colorScheme.onSurfaceVariant,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (formulaTokens.isNotEmpty)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.backspace_outlined, size: 16),
                                              visualDensity: VisualDensity.compact,
                                              tooltip: 'Delete last',
                                              onPressed: () => onKeyPress('⌫'),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.clear, size: 16),
                                              visualDensity: VisualDensity.compact,
                                              tooltip: 'Clear formula',
                                              onPressed: () => onKeyPress('C'),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  if (formulaTokens.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Text(
                                        'Tap or drag fields and use keypad below to build formula',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    )
                                  else
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        for (int i = 0; i < formulaTokens.length; i++)
                                          _buildFormulaTokenChip(
                                            context: ctx,
                                            token: formulaTokens[i],
                                            index: i,
                                            onRemove: () {
                                              formulaTokens.removeAt(i);
                                              setModalState(() {});
                                            },
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 10),

                        // Keypad Grid with Inbuilt Calculator
                        Column(
                          children: keypadLayout.map((row) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6.0),
                              child: Row(
                                children: row.map((key) {
                                  final isOperator = key == '+' || key == '−' || key == '×' || key == '÷' || key == '^' || key == '(' || key == ')';
                                  final isAction = key == '⌫' || key == 'C';

                                  Color btnColor;
                                  Color textColor;

                                  if (isOperator) {
                                    btnColor = colorScheme.primary.withValues(alpha: 0.15);
                                    textColor = colorScheme.primary;
                                  } else if (isAction) {
                                    btnColor = colorScheme.surfaceContainerHighest;
                                    textColor = colorScheme.error;
                                  } else {
                                    btnColor = colorScheme.surfaceContainerHighest;
                                    textColor = colorScheme.onSurface;
                                  }

                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 3.0),
                                      child: SizedBox(
                                        height: 42,
                                        child: Material(
                                          color: btnColor,
                                          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                            onTap: () => onKeyPress(key),
                                            child: Center(
                                              child: key == '⌫'
                                                  ? Icon(Icons.backspace_outlined, size: 20, color: textColor)
                                                  : Text(
                                                      key,
                                                      style: TextStyle(
                                                        fontSize: isOperator ? 18 : 17,
                                                        fontWeight: isOperator ? FontWeight.bold : FontWeight.w600,
                                                        color: textColor,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 8),

                        // Live Preview Card
                        if (formulaTokens.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  validationError == null ? Icons.check_circle_outline : Icons.info_outline,
                                  size: 18,
                                  color: validationError == null ? colorScheme.primary : colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    validationError ?? testPreviewDescription,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: validationError == null ? colorScheme.onSurface : colorScheme.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 12),

                        // Action Buttons: Clear Formula & Save Formula
                        Row(
                          children: [
                            if (_numFormulas.containsKey(numericIndex)) ...[
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: colorScheme.error,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _numFormulas.remove(numericIndex);
                                    });
                                    Navigator.of(ctx).pop();
                                  },
                                  child: const Text('Clear Formula'),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: formulaTokens.isEmpty || validationError != null
                                    ? null
                                    : () {
                                        setState(() {
                                          _numFormulas[numericIndex] = rawFormula;
                                        });
                                        Navigator.of(ctx).pop();
                                      },
                                child: const Text('Save Formula'),
                              ),
                            ),
                          ],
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
      for (int i = 0; i < 5; i++) {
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
        for (int i = 0; i < 5; i++) {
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

  Widget _buildAggregationRulesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return _buildBox(
      context: context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.functions_rounded, size: 20, color: colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Child Log Aggregations',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Customize how parent logs calculate numbers from attached child logs.',
            style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          if (_activeNumerics == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Text(
                'No numeric fields added yet. Add numeric fields above to configure aggregation rules.',
                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            )
          else
            for (int i = 0; i < _activeNumerics; i++) ...[
            Builder(builder: (ctx) {
              final numIndex = i + 1;
              final label = _numLabelControllers[i].text.trim().isNotEmpty
                  ? _numLabelControllers[i].text.trim()
                  : 'Numeric $numIndex';
              final currentAgg = _numAggregations[numIndex] ?? 'SUM';

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '#$numIndex',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              label,
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      initialValue: currentAgg,
                      tooltip: 'Select Aggregation Rule',
                      onSelected: (val) {
                        setState(() {
                          _numAggregations[numIndex] = val;
                        });
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'SUM', child: Text('SUM (Total)')),
                        PopupMenuItem(value: 'AVG', child: Text('AVG (Average)')),
                        PopupMenuItem(value: 'MAX', child: Text('MAX (Highest)')),
                        PopupMenuItem(value: 'MIN', child: Text('MIN (Lowest)')),
                        PopupMenuItem(value: 'COUNT', child: Text('COUNT (Items)')),
                        PopupMenuItem(value: 'LAST', child: Text('LAST (Most Recent)')),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12),
                          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.calculate_outlined, size: 14, color: colorScheme.primary),
                            const SizedBox(width: 6),
                            Text(
                              currentAgg,
                              style: TextStyle(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.arrow_drop_down, size: 16, color: colorScheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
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
                Text(
                  'Available Fields (drag or tap to add):',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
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

  Widget _buildTextInput(BuildContext context, String hint, {bool enabled = true, TextEditingController? controller, bool autofocus = false}) {
    return TextField(
      enabled: enabled,
      controller: controller,
      autofocus: autofocus,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        hintText: hint,
      ),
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
                    key: Key('preset_chip_${preset.id}'),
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
    final radius = styles?.radiusSmall ?? 16.0;
    final activeColor = Color(_colorSeed);

    return SizedBox(
      height: 54,
      width: 54,
      child: Card(
        color: activeColor.withValues(alpha: 0.15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(
            color: activeColor.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: () => _showIconPicker(context),
          child: Center(
            child: Text(
              _icon,
              style: const TextStyle(fontSize: 24),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildColorSelector(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>();
    final radius = styles?.radiusSmall ?? 16.0;
    final activeColor = Color(_colorSeed);
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 54,
      width: 54,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: () => _showColorPicker(context),
          child: Center(
            child: Container(
              width: 28,
              height: 28,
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
                      // Drag handle
                      Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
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

  Widget _buildTagsSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return _buildBox(
      context: context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.label_outline_rounded, size: 20, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Category Tags',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Tag'),
                onPressed: () {
                  TagManagerModal.show(
                    context,
                    templateId: widget.existingTemplate?.id ?? '',
                    templateName: _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : 'Category',
                    inMemoryTagNames: widget.existingTemplate == null ? _categoryTags.map((t) => t.name.toLowerCase()).toList() : null,
                    onInMemoryTagAdded: widget.existingTemplate == null
                        ? (preset) {
                            setState(() {
                              if (!_categoryTags.any((t) => t.name.toLowerCase() == preset.name.toLowerCase())) {
                                _categoryTags.add(preset);
                              }
                            });
                          }
                        : null,
                    onTagSelected: widget.existingTemplate != null
                        ? (tag) {
                            setState(() {
                              if (!_categoryTags.any((t) => t.name.toLowerCase() == tag.name.toLowerCase())) {
                                _categoryTags.add(PresetTag(tag.name, tag.icon ?? '🏷️'));
                              }
                            });
                          }
                        : null,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_categoryTags.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Text(
                'No tags configured yet. Add tags to quickly organize and filter logs.',
                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categoryTags.map((tag) {
                return Chip(
                  avatar: Text(tag.icon, style: const TextStyle(fontSize: 14)),
                  label: Text(tag.name),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () {
                    setState(() {
                      _categoryTags.removeWhere((t) => t.name == tag.name);
                    });
                    if (widget.existingTemplate != null) {
                      final tagsBloc = _findTagsBloc(context);
                      if (tagsBloc != null) {
                        final dbTag = tagsBloc.state.findByName(widget.existingTemplate!.id, tag.name);
                        if (dbTag != null) {
                          tagsBloc.add(
                            DeleteTagRequested(tagId: dbTag.id, templateId: widget.existingTemplate!.id),
                          );
                          try {
                            context.read<LogsBloc>().add(const LoadLogsRequested());
                          } catch (_) {}
                          try {
                            context.read<RepetitiveLogsBloc>().add(const LoadRepetitiveLogsRequested());
                          } catch (_) {}
                        }
                      }
                    }
                  },
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildBox({required BuildContext context, required Widget child, VoidCallback? onTap}) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Theme.of(context).extension<AppStyles>()!.radiusMedium),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(Theme.of(context).extension<AppStyles>()!.spacingMedium),
          child: child,
        ),
      ),
    );
  }
}
