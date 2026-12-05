import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../services/category_order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/category_picker_modal.dart';
import '../logs/logs_screen.dart';
import '../logs/quick_log_bottom_sheet.dart';

/// Aggregated log summary for a single category on a specific day.
class _CategoryDaySummary {
  final Template? template;
  final String categoryId;
  final int count;
  final int scheduledCount;

  const _CategoryDaySummary({
    required this.template,
    required this.categoryId,
    required this.count,
    this.scheduledCount = 0,
  });
}

/// Interactive modal sheet displaying category-grouped log counts for a calendar day.
///
/// Designed to handle days with 100+ logs efficiently without breaking or lagging.
class DayInspectionSheet extends StatefulWidget {
  static Route<dynamic>? _activeRoute;
  static NavigatorState? _activeNavigator;

  final BuildContext? parentContext;
  final DateTime date;
  final int? selectedHour;
  final List<Log> dayLogs;
  final List<ScheduledLog>? dayScheduledLogs;
  final Map<String, Template> templateMap;
  final List<Template> templates;
  final String? initialSelectedCategoryId;
  final VoidCallback? onOpenInLogs;

  const DayInspectionSheet({
    super.key,
    this.parentContext,
    required this.date,
    this.selectedHour,
    required this.dayLogs,
    this.dayScheduledLogs,
    required this.templateMap,
    required this.templates,
    this.initialSelectedCategoryId,
    this.onOpenInLogs,
  });

  static Future<void> show(
    BuildContext context, {
    required DateTime date,
    int? selectedHour,
    required List<Log> allLogs,
    List<ScheduledLog>? scheduledLogs,
    required Map<String, Template> templateMap,
    required List<Template> templates,
    String? initialSelectedCategoryId,
    VoidCallback? onOpenInLogs,
  }) {
    final dayLogs = allLogs.where((l) {
      final matchesDay = l.logTime.year == date.year &&
          l.logTime.month == date.month &&
          l.logTime.day == date.day;
      if (selectedHour != null) {
        return matchesDay && l.logTime.hour == selectedHour;
      }
      return matchesDay;
    }).toList();

    final dayScheduled = scheduledLogs?.where((s) {
      final matchesDay = s.scheduledDate.year == date.year &&
          s.scheduledDate.month == date.month &&
          s.scheduledDate.day == date.day;
      if (selectedHour != null) {
        return matchesDay && s.scheduledDate.hour == selectedHour;
      }
      return matchesDay;
    }).toList();

    LogsBloc? logsBloc;
    try {
      logsBloc = context.read<LogsBloc>();
    } catch (_) {}

    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.read<TemplatesBloc>();
    } catch (_) {}

    TagsBloc? tagsBloc;
    try {
      tagsBloc = context.read<TagsBloc>();
    } catch (_) {}

    RepetitiveLogsBloc? repBloc;
    try {
      repBloc = context.read<RepetitiveLogsBloc>();
    } catch (_) {}

    final providers = [
      if (logsBloc != null) BlocProvider<LogsBloc>.value(value: logsBloc),
      if (templatesBloc != null) BlocProvider<TemplatesBloc>.value(value: templatesBloc),
      if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
      if (repBloc != null) BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
    ];

    final sheetChild = DayInspectionSheet(
      parentContext: context,
      date: date,
      selectedHour: selectedHour,
      dayLogs: dayLogs,
      dayScheduledLogs: dayScheduled,
      templateMap: templateMap,
      templates: templates,
      initialSelectedCategoryId: initialSelectedCategoryId,
      onOpenInLogs: onOpenInLogs,
    );

    if (_activeRoute != null &&
        _activeRoute!.isActive &&
        _activeNavigator != null &&
        _activeNavigator!.mounted) {
      _activeNavigator!.removeRoute(_activeRoute!);
      _activeRoute = null;
      _activeNavigator = null;
    }

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        _activeRoute = ModalRoute.of(ctx);
        _activeNavigator = Navigator.of(ctx);
        return providers.isNotEmpty
            ? MultiBlocProvider(
                providers: providers,
                child: sheetChild,
              )
            : sheetChild;
      },
    ).whenComplete(() {
      if (_activeRoute != null && !_activeRoute!.isActive) {
        _activeRoute = null;
        _activeNavigator = null;
      }
    });
  }

  @override
  State<DayInspectionSheet> createState() => _DayInspectionSheetState();
}

class _DayInspectionSheetState extends State<DayInspectionSheet> {
  @override
  void initState() {
    super.initState();
  }

  String _formatDateHeader(DateTime d) {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  String _formatHourRange(int hour) {
    final startHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final startAmpm = hour >= 12 ? 'PM' : 'AM';
    final nextHour = (hour + 1) % 24;
    final endHour = nextHour == 0 ? 12 : (nextHour > 12 ? nextHour - 12 : nextHour);
    final endAmpm = (hour + 1) >= 12 && (hour + 1) < 24 ? 'PM' : 'AM';
    return '$startHour:00 $startAmpm – $endHour:00 $endAmpm';
  }

  List<_CategoryDaySummary> _computeCategorySummaries() {
    final Map<String, List<Log>> grouped = {};
    for (final log in widget.dayLogs) {
      grouped.putIfAbsent(log.templateId, () => []).add(log);
    }

    if (widget.dayScheduledLogs != null) {
      for (final s in widget.dayScheduledLogs!) {
        grouped.putIfAbsent(s.templateId, () => []);
      }
    }

    // Sort categories using consistent CategoryOrderService
    final sortedTemplates = CategoryOrderService.sortTemplates(
      templates: widget.templates,
      getId: (t) => t.id,
    );
    final orderedCategoryIds = <String>[];
    for (final t in sortedTemplates) {
      if (grouped.containsKey(t.id)) {
        orderedCategoryIds.add(t.id);
      }
    }
    for (final catId in grouped.keys) {
      if (!orderedCategoryIds.contains(catId)) {
        orderedCategoryIds.add(catId);
      }
    }

    final summaries = <_CategoryDaySummary>[];
    for (final catId in orderedCategoryIds) {
      final logs = grouped[catId] ?? [];
      final schedCount = widget.dayScheduledLogs
              ?.where((s) => s.templateId == catId)
              .length ??
          0;
      final template = widget.templateMap[catId];

      summaries.add(
        _CategoryDaySummary(
          template: template,
          categoryId: catId,
          count: logs.length,
          scheduledCount: schedCount,
        ),
      );
    }

    return summaries;
  }

  void _navigateToHistory({String? categoryId}) {
    final dayRange = DateTimeRange(
      start: DateTime(widget.date.year, widget.date.month, widget.date.day),
      end: DateTime(widget.date.year, widget.date.month, widget.date.day),
    );

    final targetCatId = categoryId ?? widget.initialSelectedCategoryId;

    // Apply external filter to LogsScreen (respecting home page selection if none specified)
    LogsScreen.applyExternalFilter(
      dateRange: dayRange,
      categoryId: targetCatId,
    );

    if (widget.onOpenInLogs != null) {
      widget.onOpenInLogs!.call();
      return;
    }

    // Push LogsScreen directly over the sheet so pressing back naturally returns to this sheet
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/logs',
        extra: targetCatId != null ? {'templateId': targetCatId} : null,
      );
    } else {
      LogsBloc? logsBloc;
      TemplatesBloc? templatesBloc;
      TagsBloc? tagsBloc;
      try {
        logsBloc = context.read<LogsBloc>();
      } catch (_) {}
      try {
        templatesBloc = context.read<TemplatesBloc>();
      } catch (_) {}
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}

      final providers = <BlocProvider>[
        if (logsBloc != null) BlocProvider<LogsBloc>.value(value: logsBloc),
        if (templatesBloc != null) BlocProvider<TemplatesBloc>.value(value: templatesBloc),
        if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
      ];

      Widget logsWidget = LogsScreen(
        initialTemplateId: targetCatId,
      );
      if (providers.isNotEmpty) {
        logsWidget = MultiBlocProvider(
          providers: providers,
          child: logsWidget,
        );
      }

      Navigator.of(context).push(
        SlidePageRoute(
          child: logsWidget,
        ),
      );
    }
  }

  void _triggerQuickLog() {
    final hostContext = widget.parentContext ?? context;

    // Auto-select day, hour (if selected; else current hour), and current minute
    final targetHour = widget.selectedHour ?? DateTime.now().hour;
    final targetMinute = DateTime.now().minute;
    final targetDateTime = DateTime(
      widget.date.year,
      widget.date.month,
      widget.date.day,
      targetHour,
      targetMinute,
    );

    // 1. If home page has a category selected, respect it immediately
    if (widget.initialSelectedCategoryId != null &&
        widget.templateMap.containsKey(widget.initialSelectedCategoryId)) {
      final targetTemplate = widget.templateMap[widget.initialSelectedCategoryId]!;
      Navigator.of(context).pop();
      QuickLogBottomSheet.show(
        hostContext,
        template: targetTemplate,
        initialDateTime: targetDateTime,
      );
      return;
    }

    // 2. If exactly one template exists, use it
    if (widget.templates.length == 1) {
      Navigator.of(context).pop();
      QuickLogBottomSheet.show(
        hostContext,
        template: widget.templates.first,
        initialDateTime: targetDateTime,
      );
      return;
    }

    if (widget.templates.isEmpty) {
      Navigator.of(context).pop();
      return;
    }

    // 3. Otherwise, prompt user to select a category
    _askCategoryForQuickLog(hostContext, targetDateTime);
  }

  void _askCategoryForQuickLog(BuildContext hostContext, DateTime targetDateTime) async {
    Navigator.of(context).pop();
    final sorted = CategoryOrderService.sortTemplates(
      templates: widget.templates,
      getId: (t) => t.id,
    );
    final selected = await CategoryPickerModal.show(
      hostContext,
      templates: sorted,
      title: 'Select Category for Quick Log',
    );
    if (selected != null && hostContext.mounted) {
      QuickLogBottomSheet.show(
        hostContext,
        template: selected,
        initialDateTime: targetDateTime,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    final summaries = _computeCategorySummaries();
    final normalCount = widget.dayLogs.length;
    final scheduledCount = widget.dayScheduledLogs?.length ?? 0;
    final totalLogs = normalCount + scheduledCount;

    return Material(
      color: colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Padding(
                padding: EdgeInsets.fromLTRB(
                  styles.spacingMedium,
                  styles.spacingMedium,
                  styles.spacingMedium,
                  8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _formatDateHeader(widget.date),
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (widget.selectedHour != null) ...[
                                Text(
                                  _formatHourRange(widget.selectedHour!),
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  '•',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              if (totalLogs == 0)
                                Text(
                                  'No logs recorded',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                )
                              else ...[
                                if (normalCount > 0)
                                  Text(
                                    '$normalCount recorded',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                if (normalCount > 0 && scheduledCount > 0)
                                  Text(
                                    '•',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                if (scheduledCount > 0)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.schedule_rounded,
                                        size: 13,
                                        color: colorScheme.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$scheduledCount due',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 1),

              // Category Count Cards (Horizontal scrollable row on top)
              if (summaries.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: styles.spacingMedium),
                    child: Row(
                      children: summaries.map((summary) {
                        final t = summary.template;
                        final catColor = t?.colorSeed != null
                            ? Color(t!.colorSeed!)
                            : colorScheme.primary;

                        return Padding(
                          padding: const EdgeInsets.only(right: 6.0),
                          child: Container(
                            key: Key('day_inspection_category_${summary.categoryId}'),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(styles.radiusSmall),
                              border: Border.all(
                                color: catColor.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(t?.icon ?? '📝', style: const TextStyle(fontSize: 13)),
                                const SizedBox(width: 5),
                                Text(
                                  t?.name ?? 'Category',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                if (summary.count > 0 || summary.scheduledCount == 0) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: catColor.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${summary.count}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: catColor,
                                      ),
                                    ),
                                  ),
                                ],
                                if (summary.scheduledCount > 0) ...[
                                  const SizedBox(width: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: catColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.schedule_rounded, size: 10, color: catColor),
                                        const SizedBox(width: 2),
                                        Text(
                                          '${summary.scheduledCount}',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: catColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 1),
              ],

              // Actual interactable logs list
              if (totalLogs == 0)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: styles.spacingMedium,
                    vertical: styles.spacingLarge * 1.5,
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_note_outlined,
                          size: 40,
                          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No logs recorded on this day.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.symmetric(
                      horizontal: styles.spacingMedium,
                      vertical: styles.spacingSmall,
                    ),
                    itemCount: widget.dayLogs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final log = widget.dayLogs[index];
                      final template = widget.templateMap[log.templateId];

                      return LogCard.fromLog(
                        log: log,
                        template: template,
                        onTap: () {
                          if (template != null) {
                            EditLogBottomSheet.show(
                              context,
                              log: log,
                              template: template,
                            );
                          }
                        },
                      );
                    },
                  ),
                ),

              Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 1),

              // Action Buttons
              Padding(
                padding: EdgeInsets.all(styles.spacingMedium),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('day_inspection_history_button'),
                        icon: const Icon(Icons.history_rounded, size: 18),
                        label: Text(
                          widget.initialSelectedCategoryId != null
                              ? 'Open ${widget.templateMap[widget.initialSelectedCategoryId]?.name ?? 'Category'} in History'
                              : 'Open in History',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () => _navigateToHistory(categoryId: widget.initialSelectedCategoryId),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('day_inspection_quick_log_button'),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Quick Log'),
                        onPressed: () {
                          AppHaptics.tap();
                          _triggerQuickLog();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
