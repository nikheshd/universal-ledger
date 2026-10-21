import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tags/tags_bloc.dart';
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

/// Modal bottom sheet allowing users to create new tags or select from pre-existing tags
/// for a specific category.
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

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _createTag(String name, String icon) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    if (widget.onInMemoryTagAdded != null) {
      widget.onInMemoryTagAdded!(PresetTag(trimmed, icon));
      _nameController.clear();
      return;
    }

    final tagsBloc = context.read<TagsBloc>();
    tagsBloc.add(
      CreateTagRequested(
        templateId: widget.templateId,
        name: trimmed,
        icon: icon,
      ),
    );

    _nameController.clear();

    // Call onTagSelected if provided
    if (widget.onTagSelected != null) {
      // Find or build temporary Tag instance
      final created = Tag(
        id: trimmed,
        templateId: widget.templateId,
        name: trimmed,
        icon: icon,
        colorSeed: null,
      );
      widget.onTagSelected!(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return BlocBuilder<TagsBloc, TagsState>(
      builder: (context, tagsState) {
        // Collect existing tags for this template
        final existingDbTags = tagsState.tagsForTemplate(widget.templateId);
        final existingNames = widget.inMemoryTagNames ??
            existingDbTags.map((t) => t.name.toLowerCase()).toList();

        // Filter suggested tags that aren't already created
        final availableSuggestions = kDefaultPresetTags.where(
          (preset) => !existingNames.contains(preset.name.toLowerCase()),
        ).toList();

        return Container(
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
                      onPressed: () => Navigator.of(context).pop(),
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
                            _createTag(val, _selectedEmoji);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: 'New tag name...',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      onPressed: () {
                        if (_nameController.text.trim().isNotEmpty) {
                          _createTag(_nameController.text, _selectedEmoji);
                        }
                      },
                      child: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Suggested Preset Tags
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
                        side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                        onPressed: () {
                          _createTag(preset.name, preset.icon);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],

                // Active Category Tags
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
                      return InputChip(
                        avatar: Text(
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
        );
      },
    );
  }
}

