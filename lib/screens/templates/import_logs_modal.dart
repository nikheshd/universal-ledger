import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import '../../services/import/cashew_import_service.dart';
import '../../services/import/category_import_prompt_helper.dart';
import '../../services/import/log_import_validator.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../widgets/app_notification.dart';
import 'import_preview_screen.dart';

/// Modal bottom sheet allowing users to copy category-specific AI conversion prompts
/// and paste structured JSON outputs for validation and staging.
class ImportLogsModal extends StatefulWidget {
  final Template? template;
  final String? initialFilePath;
  final Future<String?> Function()? filePickerOverride;

  const ImportLogsModal({
    super.key,
    this.template,
    this.initialFilePath,
    this.filePickerOverride,
  });

  /// Displays the [ImportLogsModal] bottom sheet with required BLoC dependencies.
  static Future<bool?> show(
    BuildContext context, {
    Template? template,
    String? initialFilePath,
    Future<String?> Function()? filePickerOverride,
  }) {
    final styles = Theme.of(context).extension<AppStyles>();
    final logsBloc = context.read<LogsBloc>();
    final tagsBloc = context.read<TagsBloc>();
    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.read<TemplatesBloc>();
    } catch (_) {}

    return showModalBottomSheet<bool>(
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
          heightFactor: 0.92,
          child: ImportLogsModal(
            template: template,
            initialFilePath: initialFilePath,
            filePickerOverride: filePickerOverride,
          ),
        ),
      ),
    );
  }

  @override
  State<ImportLogsModal> createState() => _ImportLogsModalState();
}

class _ImportLogsModalState extends State<ImportLogsModal> with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _jsonController = TextEditingController();
  final ScrollController _pasteScrollController = ScrollController();
  final ScrollController _cashewScrollController = ScrollController();
  String? _selectedFilePath;
  List<String> _validationErrors = [];
  bool _isValidating = false;

  static const defaultCashewPath = r'C:\Users\user\Downloads\Mobile Devices\cashew-db-v48-Pixel112026-11-14-11-49-46-250Z.sql';

  bool get _isFinance => widget.template?.name.trim().toLowerCase() == 'finance';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _isFinance ? 2 : 1, vsync: this);
    _selectedFilePath = widget.initialFilePath;
  }

  @override
  void didUpdateWidget(ImportLogsModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIsFinance = oldWidget.template?.name.trim().toLowerCase() == 'finance';
    if (oldIsFinance != _isFinance) {
      _tabController.dispose();
      _tabController = TabController(length: _isFinance ? 2 : 1, vsync: this);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _jsonController.dispose();
    _pasteScrollController.dispose();
    _cashewScrollController.dispose();
    super.dispose();
  }

  Future<void> _pickTxtFile() async {
    try {
      String? content;
      String? fileName;

      if (widget.filePickerOverride != null) {
        final path = await widget.filePickerOverride!();
        if (path != null) {
          content = await File(path).readAsString();
          fileName = p.basename(path);
        }
      } else {
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['txt'],
        );
        if (file != null && file.path != null) {
          fileName = file.name;
          content = await File(file.path!).readAsString();
        }
      }

      if (content != null && mounted) {
        setState(() {
          _jsonController.text = content!;
          _validationErrors.clear();
        });
        AppHaptics.tap();
        AppNotification.show(context, 'Loaded ${fileName ?? '.txt file'}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _validationErrors = ['Failed to read .txt file: $e'];
        });
      }
    }
  }

  Future<void> _pickCashewFile() async {
    try {
      if (widget.filePickerOverride != null) {
        final path = await widget.filePickerOverride!();
        if (path != null && mounted) {
          setState(() {
            _selectedFilePath = path;
            _validationErrors.clear();
          });
        }
        return;
      }

      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['sql', 'db', 'sqlite'],
      );

      if (file != null && file.path != null && mounted) {
        setState(() {
          _selectedFilePath = file.path;
          _validationErrors.clear();
        });
      }
    } catch (e) {
      if (e is MissingPluginException || e.toString().contains('MissingPluginException')) {
        if (mounted) {
          setState(() {
            _validationErrors = [
              'File picker requires an app restart after plugin installation. Please restart the app or tap the detected backup file below.'
            ];
          });
        }
        return;
      }

      try {
        final fallback = await FilePicker.pickFile(
          type: FileType.any,
        );
        if (fallback != null && fallback.path != null && mounted) {
          setState(() {
            _selectedFilePath = fallback.path;
            _validationErrors.clear();
          });
        }
      } catch (err) {
        if (mounted) {
          setState(() {
            if (err.toString().contains('MissingPluginException') || err is MissingPluginException) {
              _validationErrors = [
                'File picker requires an app restart after plugin installation. Please restart the app or tap the detected backup file below.'
              ];
            } else {
              _validationErrors = ['Error selecting file: $err'];
            }
          });
        }
      }
    }
  }

  Future<void> _importFromCashew() async {
    final path = _selectedFilePath?.trim();
    if (path == null || path.isEmpty) {
      setState(() {
        _validationErrors = ['Please add or select your Cashew database file (.sql or .db).'];
      });
      return;
    }

    if (!File(path).existsSync()) {
      setState(() {
        _validationErrors = ['Selected file does not exist: $path'];
      });
      return;
    }

    setState(() {
      _isValidating = true;
      _validationErrors = [];
    });

    final cashewTemplate = widget.template ??
        const Template(
          id: 'finance',
          name: 'Finance',
          templateType: 'standard',
          allowsSelfGrouping: false,
          isPinnedToDashboard: false,
          numeric1Label: 'Amount',
          unit1Label: '₹',
        );

    final tagsState = context.read<TagsBloc>().state;
    final categoryTags = tagsState.tagsForTemplate(cashewTemplate.id);
    final globalTags = tagsState.tags;

    final result = CashewImportService.importFromSqliteFile(
      filePath: path,
      template: cashewTemplate,
      categoryTags: categoryTags,
      globalTags: globalTags,
    );

    setState(() {
      _isValidating = false;
    });

    if (!result.isValid) {
      setState(() {
        _validationErrors = result.fatalErrors;
      });
      AppHaptics.confirm();
      if (_cashewScrollController.hasClients) {
        _cashewScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    if (!mounted) return;

    final logsBloc = context.read<LogsBloc>();
    final tagsBloc = context.read<TagsBloc>();

    final imported = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: logsBloc),
            BlocProvider<TagsBloc>.value(value: tagsBloc),
          ],
          child: ImportPreviewScreen(
            template: widget.template ??
                const Template(
                  id: 'finance',
                  name: 'Finance',
                  templateType: 'standard',
                  allowsSelfGrouping: false,
                  isPinnedToDashboard: false,
                  numeric1Label: 'Amount',
                  unit1Label: '₹',
                ),
            validationResult: result,
          ),
        ),
      ),
    );

    if (imported == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      setState(() {
        _jsonController.text = data.text!;
        _validationErrors.clear();
      });
      AppNotification.show(context, 'Pasted from clipboard');
    } else {
      AppNotification.show(context, 'Clipboard empty');
    }
  }

  void _copyPrompt(String promptText) {
    Clipboard.setData(ClipboardData(text: promptText));
    AppHaptics.tap();
    AppNotification.show(context, 'Prompt copied');
  }

  Future<void> _validateAndPreview() async {
    final rawText = _jsonController.text.trim();
    if (rawText.isEmpty) {
      setState(() {
        _validationErrors = ['Please paste your logs data first.'];
      });
      AppHaptics.confirm();
      if (_pasteScrollController.hasClients) {
        _pasteScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    setState(() {
      _isValidating = true;
      _validationErrors = [];
    });

    final tagsState = context.read<TagsBloc>().state;
    final categoryTags = widget.template != null ? tagsState.tagsForTemplate(widget.template!.id) : <Tag>[];
    final globalTags = tagsState.tags;
    final existingLogs = context.read<LogsBloc>().state.logs;
    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.read<TemplatesBloc>();
    } catch (_) {}
    final availableTemplates = templatesBloc?.state.templates ?? <Template>[];
    final resolvedTemplate = widget.template ??
        (availableTemplates.isNotEmpty
            ? availableTemplates.first
            : const Template(
                id: 'all',
                name: 'All Categories',
                templateType: 'standard',
                allowsSelfGrouping: false,
                isPinnedToDashboard: false,
              ));

    final result = LogImportValidator.validate(
      rawJson: rawText,
      template: resolvedTemplate,
      categoryTags: categoryTags,
      globalTags: globalTags,
      existingLogs: existingLogs,
      availableTemplates: availableTemplates,
    );

    setState(() {
      _isValidating = false;
    });

    if (!result.isValid) {
      setState(() {
        _validationErrors = result.fatalErrors;
      });
      AppHaptics.confirm();
      if (_pasteScrollController.hasClients) {
        _pasteScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    // Check for category name mismatch warning only if single category was detected and it mismatches
    if (widget.template != null && result.categoryNameMismatch && result.detectedCategories.length <= 1) {
      final shouldProceed = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Category Mismatch'),
          content: Text(
            'The data indicates category "${result.payloadCategoryName}", but you are importing into "${widget.template!.name}".\n\nDo you want to proceed anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Proceed'),
            ),
          ],
        ),
      );

      if (shouldProceed != true) return;
    }

    if (!mounted) return;

    // Navigate to preview screen
    final logsBloc = context.read<LogsBloc>();
    final tagsBloc = context.read<TagsBloc>();

    final imported = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: logsBloc),
            BlocProvider<TagsBloc>.value(value: tagsBloc),
            if (templatesBloc != null) BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          ],
          child: ImportPreviewScreen(
            template: resolvedTemplate,
            validationResult: result,
          ),
        ),
      ),
    );

    if (imported == true && mounted) {
      // Pop the import modal sheet
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final isAll = widget.template == null;
    final accentColor = widget.template?.colorSeed != null
        ? Color(widget.template!.colorSeed!)
        : colorScheme.primary;

    final tagsState = context.watch<TagsBloc>().state;
    final categoryTags = widget.template != null ? tagsState.tagsForTemplate(widget.template!.id) : <Tag>[];
    final globalTags = tagsState.tags;

    TemplatesBloc? templatesBloc;
    try {
      templatesBloc = context.watch<TemplatesBloc>();
    } catch (_) {}
    final availableTemplates = templatesBloc?.state.templates ?? <Template>[];

    final generatedPrompt = isAll
        ? CategoryImportPromptHelper.generateMultiCategoryPrompt(
            templates: availableTemplates,
            allTags: globalTags,
          )
        : CategoryImportPromptHelper.generatePrompt(
            template: widget.template!,
            categoryTags: categoryTags,
            globalTags: globalTags,
          );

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
              child: isAll
                  ? Icon(Icons.apps_rounded, size: 20, color: accentColor)
                  : Text(widget.template!.icon ?? '📁', style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Import Logs',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    isAll ? 'All Categories' : widget.template!.name,
                    style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: accentColor,
          indicatorColor: accentColor,
          tabs: [
            if (_isFinance)
              const Tab(icon: Icon(Icons.account_balance_wallet_outlined, size: 20), text: 'Cashew DB'),
            const Tab(icon: Icon(Icons.paste_rounded, size: 20), text: 'Paste Data'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          if (_isFinance)
            _buildCashewTab(context, accentColor, styles),
          _buildPasteTab(context, generatedPrompt, accentColor, styles),
        ],
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _getFileMetadataText(String path) {
    try {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.lengthSync();
        return _formatFileSize(bytes);
      }
    } catch (_) {}
    return 'Ready to parse';
  }

  Widget _buildValidationErrorsCard(BuildContext context, AppStyles? styles) {
    if (_validationErrors.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      key: const Key('validation_errors_card'),
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
        border: Border.all(color: colorScheme.error, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: colorScheme.error.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: colorScheme.error.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.error_outline_rounded, color: colorScheme.error, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Validation Errors',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_validationErrors.length} ${_validationErrors.length == 1 ? 'issue needs attention' : 'issues need attention'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onErrorContainer.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, size: 18, color: colorScheme.onErrorContainer),
                tooltip: 'Dismiss errors',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  setState(() => _validationErrors.clear());
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 180),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _validationErrors.map((err) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Text(
                      '• $err',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colorScheme.onErrorContainer,
                        height: 1.3,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashewTab(
    BuildContext context,
    Color accentColor,
    AppStyles? styles,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasFile = _selectedFilePath != null && _selectedFilePath!.isNotEmpty;

    return SingleChildScrollView(
      controller: _cashewScrollController,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildValidationErrorsCard(context, styles),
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
                Icon(Icons.account_balance_wallet_outlined, color: accentColor, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Direct Cashew Backup Import',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Select your Cashew SQLite backup file (.sql or .db). All paid expenses, categories, and payment accounts will be extracted and converted to logs.',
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
          const SizedBox(height: 20),
          Text(
            'Cashew Database File',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          if (!hasFile) ...[
            InkWell(
              key: const Key('add_cashew_file_button'),
              onTap: _pickCashewFile,
              borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28.0, horizontal: 20.0),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.file_upload_outlined, size: 28, color: accentColor),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Add Cashew Backup File',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap to choose a .sql or .db file from your device',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.tonalIcon(
                      onPressed: _pickCashewFile,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Choose File'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (File(defaultCashewPath).existsSync()) ...[
              const SizedBox(height: 12),
              InkWell(
                key: const Key('detected_cashew_file_chip'),
                onTap: () {
                  setState(() {
                    _selectedFilePath = defaultCashewPath;
                    _validationErrors.clear();
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade900.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade400.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome, color: Colors.green.shade300, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Found Cashew backup on device',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Colors.green.shade300,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'cashew-db-v48...sql (939 paid expenses) • Tap to attach',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11.5,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.green.shade300),
                    ],
                  ),
                ),
              ),
            ],
          ] else
            Container(
              key: const Key('selected_cashew_file_card'),
              padding: const EdgeInsets.all(14.0),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        child: Icon(Icons.storage_rounded, size: 22, color: accentColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.basename(_selectedFilePath!),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _getFileMetadataText(_selectedFilePath!),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('remove_cashew_file_button'),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        tooltip: 'Remove file',
                        onPressed: () {
                          setState(() {
                            _selectedFilePath = null;
                            _validationErrors.clear();
                          });
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Colors.green.shade400, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'File ready to import',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.green.shade400,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('change_cashew_file_button'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                        label: const Text('Change File'),
                        onPressed: _pickCashewFile,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const Key('load_cashew_button'),
            onPressed: (_isValidating || !hasFile) ? null : _importFromCashew,
            icon: _isValidating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.arrow_forward_rounded, size: 18),
            label: Text(
              _isValidating ? 'Parsing Cashew Database...' : 'Load & Preview Expenses',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasteTab(
    BuildContext context,
    String promptText,
    Color accentColor,
    AppStyles? styles,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _pasteScrollController,
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildValidationErrorsCard(context, styles),

                // Prompt Box Card
                Container(
                  padding: const EdgeInsets.all(14.0),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                    border: Border.all(color: accentColor.withValues(alpha: 0.22)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_awesome, color: accentColor, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Prompt',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                          ),
                          FilledButton.icon(
                            key: const Key('copy_prompt_button'),
                            onPressed: () => _copyPrompt(promptText),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copy Prompt'),
                            style: FilledButton.styleFrom(
                              backgroundColor: accentColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 180),
                        width: double.infinity,
                        padding: const EdgeInsets.all(10.0),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                        ),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            promptText,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Paste Data Header & Action
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Paste or Upload',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('import_txt_file_button'),
                      icon: const Icon(Icons.upload_file_outlined, size: 16),
                      label: const Text('.txt File'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: _pickTxtFile,
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.paste_rounded, size: 16),
                      label: const Text('Paste'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: _pasteFromClipboard,
                    ),
                    if (_jsonController.text.isNotEmpty) ...[
                      IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        tooltip: 'Clear',
                        onPressed: () {
                          setState(() {
                            _jsonController.clear();
                            _validationErrors.clear();
                          });
                        },
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),

                // Text Field for Compressed/Pasted Data
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                    border: Border.all(
                      color: _validationErrors.isNotEmpty
                          ? colorScheme.error
                          : colorScheme.outlineVariant.withValues(alpha: 0.4),
                      width: _validationErrors.isNotEmpty ? 1.5 : 1.0,
                    ),
                  ),
                  child: TextField(
                    controller: _jsonController,
                    minLines: 6,
                    maxLines: 12,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Paste logs data here...\n\n# Universal Ledger: ${widget.template?.name ?? 'Category'}\n2026-11-15 | Title | 45.5 | Tag1 | Notes',
                      hintStyle: TextStyle(
                        color: colorScheme.outline.withValues(alpha: 0.5),
                        fontFamily: 'monospace',
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(14.0),
                    ),
                    onChanged: (_) {
                      if (_validationErrors.isNotEmpty) {
                        setState(() => _validationErrors.clear());
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        // Pinned Bottom Bar: Validate & Preview
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              icon: _isValidating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.arrow_forward_rounded, size: 20),
              label: Text(
                _isValidating ? 'Validating...' : 'Validate & Preview',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                ),
              ),
              onPressed: _isValidating ? null : _validateAndPreview,
            ),
          ),
        ),
      ],
    );
  }
}
