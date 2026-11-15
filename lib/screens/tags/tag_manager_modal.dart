import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tags/tags_bloc.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../../blocs/repetitive_logs/repetitive_logs_event.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../widgets/edit_tag_modal.dart';
import '../../widgets/icon_picker_modal.dart';

/// Predefined suggested tag template.
class PresetTag {
  final String name;
  final String icon;

  const PresetTag(this.name, this.icon);
}

/// A comprehensive catalogue of pre-existing suggested tags across health, fitness, work, and lifestyle.
const List<PresetTag> kDefaultPresetTags = [
  PresetTag('Morning', '🌅'),
  PresetTag('Afternoon', '☀️'),
  PresetTag('Evening', '🌙'),
  PresetTag('Night', '🌃'),
  PresetTag('Pre-workout', '⚡'),
  PresetTag('Post-workout', '💪'),
  PresetTag('Fasting', '⏳'),
  PresetTag('Home', '🏠'),
  PresetTag('Gym', '🏋️'),
  PresetTag('Outdoor', '🌳'),
  PresetTag('Work', '💼'),
  PresetTag('Travel', '✈️'),
  PresetTag('Rest', '🛌'),
  PresetTag('Sick', '🤒'),
  PresetTag('Cheat', '🍕'),
  PresetTag('Healthy', '🥗'),
  PresetTag('Important', '🔥'),
  PresetTag('Quick', '⏱️'),
  PresetTag('Heavy', '🧱'),
  PresetTag('Light', '🍃'),
];

/// Preset emoji list for custom tag creation.
const List<String> kTagPresetEmojis = [
  '🏷️', '⚡', '💪', '🌅', '☀️', '🌙', '🏋️', '🏃', '🥗', '🍕',
  '🎯', '🔥', '⏱️', '⏳', '🏠', '💼', '🌳', '🛌', '🤒', '⭐',
  '💧', '💊', '🍎', '☕', '🧘', '🚶', '🚴', '🏊', '🥊', '🎉',
];

/// Modal bottom sheet allowing users to create new tags, select from their own created tags
/// across categories, or choose from suggestions.
class TagManagerModal extends StatefulWidget {
  /// The parent category template ID.
  final String templateId;

  /// The parent category name for display.
  final String? templateName;

  /// Optional callback invoked when a tag is created or selected.
  final ValueChanged<Tag>? onTagSelected;

  /// If tags are managed in memory (e.g. during initial category creation),
  /// this callback allows adding directly to the in-memory list.
  final ValueChanged<PresetTag>? onInMemoryTagAdded;

  /// Existing in-memory tag names to exclude from suggestions when creating a new template.
  final List<String>? inMemoryTagNames;

  const TagManagerModal({
    super.key,
    required this.templateId,
    this.templateName,
    this.onTagSelected,
    this.onInMemoryTagAdded,
    this.inMemoryTagNames,
  });

  /// Opens the [TagManagerModal] bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String templateId,
    String? templateName,
    ValueChanged<Tag>? onTagSelected,
    ValueChanged<PresetTag>? onInMemoryTagAdded,
    List<String>? inMemoryTagNames,
  }) {
    final tagsBloc = context.read<TagsBloc>();

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BlocProvider<TagsBloc>.value(
        value: tagsBloc,
        child: TagManagerModal(
          templateId: templateId,
          templateName: templateName,
          onTagSelected: onTagSelected,
          onInMemoryTagAdded: onInMemoryTagAdded,
          inMemoryTagNames: inMemoryTagNames,
        ),
      ),
    );
  }

  @override
  State<TagManagerModal> createState() => _TagManagerModalState();
}

class _TagManagerModalState extends State<TagManagerModal> {
  final TextEditingController _nameController = TextEditingController();
  String _selectedEmoji = '🏷️';
  bool _canPopNow = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleBackPress() async {
    if (_nameController.text.trim().isEmpty) {
      if (mounted) {
        setState(() => _canPopNow = true);
        Navigator.of(context).pop();
      }
      return;
    }

    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Discard input?'),
        content: const Text('You have un-added tag text. Discard?'),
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

  void _createTag(String name, String icon) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    // Check if tag is already in this category
    final existingDbTags =
        context.read<TagsBloc>().state.tagsForTemplate(widget.templateId);
    final existingNames = widget.inMemoryTagNames ??
        existingDbTags.map((t) => t.name.toLowerCase()).toList();

    if (existingNames.contains(trimmed.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tag "$trimmed" already exists in this category.'),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    // Preserve existing icon if tag already exists in any category
    final allTags = context.read<TagsBloc>().state.tags;
    final existingGlobal = allTags.cast<Tag?>().firstWhere(
      (t) => t?.name.trim().toLowerCase() == trimmed.toLowerCase(),
      orElse: () => null,
    );
    final effectiveIcon = existingGlobal?.icon ?? icon;

    if (widget.onInMemoryTagAdded != null) {
      widget.onInMemoryTagAdded!(PresetTag(trimmed, effectiveIcon));
      _nameController.clear();
      return;
    }

    final tagsBloc = context.read<TagsBloc>();
    tagsBloc.add(
      CreateTagRequested(
        templateId: widget.templateId,
        name: trimmed,
        icon: effectiveIcon,
      ),
    );

    _nameController.clear();

    // Call onTagSelected if provided
    if (widget.onTagSelected != null) {
      final created = Tag(
        id: trimmed,
        templateId: widget.templateId,
        name: trimmed,
        icon: effectiveIcon,
        colorSeed: null,
      );
      widget.onTagSelected!(created);
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return BlocBuilder<TagsBloc, TagsState>(
      builder: (context, tagsState) {
        // Collect existing tags for this template (excluding system tags)
        final existingDbTags = tagsState
            .tagsForTemplate(widget.templateId)
            .where((t) => !_isSystemTag(t))
            .toList();
        final existingNames = widget.inMemoryTagNames ??
            existingDbTags.map((t) => t.name.toLowerCase()).toList();

        // Unique user-created tags across all categories in the database (excluding system tags)
        final Map<String, Tag> allUserTagsByName = {};
        for (final tag in tagsState.tags) {
          if (_isSystemTag(tag)) continue;
          final key = tag.name.trim().toLowerCase();
          if (!allUserTagsByName.containsKey(key)) {
            allUserTagsByName[key] = tag;
          }
        }

        // Available user-created tags not yet added to this category
        final availableUserTags = allUserTagsByName.values
            .where((tag) => !existingNames.contains(tag.name.trim().toLowerCase()))
            .toList();

        // Filter suggested preset tags that aren't already created in user tags or this category
        final availableSuggestions = kDefaultPresetTags.where(
          (preset) =>
              !existingNames.contains(preset.name.toLowerCase()) &&
              !allUserTagsByName.containsKey(preset.name.toLowerCase()),
        ).toList();

        // Validation for the current input text
        final input = _nameController.text.trim();
        final inputLower = input.toLowerCase();
        final bool isAlreadyInCurrent = input.isNotEmpty && existingNames.contains(inputLower);
        final Tag? matchedUserTag =
            input.isNotEmpty ? allUserTagsByName[inputLower] : null;
        final PresetTag? matchedPresetTag = input.isNotEmpty
            ? kDefaultPresetTags.cast<PresetTag?>().firstWhere(
                  (p) => p?.name.toLowerCase() == inputLower,
                  orElse: () => null,
                )
            : null;

        return PopScope(
          canPop: _canPopNow,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            _handleBackPress();
          },
          child: Container(
            padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 16.0,
            left: 16.0,
            right: 16.0,
            top: 16.0,
          ),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(styles?.radiusMedium ?? 24.0),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Grab Handle
                Center(
                  child: Container(
                    width: 40,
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
                    Expanded(
                      child: Row(
                        children: [
                          Icon(Icons.label_outline_rounded, color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.templateName != null
                                  ? '${widget.templateName} Tags'
                                  : 'Category Tags',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _handleBackPress,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Custom Tag Input Field
                Row(
                  children: [
                    // Emoji Selector
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        IconPickerModal.show(
                          context,
                          initialIcon: _selectedEmoji,
                          title: 'Select Tag Icon',
                          onSelected: (emoji) {
                            setState(() => _selectedEmoji = emoji);
                          },
                        );
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _selectedEmoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Tag Name Field
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (val) {
                          if (val.trim().isNotEmpty) {
                            if (isAlreadyInCurrent) {
                              return;
                            }
                            if (matchedUserTag != null) {
                              _createTag(
                                matchedUserTag.name,
                                matchedUserTag.icon ?? _selectedEmoji,
                              );
                            } else if (matchedPresetTag != null) {
                              _createTag(matchedPresetTag.name, matchedPresetTag.icon);
                            } else {
                              _createTag(val, _selectedEmoji);
                            }
                          }
                        },
                        decoration: InputDecoration(
                          hintText: 'New tag name...',
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Add Button
                    FilledButton(
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      onPressed: isAlreadyInCurrent
                          ? null
                          : () {
                              if (_nameController.text.trim().isNotEmpty) {
                                if (matchedUserTag != null) {
                                  _createTag(
                                    matchedUserTag.name,
                                    matchedUserTag.icon ?? _selectedEmoji,
                                  );
                                } else if (matchedPresetTag != null) {
                                  _createTag(
                                    matchedPresetTag.name,
                                    matchedPresetTag.icon,
                                  );
                                } else {
                                  _createTag(
                                    _nameController.text,
                                    _selectedEmoji,
                                  );
                                }
                              }
                            },
                      child: const Text('Add'),
                    ),
                  ],
                ),

                // Inline Tag Exists Warning / Option to Select
                if (isAlreadyInCurrent) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: colorScheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tag "$input" is already added to this category.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (matchedUserTag != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          matchedUserTag.icon ?? '🏷️',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tag "${matchedUserTag.name}" already exists.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                          ),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Select Tag'),
                          onPressed: () {
                            _createTag(
                              matchedUserTag.name,
                              matchedUserTag.icon ?? _selectedEmoji,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ] else if (matchedPresetTag != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.secondary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          matchedPresetTag.icon,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tag "${matchedPresetTag.name}" found in suggestions.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                          ),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Select Tag'),
                          onPressed: () {
                            _createTag(matchedPresetTag.name, matchedPresetTag.icon);
                          },
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // USER CREATED TAGS (across other categories)
                if (availableUserTags.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(Icons.person_outline, size: 16, color: colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Your Tags',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableUserTags.map((tag) {
                      return ActionChip(
                        avatar: Text(
                          tag.icon ?? '🏷️',
                          style: const TextStyle(fontSize: 14),
                        ),
                        label: Text(tag.name),
                        backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.2),
                        side: BorderSide(
                          color: colorScheme.primary.withValues(alpha: 0.3),
                        ),
                        onPressed: () {
                          _createTag(tag.name, tag.icon ?? '🏷️');
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],

                // SUGGESTED PRESET TAGS
                if (availableSuggestions.isNotEmpty) ...[
                  Text(
                    'Suggested Tags',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableSuggestions.map((preset) {
                      return ActionChip(
                        avatar: Text(preset.icon, style: const TextStyle(fontSize: 14)),
                        label: Text(preset.name),
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        side: BorderSide(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                        ),
                        onPressed: () {
                          _createTag(preset.name, preset.icon);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],

                // ACTIVE CATEGORY TAGS
                if (existingDbTags.isNotEmpty && widget.inMemoryTagNames == null) ...[
                  Text(
                    'Active Tags for this Category',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: existingDbTags.map((tag) {
                      final isImported = tag.name.toLowerCase() == 'imported' || tag.icon == 'file_download_outlined' || tag.icon == '⤓';
                      return InputChip(
                        avatar: isImported
                            ? const Icon(Icons.file_download_outlined, size: 14)
                            : Text(
                                tag.icon ?? '🏷️',
                                style: const TextStyle(fontSize: 13),
                              ),
                        label: Text(tag.name),
                        deleteIcon: const Icon(Icons.close, size: 13),
                        onDeleted: () {
                          context.read<TagsBloc>().add(
                            DeleteTagRequested(
                              tagId: tag.id,
                              templateId: widget.templateId,
                            ),
                          );
                          try {
                            context.read<LogsBloc>().add(const LoadLogsRequested());
                          } catch (_) {}
                          try {
                            context.read<RepetitiveLogsBloc>().add(const LoadRepetitiveLogsRequested());
                          } catch (_) {}
                        },
                        onPressed: () {
                          EditTagModal.show(
                            context,
                            templateId: widget.templateId,
                            tag: tag,
                          );
                        },
                        tooltip: 'Tap to edit tag',
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        labelPadding: const EdgeInsets.only(left: 2, right: 2),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
}
