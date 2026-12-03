import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../services/import/compact_import_export_service.dart';
import '../../services/import/text_export_helper.dart';
import '../../theme/app_theme.dart';

/// Modal bottom sheet allowing users to preview and export category logs
/// in an ultra-compact, token-efficient delimited format without JSON boilerplate.
class ExportLogsModal extends StatefulWidget {
  final Template? template;
  final List<Template>? templates;
  final List<Log>? customLogs;

  const ExportLogsModal({
    super.key,
    this.template,
    this.templates,
    this.customLogs,
  });

  /// Displays the [ExportLogsModal] bottom sheet with required BLoC dependencies.
  static Future<void> show(
    BuildContext context, {
    Template? template,
    List<Template>? templates,
    List<Log>? customLogs,
  }) {
    final styles = Theme.of(context).extension<AppStyles>();
    final logsBloc = context.read<LogsBloc>();
    final tagsBloc = context.read<TagsBloc>();
    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.read<TemplatesBloc>();
    } catch (_) {}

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
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider<LogsBloc>.value(value: logsBloc),
          BlocProvider<TagsBloc>.value(value: tagsBloc),
          if (templatesBloc != null) BlocProvider<TemplatesBloc>.value(value: templatesBloc),
        ],
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: ExportLogsModal(
            template: template,
            templates: templates,
            customLogs: customLogs,
          ),
        ),
      ),
    );
  }

  @override
  State<ExportLogsModal> createState() => _ExportLogsModalState();
}

class _ExportLogsModalState extends State<ExportLogsModal> {
  late String _exportedData;
  late int _logCount;

  @override
  void initState() {
    super.initState();
    _generateExportData();
  }

  void _generateExportData() {
    final List<Log> categoryLogs;
    if (widget.customLogs != null) {
      categoryLogs = widget.customLogs!;
    } else if (widget.template != null) {
      final logsState = context.read<LogsBloc>().state;
      final allLogs = logsState.logs;
      categoryLogs = allLogs.where((l) => l.templateId == widget.template!.id).toList();
    } else {
      final logsState = context.read<LogsBloc>().state;
      categoryLogs = logsState.logs;
    }

    final tagsState = context.read<TagsBloc>().state;
    final allTemplates = context.read<TemplatesBloc?>()?.state.templates ?? <Template>[];
    final templatesList = <Template>[];
    if (widget.templates != null && widget.templates!.isNotEmpty) {
      templatesList.addAll(widget.templates!);
    } else if (widget.template != null) {
      templatesList.add(widget.template!);
    } else {
      templatesList.addAll(allTemplates);
    }

    _logCount = categoryLogs.length;
    _exportedData = CompactImportExportService.exportLogsToCompressedString(
      template: widget.template,
      templates: templatesList,
      logs: categoryLogs,
      categoryTags: widget.template != null ? tagsState.tagsForTemplate(widget.template!.id) : const [],
      allTags: tagsState.tags,
    );
  }

  void _copyToClipboard() {
    TextExportHelper.copyWithWarning(
      context,
      _exportedData,
      defaultSuccessMessage: '$_logCount logs copied',
    );
  }

  String _buildDefaultFileName() {
    final now = DateTime.now();
    final date = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final isMulti = widget.templates != null && widget.templates!.length > 1;
    final rawName = isMulti ? 'logs' : (widget.template?.name ?? 'logs');
    final safeName = rawName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    return 'vidha_${safeName.isEmpty ? 'logs' : safeName}_$date.txt';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accentColor = widget.template?.colorSeed != null
        ? Color(widget.template!.colorSeed!)
        : colorScheme.primary;

    final isMulti = (widget.templates != null && widget.templates!.length > 1);
    final subtitleText = isMulti
        ? '${widget.templates!.length} categories'
        : (widget.template?.name ?? (widget.templates?.isNotEmpty == true ? widget.templates!.first.name : 'Ledger'));
    final iconText = isMulti
        ? '📁'
        : (widget.template?.icon ?? (widget.templates?.isNotEmpty == true ? widget.templates!.first.icon : '📁') ?? '📁');

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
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
              child: Text(iconText, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Export Logs',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    subtitleText,
                    style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info banner
                  Container(
                    padding: const EdgeInsets.all(14.0),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                      border: Border.all(color: accentColor.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.file_upload_outlined, color: accentColor, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Compressed Universal Ledger Format',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Exported in an ultra-compact pipe-delimited format without JSON overhead ({ } " \' =). Easily pasted into spreadsheets, AI tools, or back into this app.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Metadata row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$_logCount ${_logCount == 1 ? 'entry' : 'entries'}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('copy_export_header_button'),
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copy All'),
                        onPressed: _copyToClipboard,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Monospace Data Preview
                  Container(
                    constraints: const BoxConstraints(minHeight: 200, maxHeight: 360),
                    width: double.infinity,
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                      border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _exportedData,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Pinned bottom actions
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    key: const Key('export_logs_save_txt_button'),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('.txt'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                      ),
                    ),
                    onPressed: () => TextExportHelper.saveTxtFile(
                      context,
                      content: _exportedData,
                      defaultFileName: _buildDefaultFileName(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    key: const Key('export_logs_share_button'),
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Share'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                      ),
                    ),
                    onPressed: () => TextExportHelper.shareTxtFile(
                      context,
                      content: _exportedData,
                      fileName: _buildDefaultFileName(),
                      title: 'Share Logs Export',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        key: const Key('copy_export_button'),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text(
                          'Copy',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                          ),
                        ),
                        onPressed: _copyToClipboard,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
