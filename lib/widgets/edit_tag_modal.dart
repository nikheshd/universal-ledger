import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/logs/logs_bloc.dart';
import '../blocs/logs/logs_event.dart';
import '../blocs/tags/tags_bloc.dart';
import '../database/database.dart';
import '../theme/app_theme.dart';
import 'icon_picker_modal.dart';

/// Modal bottom sheet allowing users to edit an existing tag's name and icon.
///
/// Renaming a tag automatically cascades the updated name to all existing log entries
/// referencing the old tag name within this category.
class EditTagModal extends StatefulWidget {
  /// The parent template ID this tag belongs to.
  final String templateId;

  /// The active tag to edit.
  final Tag tag;

  /// Optional theme accent color.
  final Color? accentColor;

  const EditTagModal({
    super.key,
    required this.templateId,
    required this.tag,
    this.accentColor,
  });

  /// Displays the [EditTagModal] bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String templateId,
    required Tag tag,
    Color? accentColor,
  }) {
    final tagsBloc = context.read<TagsBloc>();
    LogsBloc? logsBloc;
    try {
      logsBloc = context.read<LogsBloc>();
    } catch (_) {}

    final styles = Theme.of(context).extension<AppStyles>();

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider<TagsBloc>.value(value: tagsBloc),
          if (logsBloc != null) BlocProvider<LogsBloc>.value(value: logsBloc),
        ],
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(styles?.radiusMedium ?? 24.0),
            ),
          ),
          child: EditTagModal(
            templateId: templateId,
            tag: tag,
            accentColor: accentColor,
          ),
        ),
      ),
    );
  }

  @override
  State<EditTagModal> createState() => _EditTagModalState();
}

class _EditTagModalState extends State<EditTagModal> {
  late final TextEditingController _nameController;
  late String _selectedEmoji;
  late final String _initialName;
  late final String _initialEmoji;
  String? _errorMessage;
  bool _canPopNow = false;

  @override
  void initState() {
    super.initState();
    _initialName = widget.tag.name.trim();
    _initialEmoji = widget.tag.icon ?? '🏷️';
    _nameController = TextEditingController(text: widget.tag.name);
    _selectedEmoji = widget.tag.icon ?? '🏷️';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool _hasUserModifiedInput() {
    return _nameController.text.trim() != _initialName || _selectedEmoji != _initialEmoji;
  }

  Future<void> _handleBackPress() async {
    if (!_hasUserModifiedInput()) {
      if (mounted) {
        setState(() => _canPopNow = true);
        Navigator.of(context).pop();
      }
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
      setState(() => _canPopNow = true);
      Navigator.of(context).pop();
    }
  }

  void _saveChanges() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorMessage = 'Tag name cannot be empty');
      return;
    }

    final tagsBloc = context.read<TagsBloc>();
    tagsBloc.add(
      UpdateTagRequested(
        tagId: widget.tag.id,
        templateId: widget.templateId,
        oldName: widget.tag.name,
        newName: trimmed,
        newIcon: _selectedEmoji,
      ),
    );

    try {
      context.read<LogsBloc>().add(const LoadLogsRequested());
    } catch (_) {}

    _canPopNow = true;
    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tag updated'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = widget.accentColor ?? colorScheme.primary;

    return PopScope(
      canPop: _canPopNow,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16.0,
        left: 16.0,
        right: 16.0,
        top: 12.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Grab Handle
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.edit_outlined, size: 20, color: accent),
                  const SizedBox(width: 8),
                  Text(
                    'Edit Tag',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close),
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Icon + Name Input Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji Selector Button
              InkWell(
                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                onTap: () {
                  IconPickerModal.show(
                    context,
                    initialIcon: _selectedEmoji,
                    title: 'Select Tag Icon',
                    accentColor: accent,
                    onSelected: (emoji) {
                      setState(() => _selectedEmoji = emoji);
                    },
                  );
                },
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      _selectedEmoji,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Tag Name TextField
              Expanded(
                child: TextField(
                  controller: _nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Tag Name',
                    errorText: _errorMessage,
                    hintText: 'e.g. Chest, Cardio, Heavy',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                    ),
                  ),
                  onChanged: (_) {
                    if (_errorMessage != null) {
                      setState(() => _errorMessage = null);
                    }
                  },
                  onSubmitted: (_) => _saveChanges(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _handleBackPress,
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Save Changes'),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                  ),
                ),
                onPressed: _saveChanges,
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}

