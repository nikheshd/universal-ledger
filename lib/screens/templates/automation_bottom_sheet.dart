import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../models/automation_rule.dart';
import '../../theme/app_theme.dart';
import '../../utils/formula_evaluator.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/tag_box.dart';
import '../tags/tag_manager_modal.dart';
import 'widgets/formula_editor_bottom_sheet.dart';

/// Modal bottom sheet allowing users to create or edit an [AutomationRule].
///
/// Designed to closely mirror [QuickLogBottomSheet], utilizing the selected child category's
/// theme accent, and presenting editable child category metrics like the category view/edit screen.
/// Tapping a numeric opens the dedicated formula editor bottom sheet with parent metrics in parent accent colors.
class AutomationBottomSheet extends StatefulWidget {
  /// The parent category entity triggering the automation.
  final Template currentTemplate;

  /// Optional existing automation rule being edited.
  final AutomationRule? existingRule;

  /// Available child categories that can be created.
  final List<Template> availableTemplates;

  /// Callback when saving the rule.
  final ValueChanged<AutomationRule> onSave;

  /// Optional callback when deleting the rule.
  final VoidCallback? onDelete;

  const AutomationBottomSheet({
    super.key,
    required this.currentTemplate,
    this.existingRule,
    required this.availableTemplates,
    required this.onSave,
    this.onDelete,
  });

  /// Displays the [AutomationBottomSheet].
  static Future<void> show(
    BuildContext context, {
    required Template currentTemplate,
    AutomationRule? existingRule,
    required List<Template> availableTemplates,
    required ValueChanged<AutomationRule> onSave,
    VoidCallback? onDelete,
  }) {
    final tagsBloc = context.read<TagsBloc>();

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => BlocProvider<TagsBloc>.value(
        value: tagsBloc,
        child: AutomationBottomSheet(
          currentTemplate: currentTemplate,
          existingRule: existingRule,
          availableTemplates: availableTemplates,
          onSave: onSave,
          onDelete: onDelete,
        ),
      ),
    );
  }

  @override
  State<AutomationBottomSheet> createState() => _AutomationBottomSheetState();
}

class _NumericSlot {
  final int index;
  final String label;
  final String unit;
  final bool isEditable;

  const _NumericSlot({
    required this.index,
    required this.label,
    required this.unit,
    required this.isEditable,
  });
}

class _AutomationBottomSheetState extends State<AutomationBottomSheet> {
  late String _selectedTargetId;
  late Template _selectedChildTemplate;

  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late final TextEditingController _tagSearchController;

  bool _showNotes = false;
  bool _isTagSearchOpen = false;
  final FocusNode _tagSearchFocusNode = FocusNode();

  late final List<String> _selectedTags;
  late final Map<int, String> _formulas;

  late final String _initialTargetId;
  late final String _initialTitle;
  late final String _initialNote;
  late final List<String> _initialTags;
  late final Map<int, String> _initialFormulas;

  late List<_NumericSlot> _childSlots;

  final ScrollController _scrollController = ScrollController();
  bool _isHandlingBackPress = false;

  @override
  void initState() {
    super.initState();

    _selectedTargetId = widget.existingRule?.targetTemplateId ??
        (widget.availableTemplates.any((t) => t.id == widget.currentTemplate.id)
            ? widget.currentTemplate.id
            : widget.availableTemplates.first.id);

    _selectedChildTemplate = widget.availableTemplates.firstWhere(
      (t) => t.id == _selectedTargetId,
      orElse: () => widget.availableTemplates.first,
    );

    _titleController = TextEditingController(text: widget.existingRule?.name ?? '');
    _noteController = TextEditingController(text: widget.existingRule?.note ?? '');
    _tagSearchController = TextEditingController();

    _showNotes = (widget.existingRule?.note != null && widget.existingRule!.note!.trim().isNotEmpty);
    _selectedTags = List<String>.from(widget.existingRule?.tags ?? []);
    _formulas = Map<int, String>.from(widget.existingRule?.numericFormulas ?? {});

    _initialTargetId = _selectedTargetId;
    _initialTitle = _titleController.text.trim();
    _initialNote = _noteController.text.trim();
    _initialTags = List<String>.from(_selectedTags);
    _initialFormulas = Map<int, String>.from(_formulas);

    _initChildSlots();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    _tagSearchController.dispose();
    _tagSearchFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _initChildSlots() {
    final t = _selectedChildTemplate;
    final editMap = FormulaEvaluator.parseEditableFromConfig(t.fieldsConfigJson);
    final slots = <_NumericSlot>[];

    void check(int idx, String? label, String? unit) {
      if (label != null && label.trim().isNotEmpty) {
        slots.add(_NumericSlot(
          index: idx,
          label: label.trim(),
          unit: unit?.trim() ?? '',
          isEditable: editMap[idx] ?? true,
        ));
      }
    }

    check(1, t.numeric1Label, t.unit1Label);
    check(2, t.numeric2Label, t.unit2Label);
    check(3, t.numeric3Label, t.unit3Label);
    check(4, t.numeric4Label, t.unit4Label);
    check(5, t.numeric5Label, t.unit5Label);
    check(6, t.numeric6Label, t.unit6Label);
    check(7, t.numeric7Label, t.unit7Label);
    check(8, t.numeric8Label, t.unit8Label);
    check(9, t.numeric9Label, t.unit9Label);
    check(10, t.numeric10Label, t.unit10Label);

    _childSlots = slots;
  }

  Map<int, String> get _parentLabels {
    final map = <int, String>{};
    final p = widget.currentTemplate;
    final labels = [
      p.numeric1Label,
      p.numeric2Label,
      p.numeric3Label,
      p.numeric4Label,
      p.numeric5Label,
      p.numeric6Label,
      p.numeric7Label,
      p.numeric8Label,
      p.numeric9Label,
      p.numeric10Label,
    ];
    for (int i = 0; i < labels.length; i++) {
      if (labels[i] != null && labels[i]!.trim().isNotEmpty) {
        map[i + 1] = labels[i]!.trim();
      }
    }
    return map;
  }

  bool _hasUserModifiedInput() {
    if (_selectedTargetId != _initialTargetId) return true;
    if (_titleController.text.trim() != _initialTitle) return true;
    if (_noteController.text.trim() != _initialNote) return true;

    if (_selectedTags.length != _initialTags.length) return true;
    for (int i = 0; i < _selectedTags.length; i++) {
      if (_selectedTags[i] != _initialTags[i]) return true;
    }

    if (_formulas.length != _initialFormulas.length) return true;
    for (final e in _formulas.entries) {
      if (_initialFormulas[e.key] != e.value) return true;
    }

    return false;
  }

  Future<void> _handleBackPress() async {
    if (_isHandlingBackPress || !mounted) return;
    _isHandlingBackPress = true;
    try {
      if (!_hasUserModifiedInput()) {
        Navigator.of(context).pop();
        return;
      }

      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Discard changes?'),
          content: const Text('You have unsaved changes. Discard changes?'),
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
        Navigator.of(context).pop();
      }
    } finally {
      _isHandlingBackPress = false;
    }
  }

  void _saveRule() {
    final title = _titleController.text.trim();
    final nameToSave = title.isNotEmpty ? title : 'Auto ${_selectedChildTemplate.name}';
    final noteToSave = _showNotes && _noteController.text.trim().isNotEmpty
        ? _noteController.text.trim()
        : null;

    final rule = AutomationRule(
      id: widget.existingRule?.id ?? 'auto_${DateTime.now().millisecondsSinceEpoch}',
      name: nameToSave,
      targetTemplateId: _selectedTargetId,
      tags: _selectedTags,
      numericFormulas: _formulas,
      note: noteToSave,
      isEnabled: widget.existingRule?.isEnabled ?? true,
    );

    widget.onSave(rule);
    Navigator.of(context).pop();
    AppNotification.show(
      context,
      widget.existingRule != null ? 'Automation updated' : 'Automation created',
    );
  }

  Future<void> _openFormulaEditorModal(
    BuildContext context, {
    required _NumericSlot slot,
    required Color childAccent,
    required Color parentAccent,
    required Map<int, String> parentLabels,
  }) async {
    final initialFormula = _formulas[slot.index] ?? '';
    final result = await FormulaEditorBottomSheet.show(
      context: context,
      fieldLabel: slot.label,
      subtitle: 'Auto-calculates from ${widget.currentTemplate.name} metrics',
      initialFormula: initialFormula,
      fieldLabels: parentLabels,
      availableIndices: parentLabels.keys.toList(),
      fieldAccents: {for (final k in parentLabels.keys) k: parentAccent},
      accentColor: childAccent,
      isAutomation: true,
    );

    if (result != null) {
      setState(() {
        if (result.trim().isEmpty) {
          _formulas.remove(slot.index);
        } else {
          _formulas[slot.index] = result.trim();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final childAccent = _selectedChildTemplate.colorSeed != null
        ? Color(_selectedChildTemplate.colorSeed!)
        : colorScheme.primary;

    final parentAccent = widget.currentTemplate.colorSeed != null
        ? Color(widget.currentTemplate.colorSeed!)
        : colorScheme.secondary;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existingRule != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(styles?.radiusMedium ?? 24.0),
          ),
        ),
        padding: EdgeInsets.only(
          left: styles?.spacingMedium ?? 16.0,
          right: styles?.spacingMedium ?? 16.0,
          top: styles?.spacingLarge ?? 24.0,
          bottom: bottomInset + (styles?.spacingSmall ?? 8.0),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Scrollable Content Area: Header, Title, Notes, Tags, Configured Fields
              Flexible(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row: Category Icon Box, Selector/Name, Edit Subtitle, Optional Delete, Close
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: childAccent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                            ),
                            child: Center(
                              child: Text(_selectedChildTemplate.icon ?? 'ðŸ“', style: const TextStyle(fontSize: 20)),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Child Category Selector / Name & Subtitle
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.availableTemplates.length > 1)
                                  DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedTargetId,
                                      isDense: true,
                                      icon: Icon(Icons.arrow_drop_down, color: childAccent),
                                      items: widget.availableTemplates.map((t) {
                                        return DropdownMenuItem<String>(
                                          value: t.id,
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(t.icon ?? 'ðŸ“', style: const TextStyle(fontSize: 16)),
                                              const SizedBox(width: 8),
                                              Text(
                                                t.name,
                                                style: theme.textTheme.titleMedium?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: colorScheme.onSurface,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (newId) {
                                        if (newId != null && newId != _selectedTargetId) {
                                          setState(() {
                                            _selectedTargetId = newId;
                                            _selectedChildTemplate = widget.availableTemplates.firstWhere((t) => t.id == newId);
                                            _formulas.clear();
                                            _selectedTags.clear();
                                            _initChildSlots();
                                          });
                                        }
                                      },
                                    ),
                                  )
                                else
                                  Text(
                                    _selectedChildTemplate.name,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                Text(
                                  isEditing ? 'Edit Automation' : 'New Automation',
                                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),

                          if (isEditing && widget.onDelete != null) ...[
                            IconButton(
                              key: const Key('delete_automation_button'),
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.all(4),
                              constraints: const BoxConstraints(),
                              icon: Icon(Icons.delete_outline, color: colorScheme.error, size: 22),
                              tooltip: 'Delete Automation',
                              onPressed: () {
                                Navigator.of(context).pop();
                                widget.onDelete!();
                              },
                            ),
                            const SizedBox(width: 4),
                          ],

                          // Close Button
                          IconButton(
                            key: const Key('close_automation_sheet_button'),
                            icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant, size: 20),
                            onPressed: _handleBackPress,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Close',
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Title Field (identical to log name input)
                      Container(
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 14.0),
                        ),
                        child: TextField(
                          controller: _titleController,
                          textInputAction: TextInputAction.done,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: InputBorder.none,
                            hintText: 'Automation Log Title (e.g. Auto ${_selectedChildTemplate.name})',
                            hintStyle: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                            ),
                            prefixIcon: Icon(
                              Icons.edit_note,
                              size: 20,
                              color: childAccent,
                            ),
                            suffixIcon: _titleController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 16),
                                    color: colorScheme.onSurfaceVariant,
                                    onPressed: () {
                                      setState(() {
                                        _titleController.clear();
                                      });
                                    },
                                  )
                                : null,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Notes Input (matching quick log with multiline support)
                      if (!_showNotes)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: Icon(Icons.notes, size: 16, color: childAccent),
                            label: Text(
                              'Add Note',
                              style: TextStyle(
                                color: childAccent,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: () {
                              setState(() => _showNotes = true);
                            },
                          ),
                        )
                      else ...[
                        Container(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 14.0),
                          ),
                          child: TextField(
                            controller: _noteController,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            minLines: 2,
                            maxLines: 6,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: InputBorder.none,
                              hintText: 'Preset notes or comments (optional)',
                              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                              ),
                              prefixIcon: Icon(
                                Icons.notes,
                                size: 20,
                                color: childAccent,
                              ),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.close, size: 16),
                                color: colorScheme.onSurfaceVariant,
                                onPressed: () {
                                  setState(() {
                                    _noteController.clear();
                                    _showNotes = false;
                                  });
                                },
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],

                      // Tags Row (single horizontal row matching QuickLogBottomSheet exactly)
                      _buildTagsRow(context, childAccent),

                      // Child Category Configured Fields List (matching category view/edit)
                      if (_childSlots.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              'Configured Fields',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '(${_childSlots.length})',
                              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (final slot in _childSlots)
                          _buildNumericFieldCard(
                            context,
                            slot: slot,
                            childAccent: childAccent,
                            parentAccent: parentAccent,
                            parentLabels: _parentLabels,
                            theme: theme,
                            colorScheme: colorScheme,
                            styles: styles,
                          ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Action Buttons: Save Automation
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  key: const Key('save_automation_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: childAccent,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 14.0),
                    ),
                  ),
                  onPressed: _saveRule,
                  child: Text(
                    isEditing ? 'Update Automation' : 'Save Automation',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumericFieldCard(
    BuildContext context, {
    required _NumericSlot slot,
    required Color childAccent,
    required Color parentAccent,
    required Map<int, String> parentLabels,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppStyles? styles,
  }) {
    final hasFormula = _formulas.containsKey(slot.index) && _formulas[slot.index]!.trim().isNotEmpty;
    final rawFormula = hasFormula ? _formulas[slot.index]!.trim() : '';
    final displayFormula = hasFormula ? FormulaEvaluator.formatFormulaForDisplay(rawFormula, parentLabels) : '';

    return Container(
      key: Key('automation_numeric_card_${slot.index}'),
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
        border: Border.all(
          color: hasFormula ? childAccent.withValues(alpha: 0.5) : colorScheme.outlineVariant.withValues(alpha: 0.3),
          width: hasFormula ? 1.5 : 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
          onTap: slot.isEditable
              ? () => _openFormulaEditorModal(
                    context,
                    slot: slot,
                    childAccent: childAccent,
                    parentAccent: parentAccent,
                    parentLabels: parentLabels,
                  )
              : null,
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
                      '#${slot.index}',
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
                        slot.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (hasFormula) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: childAccent.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'fx',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: childAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '= $displayFormula',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: childAccent,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        const SizedBox(height: 2),
                        Text(
                          slot.isEditable ? 'Tap to add calculation formula' : 'Fixed in schema',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (slot.unit.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      slot.unit,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (!slot.isEditable)
                  Icon(
                    Icons.lock_outline,
                    size: 18,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTagsRow(BuildContext context, Color childAccent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tagsBloc = context.read<TagsBloc>();
    final tagsState = tagsBloc.state;

    final categoryTags = tagsState.tagsForTemplate(_selectedChildTemplate.id).where((t) {
      final name = t.name.trim().toLowerCase();
      return name != 'imported' &&
          name != 'repetitive' &&
          name != 'no tag' &&
          name != 'notag';
    }).toList();

    final unselectedTags = categoryTags
        .where((t) => !_selectedTags.any((st) => st.trim().toLowerCase() == t.name.trim().toLowerCase()))
        .toList();

    final query = _tagSearchController.text.trim().toLowerCase();
    final filteredUnselected = query.isEmpty
        ? unselectedTags
        : unselectedTags.where((t) => t.name.toLowerCase().contains(query)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              // Search toggle button matching QuickLogBottomSheet
              Tooltip(
                message: _isTagSearchOpen ? 'Close tag search' : 'Search tags',
                child: InkWell(
                  key: const Key('tag_search_toggle_button'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() {
                      _isTagSearchOpen = !_isTagSearchOpen;
                      if (!_isTagSearchOpen) {
                        _tagSearchController.clear();
                        _tagSearchFocusNode.unfocus();
                      }
                    });
                    if (_isTagSearchOpen) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _tagSearchFocusNode.requestFocus();
                      });
                    }
                  },
                  child: Container(
                    height: 32,
                    width: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _isTagSearchOpen
                          ? childAccent.withValues(alpha: 0.2)
                          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _isTagSearchOpen
                            ? childAccent
                            : colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Icon(
                      _isTagSearchOpen ? Icons.close : Icons.search,
                      size: 18,
                      color: _isTagSearchOpen ? childAccent : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Add Tag button (opens TagManagerModal for child category)
              InkWell(
                key: const Key('automation_add_new_tag_button'),
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  TagManagerModal.show(
                    context,
                    templateId: _selectedChildTemplate.id,
                    templateName: _selectedChildTemplate.name,
                    onTagSelected: (tag) {
                      if (!_selectedTags.any((t) => t.trim().toLowerCase() == tag.name.trim().toLowerCase())) {
                        setState(() => _selectedTags.add(tag.name));
                      }
                    },
                    onTagUnselected: (tag) {
                      setState(() => _selectedTags.remove(tag.name));
                    },
                  );
                },
                child: Container(
                  height: 32,
                  width: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Icon(Icons.add, size: 18, color: childAccent),
                ),
              ),
              const SizedBox(width: 6),

              // Selected tags
              ..._selectedTags.map((tagName) {
                final match = categoryTags.cast<Tag?>().firstWhere(
                  (t) => t?.name.trim().toLowerCase() == tagName.trim().toLowerCase(),
                  orElse: () => null,
                );
                return Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: TagBox(
                    name: tagName,
                    icon: match?.icon ?? 'ðŸ·ï¸',
                    isSelected: true,
                    accentColor: childAccent,
                    onTap: () {
                      setState(() => _selectedTags.remove(tagName));
                    },
                  ),
                );
              }),

              // Available unselected tags
              ...filteredUnselected.map((tag) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: TagBox(
                    name: tag.name,
                    icon: tag.icon,
                    isSelected: false,
                    accentColor: childAccent,
                    onTap: () {
                      if (_selectedTags.length < 10) {
                        setState(() => _selectedTags.add(tag.name));
                      } else {
                        AppNotification.show(context, 'Maximum 10 tags allowed');
                      }
                    },
                  ),
                );
              }),
            ],
          ),
        ),

        // Search Input matching QuickLogBottomSheet exactly
        if (_isTagSearchOpen) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: TextField(
              controller: _tagSearchController,
              focusNode: _tagSearchFocusNode,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                hintText: 'Search tags...',
                hintStyle: TextStyle(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
                suffixIcon: _tagSearchController.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          setState(() {
                            _tagSearchController.clear();
                          });
                        },
                        child: Icon(
                          Icons.clear,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      )
                    : null,
                filled: true,
                fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: childAccent,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
