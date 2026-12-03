import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../models/goal_models.dart';
import '../../services/import/compact_import_export_service.dart';
import '../../services/import/text_export_helper.dart';
import '../../theme/app_theme.dart';

/// Modal bottom sheet allowing users to select goal status history periods,
/// target versions, and contributing logs to export in a token-efficient AI-ready format.
class ExportGoalModal extends StatefulWidget {
  final Goal goal;
  final Template template;
  final GoalVersion? activeVersion;
  final List<GoalVersion> allVersions;
  final List<GoalPeriodEvaluation> evaluations;
  final MilestoneEvaluation? milestoneEvaluation;

  const ExportGoalModal({
    super.key,
    required this.goal,
    required this.template,
    this.activeVersion,
    this.allVersions = const [],
    this.evaluations = const [],
    this.milestoneEvaluation,
  });

  /// Displays the [ExportGoalModal] bottom sheet with required BLoC dependencies.
  static Future<void> show(
    BuildContext context, {
    required Goal goal,
    required Template template,
    GoalVersion? activeVersion,
    List<GoalVersion> allVersions = const [],
    List<GoalPeriodEvaluation> evaluations = const [],
    MilestoneEvaluation? milestoneEvaluation,
  }) {
    final styles = Theme.of(context).extension<AppStyles>();
    TagsBloc? tagsBloc;
    try {
      tagsBloc = context.read<TagsBloc>();
    } catch (_) {}

    final modal = FractionallySizedBox(
      heightFactor: 0.9,
      child: ExportGoalModal(
        goal: goal,
        template: template,
        activeVersion: activeVersion,
        allVersions: allVersions,
        evaluations: evaluations,
        milestoneEvaluation: milestoneEvaluation,
      ),
    );

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(styles?.radiusLarge ?? 28.0),
        ),
      ),
      builder: (ctx) => tagsBloc != null
          ? BlocProvider<TagsBloc>.value(value: tagsBloc, child: modal)
          : modal,
    );
  }

  @override
  State<ExportGoalModal> createState() => _ExportGoalModalState();
}

class _ExportGoalModalState extends State<ExportGoalModal> {
  late Set<int> _selectedIndices;
  bool _includeTargetVersions = true;
  bool _includeContributingLogs = true;
  late String _exportedData;

  @override
  void initState() {
    super.initState();
    // Default to selecting up to the 5 most recent status periods.
    final initialCount = widget.evaluations.length > 5 ? 5 : widget.evaluations.length;
    _selectedIndices = {for (int i = 0; i < initialCount; i++) i};
    _regenerateExport();
  }

  void _regenerateExport() {
    List<Tag> categoryTags = const [];
    List<Tag> allTags = const [];
    try {
      final tagsState = context.read<TagsBloc>().state;
      categoryTags = tagsState.tagsForTemplate(widget.template.id);
      allTags = tagsState.tags;
    } catch (_) {}

    final selectedEvals = <GoalPeriodEvaluation>[];
    final sortedIndices = _selectedIndices.toList()..sort();
    for (final idx in sortedIndices) {
      if (idx >= 0 && idx < widget.evaluations.length) {
        selectedEvals.add(widget.evaluations[idx]);
      }
    }

    _exportedData = CompactImportExportService.exportGoalToCompressedString(
      goal: widget.goal,
      template: widget.template,
      activeVersion: widget.activeVersion,
      allVersions: widget.allVersions,
      selectedEvaluations: selectedEvals,
      milestoneEvaluation: widget.milestoneEvaluation,
      includeTargetVersions: _includeTargetVersions,
      includeContributingLogs: _includeContributingLogs,
      categoryTags: categoryTags,
      allTags: allTags,
    );
  }

  void _copyToClipboard() {
    TextExportHelper.copyWithWarning(
      context,
      _exportedData,
      defaultSuccessMessage: 'Goal data copied',
    );
  }

  String _buildDefaultFileName() {
    final now = DateTime.now();
    final date = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final safeTitle = widget.goal.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    return 'vidha_goal_${safeTitle.isEmpty ? 'export' : safeTitle}_$date.txt';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final accentColor = widget.template.colorSeed != null
        ? Color(widget.template.colorSeed!)
        : colorScheme.primary;

    return Scaffold(
      backgroundColor: colorScheme.surface.withValues(alpha: 0),
      appBar: AppBar(
        backgroundColor: colorScheme.surface.withValues(alpha: 0),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.template.icon ?? '🎯',
                style: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Export Goal Data',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: styles.spacingSmall),
            child: FilledButton.icon(
              key: const Key('export_goal_copy_top_button'),
              onPressed: _copyToClipboard,
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy'),
              style: FilledButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: colorScheme.onPrimary,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            styles.spacingMedium,
            styles.spacingSmall,
            styles.spacingMedium,
            styles.spacingLarge,
          ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Inclusion toggles
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilterChip(
                  label: const Text('Contributing Logs'),
                  selected: _includeContributingLogs,
                  onSelected: (val) {
                    setState(() {
                      _includeContributingLogs = val;
                      _regenerateExport();
                    });
                  },
                ),
                if (widget.allVersions.isNotEmpty)
                  FilterChip(
                    label: const Text('Target Versions'),
                    selected: _includeTargetVersions,
                    onSelected: (val) {
                      setState(() {
                        _includeTargetVersions = val;
                        _regenerateExport();
                      });
                    },
                  ),
              ],
            ),

            // Selectable Status History periods (for recurring goals)
            if (widget.evaluations.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'Status History (${_selectedIndices.length}/${widget.evaluations.length})',
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedIndices = {
                          for (int i = 0; i < widget.evaluations.length; i++) i,
                        };
                        _regenerateExport();
                      });
                    },
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: const Text('All'),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        final count = widget.evaluations.length > 5 ? 5 : widget.evaluations.length;
                        _selectedIndices = {for (int i = 0; i < count; i++) i};
                        _regenerateExport();
                      });
                    },
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: const Text('Last 5'),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedIndices.clear();
                        _regenerateExport();
                      });
                    },
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: const Text('None'),
                  ),
                ],
              ),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.evaluations.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final eval = widget.evaluations[index];
                    final isSelected = _selectedIndices.contains(index);
                    return FilterChip(
                      key: Key('export_goal_period_chip_$index'),
                      label: Text(eval.period.label),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedIndices.add(index);
                          } else {
                            _selectedIndices.remove(index);
                          }
                          _regenerateExport();
                        });
                      },
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Preview container
            Expanded(
              child: Container(
                padding: EdgeInsets.all(styles.spacingMedium),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(styles.radiusSmall),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _exportedData,
                    style: textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      height: 1.4,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_exportedData.length} chars',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  key: const Key('export_goal_save_txt_button'),
                  onPressed: () => TextExportHelper.saveTxtFile(
                    context,
                    content: _exportedData,
                    defaultFileName: _buildDefaultFileName(),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('.txt'),
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const Key('export_goal_share_button'),
                  onPressed: () => TextExportHelper.shareTxtFile(
                    context,
                    content: _exportedData,
                    fileName: _buildDefaultFileName(),
                    title: 'Share Goal Data',
                  ),
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Share'),
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const Key('export_goal_copy_bottom_button'),
                  onPressed: _copyToClipboard,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                  style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
