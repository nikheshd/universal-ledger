import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:uuid/uuid.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_event.dart';
import '../../database/database.dart';
import '../../models/automation_rule.dart';
import '../../services/category_order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/duration_utils.dart';
import '../../utils/formula_evaluator.dart';
import '../../utils/planned_log_helper.dart';
import '../../utils/repetition_calculator.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/auto_scroll_text.dart';
import '../../widgets/category_picker_modal.dart';
import '../../widgets/duration_timer_card.dart';
import '../../widgets/tag_box.dart';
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

  /// Optional existing repetitive log schedule to edit.
  final RepetitiveLog? existingRepetitiveLog;

  /// Optional existing scheduled log to edit.
  final ScheduledLog? existingScheduledLog;

  /// Optional log whose values should be copied to prefill a new log creation.
  final Log? copiedFromLog;

  /// Optional parent log ID if this log is being created as a child of a grouped session.
  final String? parentLogId;

  /// Optional callback invoked when editing in-memory (e.g. staging preview) instead of writing to database.
  final ValueChanged<Log>? onSaveCustom;

  /// Optional callback invoked when editing in-memory with child logs preserved.
  final void Function(Log updatedLog, List<Log> childLogs)? onSaveCustomWithChildren;

  /// Optional callback invoked when deleting in-memory (e.g. staging preview) instead of writing to database.
  final ValueChanged<Log>? onDeleteCustom;

  /// Optional in-memory child logs (e.g. during staging review).
  final List<Log>? initialChildLogs;

  /// Optional in-memory parent logs (e.g. during staging review).
  final List<Log>? initialParentLogs;

  /// Optional pre-selected date and time when creating a new log from calendar inspection.
  final DateTime? initialDateTime;

  /// When non-null, renders this sheet in full-screen timer mode for the given
  /// 1-based Duration numeric slot, pinning [DurationTimerCard] at the top.
  final int? fullScreenTimerFieldIndex;

  /// Optional draft overrides when transitioning from Quick Log sheet to full-screen timer.
  final Map<int, String>? initialDraftExpressions;
  final String? initialDraftName;
  final String? initialDraftNotes;
  final List<String>? initialDraftTags;
  final List<Log>? initialDraftChildLogs;
  final DateTime? initialDraftTime;

  /// Creates a [QuickLogBottomSheet] for the specified [template] and optional [existingLog] or [existingRepetitiveLog].
  const QuickLogBottomSheet({
    super.key,
    required this.template,
    this.existingLog,
    this.existingRepetitiveLog,
    this.existingScheduledLog,
    this.copiedFromLog,
    this.parentLogId,
    this.onSaveCustom,
    this.onSaveCustomWithChildren,
    this.onDeleteCustom,
    this.initialChildLogs,
    this.initialParentLogs,
    this.initialDateTime,
    this.fullScreenTimerFieldIndex,
    this.initialDraftExpressions,
    this.initialDraftName,
    this.initialDraftNotes,
    this.initialDraftTags,
    this.initialDraftChildLogs,
    this.initialDraftTime,
  });

  /// Displays the [QuickLogBottomSheet] for the given [template] and optional [existingLog] or [existingRepetitiveLog].
  static Future<void> show(
    BuildContext context, {
    required Template template,
    Log? existingLog,
    RepetitiveLog? existingRepetitiveLog,
    ScheduledLog? existingScheduledLog,
    Log? copiedFromLog,
    String? parentLogId,
    ValueChanged<Log>? onSaveCustom,
    void Function(Log updatedLog, List<Log> childLogs)? onSaveCustomWithChildren,
    ValueChanged<Log>? onDeleteCustom,
    List<Log>? initialChildLogs,
    List<Log>? initialParentLogs,
    DateTime? initialDateTime,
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
    RepetitiveLogsBloc? repBloc;
    try {
      repBloc = context.read<RepetitiveLogsBloc>();
    } catch (_) {}

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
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
          if (repBloc != null) BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
        ],
        child: QuickLogBottomSheet(
          template: template,
          existingLog: existingLog,
          existingRepetitiveLog: existingRepetitiveLog,
          existingScheduledLog: existingScheduledLog,
          copiedFromLog: copiedFromLog,
          parentLogId: parentLogId,
          onSaveCustom: onSaveCustom,
          onSaveCustomWithChildren: onSaveCustomWithChildren,
          onDeleteCustom: onDeleteCustom,
          initialChildLogs: initialChildLogs,
          initialParentLogs: initialParentLogs,
          initialDateTime: initialDateTime,
        ),
      ),
    );
  }

  @override
  State<QuickLogBottomSheet> createState() => _QuickLogBottomSheetState();
}

/// Metadata describing an active numeric field tab in the quick logger.
class _NumericFieldInfo {
  /// The 1-based numeric field slot index (1..10).
  final int index;

  /// The human-readable label for this numeric slot.
  final String label;

  /// The unit suffix paired with this numeric slot (e.g., 'kg', 'reps').
  final String unit;

  /// Whether this numeric field can be edited by the user directly.
  final bool isEditable;

  /// Whether this numeric field represents a duration (hr:min stored in minutes).
  final bool isDuration;

  /// Creates a configuration description for a numeric tab.
  const _NumericFieldInfo({
    required this.index,
    required this.label,
    required this.unit,
    this.isEditable = true,
    this.isDuration = false,
  });
}

class _QuickLogBottomSheetState extends State<QuickLogBottomSheet> {
  final _logNameController = TextEditingController();
  final _notesController = TextEditingController();
  late final FocusNode _logNameFocusNode;
  late final ScrollController _scrollController;
  final ScrollController _fieldTabsScrollController = ScrollController();
  final Map<int, GlobalKey> _fieldTabKeys = {};
  bool _showNotes = false;
  bool _showNumpad = false;

  bool _isTagSearchOpen = false;
  final _tagSearchController = TextEditingController();
  final _tagSearchFocusNode = FocusNode();

  bool _isSystemTag(Tag tag) {
    final nameLower = tag.name.trim().toLowerCase();
    return nameLower == 'imported' ||
        nameLower == 'repetitive' ||
        nameLower == 'no tag' ||
        nameLower == 'notag' ||
        tag.icon == 'file_download_outlined' ||
        tag.icon == 'repeat_rounded' ||
        tag.icon == '⤓' ||
        tag.icon == '🔁';
  }

  bool _isSystemTagName(String name) {
    final n = name.trim().toLowerCase();
    return n == 'imported' ||
        n == 'repetitive' ||
        n == 'no tag' ||
        n == 'notag' ||
        n == '⤓' ||
        n == '🔁' ||
        n == 'file_download_outlined' ||
        n == 'repeat_rounded' ||
        n == 'repeat';
  }

  /// Selected tag names for this log entry (up to 10).
  List<String> _selectedTags = [];

  late DateTime _selectedTime;
  late final List<_NumericFieldInfo> _fields;
  late int _activeFieldIndex;
  final Map<int, String> _durationHrExprs = {};
  final Map<int, String> _durationMinExprs = {};
  bool _editingDurationMinutes = false;
  final DurationTimerController _timerController = DurationTimerController();

  bool get _isFullScreenTimer => widget.fullScreenTimerFieldIndex != null;

  bool _isCopiedCreation = false;

  /// Whether this bottom sheet is editing an existing log rather than creating a new one.
  bool get isEditing => widget.existingLog != null && !_isCopiedCreation;

  /// Whether this bottom sheet is editing an existing repetitive log schedule.
  bool get isEditingRepetitive => widget.existingRepetitiveLog != null && !_isCopiedCreation;

  /// Whether this bottom sheet is editing an existing scheduled log.
  bool get isEditingScheduled => widget.existingScheduledLog != null && !_isCopiedCreation;

  /// Stores the active keypad entry or calculation string for each numeric index (1..10).
  final Map<int, String> _expressions = {for (int i = 1; i <= 10; i++) i: ''};

  /// Map of numeric index (1..10) to formula expression string defined in the template.
  late final Map<int, String> _formulas;

  /// Tracks numeric indices where the user manually typed over the auto-calculated formula value.
  final Set<int> _manuallyOverridden = {};

  List<Log> _childLogs = [];
  final List<Log> _stagedChildLogs = [];
  List<Log> _parentLogs = [];
  ScheduledLog? _parentScheduledLog;
  List<ScheduledLog> _childScheduledLogs = [];
  RepetitiveLog? _parentRepetitiveLog;
  List<ScheduledLog> _repScheduledLogs = [];
  int _repInstallmentsVisibleCount = 5;
  final Set<String> _pendingChildLogIds = {};
  bool _showChildLogs = false;

  // Repetitive Log State
  bool _isRepetitive = false;
  RepetitionFrequency _frequency = RepetitionFrequency.monthly;
  int? _dayOfWeek;
  Set<int> _selectedDaysOfWeek = <int>{};
  int? _dayOfMonth;
  int? _monthOfYear;
  TimeOfDay? _scheduledTime;
  final TextEditingController _countController = TextEditingController();
  DateTime? _tillDate;
  bool _showRepetitionValidation = false;

  // Initial state snapshots to detect unsaved modifications
  late final String _initialLogName;
  late final String _initialNotes;
  late final List<String> _initialTags;
  late final Map<int, String> _initialExpressions;
  late final bool _initialIsRepetitive;
  late final RepetitionFrequency _initialFrequency;
  late final int? _initialDayOfMonth;
  late final int? _initialMonthOfYear;
  late final int? _initialDayOfWeek;
  late final String _initialCount;
  late final DateTime? _initialTillDate;
  late final DateTime _initialSelectedTime;
  bool _canPopNow = false;

  List<Log> _previousLogs = [];
  String? _selectedSuggestionTitle;
  bool _hideTitleSuggestions = false;

  Future<void> _loadPreviousLogsForSuggestions() async {
    final hasHistoricalFormula = _formulas.values.any(FormulaEvaluator.hasHistoricalFunctions);
    final hasHistoricalAutomation = FormulaEvaluator.parseAutomationsFromConfig(
      widget.template.fieldsConfigJson,
    ).any((a) => a.isEnabled && a.numericFormulas.values.any(FormulaEvaluator.hasHistoricalFunctions));
    final hasHistorical = hasHistoricalFormula || hasHistoricalAutomation;
    if (!hasHistorical && (isEditing || isEditingRepetitive || isEditingScheduled)) return;
    try {
      final logsBloc = context.read<LogsBloc>();
      try {
        final db = logsBloc.database;
        final dbLogs = await (db.select(db.logs)
              ..where((l) => l.templateId.equals(widget.template.id)))
            .get();
        if (mounted && dbLogs.isNotEmpty) {
          dbLogs.sort((a, b) => b.logTime.compareTo(a.logTime));
          setState(() {
            _previousLogs = dbLogs;
            _recomputeFormulas();
          });
          return;
        }
      } catch (_) {}

      final stateLogs = logsBloc.state.logs
          .where((l) => l.templateId == widget.template.id)
          .toList()
        ..sort((a, b) => b.logTime.compareTo(a.logTime));
      if (mounted && stateLogs.isNotEmpty) {
        setState(() {
          _previousLogs = stateLogs;
          _recomputeFormulas();
        });
      }
    } catch (_) {}
  }

  void _applyTitleSuggestion(Log log) {
    final name = log.name?.trim() ?? '';
    final tags = [
      log.tag1,
      log.tag2,
      log.tag3,
      log.tag4,
      log.tag5,
      log.tag6,
      log.tag7,
      log.tag8,
      log.tag9,
      log.tag10,
    ]
        .where((t) => t != null && t.trim().isNotEmpty && !_isSystemTagName(t))
        .cast<String>()
        .map((t) => t.trim())
        .toSet()
        .toList();

    setState(() {
      _logNameController.text = name;
      _logNameController.selection = TextSelection.fromPosition(
        TextPosition(offset: name.length),
      );
      _selectedTags = tags;
      _selectedSuggestionTitle = name;
      _hideTitleSuggestions = true;
    });
  }

  Future<void> _applyCopySuggestion(Log suggestionLog) async {
    _applyTitleSuggestion(suggestionLog);
    setState(() {
      _selectedTime = DateTime.now();
      if (suggestionLog.string1 != null && suggestionLog.string1!.trim().isNotEmpty) {
        _showNotes = true;
        _notesController.text = suggestionLog.string1!.trim();
      }
      final rawTags = [
        suggestionLog.tag1,
        suggestionLog.tag2,
        suggestionLog.tag3,
        suggestionLog.tag4,
        suggestionLog.tag5,
        suggestionLog.tag6,
        suggestionLog.tag7,
        suggestionLog.tag8,
        suggestionLog.tag9,
        suggestionLog.tag10,
      ].where((t) => t != null && t.trim().isNotEmpty && !_isSystemTagName(t)).cast<String>().toList();
      _selectedTags = List.from(rawTags);
      if (suggestionLog.numeric1 != null) _expressions[1] = _formatNumber(suggestionLog.numeric1!);
      if (suggestionLog.numeric2 != null) _expressions[2] = _formatNumber(suggestionLog.numeric2!);
      if (suggestionLog.numeric3 != null) _expressions[3] = _formatNumber(suggestionLog.numeric3!);
      if (suggestionLog.numeric4 != null) _expressions[4] = _formatNumber(suggestionLog.numeric4!);
      if (suggestionLog.numeric5 != null) _expressions[5] = _formatNumber(suggestionLog.numeric5!);
      if (suggestionLog.numeric6 != null) _expressions[6] = _formatNumber(suggestionLog.numeric6!);
      if (suggestionLog.numeric7 != null) _expressions[7] = _formatNumber(suggestionLog.numeric7!);
      if (suggestionLog.numeric8 != null) _expressions[8] = _formatNumber(suggestionLog.numeric8!);
      if (suggestionLog.numeric9 != null) _expressions[9] = _formatNumber(suggestionLog.numeric9!);
      if (suggestionLog.numeric10 != null) _expressions[10] = _formatNumber(suggestionLog.numeric10!);
      _hideTitleSuggestions = true;
    });

    final isChildCreation = widget.parentLogId != null ||
        (widget.onSaveCustom != null &&
            widget.existingLog == null &&
            (widget.initialChildLogs == null || widget.initialChildLogs!.isEmpty)) ||
        widget.existingLog?.parentLogId != null ||
        widget.existingScheduledLog?.parentLogId != null ||
        _parentLogs.isNotEmpty;

    if (!isChildCreation) {
      try {
        final db = context.read<LogsBloc>().database;
        final children = await db.getChildLogsForParent(suggestionLog.id);
        if (children.isNotEmpty && mounted) {
          final cloned = _cloneChildLogs(children, _selectedTime);
          setState(() {
            _stagedChildLogs.clear();
            _stagedChildLogs.addAll(cloned);
            _childLogs = List.from(cloned);
            _showChildLogs = true;
          });
          _recalculateAggregations();
        }
      } catch (_) {}
    }

    if (mounted) {
      AppNotification.show(context, 'Copied log details');
    }
  }

  List<Log> _getTitleSuggestions(List<Log> sourceLogs, String query) {
    if (isEditing || isEditingRepetitive || isEditingScheduled) return const [];
    if (!_logNameFocusNode.hasFocus) return const [];
    if (_hideTitleSuggestions || _showNumpad) return const [];
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return const [];
    if (_selectedSuggestionTitle != null && cleanQuery == _selectedSuggestionTitle) {
      return const [];
    }

    final q = cleanQuery.toLowerCase();

    final sortedLogs = List<Log>.from(sourceLogs)
      ..sort((a, b) => b.logTime.compareTo(a.logTime));

    final startsWithLogs = <Log>[];
    final containsLogs = <Log>[];

    for (final log in sortedLogs) {
      final name = log.name?.trim();
      if (name == null || name.isEmpty) continue;
      final lower = name.toLowerCase();
      if (lower.startsWith(q)) {
        startsWithLogs.add(log);
      } else if (lower.contains(q)) {
        containsLogs.add(log);
      }
    }

    final orderedCandidates = [...startsWithLogs, ...containsLogs];

    final Map<String, Log> uniqueTitleLogs = {};
    for (final log in orderedCandidates) {
      final cleanName = log.name!.trim();
      final key = cleanName.toLowerCase();
      if (!uniqueTitleLogs.containsKey(key)) {
        uniqueTitleLogs[key] = log;
        if (uniqueTitleLogs.length == 5) {
          break;
        }
      }
    }

    return uniqueTitleLogs.values.toList();
  }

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
    _countController.dispose();
    _tagSearchController.dispose();
    _tagSearchFocusNode.dispose();
    _logNameFocusNode.dispose();
    _scrollController.dispose();
    _fieldTabsScrollController.dispose();
    super.dispose();
  }

  void _onCountChanged(String val) {
    final count = int.tryParse(val.trim());
    if (count != null && count > 0) {
      final completed = isEditingRepetitive ? widget.existingRepetitiveLog!.completedCount : 0;
      final remainingCount = (count - completed).clamp(1, count);
      setState(() {
        _tillDate = RepetitionCalculator.calculateEndDate(
          startDate: _selectedTime,
          frequency: _frequency,
          count: remainingCount,
          dayOfWeek: _dayOfWeek,
          dayOfMonth: _dayOfMonth,
          monthOfYear: _monthOfYear,
          time: _scheduledTime,
        );
      });
    }
  }

  Future<void> _pickTillDate() async {
    final initial = _tillDate ?? _selectedTime.add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(_selectedTime) ? _selectedTime : initial,
      firstDate: _selectedTime,
      lastDate: DateTime(_selectedTime.year + 25),
    );
    if (picked != null) {
      setState(() {
        _tillDate = picked;
        _showRepetitionValidation = false;
        final remainingCount = RepetitionCalculator.calculateCount(
          startDate: _selectedTime,
          frequency: _frequency,
          endDate: picked,
          dayOfWeek: _dayOfWeek,
          dayOfMonth: _dayOfMonth,
          monthOfYear: _monthOfYear,
          time: _scheduledTime,
        );
        final completed = isEditingRepetitive ? widget.existingRepetitiveLog!.completedCount : 0;
        _countController.text = (completed + remainingCount).toString();
      });
    }
  }

  void _updateRepetitiveSelectedTime() {
    _selectedTime = RepetitionCalculator.computeFirstDueDate(
      now: DateTime.now(),
      frequency: _frequency,
      dayOfWeek: _dayOfWeek,
      dayOfMonth: _dayOfMonth,
      monthOfYear: _monthOfYear,
      daysOfWeek: _frequency == RepetitionFrequency.selectedDays ? _selectedDaysOfWeek.toList() : null,
      scheduledTime: _scheduledTime,
    );
    _recalculateLinkedDuration();
  }

  void _onFrequencyChanged(RepetitionFrequency newFreq) {
    if (_showNumpad) {
      _showNumpad = false;
    }
    setState(() {
      _frequency = newFreq;
      final now = DateTime.now();
      if (_frequency == RepetitionFrequency.monthly) {
        _dayOfMonth = (_dayOfMonth != null && _dayOfMonth! >= 1 && _dayOfMonth! <= 28)
            ? _dayOfMonth
            : (now.day <= 28 ? now.day : 28);
      } else if (_frequency == RepetitionFrequency.yearly) {
        _monthOfYear ??= now.month;
        _dayOfMonth ??= (now.day <= 28 ? now.day : 28);
      } else if (_frequency == RepetitionFrequency.weekly) {
        _dayOfWeek ??= now.weekday;
      } else if (_frequency == RepetitionFrequency.selectedDays) {
        if (_selectedDaysOfWeek.isEmpty) {
          _selectedDaysOfWeek.add(now.weekday);
        }
      }
      _updateRepetitiveSelectedTime();
    });
  }

  void _recalculateLinkedDuration() {
    final count = int.tryParse(_countController.text.trim());
    final completed = isEditingRepetitive ? widget.existingRepetitiveLog!.completedCount : 0;
    if (count != null && count > 0) {
      final remainingCount = (count - completed).clamp(1, count);
      _tillDate = RepetitionCalculator.calculateEndDate(
        startDate: _selectedTime,
        frequency: _frequency,
        count: remainingCount,
        dayOfWeek: _dayOfWeek,
        dayOfMonth: _dayOfMonth,
        monthOfYear: _monthOfYear,
        daysOfWeek: _frequency == RepetitionFrequency.selectedDays ? _selectedDaysOfWeek.toList() : null,
        time: _scheduledTime,
      );
    } else if (_tillDate != null) {
      final newCount = RepetitionCalculator.calculateCount(
        startDate: _selectedTime,
        frequency: _frequency,
        endDate: _tillDate!,
        dayOfWeek: _dayOfWeek,
        dayOfMonth: _dayOfMonth,
        monthOfYear: _monthOfYear,
        daysOfWeek: _frequency == RepetitionFrequency.selectedDays ? _selectedDaysOfWeek.toList() : null,
        time: _scheduledTime,
      );
      _countController.text = (completed + newCount).toString();
    }
  }

  String _getOrdinalSuffix(int day) {
    if (day >= 11 && day <= 13) return 'th';
    switch (day % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }

  String _getMonthShortName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[(month - 1).clamp(0, 11)];
  }

  Widget _buildRepetitiveScheduleSelector(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    IconData scheduleIcon;
    String scheduleLabel;
    VoidCallback onTap;

    if (_frequency == RepetitionFrequency.daily || _frequency == RepetitionFrequency.alternateDays) {
      scheduleIcon = _frequency == RepetitionFrequency.daily ? Icons.access_time_rounded : Icons.sync_alt_rounded;
      final timeStr = _scheduledTime?.format(context) ?? TimeOfDay.fromDateTime(_selectedTime).format(context);
      scheduleLabel = _frequency == RepetitionFrequency.daily ? timeStr : 'Alt day ($timeStr)';
      onTap = () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: _scheduledTime ?? TimeOfDay.fromDateTime(_selectedTime),
        );
        if (picked != null) {
          setState(() {
            _scheduledTime = picked;
            _updateRepetitiveSelectedTime();
          });
        }
      };
    } else if (_frequency == RepetitionFrequency.weekly) {
      scheduleIcon = Icons.calendar_view_week_rounded;
      final dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      final dayIdx = (_dayOfWeek ?? _selectedTime.weekday).clamp(1, 7);
      scheduleLabel = dayNames[dayIdx - 1];
      onTap = () => _showRepetitiveDayOfWeekPicker(context, theme, colorScheme);
    } else if (_frequency == RepetitionFrequency.selectedDays) {
      scheduleIcon = Icons.view_week_rounded;
      scheduleLabel = _selectedDaysOfWeek.isNotEmpty
          ? RepetitionCalculator.formatDaysOfWeekLabels(_selectedDaysOfWeek.toList()..sort())
          : 'Select Days';
      onTap = () => _showRepetitiveSelectedDaysPicker(context, theme, colorScheme);
    } else if (_frequency == RepetitionFrequency.monthly) {
      scheduleIcon = Icons.date_range_rounded;
      final currDay = (_dayOfMonth != null && _dayOfMonth! >= 1 && _dayOfMonth! <= 28)
          ? _dayOfMonth!
          : (_selectedTime.day <= 28 ? _selectedTime.day : 28);
      scheduleLabel = '$currDay${_getOrdinalSuffix(currDay)}';
      onTap = () => _showRepetitiveDayOfMonthCalendarPicker(context, theme, colorScheme);
    } else {
      // yearly
      scheduleIcon = Icons.event_rounded;
      final m = _monthOfYear ?? _selectedTime.month;
      final maxDays = RepetitionCalculator.daysInMonth(_selectedTime.year, m);
      final d = (_dayOfMonth != null && _dayOfMonth! >= 1 && _dayOfMonth! <= maxDays)
          ? _dayOfMonth!
          : (_selectedTime.day <= maxDays ? _selectedTime.day : maxDays);
      scheduleLabel = '${_getMonthShortName(m)} $d';
      onTap = () => _showRepetitiveYearlyPicker(context, theme, colorScheme);
    }

    return InkWell(
      key: const Key('repetitive_schedule_selector_button'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colorScheme.outlineVariant),
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        ),
        child: Row(
          children: [
            Icon(scheduleIcon, size: 18, color: colorScheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                scheduleLabel,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 18, color: colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  void _showRepetitiveDayOfWeekPicker(BuildContext context, ThemeData theme, ColorScheme colorScheme) {
    final dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final currentDay = (_dayOfWeek ?? _selectedTime.weekday).clamp(1, 7);

    showModalBottomSheet(
      context: context,
      enableDrag: false,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    'Repeat Every',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                const Divider(height: 1),
                for (int i = 1; i <= 7; i++) ...[
                  ListTile(
                    key: Key('repetitive_dow_$i'),
                    leading: Icon(
                      currentDay == i ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                      color: currentDay == i ? colorScheme.primary : colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    title: Text(
                      dayNames[i - 1],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: currentDay == i ? FontWeight.bold : FontWeight.normal,
                        color: currentDay == i ? colorScheme.primary : colorScheme.onSurface,
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        _dayOfWeek = i;
                        _updateRepetitiveSelectedTime();
                      });
                      Navigator.of(bottomCtx).pop();
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showRepetitiveSelectedDaysPicker(BuildContext context, ThemeData theme, ColorScheme colorScheme) {
    const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final tempSelected = Set<int>.from(
      _selectedDaysOfWeek.isNotEmpty ? _selectedDaysOfWeek : [_selectedTime.weekday],
    );

    showModalBottomSheet(
      context: context,
      enableDrag: false,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Repeat on Days of Week',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          TextButton(
                            onPressed: () {
                              if (tempSelected.isNotEmpty) {
                                setState(() {
                                  _selectedDaysOfWeek = Set<int>.from(tempSelected);
                                  _updateRepetitiveSelectedTime();
                                });
                              }
                              Navigator.of(bottomCtx).pop();
                            },
                            child: const Text('Done'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    for (int i = 1; i <= 7; i++) ...[
                      CheckboxListTile(
                        dense: true,
                        key: Key('repetitive_selected_dow_$i'),
                        value: tempSelected.contains(i),
                        title: Text(
                          dayNames[i - 1],
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: tempSelected.contains(i) ? FontWeight.bold : FontWeight.normal,
                            color: tempSelected.contains(i) ? colorScheme.primary : colorScheme.onSurface,
                          ),
                        ),
                        onChanged: (bool? val) {
                          setModalState(() {
                            if (val == true) {
                              tempSelected.add(i);
                            } else {
                              if (tempSelected.length > 1) {
                                tempSelected.remove(i);
                              }
                            }
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showRepetitiveDayOfMonthCalendarPicker(BuildContext context, ThemeData theme, ColorScheme colorScheme) {
    final currentDay = (_dayOfMonth != null && _dayOfMonth! >= 1 && _dayOfMonth! <= 28)
        ? _dayOfMonth!
        : (_selectedTime.day <= 28 ? _selectedTime.day : 28);

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: Text(
            'Repeat on Day of Month',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 320,
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemCount: 28,
              itemBuilder: (context, index) {
                final d = index + 1;
                final isSelected = d == currentDay;
                return InkWell(
                  key: Key('repetitive_dom_$d'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() {
                      _dayOfMonth = d;
                      _updateRepetitiveSelectedTime();
                    });
                    Navigator.of(dialogCtx).pop();
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '$d',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  void _showRepetitiveYearlyPicker(BuildContext context, ThemeData theme, ColorScheme colorScheme) {
    int selectedM = _monthOfYear ?? _selectedTime.month;
    int selectedD = (_dayOfMonth != null &&
            _dayOfMonth! >= 1 &&
            _dayOfMonth! <= RepetitionCalculator.daysInMonth(_selectedTime.year, selectedM))
        ? _dayOfMonth!
        : (_selectedTime.day <= RepetitionCalculator.daysInMonth(_selectedTime.year, selectedM)
            ? _selectedTime.day
            : 1);

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final maxDays = RepetitionCalculator.daysInMonth(_selectedTime.year, selectedM);
            if (selectedD > maxDays) selectedD = maxDays;

            return AlertDialog(
              title: Text(
                'Repeat Every Year On',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: selectedM,
                      decoration: InputDecoration(
                        labelText: 'Month',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('January')),
                        DropdownMenuItem(value: 2, child: Text('February')),
                        DropdownMenuItem(value: 3, child: Text('March')),
                        DropdownMenuItem(value: 4, child: Text('April')),
                        DropdownMenuItem(value: 5, child: Text('May')),
                        DropdownMenuItem(value: 6, child: Text('June')),
                        DropdownMenuItem(value: 7, child: Text('July')),
                        DropdownMenuItem(value: 8, child: Text('August')),
                        DropdownMenuItem(value: 9, child: Text('September')),
                        DropdownMenuItem(value: 10, child: Text('October')),
                        DropdownMenuItem(value: 11, child: Text('November')),
                        DropdownMenuItem(value: 12, child: Text('December')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedM = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        crossAxisSpacing: 4,
                        mainAxisSpacing: 4,
                      ),
                      itemCount: maxDays,
                      itemBuilder: (context, index) {
                        final d = index + 1;
                        final isSelected = d == selectedD;
                        return InkWell(
                          key: Key('repetitive_yr_day_$d'),
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            setDialogState(() {
                              selectedD = d;
                            });
                          },
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.outlineVariant.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              '$d',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _monthOfYear = selectedM;
                      _dayOfMonth = selectedD;
                      _updateRepetitiveSelectedTime();
                    });
                    Navigator.of(dialogCtx).pop();
                  },
                  child: const Text('Select'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  bool _hasUserModifiedInput() {
    if (_stagedChildLogs.isNotEmpty) return true;
    if (_logNameController.text.trim() != _initialLogName) return true;
    if (_notesController.text.trim() != _initialNotes) return true;
    if (_selectedTags.length != _initialTags.length ||
        !_selectedTags.every((t) => _initialTags.contains(t))) {
      return true;
    }
    if (_fields.isNotEmpty) {
      for (final f in _fields) {
        if ((_expressions[f.index] ?? '') != (_initialExpressions[f.index] ?? '')) return true;
      }
    }
    if (_isRepetitive != _initialIsRepetitive) return true;
    if (_pendingChildLogIds.isNotEmpty) return true;
    if (_countController.text.trim().isNotEmpty && !isEditingRepetitive) return true;
    if (isEditingRepetitive) {
      if (_frequency != _initialFrequency) return true;
      if (_dayOfMonth != _initialDayOfMonth) return true;
      if (_monthOfYear != _initialMonthOfYear) return true;
      if (_dayOfWeek != _initialDayOfWeek) return true;
      if (_countController.text.trim() != _initialCount) return true;
      if (_tillDate != _initialTillDate) return true;
      if (_selectedTime != _initialSelectedTime) return true;
    }
    if (isEditingScheduled) {
      if (_selectedTime != _initialSelectedTime) return true;
    }
    return false;
  }

  bool _isHandlingBackPress = false;
  bool _isPopped = false;
  bool _savedInFullScreen = false;

  void _safePop([dynamic result]) {
    if (_isPopped || !mounted) return;
    _isPopped = true;
    _canPopNow = true;
    final effectiveResult =
        (result == null && _isFullScreenTimer && _savedInFullScreen)
            ? {'saved': true}
            : result;
    Navigator.of(context).pop(effectiveResult);
  }

  bool get _shouldStampTimeFromTimer =>
      _isFullScreenTimer &&
      _timerController.hasStartedOrResumed &&
      widget.onSaveCustom == null &&
      widget.onSaveCustomWithChildren == null;

  Map<String, dynamic> _buildDraftResult() {
    if (_isFullScreenTimer) {
      _timerController.pause();
      final timerIdx = widget.fullScreenTimerFieldIndex!;
      final floored = _timerController.elapsedSeconds ~/ 60;
      if (floored > 0 || _timerController.hasInteracted) {
        _expressions[timerIdx] = '$floored';
      }
      if (_shouldStampTimeFromTimer) {
        _selectedTime = DateTime.now();
      }
    }
    return {
      'saved': false,
      'expressions': Map<int, String>.from(_expressions),
      'name': _logNameController.text,
      'notes': _notesController.text,
      'tags': List<String>.from(_selectedTags),
      'childLogs': List<Log>.from(_childLogs),
      'time': _selectedTime,
    };
  }

  Future<void> _handleBackPress() async {
    if (_isHandlingBackPress || _isPopped || !mounted) return;
    _isHandlingBackPress = true;
    try {
      if (_isFullScreenTimer) {
        final hasTimerActivity = _timerController.isRunning ||
            _timerController.hasInteracted ||
            _hasUserModifiedInput();
        if (!hasTimerActivity) {
          _safePop();
          return;
        }

        final action = await showDialog<String>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            title: const Text('Leave timer?'),
            content: const Text(
              'Apply the current timer value back to your log draft, or discard timer changes?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop('stay'),
                child: const Text('Stay'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(dialogCtx).colorScheme.error,
                ),
                onPressed: () => Navigator.of(dialogCtx).pop('discard'),
                child: const Text('Discard'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogCtx).pop('apply'),
                child: const Text('Apply & Return'),
              ),
            ],
          ),
        );

        if (!mounted || _isPopped) return;
        if (action == 'apply') {
          AppHaptics.confirm();
          _safePop(_buildDraftResult());
        } else if (action == 'discard') {
          AppHaptics.heavy();
          _safePop();
        }
        return;
      }

      if (!_hasUserModifiedInput()) {
        _safePop();
        return;
      }

      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Discard log?'),
          content: const Text('You have unsaved changes. Discard entry?'),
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

      if (discard == true && mounted && !_isPopped) {
        _safePop();
      }
    } finally {
      _isHandlingBackPress = false;
    }
  }

  String _formatDateOnly(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  void initState() {
    super.initState();
    _logNameFocusNode = FocusNode();
    _logNameFocusNode.addListener(() {
      if (mounted) setState(() {});
    });
    _scrollController = ScrollController();
    _showNumpad = false;

    if (widget.initialChildLogs != null) {
      _childLogs = List.from(widget.initialChildLogs!);
    }
    if (widget.initialParentLogs != null) {
      _parentLogs = List.from(widget.initialParentLogs!);
    }

    // Ensure tags are loaded from DB into TagsBloc for category tag selection
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          context.read<TagsBloc>().add(const LoadTagsRequested());
        } catch (_) {}
        _loadRelations();
        _scrollToActiveField();
        if (!isEditing && !isEditingRepetitive && !isEditingScheduled) {
          _loadPreviousLogsForSuggestions();
        }
      }
    });

    final existing = widget.existingLog;
    final existingRep = widget.existingRepetitiveLog;
    final existingSched = widget.existingScheduledLog;
    final copied = widget.copiedFromLog;

    if (copied != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        try {
          final db = context.read<LogsBloc>().database;
          final children = await db.getChildLogsForParent(copied.id);
          if (children.isNotEmpty && mounted) {
            final cloned = _cloneChildLogs(children, _selectedTime);
            setState(() {
              _stagedChildLogs.clear();
              _stagedChildLogs.addAll(cloned);
              _childLogs = List.from(cloned);
              _showChildLogs = true;
            });
            _recalculateAggregations();
          }
        } catch (_) {}
      });
    }

    if (existing != null) {
      _selectedTime = existing.logTime;
      _logNameController.text = existing.name ?? '';
      if (existing.string1 != null && existing.string1!.trim().isNotEmpty) {
        _showNotes = true;
        _notesController.text = existing.string1!.trim();
      }
      final rawTags = [
        existing.tag1,
        existing.tag2,
        existing.tag3,
        existing.tag4,
        existing.tag5,
        existing.tag6,
        existing.tag7,
        existing.tag8,
        existing.tag9,
        existing.tag10,
      ]
          .where((t) => t != null && t.trim().isNotEmpty && !_isSystemTagName(t))
          .cast<String>()
          .toList();
      _selectedTags = List.from(rawTags);
      if (existing.numeric1 != null) _expressions[1] = _formatNumber(existing.numeric1!);
      if (existing.numeric2 != null) _expressions[2] = _formatNumber(existing.numeric2!);
      if (existing.numeric3 != null) _expressions[3] = _formatNumber(existing.numeric3!);
      if (existing.numeric4 != null) _expressions[4] = _formatNumber(existing.numeric4!);
      if (existing.numeric5 != null) _expressions[5] = _formatNumber(existing.numeric5!);
      if (existing.numeric6 != null) _expressions[6] = _formatNumber(existing.numeric6!);
      if (existing.numeric7 != null) _expressions[7] = _formatNumber(existing.numeric7!);
      if (existing.numeric8 != null) _expressions[8] = _formatNumber(existing.numeric8!);
      if (existing.numeric9 != null) _expressions[9] = _formatNumber(existing.numeric9!);
      if (existing.numeric10 != null) _expressions[10] = _formatNumber(existing.numeric10!);
    } else if (existingSched != null) {
      _selectedTime = existingSched.scheduledDate;
      _logNameController.text = existingSched.name ?? '';
      if (existingSched.string1 != null && existingSched.string1!.trim().isNotEmpty) {
        _showNotes = true;
        _notesController.text = existingSched.string1!.trim();
      }
      final rawTags = [
        existingSched.tag1,
        existingSched.tag2,
        existingSched.tag3,
        existingSched.tag4,
        existingSched.tag5,
        existingSched.tag6,
        existingSched.tag7,
        existingSched.tag8,
        existingSched.tag9,
        existingSched.tag10,
      ]
          .where((t) => t != null && t.trim().isNotEmpty && !_isSystemTagName(t))
          .cast<String>()
          .toList();
      _selectedTags = List.from(rawTags);
      if (existingSched.numeric1 != null) _expressions[1] = _formatNumber(existingSched.numeric1!);
      if (existingSched.numeric2 != null) _expressions[2] = _formatNumber(existingSched.numeric2!);
      if (existingSched.numeric3 != null) _expressions[3] = _formatNumber(existingSched.numeric3!);
      if (existingSched.numeric4 != null) _expressions[4] = _formatNumber(existingSched.numeric4!);
      if (existingSched.numeric5 != null) _expressions[5] = _formatNumber(existingSched.numeric5!);
      if (existingSched.numeric6 != null) _expressions[6] = _formatNumber(existingSched.numeric6!);
      if (existingSched.numeric7 != null) _expressions[7] = _formatNumber(existingSched.numeric7!);
      if (existingSched.numeric8 != null) _expressions[8] = _formatNumber(existingSched.numeric8!);
      if (existingSched.numeric9 != null) _expressions[9] = _formatNumber(existingSched.numeric9!);
      if (existingSched.numeric10 != null) _expressions[10] = _formatNumber(existingSched.numeric10!);
    } else if (copied != null) {
      _selectedTime = DateTime.now();
      _logNameController.text = copied.name ?? '';
      if (copied.string1 != null && copied.string1!.trim().isNotEmpty) {
        _showNotes = true;
        _notesController.text = copied.string1!.trim();
      }
      final rawTags = [
        copied.tag1,
        copied.tag2,
        copied.tag3,
        copied.tag4,
        copied.tag5,
        copied.tag6,
        copied.tag7,
        copied.tag8,
        copied.tag9,
        copied.tag10,
      ]
          .where((t) => t != null && t.trim().isNotEmpty && !_isSystemTagName(t))
          .cast<String>()
          .toList();
      _selectedTags = List.from(rawTags);
      if (copied.numeric1 != null) _expressions[1] = _formatNumber(copied.numeric1!);
      if (copied.numeric2 != null) _expressions[2] = _formatNumber(copied.numeric2!);
      if (copied.numeric3 != null) _expressions[3] = _formatNumber(copied.numeric3!);
      if (copied.numeric4 != null) _expressions[4] = _formatNumber(copied.numeric4!);
      if (copied.numeric5 != null) _expressions[5] = _formatNumber(copied.numeric5!);
      if (copied.numeric6 != null) _expressions[6] = _formatNumber(copied.numeric6!);
      if (copied.numeric7 != null) _expressions[7] = _formatNumber(copied.numeric7!);
      if (copied.numeric8 != null) _expressions[8] = _formatNumber(copied.numeric8!);
      if (copied.numeric9 != null) _expressions[9] = _formatNumber(copied.numeric9!);
      if (copied.numeric10 != null) _expressions[10] = _formatNumber(copied.numeric10!);
    } else if (existingRep != null) {
      _isRepetitive = true;
      _selectedTime = existingRep.nextDueDate;
      _frequency = RepetitionFrequency.fromString(existingRep.frequency);
      if (existingRep.string2 != null && existingRep.string2!.trim().isNotEmpty) {
        _selectedDaysOfWeek = RepetitionCalculator.parseDaysOfWeek(existingRep.string2).toSet();
      }
      if (_selectedDaysOfWeek.isEmpty) {
        _selectedDaysOfWeek.add(_selectedTime.weekday);
      }
      _dayOfWeek = existingRep.dayOfWeek ?? _selectedTime.weekday;
      _dayOfMonth = existingRep.dayOfMonth ?? (_selectedTime.day <= 28 ? _selectedTime.day : 28);
      _monthOfYear = existingRep.monthOfYear ?? _selectedTime.month;
      if (existingRep.scheduledTime != null && existingRep.scheduledTime!.isNotEmpty) {
        final parts = existingRep.scheduledTime!.split(':');
        if (parts.length == 2) {
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null) {
            _scheduledTime = TimeOfDay(hour: h, minute: m);
          }
        }
      }
      _scheduledTime ??= TimeOfDay(hour: _selectedTime.hour, minute: _selectedTime.minute);
      _tillDate = existingRep.endDate;
      if (existingRep.totalCount != null) {
        _countController.text = existingRep.totalCount.toString();
      }
      _logNameController.text = existingRep.name ?? '';
      if (existingRep.string1 != null && existingRep.string1!.trim().isNotEmpty) {
        _showNotes = true;
        _notesController.text = existingRep.string1!.trim();
      }
      final rawTags = [
        existingRep.tag1,
        existingRep.tag2,
        existingRep.tag3,
        existingRep.tag4,
        existingRep.tag5,
        existingRep.tag6,
        existingRep.tag7,
        existingRep.tag8,
        existingRep.tag9,
        existingRep.tag10,
      ]
          .where((t) => t != null && t.trim().isNotEmpty && !_isSystemTagName(t))
          .cast<String>()
          .toList();
      _selectedTags = List.from(rawTags);
      if (existingRep.numeric1 != null) _expressions[1] = _formatNumber(existingRep.numeric1!);
      if (existingRep.numeric2 != null) _expressions[2] = _formatNumber(existingRep.numeric2!);
      if (existingRep.numeric3 != null) _expressions[3] = _formatNumber(existingRep.numeric3!);
      if (existingRep.numeric4 != null) _expressions[4] = _formatNumber(existingRep.numeric4!);
      if (existingRep.numeric5 != null) _expressions[5] = _formatNumber(existingRep.numeric5!);
      if (existingRep.numeric6 != null) _expressions[6] = _formatNumber(existingRep.numeric6!);
      if (existingRep.numeric7 != null) _expressions[7] = _formatNumber(existingRep.numeric7!);
      if (existingRep.numeric8 != null) _expressions[8] = _formatNumber(existingRep.numeric8!);
      if (existingRep.numeric9 != null) _expressions[9] = _formatNumber(existingRep.numeric9!);
      if (existingRep.numeric10 != null) _expressions[10] = _formatNumber(existingRep.numeric10!);
    } else {
      _selectedTime = widget.initialDateTime ?? DateTime.now();
      _dayOfMonth = _selectedTime.day <= 28 ? _selectedTime.day : 28;
      _monthOfYear = _selectedTime.month;
      _dayOfWeek = _selectedTime.weekday;
    }

    _initialLogName = _logNameController.text.trim();
    _initialNotes = _notesController.text.trim();
    _initialTags = List.from(_selectedTags);
    _initialExpressions = Map.from(_expressions);
    _initialIsRepetitive = _isRepetitive;
    _initialFrequency = _frequency;
    _initialDayOfMonth = _dayOfMonth;
    _initialMonthOfYear = _monthOfYear;
    _initialDayOfWeek = _dayOfWeek;
    _initialCount = _countController.text.trim();
    _initialTillDate = _tillDate;
    _initialSelectedTime = _selectedTime;

    final t = widget.template;
    _formulas = FormulaEvaluator.parseFormulasFromConfig(t.fieldsConfigJson);
    final editableMap = FormulaEvaluator.parseEditableFromConfig(t.fieldsConfigJson);
    final durationMap = FormulaEvaluator.parseDurationNumericsFromConfig(t.fieldsConfigJson);

    final list = <_NumericFieldInfo>[];
    void addSlot(int i, String? label, String? unit) {
      if (label != null && label.isNotEmpty) {
        list.add(_NumericFieldInfo(
          index: i,
          label: label,
          unit: unit ?? '',
          isEditable: editableMap[i] ?? true,
          isDuration: durationMap[i] ?? false,
        ));
      }
    }

    addSlot(1, t.numeric1Label, t.unit1Label);
    addSlot(2, t.numeric2Label, t.unit2Label);
    addSlot(3, t.numeric3Label, t.unit3Label);
    addSlot(4, t.numeric4Label, t.unit4Label);
    addSlot(5, t.numeric5Label, t.unit5Label);
    addSlot(6, t.numeric6Label, t.unit6Label);
    addSlot(7, t.numeric7Label, t.unit7Label);
    addSlot(8, t.numeric8Label, t.unit8Label);
    addSlot(9, t.numeric9Label, t.unit9Label);
    addSlot(10, t.numeric10Label, t.unit10Label);

    if (widget.initialDraftExpressions != null) {
      _expressions
        ..clear()
        ..addAll(widget.initialDraftExpressions!);
    }
    if (widget.initialDraftName != null) {
      _logNameController.text = widget.initialDraftName!;
    }
    if (widget.initialDraftNotes != null) {
      _notesController.text = widget.initialDraftNotes!;
      if (widget.initialDraftNotes!.trim().isNotEmpty) {
        _showNotes = true;
      }
    }
    if (widget.initialDraftTags != null) {
      _selectedTags = List.from(widget.initialDraftTags!);
    }
    if (widget.initialDraftChildLogs != null) {
      _childLogs = List.from(widget.initialDraftChildLogs!);
      _showChildLogs = _childLogs.isNotEmpty;
    }
    if (widget.initialDraftTime != null) {
      _selectedTime = widget.initialDraftTime!;
    }

    _fields = list;
    if (list.isNotEmpty) {
      final candidateList = _isFullScreenTimer
          ? list.where((f) => f.index != widget.fullScreenTimerFieldIndex).toList()
          : list;
      if (candidateList.isNotEmpty) {
        _activeFieldIndex = candidateList
            .firstWhere((f) => f.isEditable, orElse: () => candidateList.first)
            .index;
      } else {
        _activeFieldIndex = list.first.index;
      }
    } else {
      _activeFieldIndex = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // If the template was a stub (e.g. opened from a screen without full template),
    // enrich it from TemplatesBloc if available.
    if (_fields.isEmpty && widget.template.numeric1Label == null) {
      try {
        final templatesBloc = _findTemplatesBloc(context);
        if (templatesBloc != null) {
          final targetId = widget.existingLog?.templateId ?? widget.template.id;
          final matches = templatesBloc.state.templates.where((t) => t.id == targetId);
          if (matches.isNotEmpty) {
            final t = matches.first;
            final enrichedEditMap = FormulaEvaluator.parseEditableFromConfig(t.fieldsConfigJson);
            final enrichedDurationMap = FormulaEvaluator.parseDurationNumericsFromConfig(t.fieldsConfigJson);
            final list = <_NumericFieldInfo>[];
            void addSlot(int i, String? label, String? unit) {
              if (label != null && label.isNotEmpty) {
                list.add(_NumericFieldInfo(
                  index: i,
                  label: label,
                  unit: unit ?? '',
                  isEditable: enrichedEditMap[i] ?? true,
                  isDuration: enrichedDurationMap[i] ?? false,
                ));
              }
            }
            addSlot(1, t.numeric1Label, t.unit1Label);
            addSlot(2, t.numeric2Label, t.unit2Label);
            addSlot(3, t.numeric3Label, t.unit3Label);
            addSlot(4, t.numeric4Label, t.unit4Label);
            addSlot(5, t.numeric5Label, t.unit5Label);
            addSlot(6, t.numeric6Label, t.unit6Label);
            addSlot(7, t.numeric7Label, t.unit7Label);
            addSlot(8, t.numeric8Label, t.unit8Label);
            addSlot(9, t.numeric9Label, t.unit9Label);
            addSlot(10, t.numeric10Label, t.unit10Label);

            if (list.isNotEmpty) {
              setState(() {
                _fields.clear();
                _fields.addAll(list);
                _formulas.clear();
                _formulas.addAll(FormulaEvaluator.parseFormulasFromConfig(t.fieldsConfigJson));
                if (!_fields.any((f) => f.index == _activeFieldIndex)) {
                  _activeFieldIndex = _fields.firstWhere((f) => f.isEditable, orElse: () => _fields.first).index;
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

  _NumericFieldInfo get _activeField => _fields.isNotEmpty
      ? _fields.firstWhere((f) => f.index == _activeFieldIndex, orElse: () => _fields.first)
      : const _NumericFieldInfo(index: 1, label: '', unit: '', isEditable: false);
  _NumericFieldInfo get _activeFieldInfo => _activeField;

  /// Recomputes all formula fields based on the currently evaluated tab values.
  ///
  /// Skips any fields that the user has manually overridden.
  void _recomputeFormulas() {
    if (_formulas.isEmpty) return;

    final currentValues = <int, double?>{};
    for (int i = 1; i <= 10; i++) {
      currentValues[i] = _evaluate(_expressions[i] ?? '');
    }

    final fieldLabels = <int, String>{};
    for (final f in _fields) {
      fieldLabels[f.index] = f.label;
    }

    final historicalLogs = _previousLogs
        .where((l) => (widget.existingLog == null || l.id != widget.existingLog!.id) && l.logTime.isBefore(_selectedTime))
        .toList();

    _formulas.forEach((idx, formula) {
      if (!_manuallyOverridden.contains(idx)) {
        final computed = FormulaEvaluator.evaluate(
          formula: formula,
          numericValues: currentValues,
          fieldLabels: fieldLabels,
          previousLogs: historicalLogs,
        );
        if (computed != null) {
          currentValues[idx] = computed;
          _expressions[idx] = _formatNumber(computed);
        } else {
          currentValues[idx] = null;
          _expressions[idx] = '';
        }
      }
    });
  }

  // --- Calculator Logic ---

  /// Opens the custom numpad and smoothly scrolls the bottom sheet down to ensure the
  /// entire keypad and confirm action button are fully visible on screen.
  void _openNumpad() {
    if (_fields.isEmpty || !_activeFieldInfo.isEditable) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _showNumpad = true;
      _hideTitleSuggestions = true;
    });
    _scrollToBottom();
  }

  void _scrollToActiveField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = _fieldTabKeys[_activeFieldIndex];
      final currentCtx = key?.currentContext;
      if (currentCtx != null && currentCtx.mounted) {
        Scrollable.ensureVisible(
          currentCtx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _scrollToBottom() {
    if (_isRepetitive || isEditingRepetitive) {
      return;
    }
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
      if (mounted && _scrollController.hasClients && _showNumpad && !_isRepetitive && !isEditingRepetitive) {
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
  void _ensureDurationParts(int fieldIndex) {
    if (_durationHrExprs.containsKey(fieldIndex) ||
        _durationMinExprs.containsKey(fieldIndex)) {
      return;
    }
    final expr = _expressions[fieldIndex] ?? '';
    final eval = _evaluate(expr);
    if (eval != null) {
      final split = DurationUtils.splitMinutes(eval);
      _durationHrExprs[fieldIndex] = split.hours > 0 ? '${split.hours}' : '';
      _durationMinExprs[fieldIndex] =
          split.minutes > 0 ? '${split.minutes}' : (split.hours == 0 ? '0' : '');
    }
  }

  Future<void> _openFullScreenTimer() async {
    if (!_activeFieldInfo.isDuration || !_activeFieldInfo.isEditable) return;
    AppHaptics.tap();
    FocusScope.of(context).unfocus();
    if (_showNumpad) {
      setState(() => _showNumpad = false);
    }

    final logsBloc = context.read<LogsBloc>();
    TagsBloc? tagsBloc;
    try {
      tagsBloc = context.read<TagsBloc>();
    } catch (_) {}
    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.read<TemplatesBloc>();
    } catch (_) {}
    RepetitiveLogsBloc? repBloc;
    try {
      repBloc = context.read<RepetitiveLogsBloc>();
    } catch (_) {}

    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: logsBloc),
            if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            if (templatesBloc != null)
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
            if (repBloc != null)
              BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
          ],
          child: QuickLogBottomSheet(
            template: widget.template,
            existingLog: widget.existingLog,
            existingRepetitiveLog: widget.existingRepetitiveLog,
            existingScheduledLog: widget.existingScheduledLog,
            copiedFromLog: widget.copiedFromLog,
            parentLogId: widget.parentLogId,
            onSaveCustom: widget.onSaveCustom,
            onSaveCustomWithChildren: widget.onSaveCustomWithChildren,
            onDeleteCustom: widget.onDeleteCustom,
            initialChildLogs: widget.initialChildLogs,
            initialParentLogs: widget.initialParentLogs,
            initialDateTime: widget.initialDateTime,
            fullScreenTimerFieldIndex: _activeFieldIndex,
            initialDraftExpressions: Map<int, String>.from(_expressions),
            initialDraftName: _logNameController.text,
            initialDraftNotes: _notesController.text,
            initialDraftTags: List<String>.from(_selectedTags),
            initialDraftChildLogs: List<Log>.from(_childLogs),
            initialDraftTime: _selectedTime,
          ),
        ),
      ),
    );

    if (!mounted || result == null) return;
    if (result is Map<String, dynamic>) {
      if (result['saved'] == true) {
        _safePop();
        return;
      }
      setState(() {
        final exprs = result['expressions'] as Map<int, String>?;
        if (exprs != null) {
          _expressions
            ..clear()
            ..addAll(exprs);
          _durationHrExprs.clear();
          _durationMinExprs.clear();
        }
        if (result['name'] is String) {
          _logNameController.text = result['name'] as String;
        }
        if (result['notes'] is String) {
          _notesController.text = result['notes'] as String;
          _showNotes = _notesController.text.trim().isNotEmpty;
        }
        if (result['tags'] is List<String>) {
          _selectedTags = List<String>.from(result['tags'] as List<String>);
        }
        if (result['childLogs'] is List<Log>) {
          _childLogs = List<Log>.from(result['childLogs'] as List<Log>);
          _showChildLogs = _childLogs.isNotEmpty;
        }
        if (result['time'] is DateTime) {
          _selectedTime = result['time'] as DateTime;
        }
        _recomputeFormulas();
      });
    }
  }

  void _handleDurationKeyPress(String key) {
    _ensureDurationParts(_activeFieldIndex);

    if (key == '✓' || key == 'OK') {
      if (!_editingDurationMinutes) {
        setState(() {
          _editingDurationMinutes = true;
        });
        return;
      }
      setState(() {
        _recomputeFormulas();
        final isLogCreation = !isEditing &&
            !isEditingRepetitive &&
            !isEditingScheduled &&
            widget.copiedFromLog == null;
        if (isLogCreation) {
          final currentIdx = _fields.indexWhere((f) => f.index == _activeFieldIndex);
          int nextIndex = -1;
          for (int i = currentIdx + 1; i < _fields.length; i++) {
            if (_fields[i].isEditable) {
              nextIndex = _fields[i].index;
              break;
            }
          }
          if (nextIndex != -1) {
            _activeFieldIndex = nextIndex;
            _editingDurationMinutes = false;
            _showNumpad = true;
            _scrollToActiveField();
          } else {
            _showNumpad = false;
          }
        } else {
          _showNumpad = false;
        }
      });
      return;
    }

    setState(() {
      if (key == 'C') {
        _durationHrExprs[_activeFieldIndex] = '';
        _durationMinExprs[_activeFieldIndex] = '';
        _currentExpr = '';
        _recomputeFormulas();
        return;
      }

      final targetMap = _editingDurationMinutes ? _durationMinExprs : _durationHrExprs;
      var current = targetMap[_activeFieldIndex] ?? '';

      if (key == '⌫') {
        if (current.isNotEmpty) {
          targetMap[_activeFieldIndex] = current.substring(0, current.length - 1);
        }
      } else if (RegExp(r'^[0-9]$').hasMatch(key)) {
        final next = (current == '0') ? key : '$current$key';
        final parsed = int.tryParse(next);
        if (parsed == null) return;
        if (_editingDurationMinutes) {
          if (parsed > 59 || next.length > 2) return;
        } else {
          if (parsed > 999 || next.length > 3) return;
        }
        targetMap[_activeFieldIndex] = next;
      } else {
        // Ignore operators/decimals in duration hr/min mode
        return;
      }

      final hStr = _durationHrExprs[_activeFieldIndex] ?? '';
      final mStr = _durationMinExprs[_activeFieldIndex] ?? '';
      if (hStr.isEmpty && mStr.isEmpty) {
        _currentExpr = '';
      } else {
        final h = int.tryParse(hStr) ?? 0;
        final m = int.tryParse(mStr) ?? 0;
        _currentExpr = '${h * 60 + m}';
      }
      _recomputeFormulas();
    });
  }

  void _onKeyPress(String key) {
    if (_fields.isEmpty || !_activeFieldInfo.isEditable) return;
    AppHaptics.tap();

    if (_activeFieldInfo.isDuration) {
      _handleDurationKeyPress(key);
      return;
    }

    if (key == '✓' || key == 'OK') {
      setState(() {
        final eval = _evaluate(_currentExpr);
        if (eval != null) {
          _currentExpr = _formatNumber(eval);
        }
        _recomputeFormulas();

        final isLogCreation = !isEditing && !isEditingRepetitive && !isEditingScheduled && widget.copiedFromLog == null;
        if (isLogCreation) {
          final currentIdx = _fields.indexWhere((f) => f.index == _activeFieldIndex);
          int nextIndex = -1;
          for (int i = currentIdx + 1; i < _fields.length; i++) {
            if (_fields[i].isEditable) {
              nextIndex = _fields[i].index;
              break;
            }
          }
          if (nextIndex != -1) {
            _activeFieldIndex = nextIndex;
            _showNumpad = true;
            _scrollToActiveField();
          } else {
            _showNumpad = false;
          }
        } else {
          _showNumpad = false;
        }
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
        }

        if (!_manuallyOverridden.contains(_activeFieldIndex)) {
          _manuallyOverridden.add(_activeFieldIndex);
          if (key != '+' && key != '−' && key != '×' && key != '÷' && key != '(' && key != ')') {
            current = '';
            _currentExpr = '';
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

      if (_showNumpad && _scrollController.hasClients && !_isRepetitive && !isEditingRepetitive) {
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
    if (_activeFieldInfo.isDuration) {
      if (_currentExpr.isEmpty) return '0:00';
      if (evaluated != null) return DurationUtils.formatMinutes(evaluated);
    }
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

  String _formatUpcomingDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = target.difference(today).inDays;
    if (diffDays == 0) return 'Today at ${_formatTime(dt)}';
    if (diffDays == 1) return 'Tomorrow at ${_formatTime(dt)}';
    if (diffDays > 1 && diffDays < 7) return 'in $diffDays days';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  /// Displays date and time pickers to modify the log timestamp [_selectedTime].
  Future<void> _pickDateTime() async {
    if (_showNumpad) {
      setState(() => _showNumpad = false);
    }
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
          _recomputeFormulas();
          if (_isRepetitive || isEditingRepetitive) {
            if (_frequency == RepetitionFrequency.monthly) {
              _dayOfMonth = _selectedTime.day <= 28 ? _selectedTime.day : 28;
            } else if (_frequency == RepetitionFrequency.weekly) {
              _dayOfWeek = _selectedTime.weekday;
            } else if (_frequency == RepetitionFrequency.yearly) {
              _monthOfYear = _selectedTime.month;
              _dayOfMonth = _selectedTime.day;
            }
            _recalculateLinkedDuration();
          }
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
        title: Text(isEditingRepetitive ? 'Cancel Repetitive Schedule?' : 'Delete Log Entry?'),
        content: Text(
          isEditingRepetitive
              ? 'Are you sure you want to cancel this repetitive schedule?'
              : (widget.existingScheduledLog != null && _childLogs.isNotEmpty
                  ? 'Are you sure you want to delete this scheduled log and its ${_childLogs.length} child ${_childLogs.length == 1 ? 'log' : 'logs'}?'
                  : 'Are you sure you want to delete this log?'),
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
            child: Text(isEditingRepetitive ? 'Cancel Schedule' : 'Delete'),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true && mounted) {
        if (widget.existingRepetitiveLog != null) {
          try {
            context.read<RepetitiveLogsBloc>().add(
              CancelRepetitiveLogRequested(repetitiveLogId: widget.existingRepetitiveLog!.id),
            );
          } catch (_) {}
          AppNotification.show(context, 'Schedule cancelled');
          _safePop();
          return;
        }

        if (widget.existingScheduledLog != null) {
          try {
            context.read<LogsBloc>().add(
              DeleteScheduledLogRequested(widget.existingScheduledLog!.id),
            );
          } catch (_) {}
          AppNotification.show(context, 'Log deleted');
          _safePop();
          return;
        }

        if (widget.existingLog != null) {
          if (widget.onDeleteCustom != null) {
            widget.onDeleteCustom!(widget.existingLog!);
            AppNotification.show(context, 'Log deleted');
            _safePop();
            return;
          }

          final logsBloc = context.read<LogsBloc>();
          logsBloc.add(DeleteLogRequested(logId: widget.existingLog!.id));

          AppNotification.show(context, 'Log deleted');
          _safePop();
        }
      }
    });
  }

  /// Clones [children] into fresh staged child logs with [targetTime] and stripped system tags.
  List<Log> _cloneChildLogs(List<Log> children, DateTime targetTime) {
    final now = DateTime.now();
    return children.map((c) {
      final cTags = [
        c.tag1, c.tag2, c.tag3, c.tag4, c.tag5,
        c.tag6, c.tag7, c.tag8, c.tag9, c.tag10,
      ]
          .where((t) =>
              t != null && t.trim().isNotEmpty && !_isSystemTagName(t))
          .cast<String>()
          .toList();
      return c.copyWith(
        id: const Uuid().v4(),
        parentLogId: const Value(null),
        logTime: targetTime,
        tag1: Value(cTags.isNotEmpty ? cTags[0] : null),
        tag2: Value(cTags.length > 1 ? cTags[1] : null),
        tag3: Value(cTags.length > 2 ? cTags[2] : null),
        tag4: Value(cTags.length > 3 ? cTags[3] : null),
        tag5: Value(cTags.length > 4 ? cTags[4] : null),
        tag6: Value(cTags.length > 5 ? cTags[5] : null),
        tag7: Value(cTags.length > 6 ? cTags[6] : null),
        tag8: Value(cTags.length > 7 ? cTags[7] : null),
        tag9: Value(cTags.length > 8 ? cTags[8] : null),
        tag10: Value(cTags.length > 9 ? cTags[9] : null),
        createdAt: now,
        updatedAt: now,
      );
    }).toList();
  }

  /// Prepares a new log creation pre-filled with the current values and current timestamp.
  void _copyLog() {
    if (!isEditing && !isEditingRepetitive && !isEditingScheduled) return;

    final newTime = DateTime.now();
    final clonedChildren = _cloneChildLogs(_childLogs, newTime);

    setState(() {
      _isCopiedCreation = true;
      _selectedTime = newTime;
      _selectedTags = _selectedTags.where((t) => !_isSystemTagName(t)).toList();
      _parentLogs = [];
      _pendingChildLogIds.clear();
      _stagedChildLogs.clear();
      _stagedChildLogs.addAll(clonedChildren);
      _childLogs = List.from(clonedChildren);
      _showChildLogs = clonedChildren.isNotEmpty;
      _recomputeFormulas();
    });

    AppNotification.show(
      context,
      'Ready to create new log entry',
    );
  }

  /// Evaluates all enabled automation rules for `widget.template` using
  /// `parentNumerics`, field labels, and historical `_previousLogs` before `_selectedTime`.
  List<({AutomationRule rule, Map<int, double?> numerics})> _evaluateAutomationOutputs(
    Map<int, double?> parentNumerics,
  ) {
    final isChildLogCreation = widget.parentLogId != null ||
        widget.existingLog?.parentLogId != null ||
        widget.existingScheduledLog?.parentLogId != null;
    if (isChildLogCreation) return const [];

    final automations = FormulaEvaluator.parseAutomationsFromConfig(
      widget.template.fieldsConfigJson,
    ).where((a) => a.isEnabled).toList();
    if (automations.isEmpty) return const [];

    final parentLabels = AppDatabase.fieldLabelsForTemplate(widget.template);
    final historicalLogs = _previousLogs
        .where((l) => (widget.existingLog == null || l.id != widget.existingLog!.id) && l.logTime.isBefore(_selectedTime))
        .toList();

    return automations.map((rule) {
      final numerics = FormulaEvaluator.evaluateAutomationRuleNumerics(
        rule: rule,
        parentNumerics: parentNumerics,
        parentLabels: parentLabels,
        previousLogs: historicalLogs,
      );
      return (rule: rule, numerics: numerics);
    }).toList();
  }

  /// Evaluates all tab calculations and dispatches either [UpdateLogRequested] or [SaveLogRequested].
  void _onConfirm() {
    if (_isPopped) return;
    if (_isFullScreenTimer) {
      _timerController.pause();
      final timerIdx = widget.fullScreenTimerFieldIndex!;
      final floored = _timerController.elapsedSeconds ~/ 60;
      if (floored > 0 || _timerController.hasInteracted) {
        _expressions[timerIdx] = '$floored';
      }
      if (_shouldStampTimeFromTimer) {
        _selectedTime = DateTime.now();
      }
      _recomputeFormulas();
      _savedInFullScreen = true;
    }
    final num1 = _evaluate(_expressions[1] ?? '');
    final num2 = _evaluate(_expressions[2] ?? '');
    final num3 = _evaluate(_expressions[3] ?? '');
    final num4 = _evaluate(_expressions[4] ?? '');
    final num5 = _evaluate(_expressions[5] ?? '');
    final num6 = _evaluate(_expressions[6] ?? '');
    final num7 = _evaluate(_expressions[7] ?? '');
    final num8 = _evaluate(_expressions[8] ?? '');
    final num9 = _evaluate(_expressions[9] ?? '');
    final num10 = _evaluate(_expressions[10] ?? '');
    final notes = _notesController.text.trim();
    final logName = _logNameController.text.trim();

    if (num1 == null &&
        num2 == null &&
        num3 == null &&
        num4 == null &&
        num5 == null &&
        num6 == null &&
        num7 == null &&
        num8 == null &&
        num9 == null &&
        num10 == null &&
        notes.isEmpty &&
        logName.isEmpty) {
      AppNotification.show(context, 'Value or note required');
      return;
    }

    if (_isRepetitive || isEditingRepetitive) {
      final countVal = int.tryParse(_countController.text.trim());
      final hasValidCount = countVal != null && countVal > 0;
      final hasValidTillDate = _tillDate != null;

      if (!hasValidCount && !hasValidTillDate) {
        setState(() => _showRepetitionValidation = true);
        AppNotification.show(context, 'Please specify repetition count or end date');
        return;
      }

      if (_frequency == RepetitionFrequency.daily && _scheduledTime == null) {
        setState(() => _showRepetitionValidation = true);
        AppNotification.show(context, 'Please set a time of day for daily repetition');
        return;
      }

      if (_frequency == RepetitionFrequency.weekly && _dayOfWeek == null) {
        setState(() => _showRepetitionValidation = true);
        AppNotification.show(context, 'Please select a day of week for weekly repetition');
        return;
      }

      if (_frequency == RepetitionFrequency.monthly && _dayOfMonth == null) {
        setState(() => _showRepetitionValidation = true);
        AppNotification.show(context, 'Please select a day of month for monthly repetition');
        return;
      }

      if (_frequency == RepetitionFrequency.yearly && (_monthOfYear == null || _dayOfMonth == null)) {
        setState(() => _showRepetitionValidation = true);
        AppNotification.show(context, 'Please select month and day for yearly repetition');
        return;
      }
    }

    final logsBloc = context.read<LogsBloc>();

    // If the original log was imported, preserve 'Imported' as system tag
    final wasImported = isEditing &&
        [
          widget.existingLog!.tag1,
          widget.existingLog!.tag2,
          widget.existingLog!.tag3,
          widget.existingLog!.tag4,
          widget.existingLog!.tag5,
          widget.existingLog!.tag6,
          widget.existingLog!.tag7,
          widget.existingLog!.tag8,
          widget.existingLog!.tag9,
          widget.existingLog!.tag10,
        ].any((t) => t != null && t.trim().toLowerCase() == 'imported');

    final wasRepetitive = isEditing &&
        [
          widget.existingLog!.tag1,
          widget.existingLog!.tag2,
          widget.existingLog!.tag3,
          widget.existingLog!.tag4,
          widget.existingLog!.tag5,
          widget.existingLog!.tag6,
          widget.existingLog!.tag7,
          widget.existingLog!.tag8,
          widget.existingLog!.tag9,
          widget.existingLog!.tag10,
        ].any((t) => t != null && t.trim().toLowerCase() == 'repetitive');

    // System tags ('Repetitive', 'Imported') always come first, user tags maintain their custom order
    final systemTags = <String>[];
    if (isEditingRepetitive || _isRepetitive || (isEditing && wasRepetitive)) {
      systemTags.add('Repetitive');
    }
    if (isEditing && wasImported && !systemTags.contains('Imported')) {
      systemTags.add('Imported');
    }
    if (isEditing) {
      for (final t in _selectedTags) {
        if (_isSystemTagName(t) && !systemTags.contains(t)) {
          systemTags.add(t);
        }
      }
    }

    final userTags = _selectedTags.where((t) => !_isSystemTagName(t) && t.trim().isNotEmpty).toList();
    final orderedFinalTags = [...systemTags, ...userTags];

    final tag1 = orderedFinalTags.isNotEmpty ? orderedFinalTags[0] : null;
    final tag2 = orderedFinalTags.length > 1 ? orderedFinalTags[1] : null;
    final tag3 = orderedFinalTags.length > 2 ? orderedFinalTags[2] : null;
    final tag4 = orderedFinalTags.length > 3 ? orderedFinalTags[3] : null;
    final tag5 = orderedFinalTags.length > 4 ? orderedFinalTags[4] : null;
    final tag6 = orderedFinalTags.length > 5 ? orderedFinalTags[5] : null;
    final tag7 = orderedFinalTags.length > 6 ? orderedFinalTags[6] : null;
    final tag8 = orderedFinalTags.length > 7 ? orderedFinalTags[7] : null;
    final tag9 = orderedFinalTags.length > 8 ? orderedFinalTags[8] : null;
    final tag10 = orderedFinalTags.length > 9 ? orderedFinalTags[9] : null;

    if (isEditingScheduled) {
      final sched = widget.existingScheduledLog!;
      if (sched.repetitiveLogId != null) {
        AppNotification.show(
          context,
          'Edit the parent repetitive log to modify scheduled occurrences',
        );
        return;
      }
      final totalChildren = _childLogs.length;
      final childCountVal = totalChildren > 0 ? totalChildren : null;
      logsBloc.add(
        UpdateScheduledLogRequested(
          id: sched.id,
          templateId: widget.template.id,
          scheduledDate: _selectedTime,
          name: logName.isNotEmpty ? logName : null,
          parentLogId: sched.parentLogId,
          repetitiveLogId: sched.repetitiveLogId,
          installmentIndex: sched.installmentIndex,
          childCount: childCountVal,
          numeric1: num1,
          numeric2: num2,
          numeric3: num3,
          numeric4: num4,
          numeric5: num5,
          numeric6: num6,
          numeric7: num7,
          numeric8: num8,
          numeric9: num9,
          numeric10: num10,
          string1: notes.isNotEmpty ? notes : null,
          string2: sched.string2,
          string3: sched.string3,
          tag1: tag1,
          tag2: tag2,
          tag3: tag3,
          tag4: tag4,
          tag5: tag5,
          tag6: tag6,
          tag7: tag7,
          tag8: tag8,
          tag9: tag9,
          tag10: tag10,
          metadataJson: sched.metadataJson,
        ),
      );
      for (final c in _stagedChildLogs) {
        logsBloc.add(
          SaveScheduledLogRequested(
            templateId: c.templateId,
            scheduledDate: _selectedTime,
            name: c.name,
            parentLogId: sched.id,
            numeric1: c.numeric1,
            numeric2: c.numeric2,
            numeric3: c.numeric3,
            numeric4: c.numeric4,
            numeric5: c.numeric5,
            numeric6: c.numeric6,
            numeric7: c.numeric7,
            numeric8: c.numeric8,
            numeric9: c.numeric9,
            numeric10: c.numeric10,
            string1: c.string1,
            tag1: c.tag1,
            tag2: c.tag2,
            tag3: c.tag3,
            tag4: c.tag4,
            tag5: c.tag5,
            tag6: c.tag6,
            tag7: c.tag7,
            tag8: c.tag8,
            tag9: c.tag9,
            tag10: c.tag10,
            metadataJson: c.metadataJson,
          ),
        );
      }

      AppNotification.showSuccess(
        context,
        'Log changes saved',
        icon: Icons.check_circle_outline_rounded,
        accentColor: widget.template.colorSeed != null ? Color(widget.template.colorSeed!) : null,
      );
      _safePop();
      return;
    }

    if (isEditingRepetitive) {
      final rep = widget.existingRepetitiveLog!;
      final countVal = int.tryParse(_countController.text.trim());
      RepetitiveLogsBloc? repBloc;
      try {
        repBloc = context.read<RepetitiveLogsBloc>();
      } catch (_) {}

      if (repBloc != null) {
        final otherTags = _selectedTags
            .where((t) => t.trim().toLowerCase() != 'repetitive')
            .toList();
        final repTags = ['Repetitive', ...otherTags.take(9)];
        final repTag1 = repTags.isNotEmpty ? repTags[0] : 'Repetitive';
        final repTag2 = repTags.length > 1 ? repTags[1] : null;
        final repTag3 = repTags.length > 2 ? repTags[2] : null;
        final repTag4 = repTags.length > 3 ? repTags[3] : null;
        final repTag5 = repTags.length > 4 ? repTags[4] : null;
        final repTag6 = repTags.length > 5 ? repTags[5] : null;
        final repTag7 = repTags.length > 6 ? repTags[6] : null;
        final repTag8 = repTags.length > 7 ? repTags[7] : null;
        final repTag9 = repTags.length > 8 ? repTags[8] : null;
        final repTag10 = repTags.length > 9 ? repTags[9] : null;

        repBloc.add(
          UpdateRepetitiveLogRequested(
            id: rep.id,
            templateId: widget.template.id,
            name: logName.isNotEmpty ? logName : null,
            frequency: _frequency.name,
            dayOfWeek: _dayOfWeek,
            dayOfMonth: _dayOfMonth,
            monthOfYear: _monthOfYear,
            scheduledTime: _scheduledTime != null
                ? '${_scheduledTime!.hour.toString().padLeft(2, '0')}:${_scheduledTime!.minute.toString().padLeft(2, '0')}'
                : null,
            startDate: rep.startDate,
            nextDueDate: _selectedTime,
            endDate: _tillDate,
            totalCount: countVal,
            numeric1: num1,
            numeric2: num2,
            numeric3: num3,
            numeric4: num4,
            numeric5: num5,
            numeric6: num6,
            numeric7: num7,
            numeric8: num8,
            numeric9: num9,
            numeric10: num10,
            string1: notes.isNotEmpty ? notes : null,
            string2: _frequency == RepetitionFrequency.selectedDays
                ? RepetitionCalculator.formatDaysOfWeek(_selectedDaysOfWeek.toList()..sort())
                : null,
            tag1: repTag1,
            tag2: repTag2,
            tag3: repTag3,
            tag4: repTag4,
            tag5: repTag5,
            tag6: repTag6,
            tag7: repTag7,
            tag8: repTag8,
            tag9: repTag9,
            tag10: repTag10,
          ),
        );
      }

      try {
        logsBloc.add(const LoadLogsRequested());
      } catch (_) {}

      AppNotification.showSuccess(
        context,
        'Schedule updated',
        icon: Icons.repeat_rounded,
        accentColor: widget.template.colorSeed != null ? Color(widget.template.colorSeed!) : null,
      );
      _safePop();
      return;
    }

    if (isEditing) {
      final childCountVal = (_childLogs.isNotEmpty || _stagedChildLogs.isNotEmpty)
          ? (_childLogs.length + _stagedChildLogs.length)
          : null;

      final now = DateTime.now();
      final isFutureTime = _selectedTime.isAfter(now);
      if (isFutureTime) {
        final existingChildren = _childLogs
            .where((c) => !_stagedChildLogs.any((s) => s.id == c.id))
            .toList();
        final allChildren = [...existingChildren, ..._stagedChildLogs];
        final stagedScheduledChildren = allChildren.map((c) {
          return SaveScheduledLogRequested(
            templateId: c.templateId,
            scheduledDate: _selectedTime,
            name: c.name,
            numeric1: c.numeric1,
            numeric2: c.numeric2,
            numeric3: c.numeric3,
            numeric4: c.numeric4,
            numeric5: c.numeric5,
            numeric6: c.numeric6,
            numeric7: c.numeric7,
            numeric8: c.numeric8,
            numeric9: c.numeric9,
            numeric10: c.numeric10,
            string1: c.string1,
            tag1: c.tag1,
            tag2: c.tag2,
            tag3: c.tag3,
            tag4: c.tag4,
            tag5: c.tag5,
            tag6: c.tag6,
            tag7: c.tag7,
            tag8: c.tag8,
            tag9: c.tag9,
            tag10: c.tag10,
            metadataJson: c.metadataJson,
          );
        }).toList();

        for (final existingChild in existingChildren) {
          logsBloc.add(DeleteLogRequested(logId: existingChild.id));
        }
        logsBloc.add(DeleteLogRequested(logId: widget.existingLog!.id));
        logsBloc.add(
          SaveScheduledLogRequested(
            templateId: widget.template.id,
            scheduledDate: _selectedTime,
            name: logName.isNotEmpty ? logName : null,
            parentLogId: widget.existingLog!.parentLogId,
            childCount: stagedScheduledChildren.isNotEmpty ? stagedScheduledChildren.length : childCountVal,
            numeric1: num1,
            numeric2: num2,
            numeric3: num3,
            numeric4: num4,
            numeric5: num5,
            numeric6: num6,
            numeric7: num7,
            numeric8: num8,
            numeric9: num9,
            numeric10: num10,
            string1: notes.isNotEmpty ? notes : null,
            tag1: tag1,
            tag2: tag2,
            tag3: tag3,
            tag4: tag4,
            tag5: tag5,
            tag6: tag6,
            tag7: tag7,
            tag8: tag8,
            tag9: tag9,
            tag10: tag10,
            stagedChildren: stagedScheduledChildren.isNotEmpty ? stagedScheduledChildren : null,
          ),
        );
        final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
        final isDueToday = !_selectedTime.isAfter(todayEnd);
        AppNotification.show(
          context,
          isDueToday ? 'Scheduled for today' : 'Scheduled in Upcoming',
        );
        _safePop();
        return;
      }

      if (widget.onSaveCustom != null || widget.onSaveCustomWithChildren != null) {
        final updatedLog = Log(
          id: widget.existingLog!.id,
          templateId: widget.template.id,
          logTime: _selectedTime,
          createdAt: widget.existingLog!.createdAt,
          updatedAt: DateTime.now(),
          name: logName.isNotEmpty ? logName : null,
          parentLogId: widget.existingLog!.parentLogId,
          repetitiveLogId: widget.existingLog!.repetitiveLogId,
          installmentIndex: widget.existingLog!.installmentIndex,
          childCount: childCountVal,
          numeric1: num1,
          numeric2: num2,
          numeric3: num3,
          numeric4: num4,
          numeric5: num5,
          numeric6: num6,
          numeric7: num7,
          numeric8: num8,
          numeric9: num9,
          numeric10: num10,
          string1: notes.isNotEmpty ? notes : null,
          string2: widget.existingLog!.string2,
          string3: widget.existingLog!.string3,
          tag1: tag1,
          tag2: tag2,
          tag3: tag3,
          tag4: tag4,
          tag5: tag5,
          tag6: tag6,
          tag7: tag7,
          tag8: tag8,
          tag9: tag9,
          tag10: tag10,
          metadataJson: widget.existingLog!.metadataJson,
        );
        widget.onSaveCustomWithChildren?.call(updatedLog, _childLogs);
        widget.onSaveCustom?.call(updatedLog);
        AppNotification.showSuccess(
          context,
          'Log changes saved',
          icon: Icons.check_circle_outline_rounded,
          accentColor: widget.template.colorSeed != null ? Color(widget.template.colorSeed!) : null,
        );
        _safePop();
        return;
      }

      final updatedMetadata = widget.existingLog?.metadataJson;

      logsBloc.add(
        UpdateLogRequested(
          id: widget.existingLog!.id,
          templateId: widget.template.id,
          logTime: _selectedTime,
          name: logName.isNotEmpty ? logName : null,
          parentLogId: widget.existingLog!.parentLogId,
          repetitiveLogId: widget.existingLog!.repetitiveLogId,
          installmentIndex: widget.existingLog!.installmentIndex,
          childCount: childCountVal,
          numeric1: num1,
          numeric2: num2,
          numeric3: num3,
          numeric4: num4,
          numeric5: num5,
          numeric6: num6,
          numeric7: num7,
          numeric8: num8,
          numeric9: num9,
          numeric10: num10,
          string1: notes.isNotEmpty ? notes : null,
          string2: widget.existingLog!.string2,
          string3: widget.existingLog!.string3,
          tag1: tag1,
          tag2: tag2,
          tag3: tag3,
          tag4: tag4,
          tag5: tag5,
          tag6: tag6,
          tag7: tag7,
          tag8: tag8,
          tag9: tag9,
          tag10: tag10,
          metadataJson: updatedMetadata,
        ),
      );

      // If user created staged sublogs while editing this existing parent, save them now
      if (_stagedChildLogs.isNotEmpty) {
        for (final child in _stagedChildLogs) {
          logsBloc.add(
            SaveLogRequested(
              templateId: child.templateId,
              logTime: child.logTime,
              name: child.name,
              parentLogId: widget.existingLog!.id,
              numeric1: child.numeric1,
              numeric2: child.numeric2,
              numeric3: child.numeric3,
              numeric4: child.numeric4,
              numeric5: child.numeric5,
              numeric6: child.numeric6,
              numeric7: child.numeric7,
              numeric8: child.numeric8,
              numeric9: child.numeric9,
              numeric10: child.numeric10,
              string1: child.string1,
              tag1: child.tag1,
              tag2: child.tag2,
              tag3: child.tag3,
              tag4: child.tag4,
              tag5: child.tag5,
              tag6: child.tag6,
              tag7: child.tag7,
              tag8: child.tag8,
              tag9: child.tag9,
              tag10: child.tag10,
            ),
          );
        }
      }

      // Sync enabled automations when editing an existing parent log
      final automationOutputs = _evaluateAutomationOutputs({
        1: num1,
        2: num2,
        3: num3,
        4: num4,
        5: num5,
        6: num6,
        7: num7,
        8: num8,
        9: num9,
        10: num10,
      });
      for (final item in automationOutputs) {
        final rule = item.rule;
        final childNumerics = item.numerics;
        final existingChild = _childLogs
            .where((c) => c.templateId == rule.targetTemplateId && !_stagedChildLogs.any((s) => s.id == c.id))
            .cast<Log?>()
            .firstOrNull;
        if (existingChild != null) {
          logsBloc.add(
            UpdateLogRequested(
              id: existingChild.id,
              templateId: existingChild.templateId,
              logTime: _selectedTime,
              name: existingChild.name,
              parentLogId: existingChild.parentLogId ?? widget.existingLog!.id,
              repetitiveLogId: existingChild.repetitiveLogId,
              installmentIndex: existingChild.installmentIndex,
              childCount: existingChild.childCount,
              numeric1: childNumerics.containsKey(1) ? childNumerics[1] : existingChild.numeric1,
              numeric2: childNumerics.containsKey(2) ? childNumerics[2] : existingChild.numeric2,
              numeric3: childNumerics.containsKey(3) ? childNumerics[3] : existingChild.numeric3,
              numeric4: childNumerics.containsKey(4) ? childNumerics[4] : existingChild.numeric4,
              numeric5: childNumerics.containsKey(5) ? childNumerics[5] : existingChild.numeric5,
              numeric6: childNumerics.containsKey(6) ? childNumerics[6] : existingChild.numeric6,
              numeric7: childNumerics.containsKey(7) ? childNumerics[7] : existingChild.numeric7,
              numeric8: childNumerics.containsKey(8) ? childNumerics[8] : existingChild.numeric8,
              numeric9: childNumerics.containsKey(9) ? childNumerics[9] : existingChild.numeric9,
              numeric10: childNumerics.containsKey(10) ? childNumerics[10] : existingChild.numeric10,
              string1: existingChild.string1,
              string2: existingChild.string2,
              string3: existingChild.string3,
              tag1: existingChild.tag1,
              tag2: existingChild.tag2,
              tag3: existingChild.tag3,
              tag4: existingChild.tag4,
              tag5: existingChild.tag5,
              tag6: existingChild.tag6,
              tag7: existingChild.tag7,
              tag8: existingChild.tag8,
              tag9: existingChild.tag9,
              tag10: existingChild.tag10,
              metadataJson: existingChild.metadataJson,
            ),
          );
        } else if (!_stagedChildLogs.any((s) => s.templateId == rule.targetTemplateId)) {
          String? childTagAt(int idx) => rule.tags.length > idx ? rule.tags[idx] : null;
          logsBloc.add(
            SaveLogRequested(
              templateId: rule.targetTemplateId,
              logTime: _selectedTime,
              parentLogId: widget.existingLog!.id,
              name: rule.name.isNotEmpty ? rule.name : null,
              numeric1: childNumerics[1],
              numeric2: childNumerics[2],
              numeric3: childNumerics[3],
              numeric4: childNumerics[4],
              numeric5: childNumerics[5],
              numeric6: childNumerics[6],
              numeric7: childNumerics[7],
              numeric8: childNumerics[8],
              numeric9: childNumerics[9],
              numeric10: childNumerics[10],
              string1: rule.note,
              tag1: childTagAt(0),
              tag2: childTagAt(1),
              tag3: childTagAt(2),
              tag4: childTagAt(3),
              tag5: childTagAt(4),
              tag6: childTagAt(5),
              tag7: childTagAt(6),
              tag8: childTagAt(7),
              tag9: childTagAt(8),
              tag10: childTagAt(9),
            ),
          );
        }
      }

      AppNotification.show(context, 'Log changes saved');
      _safePop();
    } else {
      final childCountVal = (_childLogs.isNotEmpty || _pendingChildLogIds.isNotEmpty)
          ? (_childLogs.length + _pendingChildLogIds.length)
          : null;

      if (widget.onSaveCustom != null || widget.onSaveCustomWithChildren != null) {
        final stagedLog = Log(
          id: const Uuid().v4(),
          templateId: widget.template.id,
          logTime: _selectedTime,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          name: logName.isNotEmpty ? logName : null,
          parentLogId: widget.parentLogId,
          childCount: childCountVal,
          numeric1: num1,
          numeric2: num2,
          numeric3: num3,
          numeric4: num4,
          numeric5: num5,
          numeric6: num6,
          numeric7: num7,
          numeric8: num8,
          numeric9: num9,
          numeric10: num10,
          string1: notes.isNotEmpty ? notes : null,
          tag1: tag1,
          tag2: tag2,
          tag3: tag3,
          tag4: tag4,
          tag5: tag5,
          tag6: tag6,
          tag7: tag7,
          tag8: tag8,
          tag9: tag9,
          tag10: tag10,
        );
        widget.onSaveCustomWithChildren?.call(stagedLog, _childLogs);
        widget.onSaveCustom?.call(stagedLog);
        _safePop();
        return;
      }

      if (_isRepetitive) {
        final countVal = int.tryParse(_countController.text.trim());
        RepetitiveLogsBloc? repBloc;
        try {
          repBloc = context.read<RepetitiveLogsBloc>();
        } catch (_) {}

        if (repBloc != null) {
          final otherTags = _selectedTags
              .where((t) => t.trim().toLowerCase() != 'repetitive')
              .toList();
          final repTags = ['Repetitive', ...otherTags.take(9)];
          final repTag1 = repTags.isNotEmpty ? repTags[0] : 'Repetitive';
          final repTag2 = repTags.length > 1 ? repTags[1] : null;
          final repTag3 = repTags.length > 2 ? repTags[2] : null;
          final repTag4 = repTags.length > 3 ? repTags[3] : null;
          final repTag5 = repTags.length > 4 ? repTags[4] : null;
          final repTag6 = repTags.length > 5 ? repTags[5] : null;
          final repTag7 = repTags.length > 6 ? repTags[6] : null;
          final repTag8 = repTags.length > 7 ? repTags[7] : null;
          final repTag9 = repTags.length > 8 ? repTags[8] : null;
          final repTag10 = repTags.length > 9 ? repTags[9] : null;

          repBloc.add(
            CreateRepetitiveLogRequested(
              templateId: widget.template.id,
              name: logName.isNotEmpty ? logName : null,
              frequency: _frequency.name,
              dayOfWeek: _dayOfWeek,
              dayOfMonth: _dayOfMonth,
              monthOfYear: _monthOfYear,
              scheduledTime: _scheduledTime != null
                  ? '${_scheduledTime!.hour.toString().padLeft(2, '0')}:${_scheduledTime!.minute.toString().padLeft(2, '0')}'
                  : null,
              startDate: _selectedTime,
              endDate: _tillDate,
              totalCount: countVal,
              numeric1: num1,
              numeric2: num2,
              numeric3: num3,
              numeric4: num4,
              numeric5: num5,
              numeric6: num6,
              numeric7: num7,
              numeric8: num8,
              numeric9: num9,
              numeric10: num10,
              string1: notes.isNotEmpty ? notes : null,
              string2: _frequency == RepetitionFrequency.selectedDays
                  ? RepetitionCalculator.formatDaysOfWeek(_selectedDaysOfWeek.toList()..sort())
                  : null,
              tag1: repTag1,
              tag2: repTag2,
              tag3: repTag3,
              tag4: repTag4,
              tag5: repTag5,
              tag6: repTag6,
              tag7: repTag7,
              tag8: repTag8,
              tag9: repTag9,
              tag10: repTag10,
            ),
          );

          logsBloc.add(const LoadLogsRequested());

          final messenger = ScaffoldMessenger.of(context);

          final firstDueDate = RepetitionCalculator.computeFirstDueDate(
            now: DateTime.now(),
            frequency: _frequency,
            dayOfWeek: _dayOfWeek,
            dayOfMonth: _dayOfMonth,
            monthOfYear: _monthOfYear,
            scheduledTime: _scheduledTime,
          );
          final willLogNow = RepetitionCalculator.shouldLogFirstInstallmentNow(
            firstDueDate: firstDueDate,
            frequency: _frequency,
          );

          if (willLogNow) {
            AppNotification.show(
              context,
              '1 log created',
              messenger: messenger,
            );
          } else {
            AppNotification.show(
              context,
              'Recurring log scheduled',
              messenger: messenger,
            );
          }
          _safePop();
          return;
        }
      }

      final now = DateTime.now();
      final isFutureTime = _selectedTime.isAfter(now);

      if (isFutureTime) {
        final stagedScheduledChildren = _stagedChildLogs.map((c) {
          return SaveScheduledLogRequested(
            templateId: c.templateId,
            scheduledDate: _selectedTime,
            name: c.name,
            numeric1: c.numeric1,
            numeric2: c.numeric2,
            numeric3: c.numeric3,
            numeric4: c.numeric4,
            numeric5: c.numeric5,
            numeric6: c.numeric6,
            numeric7: c.numeric7,
            numeric8: c.numeric8,
            numeric9: c.numeric9,
            numeric10: c.numeric10,
            string1: c.string1,
            tag1: c.tag1,
            tag2: c.tag2,
            tag3: c.tag3,
            tag4: c.tag4,
            tag5: c.tag5,
            tag6: c.tag6,
            tag7: c.tag7,
            tag8: c.tag8,
            tag9: c.tag9,
            tag10: c.tag10,
            metadataJson: c.metadataJson,
          );
        }).toList();

        final futureAutomations = _evaluateAutomationOutputs({
          1: num1,
          2: num2,
          3: num3,
          4: num4,
          5: num5,
          6: num6,
          7: num7,
          8: num8,
          9: num9,
          10: num10,
        });
        for (final item in futureAutomations) {
          final rule = item.rule;
          final childNumerics = item.numerics;
          String? childTagAt(int idx) => rule.tags.length > idx ? rule.tags[idx] : null;
          stagedScheduledChildren.add(
            SaveScheduledLogRequested(
              templateId: rule.targetTemplateId,
              scheduledDate: _selectedTime,
              name: rule.name.isNotEmpty ? rule.name : null,
              numeric1: childNumerics[1],
              numeric2: childNumerics[2],
              numeric3: childNumerics[3],
              numeric4: childNumerics[4],
              numeric5: childNumerics[5],
              numeric6: childNumerics[6],
              numeric7: childNumerics[7],
              numeric8: childNumerics[8],
              numeric9: childNumerics[9],
              numeric10: childNumerics[10],
              string1: rule.note,
              tag1: childTagAt(0),
              tag2: childTagAt(1),
              tag3: childTagAt(2),
              tag4: childTagAt(3),
              tag5: childTagAt(4),
              tag6: childTagAt(5),
              tag7: childTagAt(6),
              tag8: childTagAt(7),
              tag9: childTagAt(8),
              tag10: childTagAt(9),
            ),
          );
        }

        logsBloc.add(
          SaveScheduledLogRequested(
            templateId: widget.template.id,
            scheduledDate: _selectedTime,
            name: logName.isNotEmpty ? logName : null,
            parentLogId: widget.parentLogId,
            childCount: stagedScheduledChildren.isNotEmpty ? stagedScheduledChildren.length : childCountVal,
            numeric1: num1,
            numeric2: num2,
            numeric3: num3,
            numeric4: num4,
            numeric5: num5,
            numeric6: num6,
            numeric7: num7,
            numeric8: num8,
            numeric9: num9,
            numeric10: num10,
            string1: notes.isNotEmpty ? notes : null,
            tag1: tag1,
            tag2: tag2,
            tag3: tag3,
            tag4: tag4,
            tag5: tag5,
            tag6: tag6,
            tag7: tag7,
            tag8: tag8,
            tag9: tag9,
            tag10: tag10,
            stagedChildren: stagedScheduledChildren.isNotEmpty ? stagedScheduledChildren : null,
          ),
        );

        final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
        final isDueToday = !_selectedTime.isAfter(todayEnd);
        AppNotification.show(
          context,
          isDueToday ? 'Scheduled for today' : 'Scheduled in Upcoming',
        );
        _safePop();
        return;
      }

      final plannedMetadata = PlannedLogHelper.setPlanned(null, false);

      final parentEvent = SaveLogRequested(
        templateId: widget.template.id,
        logTime: _selectedTime,
        name: logName.isNotEmpty ? logName : null,
        parentLogId: widget.parentLogId,
        childCount: childCountVal,
        numeric1: num1,
        numeric2: num2,
        numeric3: num3,
        numeric4: num4,
        numeric5: num5,
        numeric6: num6,
        numeric7: num7,
        numeric8: num8,
        numeric9: num9,
        numeric10: num10,
        string1: notes.isNotEmpty ? notes : null,
        tag1: tag1,
        tag2: tag2,
        tag3: tag3,
        tag4: tag4,
        tag5: tag5,
        tag6: tag6,
        tag7: tag7,
        tag8: tag8,
        tag9: tag9,
        tag10: tag10,
        metadataJson: plannedMetadata,
        initialChildLogIds: _pendingChildLogIds.isNotEmpty ? _pendingChildLogIds.toList() : null,
      );

      final stagedEvents = <SaveLogRequested>[];

      for (final c in _stagedChildLogs) {
        stagedEvents.add(SaveLogRequested(
          templateId: c.templateId,
          logTime: (_isCopiedCreation || widget.copiedFromLog != null)
              ? _selectedTime
              : c.logTime,
          name: c.name,
          numeric1: c.numeric1,
          numeric2: c.numeric2,
          numeric3: c.numeric3,
          numeric4: c.numeric4,
          numeric5: c.numeric5,
          numeric6: c.numeric6,
          numeric7: c.numeric7,
          numeric8: c.numeric8,
          numeric9: c.numeric9,
          numeric10: c.numeric10,
          string1: c.string1,
          tag1: c.tag1,
          tag2: c.tag2,
          tag3: c.tag3,
          tag4: c.tag4,
          tag5: c.tag5,
          tag6: c.tag6,
          tag7: c.tag7,
          tag8: c.tag8,
          tag9: c.tag9,
          tag10: c.tag10,
        ));
      }

      // Check automations configured for this template (automation does not trigger if this is a child log creation)
      final automationOutputs = _evaluateAutomationOutputs({
        1: num1,
        2: num2,
        3: num3,
        4: num4,
        5: num5,
        6: num6,
        7: num7,
        8: num8,
        9: num9,
        10: num10,
      });

      for (final item in automationOutputs) {
        final rule = item.rule;
        final childNumerics = item.numerics;
        String? childTagAt(int idx) => rule.tags.length > idx ? rule.tags[idx] : null;

        stagedEvents.add(
          SaveLogRequested(
            templateId: rule.targetTemplateId,
            logTime: _selectedTime,
            name: rule.name.isNotEmpty ? rule.name : null,
            numeric1: childNumerics[1],
            numeric2: childNumerics[2],
            numeric3: childNumerics[3],
            numeric4: childNumerics[4],
            numeric5: childNumerics[5],
            numeric6: childNumerics[6],
            numeric7: childNumerics[7],
            numeric8: childNumerics[8],
            numeric9: childNumerics[9],
            numeric10: childNumerics[10],
            string1: rule.note,
            tag1: childTagAt(0),
            tag2: childTagAt(1),
            tag3: childTagAt(2),
            tag4: childTagAt(3),
            tag5: childTagAt(4),
            tag6: childTagAt(5),
            tag7: childTagAt(6),
            tag8: childTagAt(7),
            tag9: childTagAt(8),
            tag10: childTagAt(9),
          ),
        );
      }

      if (stagedEvents.isNotEmpty) {
        logsBloc.add(
          SaveLogWithStagedChildrenRequested(
            parentLog: parentEvent,
            stagedChildren: stagedEvents,
          ),
        );
      } else {
        logsBloc.add(parentEvent);
      }

      final messenger = ScaffoldMessenger.of(context);

      final totalCreated = _childLogs.isNotEmpty ? _childLogs.length + 1 : 1;
      AppNotification.show(
        context,
        totalCreated == 1 ? '1 log created' : '$totalCreated logs created',
        messenger: messenger,
      );
      _safePop();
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

    final isChildOfAnother = widget.parentLogId != null ||
        (widget.onSaveCustom != null && widget.existingLog == null && (widget.initialChildLogs == null || widget.initialChildLogs!.isEmpty)) ||
        widget.existingLog?.parentLogId != null ||
        widget.existingScheduledLog?.parentLogId != null ||
        widget.existingLog?.repetitiveLogId != null ||
        widget.existingScheduledLog?.repetitiveLogId != null ||
        _parentLogs.isNotEmpty ||
        _parentRepetitiveLog != null;

    final hasChildLogs = (isEditing || _stagedChildLogs.isNotEmpty || _childLogs.isNotEmpty)
        ? _childLogs.isNotEmpty
        : (_pendingChildLogIds.isNotEmpty || _childLogs.isNotEmpty);

    final shouldShowChildLogs = isEditingRepetitive ||
        (!isChildOfAnother && (hasChildLogs || _showChildLogs) && !_isRepetitive);
    final shouldShowRepetitive = !isChildOfAnother &&
        (isEditingRepetitive || (_isRepetitive && !hasChildLogs && !_showChildLogs));
    final showSideBySideRow = !isChildOfAnother &&
        !isEditingRepetitive &&
        !_isRepetitive &&
        !hasChildLogs &&
        !_showChildLogs;

    final evaluatedCurrent = _evaluate(_currentExpr);
    final hasExpression = _currentExpr.contains(RegExp(r'[+−×÷]'));

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final fieldLabels = {for (final f in _fields) f.index: f.label};
    final activeFormulaText = (_fields.isNotEmpty && _formulas[_activeFieldIndex] != null)
        ? FormulaEvaluator.formatFormulaForDisplay(_formulas[_activeFieldIndex]!, fieldLabels)
        : '';

    List<Log> sourceLogs = _previousLogs;
    if (sourceLogs.isEmpty) {
      try {
        sourceLogs = context.watch<LogsBloc>().state.logs
            .where((l) => l.templateId == widget.template.id)
            .toList();
      } catch (_) {
        sourceLogs = const [];
      }
    }
    final titleSuggestions = _getTitleSuggestions(sourceLogs, _logNameController.text);
    final visibleFields = _isFullScreenTimer
        ? _fields.where((f) => f.index != widget.fullScreenTimerFieldIndex).toList()
        : _fields;
    final timerFieldInfo = _isFullScreenTimer
        ? _fields.firstWhere(
            (f) => f.index == widget.fullScreenTimerFieldIndex,
            orElse: () => _activeFieldInfo,
          )
        : null;

    final bodyContent = PopScope(
      canPop: _canPopNow,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          FocusScope.of(context).unfocus();
          if (_showNumpad) {
            setState(() => _showNumpad = false);
          }
          if (!_hideTitleSuggestions) {
            setState(() => _hideTitleSuggestions = true);
          }
        },
        child: SafeArea(
          top: !_isFullScreenTimer,
          child: Padding(
          padding: EdgeInsets.only(
            left: styles?.spacingMedium ?? 16.0,
            right: styles?.spacingMedium ?? 16.0,
            top: _isFullScreenTimer ? (styles?.spacingSmall ?? 8.0) : (styles?.spacingLarge ?? 24.0),
            bottom: _isFullScreenTimer ? (styles?.spacingMedium ?? 16.0) : (bottomInset + (styles?.spacingSmall ?? 8.0)),
          ),
          child: Column(
            mainAxisSize: _isFullScreenTimer ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (_isFullScreenTimer && timerFieldInfo != null) ...[
                DurationTimerCard(
                  fieldLabel: timerFieldInfo.label,
                  accentColor: accentColor,
                  initialMinutes: _evaluate(_expressions[timerFieldInfo.index] ?? ''),
                  controller: _timerController,
                  onFlooredMinutesChanged: (floored) {
                    setState(() {
                      _expressions[timerFieldInfo.index] = '$floored';
                      _durationHrExprs.remove(timerFieldInfo.index);
                      _durationMinExprs.remove(timerFieldInfo.index);
                      _recomputeFormulas();
                    });
                  },
                ),
                const SizedBox(height: 10),
              ],
              // Scrollable Content Area: Header, Name, Notes, Tags, Parents, Children, Field Tabs, Value Display
              Flexible(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Non-numeric top section (tapping here dismisses numpad)
                      GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          if (_showNumpad) {
                            setState(() => _showNumpad = false);
                          }
                          if (!_hideTitleSuggestions) {
                            setState(() => _hideTitleSuggestions = true);
                          }
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SizedBox(width: 8),
                    // Template Name & Subtitle
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AutoScrollText(
                            text: widget.template.name,
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          if (isEditingRepetitive || isEditing || isEditingScheduled)
                            Text(
                              isEditingRepetitive
                                  ? 'Edit Repetitive Schedule'
                                  : isEditingScheduled
                                      ? (widget.existingScheduledLog!.installmentIndex != null
                                          ? 'Scheduled Installment #${widget.existingScheduledLog!.installmentIndex} • Due ${_formatDateOnly(_selectedTime)}'
                                          : 'Scheduled Log • Due ${_formatDateOnly(_selectedTime)}')
                                      : 'Edit Log Entry',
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
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.access_time, size: 13, color: colorScheme.onSurfaceVariant),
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
                    if (isEditing || isEditingScheduled) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        key: const Key('copy_log_button'),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                        icon: Icon(Icons.content_copy_rounded, color: colorScheme.onSurfaceVariant, size: 20),
                        tooltip: 'Duplicate Log (Now)',
                        onPressed: _copyLog,
                      ),
                    ],
                    if (isEditing || isEditingRepetitive || isEditingScheduled) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        key: const Key('delete_log_button'),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                        icon: Icon(Icons.delete_outline, color: colorScheme.error, size: 22),
                        tooltip: isEditingRepetitive ? 'Cancel Schedule' : 'Delete Entry',
                        onPressed: _confirmDelete,
                      ),
                    ],
                    if (!isEditing && !isEditingRepetitive && !isEditingScheduled) ...[
                      const SizedBox(width: 4),
                      // Close Button
                      IconButton(
                        key: const Key('close_sheet_button'),
                        icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant, size: 20),
                        onPressed: _handleBackPress,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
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
                    if (_hideTitleSuggestions && _selectedSuggestionTitle != _logNameController.text.trim()) {
                      setState(() => _hideTitleSuggestions = false);
                    }
                  },
                  onSubmitted: (_) {
                    FocusScope.of(context).unfocus();
                    setState(() => _hideTitleSuggestions = true);
                  },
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
                                _selectedSuggestionTitle = null;
                                _hideTitleSuggestions = false;
                              });
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) {
                    if (_selectedSuggestionTitle != null && val.trim() != _selectedSuggestionTitle) {
                      _selectedSuggestionTitle = null;
                    }
                    if (_hideTitleSuggestions) {
                      _hideTitleSuggestions = false;
                    }
                    setState(() {});
                  },
                ),
              ),

              if (titleSuggestions.isNotEmpty) ...[
                const SizedBox(height: 4),
                Container(
                  key: const Key('title_suggestions_list'),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 14.0),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 14.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < titleSuggestions.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              thickness: 0.5,
                              color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                              indent: 38,
                            ),
                          InkWell(
                            key: Key('title_suggestion_${titleSuggestions[i].name!.trim()}'),
                            onTap: () => _applyTitleSuggestion(titleSuggestions[i]),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.history,
                                    size: 16,
                                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      titleSuggestions[i].name!.trim(),
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurface,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    key: Key('copy_suggestion_${titleSuggestions[i].name!.trim()}'),
                                    icon: Icon(Icons.content_copy_rounded, size: 16, color: colorScheme.primary),
                                    tooltip: 'Copy Log',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _applyCopySuggestion(titleSuggestions[i]),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.north_west,
                                    size: 14,
                                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],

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
                      setState(() {
                        _showNotes = true;
                        _hideTitleSuggestions = true;
                      });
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
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    minLines: 1,
                    maxLines: null,
                    onTap: () {
                      if (_showNumpad) {
                        setState(() => _showNumpad = false);
                      }
                    },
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

              // Side-by-side Action Row: Repetitive Log & Add Sub-Log
              if (showSideBySideRow)
                _buildRepetitiveAndSubLogActionRow(context, accentColor, styles),

              // Child Logs Section (for session/grouped tracking)
              if (shouldShowChildLogs) ...[
                _buildChildLogsSection(context, accentColor),
              ],

              // Repetitive Log Section (when enabled or editing repetitive schedule)
              if (shouldShowRepetitive) ...[
                _buildRepetitiveLogSection(context, accentColor, styles),
              ],
            ],
          ),
        ),

              // If multi-field template, show field selector tabs
              if (visibleFields.length > 1) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    controller: _fieldTabsScrollController,
                    scrollDirection: Axis.horizontal,
                    itemCount: visibleFields.length,
                    separatorBuilder: (_, index) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final field = visibleFields[idx];
                      final tabKey = _fieldTabKeys.putIfAbsent(field.index, () => GlobalKey());
                      final isSelected = field.index == _activeFieldIndex;
                      final fieldVal = _evaluate(_expressions[field.index] ?? '');
                      final valText = fieldVal != null
                          ? ' (${field.isDuration ? DurationUtils.formatMinutes(fieldVal) : _formatNumber(fieldVal)})'
                          : '';
                      final hasFormula = _formulas.containsKey(field.index);
                      final isAuto = hasFormula && !_manuallyOverridden.contains(field.index);
                      final fxTag = !field.isEditable
                          ? ''
                          : (isAuto ? ' [fx]' : (hasFormula ? ' [fx*]' : ''));

                      return KeyedSubtree(
                        key: tabKey,
                        child: ChoiceChip(
                          showCheckmark: false,
                          avatar: !field.isEditable
                              ? Icon(Icons.lock_outline, size: 14, color: isSelected ? accentColor : colorScheme.onSurfaceVariant)
                              : null,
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
                              if (!field.isEditable) {
                                _showNumpad = false;
                              } else if (_showNumpad) {
                                _hideTitleSuggestions = true;
                              }
                            });
                            _scrollToActiveField();
                            if (_showNumpad && field.isEditable) {
                              _scrollToBottom();
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],

              if (visibleFields.isNotEmpty) ...[
                const SizedBox(height: 14),
                GestureDetector(
                  key: const Key('numeric_value_display'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _activeFieldInfo.isEditable ? _openNumpad : null,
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
                        if (!_activeFieldInfo.isEditable)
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
                                  Icon(Icons.lock_outline, size: 14, color: accentColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    activeFormulaText.isNotEmpty
                                        ? 'Auto: $activeFormulaText'
                                        : 'Auto-calculated (non-editable)',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: accentColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else if (_formulas.containsKey(_activeFieldIndex))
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
                        if (hasExpression && !_activeFieldInfo.isDuration)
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
                        if (_activeFieldInfo.isDuration) ...[
                          Builder(
                            builder: (context) {
                              _ensureDurationParts(_activeFieldIndex);
                              final hStr = _durationHrExprs[_activeFieldIndex] ?? '';
                              final mStr = _durationMinExprs[_activeFieldIndex] ?? '';
                              final hrSelected = _showNumpad && !_editingDurationMinutes;
                              final minSelected = _showNumpad && _editingDurationMinutes;

                              Widget buildUnitBox({
                                required Key boxKey,
                                required String valueText,
                                required bool isEmpty,
                                required String unitLabel,
                                required bool isSelected,
                                required VoidCallback onTap,
                              }) {
                                return GestureDetector(
                                  key: boxKey,
                                  behavior: HitTestBehavior.opaque,
                                  onTap: onTap,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? accentColor.withValues(alpha: 0.14)
                                          : colorScheme.surface.withValues(alpha: 0.55),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isSelected
                                            ? accentColor
                                            : colorScheme.outlineVariant.withValues(alpha: 0.45),
                                        width: isSelected ? 2.0 : 1.0,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          valueText,
                                          style: theme.textTheme.headlineLarge?.copyWith(
                                            fontSize: 36,
                                            fontWeight: FontWeight.bold,
                                            color: isEmpty
                                                ? colorScheme.onSurface.withValues(alpha: 0.3)
                                                : colorScheme.onSurface,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          unitLabel,
                                          style: theme.textTheme.titleMedium?.copyWith(
                                            color: isSelected ? accentColor : colorScheme.onSurfaceVariant,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }

                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  buildUnitBox(
                                    boxKey: const Key('duration_hr_selector'),
                                    valueText: hStr.isEmpty ? '0' : hStr,
                                    isEmpty: hStr.isEmpty,
                                    unitLabel: 'hr',
                                    isSelected: hrSelected,
                                    onTap: () {
                                      AppHaptics.selection();
                                      setState(() => _editingDurationMinutes = false);
                                      _openNumpad();
                                    },
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Text(
                                      ':',
                                      style: theme.textTheme.headlineMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  buildUnitBox(
                                    boxKey: const Key('duration_min_selector'),
                                    valueText: mStr.isEmpty ? '00' : mStr,
                                    isEmpty: mStr.isEmpty,
                                    unitLabel: 'min',
                                    isSelected: minSelected,
                                    onTap: () {
                                      AppHaptics.selection();
                                      setState(() => _editingDurationMinutes = true);
                                      _openNumpad();
                                    },
                                  ),
                                  if (!_isFullScreenTimer && _activeFieldInfo.isEditable) ...[
                                    const SizedBox(width: 10),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: accentColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: accentColor.withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: IconButton(
                                        key: const Key('open_duration_timer_button'),
                                        tooltip: 'Open Full-Screen Timer',
                                        icon: Icon(
                                          Icons.timer_outlined,
                                          color: accentColor,
                                        ),
                                        onPressed: _openFullScreenTimer,
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ] else ...[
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
                        ],
                        if (!_showNumpad && _activeFieldInfo.isEditable) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _activeFieldInfo.isDuration
                                    ? Icons.schedule_rounded
                                    : Icons.edit_outlined,
                                size: 12,
                                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Tap to edit numeric value',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                  ),
                                  overflow: TextOverflow.ellipsis,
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

                  ],
                ),
              ),
            ),

            // Fixed / Docked Numpad (attached to bottom of screen at all times when open)
            if (visibleFields.isNotEmpty && _showNumpad) ...[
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
                onPressed: () {
                  if (_showNumpad) {
                    setState(() => _showNumpad = false);
                  }
                  _onConfirm();
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      isEditingRepetitive
                          ? 'Update Schedule'
                          : (isEditing || isEditingScheduled ? 'Save Changes' : 'Confirm'),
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
  ),
);

    if (_isFullScreenTimer) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _handleBackPress,
          ),
          title: Row(
            children: [
              Text(widget.template.icon ?? '📁', style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.template.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              key: const Key('timer_apply_return_button'),
              onPressed: () {
                AppHaptics.confirm();
                _safePop(_buildDraftResult());
              },
              child: const Text('Apply'),
            ),
          ],
        ),
        body: bodyContent,
      );
    }
    return bodyContent;
  }

  Future<void> _loadRelations() async {
    if (!mounted) return;
    try {
      if (widget.initialChildLogs != null || widget.initialParentLogs != null) {
        if (mounted) {
          setState(() {
            if (widget.initialChildLogs != null) {
              _childLogs = List.from(widget.initialChildLogs!);
            }
            if (widget.initialParentLogs != null) {
              _parentLogs = List.from(widget.initialParentLogs!);
            }
          });
        }
        return;
      }
      final db = context.read<LogsBloc>().database;
      if (widget.existingLog != null) {
        final logId = widget.existingLog!.id;
        final children = await db.getChildLogsForParent(logId);
        final parents = await db.getParentLogsForChild(logId);
        RepetitiveLog? repParent;
        if (widget.existingLog!.repetitiveLogId != null) {
          repParent = await (db.select(db.repetitiveLogs)..where((r) => r.id.equals(widget.existingLog!.repetitiveLogId!))).getSingleOrNull();
        }
        if (mounted) {
          setState(() {
            _childLogs = children;
            _parentLogs = parents;
            _parentRepetitiveLog = repParent;
          });
        }
      } else if (widget.existingScheduledLog != null) {
        final schedId = widget.existingScheduledLog!.id;
        RepetitiveLog? repParent;
        if (widget.existingScheduledLog!.repetitiveLogId != null) {
          repParent = await (db.select(db.repetitiveLogs)..where((r) => r.id.equals(widget.existingScheduledLog!.repetitiveLogId!))).getSingleOrNull();
        }
        ScheduledLog? parentSched;
        if (widget.existingScheduledLog!.parentLogId != null) {
          parentSched = await (db.select(db.scheduledLogs)
                ..where((s) => s.id.equals(widget.existingScheduledLog!.parentLogId!)))
              .getSingleOrNull();
        }
        final childScheduled = await (db.select(db.scheduledLogs)..where((s) => s.parentLogId.equals(schedId))).get();
        Log schedToLog(ScheduledLog s) => Log(
          id: s.id,
          templateId: s.templateId,
          parentLogId: s.parentLogId,
          repetitiveLogId: s.repetitiveLogId,
          installmentIndex: s.installmentIndex,
          childCount: s.childCount,
          logTime: s.scheduledDate,
          createdAt: s.createdAt,
          updatedAt: s.updatedAt,
          name: s.name,
          numeric1: s.numeric1,
          numeric2: s.numeric2,
          numeric3: s.numeric3,
          numeric4: s.numeric4,
          numeric5: s.numeric5,
          numeric6: s.numeric6,
          numeric7: s.numeric7,
          numeric8: s.numeric8,
          numeric9: s.numeric9,
          numeric10: s.numeric10,
          string1: s.string1,
          string2: s.string2,
          string3: s.string3,
          tag1: s.tag1,
          tag2: s.tag2,
          tag3: s.tag3,
          tag4: s.tag4,
          tag5: s.tag5,
          tag6: s.tag6,
          tag7: s.tag7,
          tag8: s.tag8,
          tag9: s.tag9,
          tag10: s.tag10,
          metadataJson: s.metadataJson,
        );
        final childAsLogs = childScheduled.map(schedToLog).toList();
        if (mounted) {
          setState(() {
            _parentRepetitiveLog = repParent;
            _parentScheduledLog = parentSched;
            _parentLogs = parentSched != null ? [schedToLog(parentSched)] : [];
            _childScheduledLogs = childScheduled;
            _childLogs = childAsLogs;
          });
        }
      } else if (isEditingRepetitive) {
        final repId = widget.existingRepetitiveLog!.id;
        final sched = await db.getScheduledLogsForRepetitive(repId);
        if (mounted) {
          setState(() {
            _repScheduledLogs = sched;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _refreshParentState() async {
    if (!mounted || !isEditing) return;
    try {
      final db = context.read<LogsBloc>().database;
      final logId = widget.existingLog!.id;
      await db.recalculateParentGroup(logId);
      final updatedParent = await (db.select(db.logs)..where((l) => l.id.equals(logId))).getSingleOrNull();
      final children = await db.getChildLogsForParent(logId);
      final parents = await db.getParentLogsForChild(logId);

      if (mounted) {
        setState(() {
          _childLogs = [...children, ..._stagedChildLogs];
          _parentLogs = parents;
          if (_childLogs.isNotEmpty) {
            _showChildLogs = true;
          }
          if (updatedParent != null) {
            if (updatedParent.numeric1 != null) _expressions[1] = _formatNumber(updatedParent.numeric1!);
            if (updatedParent.numeric2 != null) _expressions[2] = _formatNumber(updatedParent.numeric2!);
            if (updatedParent.numeric3 != null) _expressions[3] = _formatNumber(updatedParent.numeric3!);
            if (updatedParent.numeric4 != null) _expressions[4] = _formatNumber(updatedParent.numeric4!);
            if (updatedParent.numeric5 != null) _expressions[5] = _formatNumber(updatedParent.numeric5!);
            if (updatedParent.numeric6 != null) _expressions[6] = _formatNumber(updatedParent.numeric6!);
            if (updatedParent.numeric7 != null) _expressions[7] = _formatNumber(updatedParent.numeric7!);
            if (updatedParent.numeric8 != null) _expressions[8] = _formatNumber(updatedParent.numeric8!);
            if (updatedParent.numeric9 != null) _expressions[9] = _formatNumber(updatedParent.numeric9!);
            if (updatedParent.numeric10 != null) _expressions[10] = _formatNumber(updatedParent.numeric10!);
          }
        });
      }
    } catch (_) {}
  }

  /// Recalculates category aggregations in real-time when child logs are added or removed in preview.
  void _recalculateAggregations() {
    final allChildren = [..._childLogs, ..._stagedChildLogs];
    final sameCategoryChildren = allChildren.where((c) => c.templateId == widget.template.id).toList();
    if (sameCategoryChildren.isEmpty) return;

    Map<String, dynamic> aggregations = {};
    final configJson = widget.template.fieldsConfigJson;
    if (configJson != null && configJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(configJson) as Map<String, dynamic>;
        if (decoded.containsKey('aggregations') && decoded['aggregations'] is Map) {
          aggregations = Map<String, dynamic>.from(decoded['aggregations'] as Map);
        }
      } catch (_) {}
    }

    double? aggregateField(int index, List<double?> values) {
      final valid = values.whereType<double>().toList();
      if (valid.isEmpty) return null;
      final aggRule = (aggregations['numeric$index'] ?? 'SUM').toString().toUpperCase();
      switch (aggRule) {
        case 'AVG':
          return valid.reduce((a, b) => a + b) / valid.length;
        case 'MIN':
          return valid.reduce((a, b) => a < b ? a : b);
        case 'MAX':
          return valid.reduce((a, b) => a > b ? a : b);
        case 'COUNT':
          return valid.length.toDouble();
        case 'LAST':
          return valid.last;
        case 'SUM':
        default:
          return valid.reduce((a, b) => a + b);
      }
    }

    double? getChildNumeric(Log c, int index) {
      switch (index) {
        case 1:
          return c.numeric1;
        case 2:
          return c.numeric2;
        case 3:
          return c.numeric3;
        case 4:
          return c.numeric4;
        case 5:
          return c.numeric5;
        case 6:
          return c.numeric6;
        case 7:
          return c.numeric7;
        case 8:
          return c.numeric8;
        case 9:
          return c.numeric9;
        case 10:
          return c.numeric10;
        default:
          return null;
      }
    }

    setState(() {
      for (int i = 1; i <= 10; i++) {
        final agg = aggregateField(i, sameCategoryChildren.map((c) => getChildNumeric(c, i)).toList());
        if (agg != null) {
          _expressions[i] = _formatNumber(agg);
        }
      }
      _recomputeFormulas();
    });
  }

  Future<void> _pickExistingChildLogs() async {
    final currentIds = isEditing
        ? _childLogs.map((c) => c.id).toSet()
        : _pendingChildLogIds;

    final allowedIds = FormulaEvaluator.parseAllowedChildCategoriesFromConfig(widget.template.fieldsConfigJson);

    final selected = await LogsScreen.showPicker(
      context,
      parentLogId: isEditing ? widget.existingLog!.id : 'temp_new_parent',
      initialSelectedLogIds: currentIds,
      allowedTemplateIds: allowedIds,
    );

    if (selected == null || !mounted) return;

    if (isEditing) {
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
      final db = context.read<LogsBloc>().database;
      final selectedLogs = await (db.select(db.logs)..where((l) => l.id.isIn(selected))).get();
      setState(() {
        _pendingChildLogIds.clear();
        _pendingChildLogIds.addAll(selected);
        _childLogs = [..._stagedChildLogs, ...selectedLogs];
      });
      _recalculateAggregations();
    }
  }

  Future<void> _createNewChildLog() async {
    final templatesBloc = _findTemplatesBloc(context);
    final allTemplates = templatesBloc?.state.templates ?? [widget.template];
    final allowedIds = FormulaEvaluator.parseAllowedChildCategoriesFromConfig(widget.template.fieldsConfigJson);
    final rawTemplates = allowedIds != null
        ? allTemplates.where((t) => allowedIds.contains(t.id)).toList()
        : allTemplates;
    final templates = CategoryOrderService.sortTemplates<Template>(
      templates: rawTemplates,
      getId: (t) => t.id,
    );

    if (templates.isEmpty) {
      AppNotification.showError(context, 'No allowed categories for child logs.');
      return;
    }

    Template? selectedTemplate;

    if (templates.length <= 1) {
      selectedTemplate = templates.first;
    } else {
      selectedTemplate = await CategoryPickerModal.show(
        context,
        templates: templates,
        title: 'Choose Category for Sub-Log',
      );
    }

    if (selectedTemplate == null || !mounted) return;

    await QuickLogBottomSheet.show(
      context,
      template: selectedTemplate,
      parentLogId: isEditing ? widget.existingLog?.id : null,
      onSaveCustom: (stagedLog) {
        setState(() {
          if (!_childLogs.any((c) => c.id == stagedLog.id)) {
            _childLogs.add(stagedLog);
          }
          if (!_stagedChildLogs.any((c) => c.id == stagedLog.id)) {
            _stagedChildLogs.add(stagedLog);
          }
        });
        _recalculateAggregations();
      },
    );

    if (isEditing) {
      await _refreshParentState();
    }
  }

  Future<void> _detachChild(String childId) async {
    if (_stagedChildLogs.any((c) => c.id == childId)) {
      setState(() {
        _stagedChildLogs.removeWhere((c) => c.id == childId);
        _childLogs.removeWhere((c) => c.id == childId);
      });
      _recalculateAggregations();
      return;
    }

    if (isEditing) {
      final db = context.read<LogsBloc>().database;
      await db.detachChildLog(parentLogId: widget.existingLog!.id, childLogId: childId);
      await _refreshParentState();
      if (mounted) {
        AppNotification.show(context, 'Sub-log detached');
      }
    } else {
      setState(() {
        _pendingChildLogIds.remove(childId);
        _childLogs.removeWhere((c) => c.id == childId);
      });
      _recalculateAggregations();
    }
  }

  Future<void> _deleteChild(Log childLog) async {
    if (_stagedChildLogs.any((c) => c.id == childLog.id)) {
      setState(() {
        _stagedChildLogs.removeWhere((c) => c.id == childLog.id);
        _childLogs.removeWhere((c) => c.id == childLog.id);
      });
      _recalculateAggregations();
      return;
    }

    if (_pendingChildLogIds.contains(childLog.id)) {
      setState(() {
        _pendingChildLogIds.remove(childLog.id);
        _childLogs.removeWhere((c) => c.id == childLog.id);
      });
      _recalculateAggregations();
      return;
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Sub-Log?'),
        content: const Text(
          'Are you sure you want to permanently delete this sub-log?',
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
      if (widget.existingScheduledLog != null) {
        context.read<LogsBloc>().add(DeleteScheduledLogRequested(childLog.id));
      } else {
        context.read<LogsBloc>().add(DeleteLogRequested(logId: childLog.id));
      }
      await Future.delayed(const Duration(milliseconds: 150));
      if (isEditing) {
        await _refreshParentState();
      } else {
        setState(() {
          _pendingChildLogIds.remove(childLog.id);
          _childLogs.removeWhere((c) => c.id == childLog.id);
        });
        _recalculateAggregations();
      }
    }
  }

  Future<void> _detachFromParent(String parentLogId) async {
    if (!isEditing) return;
    final db = context.read<LogsBloc>().database;
    await db.detachChildLog(parentLogId: parentLogId, childLogId: widget.existingLog!.id);
    await _loadRelations();
    if (mounted) {
      context.read<LogsBloc>().add(const LoadLogsRequested());
      AppNotification.show(context, 'Detached from group');
    }
  }

  void _openAddChildMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      enableDrag: false,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Create New'),
              onTap: () {
                Navigator.of(ctx).pop();
                _createNewChildLog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_check_rounded),
              title: const Text('Add Existing'),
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
    if (_parentLogs.isEmpty && _parentRepetitiveLog == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final templatesBloc = _findTemplatesBloc(context);
    final templates = templatesBloc?.state.templates ?? [widget.template];
    final templateMap = {for (final t in templates) t.id: t};

    final totalCount = _parentLogs.length + (_parentRepetitiveLog != null ? 1 : 0);
    final sectionTitle = totalCount > 1 ? 'Groups' : 'Group';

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
            children: [
              Icon(Icons.folder_shared_outlined, size: 16, color: colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                sectionTitle,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_parentRepetitiveLog != null) ...[
            Builder(builder: (ctx) {
              final rep = _parentRepetitiveLog!;
              final parentTemplate = templateMap[rep.templateId];
              final repName = rep.name?.isNotEmpty == true
                  ? rep.name!
                  : (parentTemplate?.name ?? 'Repetitive Schedule');
              final repIcon = parentTemplate?.icon ?? '🔁';
              final repAccent = parentTemplate?.colorSeed != null
                  ? Color(parentTemplate!.colorSeed!)
                  : colorScheme.primary;

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  if (parentTemplate != null) {
                    QuickLogBottomSheet.show(
                      context,
                      template: parentTemplate,
                      existingRepetitiveLog: rep,
                    );
                  }
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: repAccent.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: repAccent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(repIcon, style: const TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              repName,
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Repeats ${rep.frequency} • Next ${_formatUpcomingDate(rep.nextDueDate)}',
                              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 20, color: colorScheme.onSurfaceVariant),
                    ],
                  ),
                ),
              );
            }),
          ],
          ..._parentLogs.map((parent) {
            final parentTemplate = templateMap[parent.templateId];
            final parentName = parent.name?.isNotEmpty == true
                ? parent.name!
                : (parentTemplate?.name ?? 'Parent Group');
            final parentIcon = parentTemplate?.icon ?? '📁';
            final parentAccent = parentTemplate?.colorSeed != null
                ? Color(parentTemplate!.colorSeed!)
                : colorScheme.primary;

            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                if (parentTemplate != null) {
                  if (isEditingScheduled && _parentScheduledLog?.id == parent.id) {
                    QuickLogBottomSheet.show(
                      context,
                      template: parentTemplate,
                      existingScheduledLog: _parentScheduledLog,
                    ).then((_) => _loadRelations());
                  } else {
                    QuickLogBottomSheet.show(
                      context,
                      template: parentTemplate,
                      existingLog: parent,
                    );
                  }
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: parentAccent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: parentAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(parentIcon, style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                    const SizedBox(width: 10),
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
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRepetitiveAndSubLogActionRow(
    BuildContext context,
    Color accentColor,
    AppStyles? styles,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final radius = styles?.radiusSmall ?? 14.0;
    final isChildOfAnother = widget.parentLogId != null ||
        widget.existingLog?.parentLogId != null ||
        widget.existingScheduledLog?.parentLogId != null ||
        widget.existingLog?.repetitiveLogId != null ||
        widget.existingScheduledLog?.repetitiveLogId != null ||
        _parentLogs.isNotEmpty ||
        _parentRepetitiveLog != null;

    if (isChildOfAnother) {
      return const SizedBox.shrink();
    }

    final canRepetitive = !isEditing && !isEditingScheduled && !isEditingRepetitive;

    if (!canRepetitive) {
      return Padding(
        padding: const EdgeInsets.only(top: 10.0, bottom: 4.0),
        child: Row(
          children: [
            Expanded(
              child: Material(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radius),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(radius),
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    setState(() {
                      _showNumpad = false;
                      _showChildLogs = true;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8.5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.account_tree_outlined,
                          size: 16,
                          color: accentColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Add Sub-Log',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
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
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10.0, bottom: 4.0),
      child: Row(
        children: [
          // 1. Repetitive Log Button
          Expanded(
            child: Material(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: InkWell(
                key: const Key('toggle_repetitive_button'),
                borderRadius: BorderRadius.circular(radius),
                onTap: () {
                  FocusScope.of(context).unfocus();
                  setState(() {
                    _showNumpad = false;
                    _showRepetitionValidation = false;
                    _isRepetitive = true;
                    _dayOfWeek ??= _selectedTime.weekday;
                    if (_selectedDaysOfWeek.isEmpty) {
                      _selectedDaysOfWeek.add(_selectedTime.weekday);
                    }
                    _dayOfMonth ??= (_selectedTime.day <= 28 ? _selectedTime.day : 28);
                    _monthOfYear ??= _selectedTime.month;
                    _scheduledTime ??= TimeOfDay(hour: _selectedTime.hour, minute: _selectedTime.minute);
                    _updateRepetitiveSelectedTime();
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8.5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.repeat_rounded,
                        size: 16,
                        color: accentColor,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Repetitive Log',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 2. Add Sub-Log Button
          Expanded(
            child: Material(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(radius),
                onTap: () {
                  FocusScope.of(context).unfocus();
                  setState(() {
                    _showNumpad = false;
                    _showChildLogs = true;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8.5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.account_tree_outlined,
                        size: 16,
                        color: accentColor,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Add Sub-Log',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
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
    );
  }

  Widget _buildChildLogsSection(BuildContext context, Color accentColor) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final templatesBloc = _findTemplatesBloc(context);
    final templates = templatesBloc?.state.templates ?? [widget.template];
    final templateMap = {for (final t in templates) t.id: t};

    if (isEditingRepetitive) {
      final leftCount = _repScheduledLogs.length;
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
              children: [
                Icon(Icons.layers_rounded, size: 16, color: accentColor),
                const SizedBox(width: 6),
                Text(
                  'Remaining ($leftCount)',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._repScheduledLogs.take(_repInstallmentsVisibleCount).map((sched) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    AppNotification.show(
                      context,
                      'Edit this repetitive schedule to modify its occurrences',
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.schedule_rounded, size: 16, color: accentColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            sched.installmentIndex != null
                                ? 'Installment #${sched.installmentIndex}'
                                : (sched.name ?? 'Installment'),
                            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Due ${_formatDateOnly(sched.scheduledDate)}',
                          style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            if (_repScheduledLogs.length > _repInstallmentsVisibleCount)
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _repInstallmentsVisibleCount += 5;
                    });
                  },
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                  label: Text(
                    'Load ${(_repScheduledLogs.length - _repInstallmentsVisibleCount).clamp(1, 5)} more',
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final displayCount = (isEditing || isEditingScheduled || _stagedChildLogs.isNotEmpty || _childLogs.isNotEmpty)
        ? _childLogs.length
        : _pendingChildLogIds.length;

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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    ),
                    icon: const Icon(Icons.add, size: 14),
                    label: const Text('Add Sub-Log', style: TextStyle(fontSize: 12)),
                    onPressed: () => _openAddChildMenu(context),
                  ),
                  if (displayCount == 0 && !isEditing && _stagedChildLogs.isEmpty) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Hide Sub-logs',
                      icon: Icon(Icons.close, size: 16, color: colorScheme.onSurfaceVariant),
                      onPressed: () {
                        setState(() {
                          _showChildLogs = false;
                        });
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
          if (displayCount > 0) ...[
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
                    if (isEditingScheduled) {
                      final sched = _childScheduledLogs.where((s) => s.id == child.id).firstOrNull;
                      if (sched != null && childTemplate != null) {
                        QuickLogBottomSheet.show(
                          context,
                          template: childTemplate,
                          existingScheduledLog: sched,
                        ).then((_) => _loadRelations());
                      }
                    } else {
                      EditLogBottomSheet.show(context, log: child, template: childTemplate)
                          .then((_) => _refreshParentState());
                    }
                  },
                  trailing: PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, size: 18, color: colorScheme.onSurfaceVariant),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onSelected: (action) {
                      if (action == 'edit') {
                        if (isEditingScheduled) {
                          final sched = _childScheduledLogs.where((s) => s.id == child.id).firstOrNull;
                          if (sched != null && childTemplate != null) {
                            QuickLogBottomSheet.show(
                              context,
                              template: childTemplate,
                              existingScheduledLog: sched,
                            ).then((_) => _loadRelations());
                          }
                        } else {
                          EditLogBottomSheet.show(context, log: child, template: childTemplate)
                              .then((_) => _refreshParentState());
                        }
                      } else if (action == 'detach') {
                        _detachChild(child.id);
                      } else if (action == 'delete') {
                        _deleteChild(child);
                      }
                    },
                    itemBuilder: (context) {
                      final isStagedNewChild = _stagedChildLogs.any((c) => c.id == child.id);
                      final isCreateMode = !isEditing && !isEditingScheduled;

                      if (isCreateMode && isStagedNewChild) {
                        return [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit Log')]),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(children: [Icon(Icons.delete_outline, size: 16, color: colorScheme.error), SizedBox(width: 8), Text('Delete Log', style: TextStyle(color: colorScheme.error))]),
                          ),
                        ];
                      }

                      if (isCreateMode) {
                        return [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit Log')]),
                          ),
                          const PopupMenuItem(
                            value: 'detach',
                            child: Row(children: [Icon(Icons.link_off_rounded, size: 16), SizedBox(width: 8), Text('Remove from Group')]),
                          ),
                        ];
                      }

                      return [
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
                      ];
                    },
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildRepetitiveLogSection(
    BuildContext context,
    Color accentColor,
    AppStyles? styles,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countVal = int.tryParse(_countController.text.trim());
    final hasDuration = (countVal != null && countVal > 0) || _tillDate != null;
    final isDurationMissing = _showRepetitionValidation && !hasDuration;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        if (_showNumpad) {
          setState(() => _showNumpad = false);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDurationMissing
                ? colorScheme.error.withValues(alpha: 0.7)
                : accentColor.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.repeat_rounded,
                          size: 16,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Repetitive Schedule',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                            Text(
                              RepetitionCalculator.formatScheduleDescription(
                                frequency: _frequency,
                                dayOfWeek: _dayOfWeek,
                                dayOfMonth: _dayOfMonth,
                                monthOfYear: _monthOfYear,
                                daysOfWeek: _frequency == RepetitionFrequency.selectedDays
                                    ? (_selectedDaysOfWeek.toList()..sort())
                                    : null,
                                time: _scheduledTime,
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isEditingRepetitive)
                  IconButton(
                    key: const Key('cancel_repetitive_button'),
                    tooltip: 'Remove Schedule',
                    icon: Icon(Icons.close, size: 16, color: colorScheme.onSurfaceVariant),
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        _isRepetitive = false;
                        _showNumpad = false;
                        _countController.clear();
                        _tillDate = null;
                        _showRepetitionValidation = false;
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
                    // Frequency & Schedule in same row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Frequency Dropdown
                        Expanded(
                          flex: 5,
                          child: DropdownButtonFormField<RepetitionFrequency>(
                            key: ValueKey('freq_$_frequency'),
                            initialValue: _frequency,
                            decoration: InputDecoration(
                              labelText: 'Frequency',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            items: const [
                              DropdownMenuItem(value: RepetitionFrequency.daily, child: Text('Daily')),
                              DropdownMenuItem(value: RepetitionFrequency.alternateDays, child: Text('Alternate Days')),
                              DropdownMenuItem(value: RepetitionFrequency.weekly, child: Text('Weekly')),
                              DropdownMenuItem(value: RepetitionFrequency.selectedDays, child: Text('Selected Days')),
                              DropdownMenuItem(value: RepetitionFrequency.monthly, child: Text('Monthly')),
                              DropdownMenuItem(value: RepetitionFrequency.yearly, child: Text('Yearly')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                _onFrequencyChanged(val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Frequency-specific schedule selector matching settings UI
                        Expanded(
                          flex: 5,
                          child: _buildRepetitiveScheduleSelector(context, theme, colorScheme),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                    // Linked Count <-> Till Date
                      Text(
                        'Duration / Repetitions *',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDurationMissing ? colorScheme.error : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Count field
                          Expanded(
                            flex: 1,
                            child: TextField(
                              controller: _countController,
                              keyboardType: TextInputType.number,
                              onTap: () {
                                if (_showNumpad) {
                                  setState(() => _showNumpad = false);
                                }
                              },
                              decoration: InputDecoration(
                                labelText: 'Count *',
                                hintText: 'e.g. 12',
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                enabledBorder: isDurationMissing
                                    ? OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
                                      )
                                    : null,
                                suffixText: 'times',
                              ),
                              onChanged: (val) {
                                _onCountChanged(val);
                                if (_showRepetitionValidation && int.tryParse(val.trim()) != null && int.tryParse(val.trim())! > 0) {
                                  setState(() => _showRepetitionValidation = false);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Till date button
                          Expanded(
                            flex: 1,
                            child: InkWell(
                              onTap: () {
                                if (_showNumpad) {
                                  setState(() => _showNumpad = false);
                                }
                                FocusScope.of(context).unfocus();
                                _pickTillDate();
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: isDurationMissing ? colorScheme.error : colorScheme.outline,
                                    width: isDurationMissing ? 1.5 : 1.0,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.event, size: 16, color: isDurationMissing ? colorScheme.error : accentColor),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Till Date',
                                            style: theme.textTheme.labelSmall?.copyWith(
                                              fontSize: 10,
                                              color: isDurationMissing ? colorScheme.error : null,
                                            ),
                                          ),
                                          Text(
                                            _tillDate != null ? _formatDateOnly(_tillDate!) : 'Select end date',
                                            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (isDurationMissing) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Please specify repetition count or end date',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.error,
                            fontSize: 11,
                          ),
                        ),
                      ],
          ],
        ),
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
      key: const Key('quick_log_numpad'),
      children: keypadLayout.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Row(
            children: row.map((key) {
              final isOperator = key == '+' || key == '−' || key == '×' || key == '÷';
              final isAction = key == '⌫' || key == 'C';
              final isTick = key == '✓' || key == 'OK';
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
                        key: isTick ? const Key('numpad_tick_button') : null,
                        borderRadius: BorderRadius.circular(radius),
                        onTap: () => _onKeyPress(key),
                        onLongPress: key == '⌫'
                            ? () {
                                AppHaptics.confirm();
                                _onKeyPress('C');
                              }
                            : null,
                        child: Center(
                          child: key == '⌫'
                              ? Icon(Icons.backspace_outlined, size: 20, color: textColor)
                              : isTick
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
              ..._selectedTags.map((tagName) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: FilterChip(
                    showCheckmark: false,
                    selected: true,
                    avatar: const Text('🏷️', style: TextStyle(fontSize: 13)),
                    label: Text(tagName),
                    selectedColor: accentColor.withValues(alpha: 0.22),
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
            .where((t) => t.templateId.trim().toLowerCase() == targetTemplateId.toLowerCase() && !_isSystemTag(t))
            .toList();

        final wasImported = widget.existingLog != null &&
            [
              widget.existingLog!.tag1,
              widget.existingLog!.tag2,
              widget.existingLog!.tag3,
              widget.existingLog!.tag4,
              widget.existingLog!.tag5
            ].any((t) => t != null && t.trim().toLowerCase() == 'imported');

        final wasRepetitive = widget.existingLog != null &&
            [
              widget.existingLog!.tag1,
              widget.existingLog!.tag2,
              widget.existingLog!.tag3,
              widget.existingLog!.tag4,
              widget.existingLog!.tag5
            ].any((t) => t != null && t.trim().toLowerCase() == 'repetitive');

        // System tags ('Repetitive', 'Imported') always come first and cannot be removed/reordered
        final systemTags = <String>[];
        if (isEditingRepetitive || _isRepetitive || wasRepetitive) {
          systemTags.add('Repetitive');
        }
        if (wasImported && !systemTags.contains('Imported')) {
          systemTags.add('Imported');
        }

        // Selected user tags in exact _selectedTags custom order
        final userSelectedTagInfos = _selectedTags
            .where((t) => !_isSystemTagName(t))
            .map((tagName) {
              final match = categoryTags.cast<Tag?>().firstWhere(
                (t) => t?.name.trim().toLowerCase() == tagName.trim().toLowerCase(),
                orElse: () => null,
              );
              return (name: tagName, icon: match?.icon ?? '🏷️');
            }).toList();

        final unselectedCategoryTags = categoryTags
            .where((t) => !_selectedTags.any((st) => st.trim().toLowerCase() == t.name.trim().toLowerCase()))
            .toList();

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    // Search toggle button (rounded box matching other cards/chips on this row)
                    Material(
                      color: Colors.transparent,
                      child: Tooltip(
                        message: _isTagSearchOpen ? 'Close tag search' : 'Search tags',
                        child: InkWell(
                          key: const Key('tag_search_toggle_button'),
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            setState(() {
                              _isTagSearchOpen = !_isTagSearchOpen;
                              if (_isTagSearchOpen) {
                                _showNumpad = false;
                              } else {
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
                                  ? accentColor.withValues(alpha: 0.2)
                                  : colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _isTagSearchOpen
                                    ? accentColor
                                    : colorScheme.outlineVariant.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Icon(
                              _isTagSearchOpen ? Icons.close : Icons.search,
                              size: 18,
                              color: _isTagSearchOpen ? accentColor : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Concise "+" button to create or pick tags (icon only, no text)
                    Material(
                      color: Colors.transparent,
                      child: Tooltip(
                        message: 'Add tag',
                        child: InkWell(
                          key: const Key('add_tag_icon_button'),
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            if (_isTagSearchOpen) {
                              setState(() {
                                _isTagSearchOpen = false;
                                _tagSearchController.clear();
                                _tagSearchFocusNode.unfocus();
                              });
                            }
                            TagManagerModal.show(
                              context,
                              templateId: targetTemplateId,
                              templateName: widget.template.name,
                              onTagSelected: (newTag) {
                                setState(() {
                                  if (!_selectedTags.any((st) => st.trim().toLowerCase() == newTag.name.trim().toLowerCase()) &&
                                      _selectedTags.length < 10) {
                                    _selectedTags.add(newTag.name);
                                  }
                                });
                              },
                              onTagUnselected: (tag) {
                                setState(() {
                                  _selectedTags.removeWhere((st) => st.trim().toLowerCase() == tag.name.trim().toLowerCase());
                                });
                              },
                            );
                          },
                          child: Container(
                            height: 32,
                            width: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Icon(
                              Icons.add,
                              size: 18,
                              color: accentColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Selected user tags appear in the chosen order (tag1, tag2, ...)
                    // with fluid real-time animated reordering like apps on an Android home screen
                    if (userSelectedTagInfos.isNotEmpty)
                      SizedBox(
                        height: 36,
                        child: ReorderableListView(
                          scrollDirection: Axis.horizontal,
                          shrinkWrap: true,
                          buildDefaultDragHandles: false,
                          physics: const NeverScrollableScrollPhysics(),
                          proxyDecorator: (child, index, animation) {
                            return AnimatedBuilder(
                              animation: animation,
                              builder: (context, child) {
                                final animValue = Curves.easeInOut.transform(animation.value);
                                final elevation = Tween<double>(begin: 0, end: 8).transform(animValue);
                                final scale = Tween<double>(begin: 1.0, end: 1.08).transform(animValue);
                                return Transform.scale(
                                  scale: scale,
                                  child: Material(
                                    elevation: elevation,
                                    color: Colors.transparent,
                                    shadowColor: Theme.of(context).colorScheme.shadow,
                                    borderRadius: BorderRadius.circular(8),
                                    child: child,
                                  ),
                                );
                              },
                              child: child,
                            );
                          },
                          onReorderItem: (oldIndex, newIndex) {
                            setState(() {
                              final draggedInfo = userSelectedTagInfos[oldIndex];
                              final targetInfo = userSelectedTagInfos[newIndex];
                              final fromReal = _selectedTags.indexWhere((st) => st.trim().toLowerCase() == draggedInfo.name.trim().toLowerCase());
                              final toReal = _selectedTags.indexWhere((st) => st.trim().toLowerCase() == targetInfo.name.trim().toLowerCase());
                              if (fromReal != -1 && toReal != -1) {
                                final item = _selectedTags.removeAt(fromReal);
                                _selectedTags.insert(toReal, item);
                              }
                            });
                          },
                          children: [
                            for (int index = 0; index < userSelectedTagInfos.length; index++)
                              ReorderableDelayedDragStartListener(
                                key: ValueKey('sel_tag_${userSelectedTagInfos[index].name}'),
                                index: index,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 6.0),
                                  child: FilterChip(
                                    key: Key('selected_tag_${userSelectedTagInfos[index].name}'),
                                    showCheckmark: false,
                                    selected: true,
                                    avatar: Text(
                                      userSelectedTagInfos[index].icon,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    label: Text(userSelectedTagInfos[index].name),
                                    labelStyle: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: accentColor,
                                    ),
                                    selectedColor: accentColor.withValues(alpha: 0.22),
                                    side: BorderSide(color: accentColor),
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedTags.removeWhere((st) => st.trim().toLowerCase() == userSelectedTagInfos[index].name.trim().toLowerCase());
                                      });
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                    // Unselected category tags follow afterwards
                    ...unselectedCategoryTags.map((tag) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: FilterChip(
                          showCheckmark: false,
                          selected: false,
                          avatar: Text(
                            tag.icon ?? '🏷️',
                            style: const TextStyle(fontSize: 13),
                          ),
                          label: Text(tag.name),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.normal,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          side: BorderSide(
                            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                if (_selectedTags.length < 10) {
                                  _selectedTags.add(tag.name);
                                } else {
                                  AppNotification.show(context, 'Maximum 10 tags allowed');
                                }
                              }
                            });
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
              if (_isTagSearchOpen) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: TextField(
                    controller: _tagSearchController,
                    focusNode: _tagSearchFocusNode,
                    autofocus: true,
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
                          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(height: 6),
                Builder(builder: (context) {
                  final query = _tagSearchController.text.trim().toLowerCase();

                  // Include both category tags and all user tags from other categories
                  final allDbTags = tagsState.tags.where((t) => !_isSystemTagName(t.name)).toList();
                  final seenNames = <String>{};
                  final combinedTags = <Tag>[];
                  // First add category tags
                  for (final t in categoryTags) {
                    final lower = t.name.trim().toLowerCase();
                    if (!seenNames.contains(lower)) {
                      seenNames.add(lower);
                      combinedTags.add(t);
                    }
                  }
                  // Then add tags from other categories
                  for (final t in allDbTags) {
                    final lower = t.name.trim().toLowerCase();
                    if (!seenNames.contains(lower)) {
                      seenNames.add(lower);
                      combinedTags.add(t);
                    }
                  }

                  final matching = combinedTags
                      .where((t) => query.isEmpty || t.name.toLowerCase().contains(query))
                      .toList()
                    ..sort((a, b) {
                      final aSel = _selectedTags.any((st) => st.trim().toLowerCase() == a.name.trim().toLowerCase());
                      final bSel = _selectedTags.any((st) => st.trim().toLowerCase() == b.name.trim().toLowerCase());
                      if (aSel && !bSel) return -1;
                      if (!aSel && bSel) return 1;
                      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
                    });

                  if (matching.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 4.0),
                      child: Text(
                        query.isEmpty
                            ? 'No tags created for this category yet.'
                            : 'No tags matching "$query".',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    );
                  }

                  return UniformTagGrid(
                    minItemWidth: 104.0,
                    itemHeight: 36.0,
                    children: matching.map((tag) {
                      final isSelected = _selectedTags.any(
                          (st) => st.trim().toLowerCase() == tag.name.trim().toLowerCase());
                      return TagBox(
                        name: tag.name,
                        icon: tag.icon,
                        isSelected: isSelected,
                        accentColor: accentColor,
                        onTap: () {
                          setState(() {
                            if (!isSelected) {
                              if (_selectedTags.length < 10) {
                                _selectedTags.add(tag.name);
                              } else {
                                AppNotification.show(context, 'Maximum 10 tags allowed');
                              }
                            } else {
                              _selectedTags.removeWhere((st) =>
                                  st.trim().toLowerCase() == tag.name.trim().toLowerCase());
                            }
                            _isTagSearchOpen = false;
                            _tagSearchController.clear();
                            _tagSearchFocusNode.unfocus();
                          });
                        },
                      );
                    }).toList(),
                  );
                }),
                const SizedBox(height: 4),
              ],
            ],
          ),
        );
      },
    );
  }
}


