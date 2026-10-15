import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/display_format_helper.dart';
import '../../utils/formula_evaluator.dart';
import '../logs/log_card.dart';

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

  const CreateTemplateScreen({super.key, this.existingTemplate});

  @override
  State<CreateTemplateScreen> createState() => _CreateTemplateScreenState();
}

class _CreateTemplateScreenState extends State<CreateTemplateScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  final List<TextEditingController> _numLabelControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  final List<TextEditingController> _unitLabelControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];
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

  void _onFieldChanged() {
    if (_isAuto) {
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
      _templateType = t.templateType;
      _allowsSelfGrouping = t.allowsSelfGrouping;
      _icon = t.icon ?? '📁';
      _colorSeed = t.colorSeed ?? kTemplateColorPalette.first;
      
      if (t.numeric1Label != null) { _activeNumerics = 1; _numLabelControllers[0].text = t.numeric1Label!; _unitLabelControllers[0].text = t.unit1Label ?? ''; }
      if (t.numeric2Label != null) { _activeNumerics = 2; _numLabelControllers[1].text = t.numeric2Label!; _unitLabelControllers[1].text = t.unit2Label ?? ''; }
      if (t.numeric3Label != null) { _activeNumerics = 3; _numLabelControllers[2].text = t.numeric3Label!; _unitLabelControllers[2].text = t.unit3Label ?? ''; }
      if (t.numeric4Label != null) { _activeNumerics = 4; _numLabelControllers[3].text = t.numeric4Label!; _unitLabelControllers[3].text = t.unit4Label ?? ''; }

      _numFormulas = FormulaEvaluator.parseFormulasFromConfig(t.fieldsConfigJson);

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
    } else {
      _colorSeed = kTemplateColorPalette[Random().nextInt(kTemplateColorPalette.length)];
      _isAuto = true;
      _syncAutoPattern();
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name is required.')));
      return;
    }

    // Uniqueness validation: Ensure category name doesn't exist before (case-insensitive)
    final existingTemplates = context.read<TemplatesBloc>().state.templates;
    final isDuplicate = existingTemplates.any((t) =>
        t.name.trim().toLowerCase() == enteredName.toLowerCase() &&
        t.id != widget.existingTemplate?.id);

    if (isDuplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('A category named "$enteredName" already exists.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    String? getNum(int i) => _activeNumerics > i && _numLabelControllers[i].text.trim().isNotEmpty ? _numLabelControllers[i].text.trim() : null;
    String? getUnit(int i) => _activeNumerics > i && _unitLabelControllers[i].text.trim().isNotEmpty ? _unitLabelControllers[i].text.trim() : null;

    final savedFormat = _serializePattern();
    final savedFieldsConfig = FormulaEvaluator.encodeFormulasToConfig(
      formulas: _numFormulas,
      existingJson: widget.existingTemplate?.fieldsConfigJson,
    );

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
            displayFormat: savedFormat.isEmpty ? null : savedFormat,
            fieldsConfigJson: savedFieldsConfig,
            isPinnedToDashboard: false,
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
            displayFormat: savedFormat.isEmpty ? null : savedFormat,
            fieldsConfigJson: savedFieldsConfig,
            isPinnedToDashboard: widget.existingTemplate!.isPinnedToDashboard,
          );

    context.read<TemplatesBloc>().add(event);
    Navigator.of(context).pop();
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
      final clonedFieldsConfig = FormulaEvaluator.encodeFormulasToConfig(
        formulas: _numFormulas,
        existingJson: template.fieldsConfigJson,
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
        displayFormat: savedFormat.isEmpty ? null : savedFormat,
        fieldsConfigJson: clonedFieldsConfig,
        isPinnedToDashboard: false,
      ));

      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Category "$finalName" cloned successfully.')),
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
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isEditing = widget.existingTemplate != null;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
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
                    onPressed: () => Navigator.of(context).pop(),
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
                          autofocus: widget.existingTemplate == null,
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

                  // Line 3: Tags
                  _buildBox(
                    context: context,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Tags', style: textTheme.titleMedium?.copyWith(color: colorScheme.onSurfaceVariant)),
                        Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
                      ],
                    ),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tag creation coming in a later chunk!')));
                    },
                  ),
                  const SizedBox(height: 16),

                  // Active Numerics
                  for (int i = 0; i < _activeNumerics; i++) ...[
                    _buildNumericRow(context, index: i),
                    const SizedBox(height: 16),
                  ],

                  // Add Numeric Button
                  if (_activeNumerics < 4)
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
                    const SizedBox(height: 24),

                    // Grouping Configuration
                    _buildBox(
                      context: context,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSwitchRow(
                            context,
                            'Grouped Category',
                            'Enable for gym workouts, meals, etc.',
                            _templateType == 'grouped',
                            (val) => setState(() => _templateType = val ? 'grouped' : 'standard'),
                          ),
                          if (_templateType == 'grouped') ...[
                            Divider(color: colorScheme.outlineVariant),
                            const SizedBox(height: 8),
                            _buildSectionHeader(context, 'Parent Category'),
                            _buildTextInput(context, 'Select Parent (Dropdown later)'),
                          ],
                          if (_templateType == 'standard') ...[
                            Divider(color: colorScheme.outlineVariant),
                            _buildSwitchRow(
                              context,
                              'Self-Grouped Sessions',
                              'Log multiple entries of this category in one timer session.',
                              _allowsSelfGrouping,
                              (val) => setState(() => _allowsSelfGrouping = val),
                            ),
                          ],
                        ],
                      ),
                    ),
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
  );
}

  /// Builds the row editor for a numeric field, including label, unit, delete button, and formula chip.
  Widget _buildNumericRow(BuildContext context, {required int index}) {
    final colorScheme = Theme.of(context).colorScheme;
    final numIndex = index + 1;
    final hasFormula = _numFormulas.containsKey(numIndex) && _numFormulas[numIndex]!.isNotEmpty;
    final formulaText = _numFormulas[numIndex] ?? '';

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
                  'fx = $formulaText',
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
                  'Add Formula (fx)',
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

  /// Opens the modal bottom sheet allowing users to author, test, and save an arithmetic formula for [numericIndex].
  Future<void> _openFormulaEditor(BuildContext context, int numericIndex) async {
    final styles = Theme.of(context).extension<AppStyles>();
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final fieldLabel = _numLabelControllers[numericIndex - 1].text.trim().isNotEmpty
        ? _numLabelControllers[numericIndex - 1].text.trim()
        : 'Numeric $numericIndex';

    final initialFormula = _numFormulas[numericIndex] ?? '';
    final formulaController = TextEditingController(text: initialFormula);
    final formulaFocusNode = FocusNode();

    // Map of active labels
    final labels = <int, String>{};
    for (int i = 0; i < _activeNumerics; i++) {
      final l = _numLabelControllers[i].text.trim();
      labels[i + 1] = l.isNotEmpty ? l : 'Numeric ${i + 1}';
    }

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
            final isKeyboardOpen = viewInsets.bottom > 0;
            final currentText = formulaController.text.trim();
            final validationError = currentText.isNotEmpty
                ? FormulaEvaluator.validateFormula(
                    formula: currentText,
                    targetIndex: numericIndex,
                    fieldLabels: labels,
                  )
                : null;

            double? previewResult;
            if (currentText.isNotEmpty && validationError == null) {
              final mockValues = <int, double?>{};
              for (int i = 1; i <= 4; i++) {
                mockValues[i] = (i * 10).toDouble(); // num1=10, num2=20, num3=30, num4=40
              }
              previewResult = FormulaEvaluator.evaluate(
                formula: currentText,
                numericValues: mockValues,
                fieldLabels: labels,
              );
            }

            void insertToken(String token) {
              final text = formulaController.text;
              final selection = formulaController.selection;
              final start = selection.start >= 0 ? selection.start : text.length;
              final end = selection.end >= 0 ? selection.end : text.length;

              final before = text.substring(0, start);
              final after = text.substring(end);
              final newText = '$before$token$after';

              formulaController.value = TextEditingValue(
                text: newText,
                selection: TextSelection.collapsed(offset: start + token.length),
              );
              setModalState(() {});
            }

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

                        // Header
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
                                    'num$numericIndex auto-calculates from other fields',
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

                        // Formula Input
                        TextField(
                          controller: formulaController,
                          focusNode: formulaFocusNode,
                          autofocus: !isKeyboardOpen && currentText.isEmpty,
                          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            labelText: 'Formula Expression',
                            hintText: 'e.g. num2 + num1 or (num2 * num1) / 100',
                            errorText: validationError,
                            prefixIcon: const Icon(Icons.functions, size: 20),
                            suffixIcon: formulaController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 16),
                                    onPressed: () {
                                      formulaController.clear();
                                      setModalState(() {});
                                    },
                                  )
                                : null,
                          ),
                          onChanged: (_) => setModalState(() {}),
                        ),

                        const SizedBox(height: 12),

                        // Insert Variables Chips
                        Text(
                          'Insert Numeric Field:',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (int i = 0; i < _activeNumerics; i++)
                              if (i + 1 != numericIndex)
                                ActionChip(
                                  avatar: CircleAvatar(
                                    radius: 10,
                                    backgroundColor: colorScheme.primary.withValues(alpha: 0.15),
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: colorScheme.primary),
                                    ),
                                  ),
                                  label: Text(
                                    _numLabelControllers[i].text.trim().isNotEmpty
                                        ? 'num${i + 1} (${_numLabelControllers[i].text.trim()})'
                                        : 'num${i + 1}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  onPressed: () => insertToken('num${i + 1}'),
                                ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        // Quick Operators
                        Text(
                          'Operators & Values:',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final op in ['+', '-', '*', '/', '(', ')', '^', '100', '10', '0.5'])
                              ActionChip(
                                label: Text(op, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                onPressed: () {
                                  if (op == '+' || op == '-' || op == '*' || op == '/') {
                                    insertToken(' $op ');
                                  } else {
                                    insertToken(op);
                                  }
                                },
                              ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Live Preview / Evaluation helper
                        if (currentText.isNotEmpty && validationError == null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.check_circle_outline, size: 18, color: colorScheme.primary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    previewResult != null
                                        ? 'Test (num1=10, num2=20, num3=30) ➔ ${_formatPreviewNumber(previewResult)}'
                                        : 'Valid formula expression',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 16),

                        // Action Buttons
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
                                onPressed: currentText.isEmpty || validationError != null
                                    ? null
                                    : () {
                                        setState(() {
                                          _numFormulas[numericIndex] = currentText;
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

    formulaController.dispose();
    formulaFocusNode.dispose();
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

    for (int i = 0; i < _activeNumerics && i < 4; i++) {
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
        if (sepText.trim().isNotEmpty) {
          _patternTokens.add(FormatToken(
            id: 'sep_${_patternTokens.length}_${DateTime.now().microsecondsSinceEpoch}',
            type: FormatTokenType.separator,
            text: sepText,
          ));
        }
      }

      final insideToken = match.group(1)!.trim();
      int matchedNumIndex = -1;
      for (int i = 0; i < 4; i++) {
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
      for (int i = 0; i < 4; i++) {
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final customEmojiController = TextEditingController();

    String selectedIcon = _icon;
    String? inputError;

    final categories = <String, List<String>>{
      'Fitness & Health': [
        '⚖️', '🏋️', '🏃', '🚴', '🏊', '🧘', '🚶', '🧗', '🥊', '⚽',
        '🏀', '🎾', '🥋', '🤸', '🥩', '💊', '🩺', '❤️', '🩸', '🧬',
      ],
      'Food & Nutrition': [
        '🥗', '🍎', '🥑', '🍳', '☕', '🍵', '💧', '🥤', '🍞', '🍗',
        '🍚', '🥛', '🥪', '🍕', '🍲', '🍪', '🍫', '🍏', '🍉', '🍇',
      ],
      'Productivity & Work': [
        '📚', '💻', '📝', '⏱️', '🎯', '📊', '📅', '📌', '✉️', '🧠',
        '💡', '⏰', '📈', '💼', '🔨', '⚙️', '🔍', '🚀', '🎓', '📖',
      ],
      'Finance & Money': [
        '💰', '💳', '💵', '🪙', '🧾', '🛒', '🏦', '🏷️', '💎', '💸',
        '📉', '💹', '👛',
      ],
      'Lifestyle & Habits': [
        '💤', '🌿', '🌱', '☀️', '🌙', '⭐', '🏠', '🚗', '✈️', '🎮',
        '🎵', '🎨', '📸', '🐶', '🐱', '🧹', '🚿', '🚬', '🍷', '🍺',
      ],
    };

    bool isSingleEmoji(String str) {
      final trimmed = str.trim();
      if (trimmed.isEmpty) return false;
      // Disallow any alphabetic letters or numeric digits from any language
      if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(trimmed)) {
        return false;
      }
      // Must be a single grapheme cluster (one emoji / glyph)
      return trimmed.characters.length == 1;
    }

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
            final viewInsets = MediaQuery.of(ctx).viewInsets;
            final isKeyboardOpen = viewInsets.bottom > 0;
            final screenHeight = MediaQuery.of(ctx).size.height;
            final maxSheetHeight = isKeyboardOpen
                ? (screenHeight - viewInsets.bottom - (MediaQuery.of(ctx).padding.top + 20)).clamp(280.0, screenHeight)
                : screenHeight * 0.85;

            return Padding(
              padding: EdgeInsets.only(bottom: viewInsets.bottom),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: maxSheetHeight,
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      styles?.spacingMedium ?? 16.0,
                      styles?.spacingSmall ?? 8.0,
                      styles?.spacingMedium ?? 16.0,
                      styles?.spacingMedium ?? 16.0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Drag Handle
                        Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        // Header
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Select Category Icon',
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
                        const SizedBox(height: 8),
                        // Scrollable Middle Section: Preview, Custom Input, Categories
                        Expanded(
                          child: ListView(
                            padding: EdgeInsets.zero,
                            children: [
                              // Top Preview & Selection indicator
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: Color(_colorSeed).withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                                        border: Border.all(color: Color(_colorSeed).withValues(alpha: 0.4), width: 1.5),
                                      ),
                                      child: Center(
                                        child: Text(selectedIcon, style: const TextStyle(fontSize: 22)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Selected Icon',
                                            style: theme.textTheme.labelMedium?.copyWith(
                                              color: colorScheme.onSurface,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            'Choose a preset below or type a custom emoji',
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
                              const SizedBox(height: 12),
                              // Custom Emoji Input
                              TextField(
                                controller: customEmojiController,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => FocusScope.of(ctx).unfocus(),
                                inputFormatters: [
                                  // Deny letters and digits directly as the user types
                                  FilteringTextInputFormatter.deny(RegExp(r'[\p{L}\p{N}]', unicode: true)),
                                ],
                                decoration: InputDecoration(
                                  hintText: 'Type or paste a single emoji...',
                                  errorText: inputError,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: styles?.spacingMedium ?? 16.0,
                                    vertical: styles?.spacingSmall ?? 8.0,
                                  ),
                                ),
                                onChanged: (val) {
                                  setModalState(() {
                                    final trimmed = val.trim();
                                    if (trimmed.isEmpty) {
                                      inputError = null;
                                    } else if (!isSingleEmoji(trimmed)) {
                                      inputError = 'Only a single emoji is allowed (no words)';
                                    } else {
                                      inputError = null;
                                      selectedIcon = trimmed;
                                    }
                                  });
                                },
                              ),
                              const SizedBox(height: 12),
                              // Categorized Emojis List
                              ...categories.entries.map((entry) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                                      child: Text(
                                        entry.key,
                                        style: theme.textTheme.labelMedium?.copyWith(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: entry.value.map((emoji) {
                                        final isSelected = selectedIcon == emoji;
                                        return InkWell(
                                          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                                          onTap: () {
                                            setModalState(() {
                                              selectedIcon = emoji;
                                              customEmojiController.clear();
                                              inputError = null;
                                            });
                                          },
                                          child: Container(
                                            width: 46,
                                            height: 46,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? colorScheme.primaryContainer
                                                  : colorScheme.surfaceContainerHighest,
                                              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                                              border: isSelected
                                                  ? Border.all(color: colorScheme.primary, width: 2)
                                                  : null,
                                            ),
                                            child: Center(
                                              child: Text(
                                                emoji,
                                                style: const TextStyle(fontSize: 22),
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Save Icon Button
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() => _icon = selectedIcon);
                              Navigator.of(ctx).pop();
                            },
                            child: const Text('Save Icon'),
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

  Widget _buildSwitchRow(BuildContext context, String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurface)),
                Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          Switch(
            value: value, 
            onChanged: onChanged,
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
