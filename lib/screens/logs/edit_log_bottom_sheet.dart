import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/display_format_helper.dart';
import '../../utils/formula_evaluator.dart';

/// Modal bottom sheet allowing users to view, edit, and delete an existing log entry.
class EditLogBottomSheet extends StatefulWidget {
  /// The log entry to view, edit, or delete.
  final Log log;

  /// The optional template defining field labels, units, colors, and formulas for this log.
  final Template? template;

  /// Creates an [EditLogBottomSheet] for the specified [log] and [template].
  const EditLogBottomSheet({super.key, required this.log, this.template});

  /// Opens the [EditLogBottomSheet] for a given [log] and [template].
  static Future<void> show(
    BuildContext context, {
    required Log log,
    Template? template,
  }) {
    final styles = Theme.of(context).extension<AppStyles>();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(styles?.radiusLarge ?? 28.0),
        ),
      ),
      builder: (ctx) => EditLogBottomSheet(log: log, template: template),
    );
  }

  @override
  State<EditLogBottomSheet> createState() => _EditLogBottomSheetState();
}

/// Configuration metadata for an active numeric input field within the bottom sheet.
class _NumericFieldConfig {
  /// The 1-based numeric slot index (1..4).
  final int index;

  /// The user-visible label for this numeric slot.
  final String label;

  /// The unit suffix paired with this numeric slot (e.g., 'kg', 'reps').
  final String unit;

  /// Creates a configuration for a numeric input field.
  const _NumericFieldConfig({
    required this.index,
    required this.label,
    required this.unit,
  });
}

class _EditLogBottomSheetState extends State<EditLogBottomSheet> {
  late final TextEditingController _logNameController;
  late final TextEditingController _num1Controller;
  late final TextEditingController _num2Controller;
  late final TextEditingController _num3Controller;
  late final TextEditingController _num4Controller;
  late final TextEditingController _notesController;

  late DateTime _selectedTime;
  late final List<_NumericFieldConfig> _numericFields;
  late final Map<int, String> _formulas;

  /// Tracks numeric indices that the user explicitly edited to prevent auto-formula overwrites.
  final Set<int> _manuallyOverridden = {};

  /// Guard flag preventing recursive controller listener triggering during programmatic formula updates.
  bool _isAutoUpdating = false;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _selectedTime = log.logTime;

    _logNameController = TextEditingController(text: log.name ?? '');
    _num1Controller = TextEditingController(
      text: _formatNumberForInput(log.numeric1),
    );
    _num2Controller = TextEditingController(
      text: _formatNumberForInput(log.numeric2),
    );
    _num3Controller = TextEditingController(
      text: _formatNumberForInput(log.numeric3),
    );
    _num4Controller = TextEditingController(
      text: _formatNumberForInput(log.numeric4),
    );
    _notesController = TextEditingController(text: log.string1 ?? '');

    _formulas = FormulaEvaluator.parseFormulasFromConfig(
      widget.template?.fieldsConfigJson,
    );

    final t = widget.template;
    final list = <_NumericFieldConfig>[];
    if (t != null) {
      if (t.numeric1Label != null && t.numeric1Label!.isNotEmpty) {
        list.add(
          _NumericFieldConfig(
            index: 1,
            label: t.numeric1Label!,
            unit: t.unit1Label ?? '',
          ),
        );
      }
      if (t.numeric2Label != null && t.numeric2Label!.isNotEmpty) {
        list.add(
          _NumericFieldConfig(
            index: 2,
            label: t.numeric2Label!,
            unit: t.unit2Label ?? '',
          ),
        );
      }
      if (t.numeric3Label != null && t.numeric3Label!.isNotEmpty) {
        list.add(
          _NumericFieldConfig(
            index: 3,
            label: t.numeric3Label!,
            unit: t.unit3Label ?? '',
          ),
        );
      }
      if (t.numeric4Label != null && t.numeric4Label!.isNotEmpty) {
        list.add(
          _NumericFieldConfig(
            index: 4,
            label: t.numeric4Label!,
            unit: t.unit4Label ?? '',
          ),
        );
      }
    }

    if (list.isEmpty) {
      list.add(
        _NumericFieldConfig(
          index: 1,
          label: t?.name ?? 'Value',
          unit: t?.unit1Label ?? '',
        ),
      );
    }

    _numericFields = list;

    _num1Controller.addListener(() => _onNumericChanged(1));
    _num2Controller.addListener(() => _onNumericChanged(2));
    _num3Controller.addListener(() => _onNumericChanged(3));
    _num4Controller.addListener(() => _onNumericChanged(4));
  }

  /// Handles modifications to numeric input fields.
  ///
  /// Marks [index] as manually overridden if it has an associated formula,
  /// and triggers [_recalculateFormulas] to refresh dependent fields.
  void _onNumericChanged(int index) {
    if (_isAutoUpdating) return;
    if (_formulas.containsKey(index)) {
      _manuallyOverridden.add(index);
    }
    _recalculateFormulas();
    if (mounted) setState(() {});
  }

  /// Recalculates formula-driven fields from current input values.
  ///
  /// Skips any fields that the user has manually overridden. Sets [_isAutoUpdating]
  /// to `true` while setting controller texts to avoid listener loops.
  void _recalculateFormulas() {
    if (_formulas.isEmpty) return;

    final currentValues = <int, double?>{
      1: double.tryParse(_num1Controller.text.trim()),
      2: double.tryParse(_num2Controller.text.trim()),
      3: double.tryParse(_num3Controller.text.trim()),
      4: double.tryParse(_num4Controller.text.trim()),
    };

    final fieldLabels = <int, String>{};
    for (final f in _numericFields) {
      fieldLabels[f.index] = f.label;
    }

    _isAutoUpdating = true;
    _formulas.forEach((idx, formula) {
      if (!_manuallyOverridden.contains(idx)) {
        final computed = FormulaEvaluator.evaluate(
          formula: formula,
          numericValues: currentValues,
          fieldLabels: fieldLabels,
        );
        final c = _controllerForIndex(idx);
        if (computed != null) {
          final formatted = _formatNumberForInput(computed);
          if (c.text != formatted) {
            c.text = formatted;
          }
        }
      }
    });
    _isAutoUpdating = false;
  }

  @override
  void dispose() {
    _logNameController.dispose();
    _num1Controller.dispose();
    _num2Controller.dispose();
    _num3Controller.dispose();
    _num4Controller.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Formats a numeric [val] into a clean text string without superfluous trailing zeroes.
  String _formatNumberForInput(double? val) {
    if (val == null) return '';
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    String s = val.toStringAsFixed(4);
    while (s.contains('.') && (s.endsWith('0') || s.endsWith('.'))) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  /// Returns the corresponding [TextEditingController] for a 1-based numeric [index] (1..4).
  TextEditingController _controllerForIndex(int index) {
    switch (index) {
      case 1:
        return _num1Controller;
      case 2:
        return _num2Controller;
      case 3:
        return _num3Controller;
      case 4:
        return _num4Controller;
      default:
        return _num1Controller;
    }
  }

  /// Formats [dt] into human-readable relative time (e.g. `'Today, 2:30 PM'`).
  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:$minute $ampm';
    if (isToday) return 'Today, $timeStr';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, $timeStr';
  }

  /// Displays date and time pickers to modify the log timestamp [_selectedTime].
  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedTime,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate != null && mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedTime),
      );
      if (pickedTime != null && mounted) {
        setState(() {
          _selectedTime = DateTime(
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

  /// Prompts the user with a confirmation alert dialog before permanently deleting this log.
  void _confirmDelete() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Log Entry?'),
        content: const Text(
          'Are you sure you want to delete this log? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true && mounted) {
        final logsBloc = context.read<LogsBloc>();
        logsBloc.add(DeleteLogRequested(logId: widget.log.id));

        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Log deleted'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    });
  }

  /// Validates edited values and dispatches an [UpdateLogRequested] event.
  void _onSave() {
    final num1 = double.tryParse(_num1Controller.text.trim());
    final num2 = double.tryParse(_num2Controller.text.trim());
    final num3 = double.tryParse(_num3Controller.text.trim());
    final num4 = double.tryParse(_num4Controller.text.trim());
    final notes = _notesController.text.trim();
    final logName = _logNameController.text.trim();

    if (num1 == null &&
        num2 == null &&
        num3 == null &&
        num4 == null &&
        notes.isEmpty &&
        logName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter at least one value or note.'),
        ),
      );
      return;
    }

    final logsBloc = context.read<LogsBloc>();
    logsBloc.add(
      UpdateLogRequested(
        id: widget.log.id,
        templateId: widget.log.templateId,
        logTime: _selectedTime,
        name: logName.isNotEmpty ? logName : null,
        parentLogId: widget.log.parentLogId,
        numeric1: num1,
        numeric2: num2,
        numeric3: num3,
        numeric4: num4,
        string1: notes.isNotEmpty ? notes : null,
        string2: widget.log.string2,
        string3: widget.log.string3,
        tag1: widget.log.tag1,
        tag2: widget.log.tag2,
        tag3: widget.log.tag3,
        metadataJson: widget.log.metadataJson,
      ),
    );

    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Log entry updated'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// Constructs a transient [Log] model with the active form values to feed the live preview card.
  Log _createPreviewLog() {
    return Log(
      id: widget.log.id,
      templateId: widget.log.templateId,
      logTime: _selectedTime,
      createdAt: widget.log.createdAt,
      updatedAt: DateTime.now(),
      name: _logNameController.text.trim().isNotEmpty
          ? _logNameController.text.trim()
          : null,
      parentLogId: widget.log.parentLogId,
      numeric1: double.tryParse(_num1Controller.text.trim()),
      numeric2: double.tryParse(_num2Controller.text.trim()),
      numeric3: double.tryParse(_num3Controller.text.trim()),
      numeric4: double.tryParse(_num4Controller.text.trim()),
      string1: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
      string2: widget.log.string2,
      string3: widget.log.string3,
      tag1: widget.log.tag1,
      tag2: widget.log.tag2,
      tag3: widget.log.tag3,
      metadataJson: widget.log.metadataJson,
      unit1: widget.log.unit1,
      unit2: widget.log.unit2,
      unit3: widget.log.unit3,
      unit4: widget.log.unit4,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final accentColor = widget.template?.colorSeed != null
        ? Color(widget.template!.colorSeed!)
        : colorScheme.primary;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final previewLog = _createPreviewLog();
    final previewFormattedValue = DisplayFormatHelper.formatLogValue(
      log: previewLog,
      template: widget.template,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: screenHeight * 0.9),
          child: Padding(
            padding: EdgeInsets.only(
              left: styles?.spacingMedium ?? 16.0,
              right: styles?.spacingMedium ?? 16.0,
              top: styles?.spacingSmall ?? 8.0,
              bottom: bottomInset + (styles?.spacingSmall ?? 8.0),
            ),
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

                // Top Header: Icon + Category Name + Delete button + Close button
                Row(
                  children: [
                    // Icon Box
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(
                          styles?.radiusSmall ?? 16.0,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          widget.template?.icon ?? '📁',
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Title & Subtitle
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.template?.name ?? 'Log Details',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Edit Log Entry',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Delete Button
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: colorScheme.error,
                        size: 22,
                      ),
                      tooltip: 'Delete Log',
                      onPressed: _confirmDelete,
                    ),
                    // Close Button
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: colorScheme.onSurfaceVariant,
                        size: 20,
                      ),
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Scrollable Form Fields
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Live Card Preview
                        if (previewFormattedValue.isNotEmpty ||
                            previewLog.name != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(
                                styles?.radiusSmall ?? 12.0,
                              ),
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.preview_outlined,
                                  size: 16,
                                  color: accentColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Preview: ${previewLog.name ?? widget.template?.name ?? 'Log'} • $previewFormattedValue',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        // Date & Time Picker Pill / Row
                        InkWell(
                          borderRadius: BorderRadius.circular(
                            styles?.radiusSmall ?? 14.0,
                          ),
                          onTap: _pickDateTime,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(
                                styles?.radiusSmall ?? 14.0,
                              ),
                              border: Border.all(
                                color: colorScheme.outlineVariant.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                  color: accentColor,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Timestamp',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                      Text(
                                        _formatTime(_selectedTime),
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.onSurface,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.edit,
                                  size: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Log Name Input Field
                        Text(
                          'Log Name (Optional)',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(
                              styles?.radiusSmall ?? 14.0,
                            ),
                            border: Border.all(
                              color: colorScheme.outlineVariant.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: TextField(
                            controller: _logNameController,
                            textInputAction: TextInputAction.next,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              border: InputBorder.none,
                              hintText: 'e.g. Dining, Squats, Lunch',
                              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                              prefixIcon: Icon(
                                Icons.edit_note,
                                size: 20,
                                color: accentColor,
                              ),
                              suffixIcon: _logNameController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 16),
                                      color: colorScheme.onSurfaceVariant,
                                      onPressed: () {
                                        setState(() {
                                          _logNameController.clear();
                                        });
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Numeric Input Fields
                        ..._numericFields.map((field) {
                          final controller = _controllerForIndex(field.index);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      field.label,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                    if (_formulas.containsKey(field.index))
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.functions,
                                            size: 14,
                                            color: accentColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            _manuallyOverridden.contains(
                                                  field.index,
                                                )
                                                ? 'Manual (fx: ${_formulas[field.index]})'
                                                : 'Auto (fx: ${_formulas[field.index]})',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: accentColor,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          if (_manuallyOverridden.contains(
                                            field.index,
                                          )) ...[
                                            const SizedBox(width: 6),
                                            InkWell(
                                              onTap: () {
                                                setState(() {
                                                  _manuallyOverridden.remove(
                                                    field.index,
                                                  );
                                                  _recalculateFormulas();
                                                });
                                              },
                                              child: Text(
                                                'Reset',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color:
                                                          colorScheme.primary,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      decoration: TextDecoration
                                                          .underline,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest
                                        .withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(
                                      styles?.radiusSmall ?? 14.0,
                                    ),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: TextField(
                                    controller: controller,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                          signed: true,
                                        ),
                                    textInputAction: TextInputAction.next,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                      border: InputBorder.none,
                                      hintText: '0',
                                      hintStyle: theme.textTheme.bodyLarge
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.5),
                                          ),
                                      suffixIcon: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (field.unit.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                right: 8.0,
                                              ),
                                              child: Text(
                                                field.unit,
                                                style: theme
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: accentColor,
                                                    ),
                                              ),
                                            ),
                                          if (controller.text.isNotEmpty)
                                            IconButton(
                                              icon: const Icon(
                                                Icons.clear,
                                                size: 16,
                                              ),
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                              onPressed: () {
                                                setState(() {
                                                  controller.clear();
                                                });
                                              },
                                            ),
                                        ],
                                      ),
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),

                        // String / Notes Field
                        Text(
                          widget.template?.string1Label != null &&
                                  widget.template!.string1Label!.isNotEmpty
                              ? widget.template!.string1Label!
                              : 'Notes (Optional)',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(
                              styles?.radiusSmall ?? 14.0,
                            ),
                            border: Border.all(
                              color: colorScheme.outlineVariant.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: TextField(
                            controller: _notesController,
                            maxLines: 2,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) =>
                                FocusScope.of(context).unfocus(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.all(12),
                              border: InputBorder.none,
                              hintText: 'Add extra details, notes, or tags...',
                              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Action Buttons: Save Changes & Delete Entry
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentColor,
                              foregroundColor:
                                  accentColor.computeLuminance() > 0.5
                                  ? colorScheme.surface
                                  : colorScheme.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  styles?.radiusSmall ?? 14.0,
                                ),
                              ),
                              elevation: 0,
                            ),
                            onPressed: _onSave,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.check, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Save Changes',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: accentColor.computeLuminance() > 0.5
                                        ? colorScheme.surface
                                        : colorScheme.onPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: colorScheme.error,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  styles?.radiusSmall ?? 14.0,
                                ),
                              ),
                            ),
                            onPressed: _confirmDelete,
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('Delete Entry'),
                          ),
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
  }
}
