import 'package:flutter/material.dart';
import '../../database/database.dart';
import '../../services/category_order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';

/// Supported fields for sorting logs.
enum LogSortField {
  logTime,
  numeric1,
  numeric2,
  numeric3,
  numeric4,
  numeric5,
}

/// Sort direction.
enum LogSortOrder {
  desc,
  asc,
}

/// Encapsulates filtering parameters for the Logs History view.
class LogFilterCriteria {
  /// Selected template/category IDs to filter by (empty means all categories).
  final Set<String> selectedCategoryIds;

  /// Selected tag names to filter by (empty means all tags).
  final Set<String> selectedTags;

  /// Optional date range to filter logs by [Log.logTime].
  final DateTimeRange? dateRange;

  /// Field by which to sort logs (default is [LogSortField.logTime]).
  final LogSortField sortField;

  /// Sort direction (default is [LogSortOrder.desc]).
  final LogSortOrder sortOrder;

  /// Whether to hide child logs that are already part of a parent log in the same category.
  final bool conciseLogs;

  /// Creates a [LogFilterCriteria] configuration.
  const LogFilterCriteria({
    this.selectedCategoryIds = const {},
    this.selectedTags = const {},
    this.dateRange,
    this.sortField = LogSortField.logTime,
    this.sortOrder = LogSortOrder.desc,
    this.conciseLogs = false,
  });

  /// Whether a custom (non-default) sort is applied.
  bool get isCustomSort => sortField != LogSortField.logTime || sortOrder != LogSortOrder.desc;

  /// Whether any filter is actively applied.
  bool get isActive =>
      selectedCategoryIds.isNotEmpty ||
      selectedTags.isNotEmpty ||
      dateRange != null ||
      isCustomSort ||
      conciseLogs;

  /// Total count of active filter dimensions.
  int get activeCount {
    int count = 0;
    count += selectedCategoryIds.length;
    count += selectedTags.length;
    if (dateRange != null) count += 1;
    if (isCustomSort) count += 1;
    if (conciseLogs) count += 1;
    return count;
  }

  /// Creates a copy of this criteria with updated fields.
  LogFilterCriteria copyWith({
    Set<String>? selectedCategoryIds,
    Set<String>? selectedTags,
    DateTimeRange? Function()? dateRange,
    LogSortField? sortField,
    LogSortOrder? sortOrder,
    bool? conciseLogs,
  }) {
    return LogFilterCriteria(
      selectedCategoryIds: selectedCategoryIds ?? this.selectedCategoryIds,
      selectedTags: selectedTags ?? this.selectedTags,
      dateRange: dateRange != null ? dateRange() : this.dateRange,
      sortField: sortField ?? this.sortField,
      sortOrder: sortOrder ?? this.sortOrder,
      conciseLogs: conciseLogs ?? this.conciseLogs,
    );
  }
}

/// A compact modal bottom sheet for filtering logs by date range (at top),
/// multiple categories, and tags.
class LogFilterBottomSheet extends StatefulWidget {
  final LogFilterCriteria initialCriteria;
  final List<Template> templates;
  final List<Tag> allTags;

  const LogFilterBottomSheet({
    super.key,
    required this.initialCriteria,
    required this.templates,
    required this.allTags,
  });

  /// Formats a [DateTimeRange] into a human-readable string without external date packages.
  static String formatDateRange(DateTimeRange range) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    String formatDate(DateTime dt) => '${months[dt.month - 1]} ${dt.day}';
    if (range.start.year == range.end.year) {
      return '${formatDate(range.start)} - ${formatDate(range.end)}, ${range.start.year}';
    } else {
      return '${formatDate(range.start)}, ${range.start.year} - ${formatDate(range.end)}, ${range.end.year}';
    }
  }

  /// Opens the [LogFilterBottomSheet] and returns the updated criteria if applied.
  static Future<LogFilterCriteria?> show(
    BuildContext context, {
    required LogFilterCriteria initialCriteria,
    required List<Template> templates,
    required List<Tag> allTags,
  }) {
    return showModalBottomSheet<LogFilterCriteria>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LogFilterBottomSheet(
        initialCriteria: initialCriteria,
        templates: templates,
        allTags: allTags,
      ),
    );
  }

  @override
  State<LogFilterBottomSheet> createState() => _LogFilterBottomSheetState();
}

class _LogFilterBottomSheetState extends State<LogFilterBottomSheet> {
  late Set<String> _selectedCategoryIds;
  late Set<String> _selectedTags;
  DateTimeRange? _selectedDateRange;
  late LogSortField _selectedSortField;
  late LogSortOrder _selectedSortOrder;
  late bool _conciseLogs;

  @override
  void initState() {
    super.initState();
    _selectedCategoryIds = Set<String>.from(widget.initialCriteria.selectedCategoryIds);
    _selectedTags = Set<String>.from(widget.initialCriteria.selectedTags);
    _selectedDateRange = widget.initialCriteria.dateRange;
    _selectedSortField = widget.initialCriteria.sortField;
    _selectedSortOrder = widget.initialCriteria.sortOrder;
    _conciseLogs = widget.initialCriteria.conciseLogs;
    CategoryOrderService.loadOrder().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _resetAll() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      _selectedCategoryIds.clear();
      _selectedTags.clear();
      _selectedDateRange = DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      );
      _selectedSortField = LogSortField.logTime;
      _selectedSortOrder = LogSortOrder.desc;
      _conciseLogs = true;
    });
  }

  void _apply() {
    final isSingleCat = _selectedCategoryIds.length == 1;
    final criteria = LogFilterCriteria(
      selectedCategoryIds: _selectedCategoryIds,
      selectedTags: _selectedTags,
      dateRange: _selectedDateRange,
      sortField: isSingleCat ? _selectedSortField : LogSortField.logTime,
      sortOrder: isSingleCat ? _selectedSortOrder : LogSortOrder.desc,
      conciseLogs: _conciseLogs,
    );
    Navigator.of(context).pop(criteria);
  }

  bool _isToday() {
    if (_selectedDateRange == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _selectedDateRange!.start == today && _selectedDateRange!.end == today;
  }

  bool _is7Days() {
    if (_selectedDateRange == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expectedStart = today.subtract(const Duration(days: 6));
    return _selectedDateRange!.start == expectedStart && _selectedDateRange!.end == today;
  }

  bool _is30Days() {
    if (_selectedDateRange == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expectedStart = today.subtract(const Duration(days: 29));
    return _selectedDateRange!.start == expectedStart && _selectedDateRange!.end == today;
  }

  bool _isThisMonth() {
    if (_selectedDateRange == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expectedStart = DateTime(today.year, today.month, 1);
    return _selectedDateRange!.start == expectedStart && _selectedDateRange!.end == today;
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final initialRange = _selectedDateRange ??
        DateTimeRange(
          start: now.subtract(const Duration(days: 7)),
          end: now,
        );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: initialRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
    }
  }

  void _setDatePreset(String preset) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    setState(() {
      switch (preset) {
        case 'today':
          if (_isToday()) {
            _selectedDateRange = null;
          } else {
            _selectedDateRange = DateTimeRange(start: today, end: today);
          }
          break;
        case '7days':
          if (_is7Days()) {
            _selectedDateRange = null;
          } else {
            _selectedDateRange = DateTimeRange(
              start: today.subtract(const Duration(days: 6)),
              end: today,
            );
          }
          break;
        case '30days':
          if (_is30Days()) {
            _selectedDateRange = null;
          } else {
            _selectedDateRange = DateTimeRange(
              start: today.subtract(const Duration(days: 29)),
              end: today,
            );
          }
          break;
        case 'thisMonth':
          if (_isThisMonth()) {
            _selectedDateRange = null;
          } else {
            final startOfMonth = DateTime(today.year, today.month, 1);
            _selectedDateRange = DateTimeRange(start: startOfMonth, end: today);
          }
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    // Determine tags available to filter:
    // Only show tags when at least one category is selected so opening the filter sheet stays snappy.
    final List<Tag> relevantTags = _selectedCategoryIds.isNotEmpty
        ? widget.allTags.where((t) => _selectedCategoryIds.contains(t.templateId)).toList()
        : const [];

    // Deduplicate tag names (excluding system tags which are anchored at the top)
    final Map<String, Tag> uniqueTagsByName = {};
    for (final tag in relevantTags) {
      final key = tag.name.trim().toLowerCase();
      if (key == 'no tag' || key == 'notag' || key == 'imported' || key == 'repetitive') continue;
      if (!uniqueTagsByName.containsKey(key)) {
        uniqueTagsByName[key] = tag;
      }
    }

    final orderedTemplates = CategoryOrderService.sortTemplates(
      templates: widget.templates,
      getId: (t) => t.id,
    );

    final Template? singleSelectedTemplate = _selectedCategoryIds.length == 1
        ? widget.templates.where((t) => t.id == _selectedCategoryIds.first).firstOrNull
        : null;

    final availableSortFields = <(LogSortField, String)>[];
    if (singleSelectedTemplate != null) {
      availableSortFields.add((LogSortField.logTime, 'Log Time'));
      if (singleSelectedTemplate.numeric1Label != null && singleSelectedTemplate.numeric1Label!.trim().isNotEmpty) {
        availableSortFields.add((LogSortField.numeric1, singleSelectedTemplate.numeric1Label!.trim()));
      }
      if (singleSelectedTemplate.numeric2Label != null && singleSelectedTemplate.numeric2Label!.trim().isNotEmpty) {
        availableSortFields.add((LogSortField.numeric2, singleSelectedTemplate.numeric2Label!.trim()));
      }
      if (singleSelectedTemplate.numeric3Label != null && singleSelectedTemplate.numeric3Label!.trim().isNotEmpty) {
        availableSortFields.add((LogSortField.numeric3, singleSelectedTemplate.numeric3Label!.trim()));
      }
      if (singleSelectedTemplate.numeric4Label != null && singleSelectedTemplate.numeric4Label!.trim().isNotEmpty) {
        availableSortFields.add((LogSortField.numeric4, singleSelectedTemplate.numeric4Label!.trim()));
      }
      if (singleSelectedTemplate.numeric5Label != null && singleSelectedTemplate.numeric5Label!.trim().isNotEmpty) {
        availableSortFields.add((LogSortField.numeric5, singleSelectedTemplate.numeric5Label!.trim()));
      }
    }

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Header: Title, Reset All, Close
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.tune_rounded, color: colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Filter Logs',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        ),
                        onPressed: _resetAll,
                        child: const Text('Reset All', style: TextStyle(fontSize: 12)),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Scrollable Content with natural scroll physics
            Flexible(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SECTION 1: LOG DATE RANGE (SHOWN AT THE TOP)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_month, size: 16, color: colorScheme.primary),
                            const SizedBox(width: 6),
                            Text(
                              'Log Date Range',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        if (_selectedDateRange != null)
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                            ),
                            onPressed: () => setState(() => _selectedDateRange = null),
                            child: const Text('Clear', style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Preset chips (FilterChips for selected visual feedback)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        FilterChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          label: const Text('Today', style: TextStyle(fontSize: 11)),
                          selected: _isToday(),
                          onSelected: (_) => _setDatePreset('today'),
                        ),
                        FilterChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          label: const Text('Last 7 Days', style: TextStyle(fontSize: 11)),
                          selected: _is7Days(),
                          onSelected: (_) => _setDatePreset('7days'),
                        ),
                        FilterChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          label: const Text('Last 30 Days', style: TextStyle(fontSize: 11)),
                          selected: _is30Days(),
                          onSelected: (_) => _setDatePreset('30days'),
                        ),
                        FilterChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          label: const Text('This Month', style: TextStyle(fontSize: 11)),
                          selected: _isThisMonth(),
                          onSelected: (_) => _setDatePreset('thisMonth'),
                        ),
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          avatar: const Icon(Icons.date_range, size: 13),
                          label: const Text('Custom...', style: TextStyle(fontSize: 11)),
                          onPressed: _pickCustomDateRange,
                        ),
                      ],
                    ),

                    if (_selectedDateRange != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.calendar_month, size: 15, color: colorScheme.primary),
                                const SizedBox(width: 6),
                                Text(
                                  LogFilterBottomSheet.formatDateRange(_selectedDateRange!),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            InkWell(
                              onTap: () => setState(() => _selectedDateRange = null),
                              child: Padding(
                                padding: const EdgeInsets.all(2.0),
                                child: Icon(Icons.close, size: 16, color: colorScheme.primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 12),

                    // SECTION 2: CATEGORIES
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.category_outlined, size: 16, color: colorScheme.primary),
                            const SizedBox(width: 6),
                            Text(
                              'Categories (${_selectedCategoryIds.isEmpty ? 'All' : _selectedCategoryIds.length})',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        if (_selectedCategoryIds.isNotEmpty)
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                            ),
                            onPressed: () => setState(() => _selectedCategoryIds.clear()),
                            child: const Text('Clear', style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: orderedTemplates.map((tpl) {
                        final isSelected = _selectedCategoryIds.contains(tpl.id);
                        final accentColor = tpl.colorSeed != null
                            ? Color(tpl.colorSeed!)
                            : colorScheme.primary;

                        return FilterChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          avatar: Text(tpl.icon ?? '📁', style: const TextStyle(fontSize: 13)),
                          label: Text(tpl.name),
                          selected: isSelected,
                          selectedColor: accentColor.withValues(alpha: 0.22),
                          side: BorderSide(
                            color: isSelected
                                ? accentColor
                                : colorScheme.outlineVariant.withValues(alpha: 0.4),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? accentColor : colorScheme.onSurfaceVariant,
                          ),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedCategoryIds.add(tpl.id);
                              } else {
                                _selectedCategoryIds.remove(tpl.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),

                    if (_selectedCategoryIds.isNotEmpty || _selectedTags.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Divider(height: 1),
                      const SizedBox(height: 12),

                      // SECTION 3: TAGS (only shown when at least one category is selected)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.label_outline_rounded, size: 16, color: colorScheme.primary),
                              const SizedBox(width: 6),
                              Text(
                                'Tags (${_selectedTags.isEmpty ? 'All' : _selectedTags.length})',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          if (_selectedTags.isNotEmpty)
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                              ),
                              onPressed: () => setState(() => _selectedTags.clear()),
                              child: const Text('Clear', style: TextStyle(fontSize: 11)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          // --- 1. System tags at the top ---
                          // "No Tag" chip option for filtering untagged entries
                          FilterChip(
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            avatar: const Text('🏷️', style: TextStyle(fontSize: 12)),
                            label: const Text('No Tag'),
                            selected: _selectedTags.contains('No Tag'),
                            selectedColor: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: _selectedTags.contains('No Tag')
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _selectedTags.contains('No Tag')
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            side: BorderSide(
                              color: _selectedTags.contains('No Tag')
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedTags.add('No Tag');
                                } else {
                                  _selectedTags.remove('No Tag');
                                }
                              });
                            },
                          ),
                          // "Imported" system tag chip
                          FilterChip(
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            avatar: const Icon(Icons.file_download_outlined, size: 13),
                            label: const Text('Imported'),
                            selected: _selectedTags.contains('Imported'),
                            selectedColor: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: _selectedTags.contains('Imported')
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _selectedTags.contains('Imported')
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            side: BorderSide(
                              color: _selectedTags.contains('Imported')
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedTags.add('Imported');
                                } else {
                                  _selectedTags.remove('Imported');
                                }
                              });
                            },
                          ),
                          // "Repetitive" system tag chip
                          FilterChip(
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            avatar: const Icon(Icons.repeat_rounded, size: 13),
                            label: const Text('Repetitive'),
                            selected: _selectedTags.contains('Repetitive'),
                            selectedColor: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: _selectedTags.contains('Repetitive')
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _selectedTags.contains('Repetitive')
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            side: BorderSide(
                              color: _selectedTags.contains('Repetitive')
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedTags.add('Repetitive');
                                } else {
                                  _selectedTags.remove('Repetitive');
                                }
                              });
                            },
                          ),

                          // --- 2. Category tags follow afterwards ---
                          ...uniqueTagsByName.values.map((tag) {
                            final isSelected = _selectedTags.contains(tag.name);
                            return FilterChip(
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              avatar: Text(tag.icon ?? '🏷️', style: const TextStyle(fontSize: 12)),
                              label: Text(tag.name),
                              selected: isSelected,
                              selectedColor: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                              labelStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                              ),
                              side: BorderSide(
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.outlineVariant.withValues(alpha: 0.4),
                              ),
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedTags.add(tag.name);
                                  } else {
                                    _selectedTags.remove(tag.name);
                                  }
                                });
                              },
                            );
                          }),
                        ],
                      ),
                    ],

                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 8),

                    // SECTION: CONCISE LOGS
                    Material(
                      color: Colors.transparent,
                      child: SwitchListTile.adaptive(
                        key: const Key('concise_logs_switch_tile'),
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(Icons.compress_rounded, size: 18, color: colorScheme.primary),
                        title: Text(
                          'Concise Logs',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: colorScheme.primary,
                          ),
                        ),
                        subtitle: Text(
                          'Hide child logs attached to a parent in the same category',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                        value: _conciseLogs,
                        onChanged: (val) {
                          AppHaptics.selection();
                          setState(() => _conciseLogs = val);
                        },
                      ),
                    ),

                    if (singleSelectedTemplate != null) ...[
                      const SizedBox(height: 14),
                      const Divider(height: 1),
                      const SizedBox(height: 12),

                      // SECTION 4: SORT LOGS (Enabled when exactly one category is selected)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.sort_rounded, size: 16, color: colorScheme.primary),
                              const SizedBox(width: 6),
                              Text(
                                'Sort Logs (${singleSelectedTemplate.name})',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          if (_selectedSortField != LogSortField.logTime || _selectedSortOrder != LogSortOrder.desc)
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                              ),
                              onPressed: () {
                                setState(() {
                                  _selectedSortField = LogSortField.logTime;
                                  _selectedSortOrder = LogSortOrder.desc;
                                });
                              },
                              child: const Text('Default', style: TextStyle(fontSize: 11)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Field selection chips
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: availableSortFields.map((fieldTuple) {
                          final field = fieldTuple.$1;
                          final label = fieldTuple.$2;
                          final isSelected = _selectedSortField == field;
                          return ChoiceChip(
                            key: Key('sort_field_${field.name}'),
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            label: Text(label),
                            selected: isSelected,
                            selectedColor: colorScheme.primaryContainer,
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedSortField = field);
                              }
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),

                      // Direction chips: Descending vs Ascending
                      Row(
                        children: [
                          Text(
                            'Order:',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            key: const Key('sort_order_desc'),
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            avatar: Icon(
                              Icons.arrow_downward_rounded,
                              size: 13,
                              color: _selectedSortOrder == LogSortOrder.desc
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            label: const Text('Desc', style: TextStyle(fontSize: 11)),
                            selected: _selectedSortOrder == LogSortOrder.desc,
                            selectedColor: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                            side: BorderSide(
                              color: _selectedSortOrder == LogSortOrder.desc
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: _selectedSortOrder == LogSortOrder.desc
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _selectedSortOrder == LogSortOrder.desc
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedSortOrder = LogSortOrder.desc);
                              }
                            },
                          ),
                          const SizedBox(width: 6),
                          ChoiceChip(
                            key: const Key('sort_order_asc'),
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            avatar: Icon(
                              Icons.arrow_upward_rounded,
                              size: 13,
                              color: _selectedSortOrder == LogSortOrder.asc
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            label: const Text('Asc', style: TextStyle(fontSize: 11)),
                            selected: _selectedSortOrder == LogSortOrder.asc,
                            selectedColor: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                            side: BorderSide(
                              color: _selectedSortOrder == LogSortOrder.asc
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: _selectedSortOrder == LogSortOrder.asc
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _selectedSortOrder == LogSortOrder.asc
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                AppHaptics.selection();
                                setState(() => _selectedSortOrder = LogSortOrder.asc);
                              }
                            },
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            const Divider(height: 1),

            // Bottom Sticky Apply Button (Compact, docked right below content)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: FilledButton.icon(
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Apply Filters'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                  ),
                ),
                onPressed: () {
                  AppHaptics.confirm();
                  _apply();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
