import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/formula_evaluator.dart';
import '../tags/tag_manager_modal.dart';
import 'logs_screen.dart';

/// Frictionless, high-speed bottom sheet for logging entries for Standard templates.
///
/// Features a large centered display, built-in calculator keypad, formula auto-calculation,
/// and instant confirmation. Supports both creating new logs and editing existing logs.
class QuickLogBottomSheet extends StatefulWidget {
  /// The template defining the schema, fields, and formula rules for this entry.
  final Template template;

  /// Optional existing log entry to edit. If provided, the bottom sheet opens in edit mode.
  final Log? existingLog;

  /// Optional parent log ID if this log is being created as a child of a grouped session.
  final String? parentLogId;

  /// Creates a [QuickLogBottomSheet] for the specified [template] and optional [existingLog].
  const QuickLogBottomSheet({
    super.key,
    required this.template,
    this.existingLog,
    this.parentLogId,
  });

  /// Displays the [QuickLogBottomSheet] for the given [template] and optional [existingLog].
  static Future<void> show(
    BuildContext context, {
    required Template template,
    Log? existingLog,
    String? parentLogId,
  }) {
    final styles = Theme.of(context).extension<AppStyles>();
    final logsBloc = context.read<LogsBloc>();
    TagsBloc? tagsBloc;
    try {
      tagsBloc = context.read<TagsBloc>();
    } catch (_) {}
    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.read<TemplatesBloc>();
    } catch (_) {}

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
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider<LogsBloc>.value(value: logsBloc),
          if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
          if (templatesBloc != null) BlocProvider<TemplatesBloc>.value(value: templatesBloc),
        ],
        child: QuickLogBottomSheet(
          template: template,
          existingLog: existingLog,
          parentLogId: parentLogId,
        ),
      ),
    );
  }

  @override
  State<QuickLogBottomSheet> createState() => _QuickLogBottomSheetState();
}

/// Metadata describing an active numeric field tab in the quick logger.
class _NumericFieldInfo {
  /// The 1-based numeric field slot index (1..4).
  final int index;

  /// The human-readable label for this numeric slot.
  final String label;

  /// The unit suffix paired with this numeric slot (e.g., 'kg', 'reps').
  final String unit;

  /// Creates a configuration description for a numeric tab.
  const _NumericFieldInfo({
    required this.index,
    required this.label,
    required this.unit,
  });
}

class _QuickLogBottomSheetState extends State<QuickLogBottomSheet> {
  final _logNameController = TextEditingController();
  final _notesController = TextEditingController();
  late final FocusNode _logNameFocusNode;
  late final ScrollController _scrollController;
  bool _showNotes = false;
  bool _showNumpad = false;

  /// Selected tag names for this log entry (up to 3).
  List<String> _selectedTags = [];

  late DateTime _selectedTime;
  late final List<_NumericFieldInfo> _fields;
  late int _activeFieldIndex;

  /// Whether this bottom sheet is editing an existing log rather than creating a new one.
  bool get isEditing => widget.existingLog != null;

  /// Stores the active keypad entry or calculation string for each numeric index (1..5).
  final Map<int, String> _expressions = {1: '', 2: '', 3: '', 4: '', 5: ''};

  /// Map of numeric index (1..5) to formula expression string defined in the template.
  late final Map<int, String> _formulas;

  /// Tracks numeric indices where the user manually typed over the auto-calculated formula value.
  final Set<int> _manuallyOverridden = {};

  List<Log> _childLogs = [];
  List<Log> _parentLogs = [];
  final Set<String> _pendingChildLogIds = {};

  TemplatesBloc? _findTemplatesBloc(BuildContext context) {
    try {
      return context.read<TemplatesBloc>();
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _logNameController.dispose();
    _notesController.dispose();
    _logNameFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _logNameFocusNode = FocusNode();
    _scrollController = ScrollController();
    _showNumpad = false;

    // Ensure tags are loaded from DB into TagsBloc for category tag selection
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          context.read<TagsBloc>().add(const LoadTagsRequested());
        } catch (_) {}
        _loadRelations();
        if (!isEditing) {
          _logNameFocusNode.requestFocus();
        }
      }
    });

    final existing = widget.existingLog;

    if (existing != null) {
      _selectedTime = existing.logTime;
      _logNameController.text = existing.name ?? '';
      if (existing.string1 != null && existing.string1!.trim().isNotEmpty) {
        _showNotes = true;
        _notesController.text = existing.string1!.trim();
      }
      final rawTags = [existing.tag1, existing.tag2, existing.tag3]
          .where((t) => t != null && t.trim().isNotEmpty)
          .cast<String>()
          .toList();
      _selectedTags = List.from(rawTags);
      if (existing.numeric1 != null) _expressions[1] = _formatNumber(existing.numeric1!);
      if (existing.numeric2 != null) _expressions[2] = _formatNumber(existing.numeric2!);
      if (existing.numeric3 != null) _expressions[3] = _formatNumber(existing.numeric3!);
      if (existing.numeric4 != null) _expressions[4] = _formatNumber(existing.numeric4!);
      if (existing.numeric5 != null) _expressions[5] = _formatNumber(existing.numeric5!);
    } else {
      _selectedTime = DateTime.now();
    }

    final t = widget.template;
    _formulas = FormulaEvaluator.parseFormulasFromConfig(t.fieldsConfigJson);

    final list = <_NumericFieldInfo>[];
    if (t.numeric1Label != null && t.numeric1Label!.isNotEmpty) {
      list.add(_NumericFieldInfo(index: 1, label: t.numeric1Label!, unit: t.unit1Label ?? ''));
    }
    if (t.numeric2Label != null && t.numeric2Label!.isNotEmpty) {
      list.add(_NumericFieldInfo(index: 2, label: t.numeric2Label!, unit: t.unit2Label ?? ''));
    }
    if (t.numeric3Label != null && t.numeric3Label!.isNotEmpty) {
      list.add(_NumericFieldInfo(index: 3, label: t.numeric3Label!, unit: t.unit3Label ?? ''));
    }
    if (t.numeric4Label != null && t.numeric4Label!.isNotEmpty) {
      list.add(_NumericFieldInfo(index: 4, label: t.numeric4Label!, unit: t.unit4Label ?? ''));
    }
    if (t.numeric5Label != null && t.numeric5Label!.isNotEmpty) {
      list.add(_NumericFieldInfo(index: 5, label: t.numeric5Label!, unit: t.unit5Label ?? ''));
    }

    if (list.isEmpty) {
      list.add(_NumericFieldInfo(index: 1, label: t.name, unit: ''));
    }

    _fields = list;
    _activeFieldIndex = list.first.index;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // If the template was a stub (e.g. opened from a screen without full template),
    // enrich it from TemplatesBloc if available.
    if (_fields.length == 1 && _fields.first.label == widget.template.name && widget.template.numeric1Label == null) {
      try {
        final templatesBloc = _findTemplatesBloc(context);
        if (templatesBloc != null) {
          final targetId = widget.existingLog?.templateId ?? widget.template.id;
          final matches = templatesBloc.state.templates.where((t) => t.id == targetId);
        if (matches.isNotEmpty) {
          final t = matches.first;
          final list = <_NumericFieldInfo>[];
          if (t.numeric1Label != null && t.numeric1Label!.isNotEmpty) {
            list.add(_NumericFieldInfo(index: 1, label: t.numeric1Label!, unit: t.unit1Label ?? ''));
          }
          if (t.numeric2Label != null && t.numeric2Label!.isNotEmpty) {
            list.add(_NumericFieldInfo(index: 2, label: t.numeric2Label!, unit: t.unit2Label ?? ''));
          }
          if (t.numeric3Label != null && t.numeric3Label!.isNotEmpty) {
            list.add(_NumericFieldInfo(index: 3, label: t.numeric3Label!, unit: t.unit3Label ?? ''));
          }
          if (t.numeric4Label != null && t.numeric4Label!.isNotEmpty) {
            list.add(_NumericFieldInfo(index: 4, label: t.numeric4Label!, unit: t.unit4Label ?? ''));
          }
          if (t.numeric5Label != null && t.numeric5Label!.isNotEmpty) {
            list.add(_NumericFieldInfo(index: 5, label: t.numeric5Label!, unit: t.unit5Label ?? ''));
          }
          if (list.isNotEmpty) {
            setState(() {
              _fields.clear();
              _fields.addAll(list);
              _formulas.clear();
              _formulas.addAll(FormulaEvaluator.parseFormulasFromConfig(t.fieldsConfigJson));
              if (!_fields.any((f) => f.index == _activeFieldIndex)) {
                _activeFieldIndex = _fields.first.index;
              }
            });
          }
        }
      }
    } catch (_) {}
  }
}

  String get _currentExpr => _expressions[_activeFieldIndex] ?? '';
  set _currentExpr(String val) => _expressions[_activeFieldIndex] = val;

  _NumericFieldInfo get _activeField =>
      _fields.firstWhere((f) => f.index == _activeFieldIndex, orElse: () => _fields.first);

  /// Recomputes all formula fields based on the currently evaluated tab values.
  ///
  /// Skips any fields that the user has manually overridden.
  void _recomputeFormulas() {
    if (_formulas.isEmpty) return;

    final currentValues = <int, double?>{};
    for (int i = 1; i <= 5; i++) {
      currentValues[i] = _evaluate(_expressions[i] ?? '');
    }

    final fieldLabels = <int, String>{};
    for (final f in _fields) {
      fieldLabels[f.index] = f.label;
    }

    _formulas.forEach((idx, formula) {
      if (!_manuallyOverridden.contains(idx)) {
        final computed = FormulaEvaluator.evaluate(
          formula: formula,
          numericValues: currentValues,
          fieldLabels: fieldLabels,
        );
        if (computed != null) {
          _expressions[idx] = _formatNumber(computed);
        } else {
          _expressions[idx] = '';
        }
      }
    });
  }

  // --- Calculator Logic ---

  /// Opens the custom numpad and smoothly scrolls the bottom sheet down to ensure the
  /// entire keypad and confirm action button are fully visible on screen.
  void _openNumpad() {
    FocusScope.of(context).unfocus();
    setState(() {
      _showNumpad = true;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
    });
    // In case a software keyboard was open and is animating closed, re-check scroll offset
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted && _scrollController.hasClients && _showNumpad) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  /// Handles calculator keypad presses.
  ///
  /// Supports numbers, decimal points, standard arithmetic operators, parentheses, backspace, clear, and done.
  /// If the active field has an auto-calculating formula:
  /// - Typing a numeric key or decimal replaces the auto-calculated value (manual override).
  /// - Pressing 'C' clears the override and resets the field back to auto-calculation.
  void _onKeyPress(String key) {
    HapticFeedback.lightImpact();

    if (key == '✓') {
      setState(() {
        final eval = _evaluate(_currentExpr);
        if (eval != null) {
          _currentExpr = _formatNumber(eval);
        }
        _showNumpad = false;
        _recomputeFormulas();
      });
      return;
    }

    setState(() {
      var current = _currentExpr;

      if (_formulas.containsKey(_activeFieldIndex)) {
        if (key == 'C') {
          _manuallyOverridden.remove(_activeFieldIndex);
          _currentExpr = '';
          _recomputeFormulas();
          return;
        } else {
          if (!_manuallyOverridden.contains(_activeFieldIndex)) {
            _manuallyOverridden.add(_activeFieldIndex);
            if (key != '+' && key != '−' && key != '×' && key != '÷' && key != '(' && key != ')') {
              current = '';
              _currentExpr = '';
            }
          }
        }
      }

      if (key == 'C') {
        _currentExpr = '';
      } else if (key == '⌫') {
        if (current.isNotEmpty) {
          _currentExpr = current.substring(0, current.length - 1).trimRight();
        }
      } else if (key == '(') {
        final trimmed = current.trimRight();
        if (trimmed.isNotEmpty && (RegExp(r'[0-9.]$').hasMatch(trimmed) || trimmed.endsWith(')'))) {
          _currentExpr = '$trimmed × (';
        } else {
          _currentExpr = '$current(';
        }
      } else if (key == ')') {
        _currentExpr = '$current)';
      } else if (key == '+' || key == '−' || key == '×' || key == '÷') {
        if (current.isEmpty) {
          if (key == '−') _currentExpr = '−';
          return;
        }
        final trimmed = current.trimRight();
        final lastChar = trimmed[trimmed.length - 1];
        if (lastChar == '+' || lastChar == '−' || lastChar == '×' || lastChar == '÷') {
          _currentExpr = '${trimmed.substring(0, trimmed.length - 1)} $key ';
        } else {
          _currentExpr = '$trimmed $key ';
        }
      } else if (key == '.') {
        final parts = current.split(RegExp(r'[+−×÷()]'));
        final lastPart = parts.isNotEmpty ? parts.last.trim() : '';
        if (lastPart.contains('.')) return;
        if (lastPart.isEmpty) {
          _currentExpr = '${current}0.';
        } else {
          _currentExpr = '$current.';
        }
      } else {
        if (current == '0') {
          _currentExpr = key;
        } else {
          _currentExpr = '$current$key';
        }
      }

      _recomputeFormulas();

      if (_showNumpad && _scrollController.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scrollController.hasClients) {
            _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
          }
        });
      }
    });
  }

  /// Evaluates a raw mathematical calculation string using [FormulaEvaluator].
  ///
  /// Supports numbers, parentheses `()`, standard operators, and order of operations.
  /// Returns `null` on empty string, invalid syntax, or math error.
  double? _evaluate(String input) {
    if (input.trim().isEmpty) return null;
    String expr = input.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-').replaceAll(' ', '');
    while (expr.isNotEmpty && (expr.endsWith('+') || expr.endsWith('-') || expr.endsWith('*') || expr.endsWith('/') || expr.endsWith('.') || expr.endsWith('('))) {
      expr = expr.substring(0, expr.length - 1);
    }
    if (expr.isEmpty) return null;

    // Auto-balance unclosed open parentheses so expression evaluates live while typing inside brackets
    int openCount = 0;
    for (int i = 0; i < expr.length; i++) {
      if (expr[i] == '(') openCount++;
      if (expr[i] == ')') {
        if (openCount > 0) openCount--;
      }
    }
    while (openCount > 0) {
      expr += ')';
      openCount--;
    }

    try {
      final res = FormulaEvaluator.evaluate(formula: expr, numericValues: {});
      if (res != null) return res;
    } catch (_) {}

    return double.tryParse(expr);
  }

  /// Formats a numeric [val] into a concise string, removing trailing decimal zeroes.
  String _formatNumber(double val) {
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    String str = val.toStringAsFixed(3);
    while (str.contains('.') && (str.endsWith('0') || str.endsWith('.'))) {
      str = str.substring(0, str.length - 1);
    }
    return str;
  }

  /// Returns the string representation to display on the main calculation screen.
  ///
  /// Shows [evaluated] when an expression was computed, or raw [_currentExpr].
  String _getDisplayText(double? evaluated, bool hasExpr) {
    if (_currentExpr.isEmpty) return '0';
    if (!hasExpr) {
      return _currentExpr;
    }
    if (evaluated != null) {
      final formatted = _formatNumber(evaluated);
      if (_currentExpr.trimRight().endsWith('.')) {
        return '$formatted.';
      }
      return formatted;
    }
    return _currentExpr;
  }

  /// Formats [dt] into human-readable relative time (e.g. `'Today, 2:30 PM'`).
  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final isToday = dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:$minute $ampm';
    if (isToday) return 'Today, $timeStr';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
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

  /// Evaluates all tab calculations and dispatches a [SaveLogRequested] event.
  /// Prompts the user with a guarded confirmation dialog before permanently deleting this log.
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
      if (confirmed == true && mounted && widget.existingLog != null) {
        final logsBloc = context.read<LogsBloc>();
        logsBloc.add(DeleteLogRequested(logId: widget.existingLog!.id));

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

  /// Evaluates all tab calculations and dispatches either [UpdateLogRequested] or [SaveLogRequested].
  void _onConfirm() {
    final num1 = _evaluate(_expressions[1] ?? '');
    final num2 = _evaluate(_expressions[2] ?? '');
    final num3 = _evaluate(_expressions[3] ?? '');
    final num4 = _evaluate(_expressions[4] ?? '');
    final num5 = _evaluate(_expressions[5] ?? '');
    final notes = _notesController.text.trim();
    final logName = _logNameController.text.trim();

    if (num1 == null && num2 == null && num3 == null && num4 == null && num5 == null && notes.isEmpty && logName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter at least one value or note.')),
      );
      return;
    }

    final logsBloc = context.read<LogsBloc>();
    final tag1 = _selectedTags.isNotEmpty ? _selectedTags[0] : null;
    final tag2 = _selectedTags.length > 1 ? _selectedTags[1] : null;
    final tag3 = _selectedTags.length > 2 ? _selectedTags[2] : null;

    if (isEditing) {
      final childCountVal = _childLogs.isNotEmpty
          ? _childLogs.length.toDouble()
          : (widget.existingLog!.numeric6);

      logsBloc.add(
        UpdateLogRequested(
          id: widget.existingLog!.id,
          templateId: widget.template.id,
          logTime: _selectedTime,
          name: logName.isNotEmpty ? logName : null,
          parentLogId: widget.existingLog!.parentLogId,
          numeric1: num1,
          numeric2: num2,
          numeric3: num3,
          numeric4: num4,
          numeric5: num5,
          numeric6: childCountVal,
          string1: notes.isNotEmpty ? notes : null,
          string2: widget.existingLog!.string2,
          string3: widget.existingLog!.string3,
          tag1: tag1,
          tag2: tag2,
          tag3: tag3,
          metadataJson: widget.existingLog!.metadataJson,
        ),
      );

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Log entry updated'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      final childCountVal = _pendingChildLogIds.isNotEmpty
          ? _pendingChildLogIds.length.toDouble()
          : null;

      logsBloc.add(
        SaveLogRequested(
          templateId: widget.template.id,
          logTime: _selectedTime,
          name: logName.isNotEmpty ? logName : null,
          parentLogId: widget.parentLogId,
          numeric1: num1,
          numeric2: num2,
          numeric3: num3,
          numeric4: num4,
          numeric5: num5,
          numeric6: childCountVal,
          string1: notes.isNotEmpty ? notes : null,
          tag1: tag1,
          tag2: tag2,
          tag3: tag3,
          initialChildLogIds: _pendingChildLogIds.isNotEmpty ? _pendingChildLogIds.toList() : null,
        ),
      );

      Navigator.of(context).pop();

      final targetName = logName.isNotEmpty ? logName : widget.template.name;
      final activeVal = _evaluate(_currentExpr);
      final displayStr = activeVal != null ? '${_formatNumber(activeVal)} ${_activeField.unit}'.trim() : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logged $displayStr for $targetName'.trim()),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final accentColor = widget.template.colorSeed != null
        ? Color(widget.template.colorSeed!)
        : colorScheme.primary;

    final evaluatedCurrent = _evaluate(_currentExpr);
    final hasExpression = _currentExpr.contains(RegExp(r'[+−×÷]'));

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final fieldLabels = {for (final f in _fields) f.index: f.label};
    final activeFormulaText = _formulas[_activeFieldIndex] != null
        ? FormulaEvaluator.formatFormulaForDisplay(_formulas[_activeFieldIndex]!, fieldLabels)
        : '';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: SafeArea(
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

            // Scrollable Content Area: Header, Name, Notes, Tags, Parents, Children, Field Tabs, Value Display
            Flexible(
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [

              // Top Header: Category Icon + Name + Timestamp + Optional Delete + Close
              Row(
                children: [
                  // Icon Box
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                    ),
                    child: Center(
                      child: Text(widget.template.icon ?? '📁', style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Template Name & Subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.template.name,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          isEditing ? 'Edit Log Entry' : _activeField.label,
                          style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  // Timestamp Pill
                  InkWell(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                    onTap: _pickDateTime,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.access_time, size: 14, color: colorScheme.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Text(
                            _formatTime(_selectedTime),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isEditing) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: colorScheme.error, size: 22),
                      tooltip: 'Delete Entry',
                      onPressed: _confirmDelete,
                    ),
                  ],
                  const SizedBox(width: 4),
                  // Close Button
                  IconButton(
                    icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Log Name Input Field
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 14.0),
                ),
                child: TextField(
                  controller: _logNameController,
                  focusNode: _logNameFocusNode,
                  textInputAction: TextInputAction.done,
                  onTap: () {
                    if (_showNumpad) {
                      setState(() => _showNumpad = false);
                    }
                  },
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: InputBorder.none,
                    hintText: 'Log Name (e.g. Dining, Lunch)',
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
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
                  onChanged: (_) {
                    setState(() {});
                  },
                ),
              ),

              const SizedBox(height: 6),

              // Notes toggle or expandable notes field
              if (!_showNotes)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: Icon(Icons.notes, size: 16, color: accentColor),
                    label: Text(
                      'Add Note',
                      style: TextStyle(
                        color: accentColor,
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
                    controller: _notesController,
                    textInputAction: TextInputAction.done,
                    onTap: () {
                      if (_showNumpad) {
                        setState(() => _showNumpad = false);
                      }
                    },
                    onSubmitted: (_) => FocusScope.of(context).unfocus(),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: InputBorder.none,
                      hintText: 'Notes or comments (optional)',
                      hintStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                      prefixIcon: Icon(
                        Icons.notes,
                        size: 20,
                        color: accentColor,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        color: colorScheme.onSurfaceVariant,
                        onPressed: () {
                          setState(() {
                            _notesController.clear();
                            _showNotes = false;
                          });
                        },
                      ),
                    ),
                    onChanged: (_) {
                      setState(() {});
                    },
                  ),
                ),
              ],

              // Tag Selector Row
              _buildTagsSelector(context, accentColor),

              // Parent Groups Section (if this log is part of parent groups)
              _buildParentGroupsSection(context),

              // Child Logs Section (for session/grouped tracking)
              _buildChildLogsSection(context, accentColor),

              // If multi-field template, show field selector tabs
              if (_fields.length > 1) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _fields.length,
                    separatorBuilder: (_, index) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final field = _fields[idx];
                      final isSelected = field.index == _activeFieldIndex;
                      final fieldVal = _evaluate(_expressions[field.index] ?? '');
                      final valText = fieldVal != null ? ' (${_formatNumber(fieldVal)})' : '';
                      final hasFormula = _formulas.containsKey(field.index);
                      final isAuto = hasFormula && !_manuallyOverridden.contains(field.index);
                      final fxTag = isAuto ? ' [fx]' : (hasFormula ? ' [fx*]' : '');

                      return ChoiceChip(
                        label: Text('${field.label}$fxTag$valText'),
                        selected: isSelected,
                        selectedColor: accentColor.withValues(alpha: 0.25),
                        labelStyle: TextStyle(
                          color: isSelected ? accentColor : colorScheme.onSurfaceVariant,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        side: isSelected ? BorderSide(color: accentColor, width: 1.5) : BorderSide.none,
                        onSelected: (_) {
                          FocusScope.of(context).unfocus();
                          setState(() {
                            _activeFieldIndex = field.index;
                            _showNumpad = true;
                          });
                          _scrollToBottom();
                        },
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // Large Centered Value Display Area
              GestureDetector(
                key: const Key('numeric_value_display'),
                behavior: HitTestBehavior.opaque,
                onTap: _openNumpad,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 24.0),
                    border: _showNumpad
                        ? Border.all(color: accentColor.withValues(alpha: 0.6), width: 1.5)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_formulas.containsKey(_activeFieldIndex))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.functions, size: 14, color: accentColor),
                                const SizedBox(width: 4),
                                Text(
                                  _manuallyOverridden.contains(_activeFieldIndex)
                                      ? 'Manual Override (fx: $activeFormulaText)'
                                      : 'Auto: $activeFormulaText',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (hasExpression)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2.0),
                          child: Text(
                            _currentExpr,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              letterSpacing: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: Text(
                              _getDisplayText(evaluatedCurrent, hasExpression),
                              style: theme.textTheme.headlineLarge?.copyWith(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: _currentExpr.isEmpty
                                    ? colorScheme.onSurface.withValues(alpha: 0.3)
                                    : colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_activeField.unit.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              _activeField.unit,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: accentColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (!_showNumpad) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.edit_outlined, size: 12, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
                            const SizedBox(width: 4),
                            Text(
                              'Tap to edit numeric value',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

                  ],
                ),
              ),
            ),

            // Fixed / Docked Numpad (attached to bottom of screen at all times when open)
            if (_showNumpad) ...[
              const SizedBox(height: 10),
              _buildKeypad(context, accentColor),
            ],

            const SizedBox(height: 10),

            // Prominent "Confirm" / "Save Changes" Pill Button (docked at bottom)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: accentColor.computeLuminance() > 0.5
                      ? colorScheme.surface
                      : colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  elevation: 0,
                ),
                onPressed: _onConfirm,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      isEditing ? 'Save Changes' : 'Confirm',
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
          ],
        ),
      ),
    ),
  );
}

  Future<void> _loadRelations() async {
    if (!mounted || widget.existingLog == null) return;
    try {
      final db = context.read<LogsBloc>().database;
      final logId = widget.existingLog!.id;
      final children = await db.getChildLogsForParent(logId);
      final parents = await db.getParentLogsForChild(logId);
      if (mounted) {
        setState(() {
          _childLogs = children;
          _parentLogs = parents;
        });
      }
    } catch (_) {}
  }

  Future<void> _refreshParentState() async {
    if (!mounted || widget.existingLog == null) return;
    try {
      final db = context.read<LogsBloc>().database;
      final logId = widget.existingLog!.id;
      await db.recalculateParentGroup(logId);
      final updatedParent = await (db.select(db.logs)..where((l) => l.id.equals(logId))).getSingleOrNull();
      final children = await db.getChildLogsForParent(logId);
      final parents = await db.getParentLogsForChild(logId);

      if (mounted) {
        setState(() {
          _childLogs = children;
          _parentLogs = parents;
          if (updatedParent != null) {
            if (updatedParent.numeric1 != null) _expressions[1] = _formatNumber(updatedParent.numeric1!);
            if (updatedParent.numeric2 != null) _expressions[2] = _formatNumber(updatedParent.numeric2!);
            if (updatedParent.numeric3 != null) _expressions[3] = _formatNumber(updatedParent.numeric3!);
            if (updatedParent.numeric4 != null) _expressions[4] = _formatNumber(updatedParent.numeric4!);
            if (updatedParent.numeric5 != null) _expressions[5] = _formatNumber(updatedParent.numeric5!);
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _pickExistingChildLogs() async {
    final currentIds = widget.existingLog != null
        ? _childLogs.map((c) => c.id).toSet()
        : _pendingChildLogIds;

    final selected = await LogsScreen.showPicker(
      context,
      parentLogId: widget.existingLog?.id ?? 'temp_new_parent',
      initialSelectedLogIds: currentIds,
    );

    if (selected == null || !mounted) return;

    if (widget.existingLog != null) {
      final db = context.read<LogsBloc>().database;
      final parentId = widget.existingLog!.id;

      final newlyAdded = selected.difference(currentIds).toList();
      final removed = currentIds.difference(selected).toList();

      if (newlyAdded.isNotEmpty) {
        await db.attachChildLogs(parentLogId: parentId, childLogIds: newlyAdded);
      }
      for (final remId in removed) {
        await db.detachChildLog(parentLogId: parentId, childLogId: remId);
      }

      await _refreshParentState();
    } else {
      setState(() {
        _pendingChildLogIds.clear();
        _pendingChildLogIds.addAll(selected);
      });
    }
  }

  Future<void> _createNewChildLog() async {
    final templatesBloc = _findTemplatesBloc(context);
    final templates = templatesBloc?.state.templates ?? [widget.template];
    Template? selectedTemplate;

    if (templates.length <= 1) {
      selectedTemplate = widget.template;
    } else {
      selectedTemplate = await showModalBottomSheet<Template>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Choose Category for Sub-Log', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: templates.length,
                  itemBuilder: (ctx, idx) {
                    final t = templates[idx];
                    return ListTile(
                      leading: Text(t.icon ?? '📁', style: const TextStyle(fontSize: 22)),
                      title: Text(t.name),
                      subtitle: Text(t.description ?? ''),
                      onTap: () => Navigator.of(ctx).pop(t),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (selectedTemplate == null || !mounted) return;

    await QuickLogBottomSheet.show(
      context,
      template: selectedTemplate,
      parentLogId: widget.existingLog?.id,
    );

    await _refreshParentState();
  }

  Future<void> _detachChild(String childId) async {
    if (widget.existingLog != null) {
      final db = context.read<LogsBloc>().database;
      await db.detachChildLog(parentLogId: widget.existingLog!.id, childLogId: childId);
      await _refreshParentState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sub-log detached'), duration: Duration(seconds: 2)),
        );
      }
    } else {
      setState(() {
        _pendingChildLogIds.remove(childId);
      });
    }
  }

  Future<void> _deleteChild(Log childLog) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Sub-Log?'),
        content: const Text(
          'Are you sure you want to permanently delete this sub-log? This action cannot be undone.',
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
    );

    if (confirmed == true && mounted) {
      context.read<LogsBloc>().add(DeleteLogRequested(logId: childLog.id));
      await Future.delayed(const Duration(milliseconds: 150));
      await _refreshParentState();
    }
  }

  Future<void> _detachFromParent(String parentLogId) async {
    if (widget.existingLog == null) return;
    final db = context.read<LogsBloc>().database;
    await db.detachChildLog(parentLogId: parentLogId, childLogId: widget.existingLog!.id);
    await _loadRelations();
    if (mounted) {
      context.read<LogsBloc>().add(const LoadLogsRequested());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Detached from parent group'), duration: Duration(seconds: 2)),
      );
    }
  }

  void _openAddChildMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Create New Log'),
              subtitle: const Text('Record a new entry directly under this group'),
              onTap: () {
                Navigator.of(ctx).pop();
                _createNewChildLog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_check_rounded),
              title: const Text('Add Existing Logs'),
              subtitle: const Text('Pick from your unassigned chronological log history'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickExistingChildLogs();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParentGroupsSection(BuildContext context) {
    if (_parentLogs.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final templatesBloc = _findTemplatesBloc(context);
    final templates = templatesBloc?.state.templates ?? [widget.template];
    final templateMap = {for (final t in templates) t.id: t};

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.folder_shared_outlined, size: 16, color: colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                'Part of Groups (${_parentLogs.length})',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._parentLogs.map((parent) {
            final parentTemplate = templateMap[parent.templateId];
            final parentName = parent.name?.isNotEmpty == true
                ? parent.name!
                : (parentTemplate?.name ?? 'Parent Group');
            final parentIcon = parentTemplate?.icon ?? '📁';

            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(parentIcon, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          parentName,
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _formatTime(parent.logTime),
                          style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      side: BorderSide(color: colorScheme.error.withValues(alpha: 0.6)),
                      foregroundColor: colorScheme.error,
                    ),
                    icon: const Icon(Icons.link_off_rounded, size: 14),
                    label: const Text('Detach', style: TextStyle(fontSize: 11)),
                    onPressed: () => _detachFromParent(parent.id),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildChildLogsSection(BuildContext context, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final templatesBloc = _findTemplatesBloc(context);
    final templates = templatesBloc?.state.templates ?? [widget.template];
    final templateMap = {for (final t in templates) t.id: t};

    final displayCount = isEditing ? _childLogs.length : _pendingChildLogIds.length;

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.layers_rounded, size: 16, color: accentColor),
                  const SizedBox(width: 6),
                  Text(
                    'Child Logs ($displayCount)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Sub-Log', style: TextStyle(fontSize: 12)),
                onPressed: () => _openAddChildMenu(context),
              ),
            ],
          ),
          if (displayCount == 0) ...[
            const SizedBox(height: 8),
            Text(
              'No child logs attached yet. Tap "+ Add Sub-Log" to record or link child entries.',
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ] else ...[
            const SizedBox(height: 8),
            ..._childLogs.map((child) {
              final childTemplate = templateMap[child.templateId];

              TagsBloc? tagsBloc;
              try {
                tagsBloc = context.read<TagsBloc>();
              } catch (_) {}
              final allTags = tagsBloc?.state.tags;

              return Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: LogCard.fromLog(
                  log: child,
                  template: childTemplate,
                  allTags: allTags,
                  formattedTime: _formatTime(child.logTime),
                  onTap: () {
                    EditLogBottomSheet.show(context, log: child, template: childTemplate)
                        .then((_) => _refreshParentState());
                  },
                  trailing: PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, size: 18, color: colorScheme.onSurfaceVariant),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onSelected: (action) {
                      if (action == 'edit') {
                        EditLogBottomSheet.show(context, log: child, template: childTemplate)
                            .then((_) => _refreshParentState());
                      } else if (action == 'detach') {
                        _detachChild(child.id);
                      } else if (action == 'delete') {
                        _deleteChild(child);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit Log')]),
                      ),
                      const PopupMenuItem(
                        value: 'detach',
                        child: Row(children: [Icon(Icons.link_off_rounded, size: 16), SizedBox(width: 8), Text('Detach Log')]),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(children: [Icon(Icons.delete_outline, size: 16, color: colorScheme.error), SizedBox(width: 8), Text('Delete Log', style: TextStyle(color: colorScheme.error))]),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildKeypad(BuildContext context, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final radius = styles?.radiusSmall ?? 16.0;

    final keypadLayout = [
      ['(', ')', '⌫', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '−'],
      ['1', '2', '3', '+'],
      ['.', '0', 'C', '✓'],
    ];

    return Column(
      children: keypadLayout.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Row(
            children: row.map((key) {
              final isOperator = key == '+' || key == '−' || key == '×' || key == '÷';
              final isAction = key == '⌫' || key == 'C';
              final isTick = key == '✓';
              final isBracket = key == '(' || key == ')';

              Color btnColor;
              Color textColor;

              if (isTick) {
                btnColor = accentColor;
                textColor = accentColor.computeLuminance() > 0.5
                    ? colorScheme.surface
                    : colorScheme.onPrimary;
              } else if (isOperator) {
                btnColor = accentColor.withValues(alpha: 0.2);
                textColor = accentColor;
              } else if (key == 'C') {
                btnColor = colorScheme.surfaceContainerHighest;
                textColor = colorScheme.error;
              } else if (isAction) {
                btnColor = colorScheme.surfaceContainerHighest;
                textColor = colorScheme.onSurface;
              } else if (isBracket) {
                btnColor = colorScheme.surfaceContainerHighest;
                textColor = accentColor;
              } else {
                btnColor = colorScheme.surfaceContainerHighest;
                textColor = colorScheme.onSurface;
              }

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: SizedBox(
                    height: 48,
                    child: Material(
                      color: btnColor,
                      borderRadius: BorderRadius.circular(radius),
                      child: InkWell(
                        key: key == '✓' ? const Key('numpad_tick_button') : null,
                        borderRadius: BorderRadius.circular(radius),
                        onTap: () => _onKeyPress(key),
                        onLongPress: key == '⌫'
                            ? () {
                                HapticFeedback.mediumImpact();
                                _onKeyPress('C');
                              }
                            : null,
                        child: Center(
                          child: key == '⌫'
                              ? Icon(Icons.backspace_outlined, size: 20, color: textColor)
                              : key == '✓'
                                  ? Icon(Icons.check, size: 24, color: textColor)
                                  : Text(
                                      key,
                                      style: TextStyle(
                                        fontSize: isOperator || isBracket ? 22 : 20,
                                        fontWeight: isOperator || isBracket || isTick
                                            ? FontWeight.bold
                                            : FontWeight.w600,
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
    );
  }

  /// Builds a compact horizontal selector for category-specific tags, allowing up to 3 selections
  /// and launching [TagManagerModal] for on-the-fly tag creation.
  Widget _buildTagsSelector(BuildContext context, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    TagsBloc? tagsBloc;
    try {
      tagsBloc = context.read<TagsBloc>();
    } catch (_) {}

    final targetTemplateId = (widget.existingLog?.templateId.isNotEmpty == true
        ? widget.existingLog!.templateId
        : widget.template.id).trim();

    if (tagsBloc == null) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              if (_selectedTags.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: FilterChip(
                    selected: true,
                    avatar: const Text('🏷️', style: TextStyle(fontSize: 13)),
                    label: const Text('No Tag'),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                    selectedColor: accentColor.withValues(alpha: 0.22),
                    checkmarkColor: accentColor,
                    side: BorderSide(color: accentColor),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    onSelected: (_) {},
                  ),
                ),
              ..._selectedTags.map((tagName) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: FilterChip(
                    selected: true,
                    avatar: const Text('🏷️', style: TextStyle(fontSize: 13)),
                    label: Text(tagName),
                    selectedColor: accentColor.withValues(alpha: 0.22),
                    checkmarkColor: accentColor,
                    side: BorderSide(color: accentColor),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    onSelected: (_) => setState(() {
                      _selectedTags.removeWhere((st) => st.trim().toLowerCase() == tagName.trim().toLowerCase());
                    }),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    }

    return BlocBuilder<TagsBloc, TagsState>(
      bloc: tagsBloc,
      builder: (context, tagsState) {
        final categoryTags = tagsState.tags
            .where((t) => t.templateId.trim().toLowerCase() == targetTemplateId.toLowerCase())
            .toList();
        final categoryTagNames = categoryTags.map((t) => t.name.trim().toLowerCase()).toSet();
        final extraSelected = _selectedTags
            .where((name) => !categoryTagNames.contains(name.trim().toLowerCase()))
            .toList();

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // "+ Tag" button to create or pick tags
                ActionChip(
                  avatar: Icon(Icons.add, size: 14, color: accentColor),
                  label: Text(
                    'Tag',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                  backgroundColor: accentColor.withValues(alpha: 0.1),
                  side: BorderSide(color: accentColor.withValues(alpha: 0.35)),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  onPressed: () {
                    TagManagerModal.show(
                      context,
                      templateId: targetTemplateId,
                      templateName: widget.template.name,
                      onTagSelected: (newTag) {
                        setState(() {
                          if (!_selectedTags.any((st) => st.trim().toLowerCase() == newTag.name.trim().toLowerCase()) &&
                              _selectedTags.length < 3) {
                            _selectedTags.add(newTag.name);
                          }
                        });
                      },
                    );
                  },
                ),
                const SizedBox(width: 6),
                if (_selectedTags.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: FilterChip(
                      selected: true,
                      avatar: const Text('🏷️', style: TextStyle(fontSize: 13)),
                      label: const Text('No Tag'),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                      selectedColor: accentColor.withValues(alpha: 0.22),
                      checkmarkColor: accentColor,
                      side: BorderSide(color: accentColor),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      onSelected: (_) {
                        // Already in no-tag state
                      },
                    ),
                  ),
                ...categoryTags.map((tag) {
                  final isSelected = _selectedTags.any((st) => st.trim().toLowerCase() == tag.name.trim().toLowerCase());
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: FilterChip(
                      selected: isSelected,
                      avatar: Text(
                        tag.icon ?? '🏷️',
                        style: const TextStyle(fontSize: 13),
                      ),
                      label: Text(tag.name),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? accentColor : colorScheme.onSurfaceVariant,
                      ),
                      selectedColor: accentColor.withValues(alpha: 0.22),
                      checkmarkColor: accentColor,
                      side: BorderSide(
                        color: isSelected
                            ? accentColor
                            : colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            if (_selectedTags.length < 3) {
                              _selectedTags.add(tag.name);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Maximum 3 tags per log entry.'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            }
                          } else {
                            _selectedTags.removeWhere((st) => st.trim().toLowerCase() == tag.name.trim().toLowerCase());
                          }
                        });
                      },
                    ),
                  );
                }),
                ...extraSelected.map((tagName) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: FilterChip(
                      selected: true,
                      avatar: const Text('🏷️', style: TextStyle(fontSize: 13)),
                      label: Text(tagName),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                      selectedColor: accentColor.withValues(alpha: 0.22),
                      checkmarkColor: accentColor,
                      side: BorderSide(color: accentColor),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      onSelected: (_) {
                        setState(() {
                          _selectedTags.removeWhere((st) => st.trim().toLowerCase() == tagName.trim().toLowerCase());
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

