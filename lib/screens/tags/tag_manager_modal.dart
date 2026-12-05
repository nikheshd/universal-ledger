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
import '../../widgets/app_notification.dart';
import '../../widgets/tag_box.dart';

/// Predefined suggested tag template.
class PresetTag {
  final String name;
  final String icon;

  const PresetTag(this.name, this.icon);
}

/// Modal bottom sheet allowing users to view device tags with category tags preselected at top,
/// search tags, unselect category tags, select other tags, edit any tag, or add new tags via a dedicated sheet.
class TagManagerModal extends StatefulWidget {
  /// The parent category template ID.
  final String templateId;

  /// The parent category name for display.
  final String? templateName;

  /// Optional callback invoked when a tag is created or selected.
  final ValueChanged<Tag>? onTagSelected;

  /// Optional callback invoked when a tag is unselected.
  final ValueChanged<Tag>? onTagUnselected;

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
    this.onTagUnselected,
    this.onInMemoryTagAdded,
    this.inMemoryTagNames,
  });

  /// Opens the [TagManagerModal] bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String templateId,
    String? templateName,
    ValueChanged<Tag>? onTagSelected,
    ValueChanged<Tag>? onTagUnselected,
    ValueChanged<PresetTag>? onInMemoryTagAdded,
    List<String>? inMemoryTagNames,
  }) {
    final tagsBloc = context.read<TagsBloc>();

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      backgroundColor: Colors.transparent,
      builder: (ctx) => BlocProvider<TagsBloc>.value(
        value: tagsBloc,
        child: TagManagerModal(
          templateId: templateId,
          templateName: templateName,
          onTagSelected: onTagSelected,
          onTagUnselected: onTagUnselected,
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
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late List<String> _inMemoryNames;

  bool _initialized = false;
  late List<Tag> _categoryTags;
  late List<Tag> _initialCategoryTags;
  late List<String> _initialInMemoryNames;

  final List<Tag> _stagedNewTags = [];
  final Map<String, Tag> _stagedEditedTags = {};
  final Set<String> _removedFromCategoryIds = {};
  final List<Tag> _addedFromOtherTags = [];

  bool _isHandlingBackPress = false;

  @override
  void initState() {
    super.initState();
    _inMemoryNames = List<String>.from(widget.inMemoryTagNames ?? []);
    _initialInMemoryNames = List<String>.from(_inMemoryNames);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final tagsBloc = context.read<TagsBloc>();
      final existingDbTags = tagsBloc.state
          .tagsForTemplate(widget.templateId)
          .where((t) => !_isSystemTag(t))
          .toList();

      if (widget.inMemoryTagNames != null) {
        _categoryTags = _inMemoryNames.map((name) {
          final existing = tagsBloc.state.tags.cast<Tag?>().firstWhere(
            (t) => t?.name.toLowerCase() == name.toLowerCase(),
            orElse: () => null,
          );
          return Tag(
            id: existing?.id ?? name,
            templateId: widget.templateId,
            name: name,
            icon: existing?.icon ?? '🏷️',
          );
        }).toList();
      } else {
        _categoryTags = List.from(existingDbTags);
      }
      _initialCategoryTags = List.from(_categoryTags);
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _createTag(String name, String icon) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    if (_categoryTags.any((t) => t.name.trim().toLowerCase() == trimmed.toLowerCase())) {
      AppNotification.show(context, 'Tag already in category');
      return;
    }

    final allTags = context.read<TagsBloc>().state.tags;
    final existingGlobal = allTags.cast<Tag?>().firstWhere(
      (t) => t?.name.trim().toLowerCase() == trimmed.toLowerCase(),
      orElse: () => null,
    );
    final effectiveIcon = existingGlobal?.icon ?? icon;

    final newTag = Tag(
      id: 'staged_${DateTime.now().microsecondsSinceEpoch}',
      templateId: widget.templateId,
      name: trimmed,
      icon: effectiveIcon,
    );

    setState(() {
      _stagedNewTags.add(newTag);
      _categoryTags.add(newTag);
      if (widget.inMemoryTagNames != null) {
        _inMemoryNames.add(trimmed.toLowerCase());
      }
    });
    if (widget.onTagSelected != null) {
      _saveChanges();
    }
  }

  void _addOtherTagToCategory(Tag tag) {
    if (_categoryTags.any((t) => t.name.trim().toLowerCase() == tag.name.trim().toLowerCase())) {
      return;
    }
    setState(() {
      _categoryTags.add(tag);
      _addedFromOtherTags.add(tag);
      _removedFromCategoryIds.remove(tag.id);
      if (widget.inMemoryTagNames != null) {
        _inMemoryNames.add(tag.name.toLowerCase());
      }
    });
    if (widget.onTagSelected != null) {
      _saveChanges();
    }
  }

  void _removeOrUnselectTag(Tag tag) {
    setState(() {
      _categoryTags.removeWhere((t) => t.id == tag.id || t.name.toLowerCase() == tag.name.toLowerCase());
      _removedFromCategoryIds.add(tag.id);
      _addedFromOtherTags.removeWhere((t) => t.id == tag.id || t.name.toLowerCase() == tag.name.toLowerCase());
      _stagedNewTags.removeWhere((t) => t.id == tag.id || t.name.toLowerCase() == tag.name.toLowerCase());
      if (widget.inMemoryTagNames != null) {
        _inMemoryNames.remove(tag.name.toLowerCase());
      }
    });
  }

  void _editTag(Tag tag) {
    EditTagModal.show(
      context,
      templateId: tag.templateId,
      tag: tag,
      onTagSaved: (updatedTag) {
        setState(() {
          _stagedEditedTags[tag.id] = updatedTag;
          final catIdx = _categoryTags.indexWhere((t) => t.id == tag.id || t.name.toLowerCase() == tag.name.toLowerCase());
          if (catIdx != -1) {
            _categoryTags[catIdx] = updatedTag;
          }
          final newIdx = _stagedNewTags.indexWhere((t) => t.id == tag.id);
          if (newIdx != -1) {
            _stagedNewTags[newIdx] = updatedTag;
          }
        });
      },
    );
  }

  bool _isDirty() {
    if (_stagedNewTags.isNotEmpty) return true;
    if (_stagedEditedTags.isNotEmpty) return true;
    if (_removedFromCategoryIds.isNotEmpty) return true;
    if (_addedFromOtherTags.isNotEmpty) return true;
    if (widget.inMemoryTagNames != null) {
      if (_inMemoryNames.length != _initialInMemoryNames.length) return true;
      for (int i = 0; i < _inMemoryNames.length; i++) {
        if (!_initialInMemoryNames.contains(_inMemoryNames[i])) return true;
      }
    }
    final initIds = _initialCategoryTags.map((t) => t.id).toList();
    final currIds = _categoryTags.map((t) => t.id).toList();
    if (initIds.length != currIds.length) return true;
    for (int i = 0; i < initIds.length; i++) {
      if (initIds[i] != currIds[i]) return true;
    }
    return false;
  }

  Future<void> _handleBackPress() async {
    if (_isHandlingBackPress || !mounted) return;
    _isHandlingBackPress = true;
    try {
      if (!_isDirty()) {
        Navigator.of(context).pop();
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
        Navigator.of(context).pop();
      }
    } finally {
      _isHandlingBackPress = false;
    }
  }

  void _saveChanges() {
    final tagsBloc = context.read<TagsBloc>();

    if (widget.inMemoryTagNames != null) {
      for (final tag in _stagedNewTags) {
        widget.onInMemoryTagAdded?.call(PresetTag(tag.name, tag.icon ?? '🏷️'));
      }
      for (final tag in _addedFromOtherTags) {
        widget.onInMemoryTagAdded?.call(PresetTag(tag.name, tag.icon ?? '🏷️'));
      }
    } else {
      // 1. Created tags that remained in category
      for (final tag in _stagedNewTags) {
        if (_categoryTags.any((t) => t.name.toLowerCase() == tag.name.toLowerCase())) {
          tagsBloc.add(
            CreateTagRequested(
              templateId: widget.templateId,
              name: tag.name,
              icon: tag.icon ?? '🏷️',
            ),
          );
          widget.onTagSelected?.call(tag);
        }
      }

      // 2. Added tags from other categories
      for (final tag in _addedFromOtherTags) {
        if (_categoryTags.any((t) => t.id == tag.id || t.name.toLowerCase() == tag.name.toLowerCase())) {
          tagsBloc.add(
            CreateTagRequested(
              templateId: widget.templateId,
              name: tag.name,
              icon: tag.icon ?? '🏷️',
            ),
          );
          widget.onTagSelected?.call(tag);
        }
      }

      // 3. Removed category tags
      for (final tagId in _removedFromCategoryIds) {
        final match = _initialCategoryTags.firstWhere(
          (t) => t.id == tagId,
          orElse: () => Tag(id: tagId, templateId: widget.templateId, name: ''),
        );
        widget.onTagUnselected?.call(match);
        if (!_stagedNewTags.any((t) => t.id == tagId)) {
          tagsBloc.add(
            DeleteTagRequested(
              tagId: tagId,
              templateId: widget.templateId,
            ),
          );
        }
      }

      // 4. Edited tags
      for (final entry in _stagedEditedTags.entries) {
        final tag = entry.value;
        final initial = _initialCategoryTags.firstWhere((t) => t.id == tag.id, orElse: () => tag);
        tagsBloc.add(
          UpdateTagRequested(
            tagId: tag.id,
            templateId: tag.templateId,
            oldName: initial.name,
            newName: tag.name,
            newIcon: tag.icon ?? '🏷️',
          ),
        );
      }

      try {
        context.read<LogsBloc>().add(const LoadLogsRequested());
      } catch (_) {}
      try {
        context.read<RepetitiveLogsBloc>().add(const LoadRepetitiveLogsRequested());
      } catch (_) {}
    }

    AppNotification.show(context, 'Tag changes saved');
    Navigator.of(context).pop();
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

  Future<void> _openAddTagSheet(BuildContext context) async {
    final tagsBloc = context.read<TagsBloc>();
    final styles = Theme.of(context).extension<AppStyles>();
    final colorScheme = Theme.of(context).colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.70,
      ),
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => BlocProvider<TagsBloc>.value(
        value: tagsBloc,
        child: Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(styles?.radiusMedium ?? 24.0),
            ),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 16.0,
            left: 16.0,
            right: 16.0,
            top: 16.0,
          ),
          child: _NewTagBottomSheet(
            templateId: widget.templateId,
            onTagCreated: (newTag) {
              _createTag(newTag.name, newTag.icon ?? '🏷️');
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return BlocBuilder<TagsBloc, TagsState>(
      builder: (context, tagsState) {
        final activeCatTags = _categoryTags;
        final existingNames = activeCatTags.map((t) => t.name.trim().toLowerCase()).toSet();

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

        // Filter by search query if non-empty
        final filteredCategoryTags = _searchQuery.isEmpty
            ? activeCatTags
            : activeCatTags
                .where((t) => t.name.toLowerCase().contains(_searchQuery))
                .toList();

        final filteredOtherTags = _searchQuery.isEmpty
            ? availableUserTags
            : availableUserTags
                .where((t) => t.name.toLowerCase().contains(_searchQuery))
                .toList();

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            _handleBackPress();
          },
          child: Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(styles?.radiusMedium ?? 24.0),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewInsets.bottom + 16.0,
                        left: 16.0,
                        right: 16.0,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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

                          // Search Bar
                          TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search tags...',
                              prefixIcon: const Icon(Icons.search, size: 20),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () => _searchController.clear(),
                                    )
                                  : null,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Add New Tag Button
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.tonalIcon(
                              key: const Key('add_new_tag_button'),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text(
                                'Add New Tag',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => _openAddTagSheet(context),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // 1. PRESELECTED CATEGORY TAGS AT TOP
                          if (filteredCategoryTags.isNotEmpty) ...[
                            Row(
                              children: [
                                Icon(Icons.check_circle_outline_rounded, size: 16, color: colorScheme.primary),
                                const SizedBox(width: 6),
                                Text(
                                  'Category Tags (${filteredCategoryTags.length})',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            UniformTagGrid(
                              minItemWidth: 104.0,
                              itemHeight: 36.0,
                              children: filteredCategoryTags.map((tag) {
                                return TagBox(
                                  name: tag.name,
                                  icon: tag.icon,
                                  isSelected: true,
                                  onDelete: () => _removeOrUnselectTag(tag),
                                  onTap: () => _removeOrUnselectTag(tag),
                                  onEdit: () => _editTag(tag),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // 2. TAGS FROM OTHER CATEGORIES IN THIS DEVICE
                          if (filteredOtherTags.isNotEmpty) ...[
                            Row(
                              children: [
                                Icon(Icons.style_outlined, size: 16, color: colorScheme.secondary),
                                const SizedBox(width: 6),
                                Text(
                                  'Tags from Other Categories (${filteredOtherTags.length})',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tap any tag to add it to this category',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 8),
                            UniformTagGrid(
                              minItemWidth: 104.0,
                              itemHeight: 36.0,
                              children: filteredOtherTags.map((tag) {
                                return TagBox(
                                  name: tag.name,
                                  icon: tag.icon,
                                  isSelected: false,
                                  onTap: () => _addOtherTagToCategory(tag),
                                  onEdit: () => _editTag(tag),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                          ],

                          if (filteredCategoryTags.isEmpty && filteredOtherTags.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24.0),
                              child: Center(
                                child: Text(
                                  _searchQuery.isNotEmpty
                                      ? 'No tags matching "$_searchQuery"'
                                      : 'No tags available yet. Tap "+ Add New Tag" to create one.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // Fixed Save Changes Button at Bottom
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 8.0),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        key: const Key('save_tag_changes_button'),
                        onPressed: _saveChanges,
                        child: const Text(
                          'Save Changes',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NewTagBottomSheet extends StatefulWidget {
  final String templateId;
  final ValueChanged<Tag> onTagCreated;

  const _NewTagBottomSheet({
    required this.templateId,
    required this.onTagCreated,
  });

  @override
  State<_NewTagBottomSheet> createState() => _NewTagBottomSheetState();
}

class _NewTagBottomSheetState extends State<_NewTagBottomSheet> {
  final TextEditingController _nameController = TextEditingController();
  String _selectedEmoji = '🏷️';
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorMessage = 'Tag name cannot be empty');
      return;
    }

    final tagsBloc = context.read<TagsBloc>();
    final allTags = tagsBloc.state.tags;
    final isDuplicate = allTags.any(
      (t) => t.name.trim().toLowerCase() == trimmed.toLowerCase(),
    );

    if (isDuplicate) {
      setState(() => _errorMessage = 'Tag "$trimmed" already exists.');
      return;
    }

    final newTag = Tag(
      id: trimmed,
      templateId: widget.templateId,
      name: trimmed,
      icon: _selectedEmoji,
      colorSeed: null,
    );

    widget.onTagCreated(newTag);
    Navigator.of(context).pop();
  }

  bool _hasUserModifiedInput() {
    return _nameController.text.trim().isNotEmpty || _selectedEmoji != '🏷️';
  }

  Future<void> _handleBackPress() async {
    if (!_hasUserModifiedInput()) {
      Navigator.of(context).pop();
      return;
    }

    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Discard input?'),
        content: const Text('You have unsaved changes. Discard input?'),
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
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackPress();
      },
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'New Tag',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _handleBackPress,
                ),
              ],
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                // Emoji Selector
                InkWell(
                  borderRadius: BorderRadius.circular(10),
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
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _selectedEmoji,
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Tag Name Field
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: 'New tag name...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      filled: true,
                      fillColor: colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _handleBackPress,
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _submit,
                child: const Text('Add Tag'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  }
}