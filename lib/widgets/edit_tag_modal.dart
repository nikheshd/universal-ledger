import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/logs/logs_bloc.dart';
import '../blocs/logs/logs_event.dart';
import '../blocs/tags/tags_bloc.dart';
import '../database/database.dart';
import '../theme/app_theme.dart';
import 'app_notification.dart';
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

  /// Optional callback invoked when changes are saved in staging mode instead of directly writing to database.
  final ValueChanged<Tag>? onTagSaved;

  const EditTagModal({
    super.key,
    required this.templateId,
    required this.tag,
    this.accentColor,
    this.onTagSaved,
  });

  /// Displays the [EditTagModal] bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String templateId,
    required Tag tag,
    Color? accentColor,
    ValueChanged<Tag>? onTagSaved,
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
      enableDrag: false,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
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
            onTagSaved: onTagSaved,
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

  bool _isHandlingBackPress = false;
  bool _isPopped = false;

  void _safePop() {
    if (_isPopped || !mounted) return;
    _isPopped = true;
    _canPopNow = true;
    Navigator.of(context).pop();
  }

  Future<void> _handleBackPress() async {
    if (_isHandlingBackPress || _isPopped || !mounted) return;
    _isHandlingBackPress = true;
    try {
      if (!_hasUserModifiedInput()) {
        _safePop();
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

      if (discard == true && mounted && !_isPopped) {
        _safePop();
      }
    } finally {
      _isHandlingBackPress = false;
    }
  }

  void _saveChanges() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorMessage = 'Tag name cannot be empty');
      return;
    }

    final tagsBloc = context.read<TagsBloc>();
    final allTags = tagsBloc.state.tags;
    final isDuplicate = allTags.any(
      (t) => t.id != widget.tag.id && t.name.trim().toLowerCase() == trimmed.toLowerCase(),
    );
    if (isDuplicate) {
      setState(() => _errorMessage = 'Tag "$trimmed" already exists.');
      return;
    }

    final updatedTag = Tag(
      id: widget.tag.id,
      templateId: widget.templateId,
      name: trimmed,
      icon: _selectedEmoji,
      colorSeed: widget.tag.colorSeed,
    );

    if (widget.onTagSaved != null) {
      widget.onTagSaved!(updatedTag);
      _safePop();
      return;
    }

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

    AppNotification.show(context, 'Tag updated');
    _safePop();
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
          const SizedBox(height: 8),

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
                  foregroundColor: colorScheme.onPrimary,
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

