import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../services/import/compact_import_export_service.dart';
import '../../theme/app_theme.dart';

/// Modal bottom sheet allowing users to preview and export category logs
/// in an ultra-compact, token-efficient delimited format without JSON boilerplate.
class ExportLogsModal extends StatefulWidget {
  final Template template;
  final List<Log>? customLogs;

  const ExportLogsModal({
    super.key,
    required this.template,
    this.customLogs,
  });

  /// Displays the [ExportLogsModal] bottom sheet with required BLoC dependencies.
  static Future<void> show(
    BuildContext context, {
    required Template template,
    List<Log>? customLogs,
  }) {
    final styles = Theme.of(context).extension<AppStyles>();
    final logsBloc = context.read<LogsBloc>();
    final tagsBloc = context.read<TagsBloc>();

    return showModalBottomSheet<void>(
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
          BlocProvider<TagsBloc>.value(value: tagsBloc),
        ],
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: ExportLogsModal(
            template: template,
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
    } else {
      final logsState = context.read<LogsBloc>().state;
      final allLogs = logsState.logs;
      categoryLogs = allLogs.where((l) => l.templateId == widget.template.id).toList();
    }

    final tagsState = context.read<TagsBloc>().state;
    final categoryTags = tagsState.tagsForTemplate(widget.template.id);

    _logCount = categoryLogs.length;
    _exportedData = CompactImportExportService.exportLogsToCompressedString(
      template: widget.template,
      logs: categoryLogs,
      categoryTags: categoryTags,
    );
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: _exportedData));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $_logCount logs in compressed format to clipboard!'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accentColor = widget.template.colorSeed != null
        ? Color(widget.template.colorSeed!)
        : colorScheme.primary;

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
              child: Text(widget.template.icon ?? '📁', style: const TextStyle(fontSize: 18)),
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
                    widget.template.name,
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

          // Pinned bottom action
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                key: const Key('copy_export_button'),
                icon: const Icon(Icons.copy_rounded, size: 20),
                label: const Text(
                  'Copy to Clipboard',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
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
    );
  }
}
