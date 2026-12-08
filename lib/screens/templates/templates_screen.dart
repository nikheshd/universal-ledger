import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../blocs/templates/templates_state.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/tags/tags_bloc.dart';
import '../../database/database.dart';
import '../../models/default_templates.dart';
import '../../services/category_order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/card_expansion_page_route.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/dotted_add_card.dart';
import '../logs/logs_screen.dart';
import '../logs/quick_log_bottom_sheet.dart';
import 'create_template_screen.dart';
import 'template_detail_screen.dart';

/// A screen that displays the library of all available tracking categories.
/// 
/// Provides a clear header with title, quick add category button, and drag-and-drop
/// rearrangement feature to reorder categories.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  bool _isReorderMode = false;
  final Set<String> _selectedPresetIds = {};

  @override
  void initState() {
    super.initState();
    CategoryOrderService.loadOrder().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _onReorder(int oldIndex, int newIndex, List<Template> currentTemplates) {
    if (oldIndex < 0 || oldIndex >= currentTemplates.length) return;
    if (newIndex > currentTemplates.length) {
      newIndex = currentTemplates.length;
    }
    final list = List<Template>.from(currentTemplates);
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    final newIds = list.map((t) => t.id).toList();
    CategoryOrderService.saveOrder(newIds);
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: styles?.spacingMedium ?? 16.0,
        vertical: styles?.spacingSmall ?? 8.0,
      ),
      child: SizedBox(
        height: 48.0,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                _isReorderMode ? 'Rearrange Categories' : 'Categories',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_isReorderMode)
              IconButton(
                key: const Key('category_reorder_done_button'),
                icon: Icon(Icons.check, color: colorScheme.primary),
                tooltip: 'Done',
                onPressed: () {
                  setState(() {
                    _isReorderMode = false;
                  });
                },
              )
            else ...[
              IconButton(
                key: const Key('reorder_categories_button'),
                icon: const Icon(Icons.swap_vert_rounded),
                tooltip: 'Rearrange categories',
                onPressed: () {
                  setState(() {
                    _isReorderMode = true;
                  });
                },
              ),
              const SizedBox(width: 6),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colorScheme.primary,
                ),
                child: IconButton(
                  key: const Key('add_category_button'),
                  icon: Icon(Icons.add, color: colorScheme.onPrimary, size: 20),
                  tooltip: 'Add Category',
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    AppHaptics.tap();
                    _showAddCategoryOptions(context);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _togglePresetSelection(String id) {
    setState(() {
      if (_selectedPresetIds.contains(id)) {
        _selectedPresetIds.remove(id);
      } else {
        _selectedPresetIds.add(id);
      }
    });
  }

  void _openPresetDetail(BuildContext context, DefaultTemplatePreset preset) {
    final template = preset.toTemplate();
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/template-detail',
        extra: TemplateDetailArgs(
          template: template,
          isPreview: true,
          previewTags: preset.defaultTags,
        ),
      );
    } else {
      final templatesBloc = context.read<TemplatesBloc>();
      final logsBloc = context.read<LogsBloc>();
      TagsBloc? tagsBloc;
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}

      Navigator.of(context).push(
        CardExpansionPageRoute(
          child: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: TemplateDetailScreen(
              template: template,
              isPreview: true,
              previewTags: preset.defaultTags,
            ),
          ),
        ),
      );
    }
  }

  void _addSelectedCategories(BuildContext context) {
    final selectedPresets = DefaultTemplatePreset.presets
        .where((p) => _selectedPresetIds.contains(p.id))
        .toList();
    if (selectedPresets.isEmpty) return;

    context.read<TemplatesBloc>().add(SaveDefaultPresetsRequested(selectedPresets));
    try {
      context.read<TagsBloc>().add(const LoadTagsRequested());
    } catch (_) {}

    final count = selectedPresets.length;
    setState(() {
      _selectedPresetIds.clear();
    });

    AppNotification.show(
      context,
      count == 1 ? '1 category created' : '$count categories created',
    );
  }

  Widget _buildStarterBottomBar(BuildContext context, AppStyles? styles) {
    final count = _selectedPresetIds.length;
    final label = count == 1 ? 'Add Category' : 'Add Categories ($count)';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          styles?.spacingMedium ?? 16.0,
          8.0,
          styles?.spacingMedium ?? 16.0,
          12.0,
        ),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            key: const Key('add_selected_categories_button'),
            onPressed: () => _addSelectedCategories(context),
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }

  void _openPresetInCreate(BuildContext context, DefaultTemplatePreset preset) {
    if (GoRouter.maybeOf(context) != null) {
      context.push('/create-template', extra: preset);
    } else {
      final templatesBloc = context.read<TemplatesBloc>();
      TagsBloc? tagsBloc;
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: CreateTemplateScreen(initialPreset: preset),
          ),
        ),
      );
    }
  }

  void _openCustomCategory(BuildContext context) {
    if (GoRouter.maybeOf(context) != null) {
      context.push('/create-template');
    } else {
      final templatesBloc = context.read<TemplatesBloc>();
      TagsBloc? tagsBloc;
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: const CreateTemplateScreen(),
          ),
        ),
      );
    }
  }

  void _showAddCategoryOptions(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(styles?.radiusLarge ?? 24.0),
        ),
      ),
      builder: (sheetCtx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.85,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Add Category',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose a starter category or build a custom one:',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          key: const Key('custom_category_option_tile'),
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.add, color: colorScheme.primary),
                          ),
                          title: const Text('Custom Category', style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: const Text('Start from scratch with custom fields and units'),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                          onTap: () {
                            AppHaptics.tap();
                            Navigator.of(sheetCtx).pop();
                            _openCustomCategory(context);
                          },
                        ),
                        const Divider(height: 24),
                        ...DefaultTemplatePreset.presets.map((preset) {
                          final accentColor = Color(preset.colorSeed);
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(preset.icon, style: const TextStyle(fontSize: 20)),
                              ),
                            ),
                            title: Text(preset.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(preset.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                            onTap: () {
                              Navigator.of(sheetCtx).pop();
                              _openPresetInCreate(context, preset);
                            },
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyStateWithDefaultCategories(BuildContext context, AppStyles? styles) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: styles?.spacingMedium ?? 16.0,
        vertical: styles?.spacingSmall ?? 8.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
              border: Border.all(color: colorScheme.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.category_outlined, color: colorScheme.primary, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Default Categories',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Choose from our starter categories below or create a custom one to begin tracking.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('create_custom_category_button'),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Create Custom Category'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 14.0),
                ),
              ),
              onPressed: () {
                AppHaptics.tap();
                _openCustomCategory(context);
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Starter Categories',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          ...DefaultTemplatePreset.presets.map((preset) {
            final accentColor = Color(preset.colorSeed);
            final isSelected = _selectedPresetIds.contains(preset.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Card(
                key: Key('starter_category_card_${preset.name.toLowerCase()}'),
                elevation: 0,
                color: isSelected
                    ? accentColor.withValues(alpha: 0.12)
                    : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                  side: BorderSide(
                    color: isSelected
                        ? accentColor
                        : colorScheme.outlineVariant.withValues(alpha: 0.3),
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(styles?.radiusMedium ?? 16.0),
                  onTap: () => _openPresetDetail(context, preset),
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(preset.icon, style: const TextStyle(fontSize: 22)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                preset.name,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                preset.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        isSelected
                            ? FilledButton.icon(
                                key: Key('add_preset_button_${preset.name.toLowerCase()}'),
                                icon: const Icon(Icons.check, size: 16),
                                label: const Text('Added', style: TextStyle(fontWeight: FontWeight.bold)),
                                style: FilledButton.styleFrom(
                                  backgroundColor: accentColor,
                                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () => _togglePresetSelection(preset.id),
                              )
                            : FilledButton.tonal(
                                key: Key('add_preset_button_${preset.name.toLowerCase()}'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: accentColor.withValues(alpha: 0.15),
                                  foregroundColor: accentColor,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () => _togglePresetSelection(preset.id),
                                child: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>();

    return PopScope(
      canPop: !_isReorderMode,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isReorderMode) {
          setState(() {
            _isReorderMode = false;
          });
        }
      },
      child: BlocBuilder<TemplatesBloc, TemplatesState>(
        builder: (context, state) {
          final allTemplates = state.templates;
          final isStarterEmpty = allTemplates.isEmpty;

          return Scaffold(
            bottomNavigationBar: (isStarterEmpty && _selectedPresetIds.isNotEmpty)
                ? _buildStarterBottomBar(context, styles)
                : null,
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        if (state.status == TemplatesStatus.loading && isStarterEmpty) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        if (state.status == TemplatesStatus.failure) {
                          return Center(child: Text('Error: ${state.error}'));
                        }

                        if (isStarterEmpty) {
                          return _buildEmptyStateWithDefaultCategories(context, styles);
                        }

                        return ValueListenableBuilder<int>(
                          valueListenable: CategoryOrderService.orderVersion,
                          builder: (context, _, _) {
                            final orderedTemplates = CategoryOrderService.sortTemplates(
                              templates: allTemplates,
                              getId: (t) => t.id,
                            );

                            return ReorderableListView.builder(
                          buildDefaultDragHandles: false,
                          padding: EdgeInsets.fromLTRB(
                            styles?.spacingMedium ?? 16.0,
                            styles?.spacingSmall ?? 8.0,
                            styles?.spacingMedium ?? 16.0,
                            24.0,
                          ),
                          itemCount: _isReorderMode
                              ? orderedTemplates.length
                              : orderedTemplates.length + 1,
                          onReorderItem: (oldIndex, newIndex) =>
                              _onReorder(oldIndex, newIndex, orderedTemplates),
                          itemBuilder: (context, index) {
                            if (!_isReorderMode && index == orderedTemplates.length) {
                              return Padding(
                                key: const ValueKey('categories_bottom_add_card'),
                                padding: const EdgeInsets.only(top: 4.0, bottom: 12.0),
                                child: DottedAddCard(
                                  key: const Key('categories_bottom_add_category_button'),
                                  label: 'Add Category',
                                  onTap: () => _showAddCategoryOptions(context),
                                ),
                              );
                            }
                            final template = orderedTemplates[index];
                            return Padding(
                              key: ValueKey(template.id),
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: _TemplateCard(
                                template: template,
                                isReorderMode: _isReorderMode,
                                reorderIndex: index,
                              ),
                            );
                          },
                        );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A card widget representing a single category/template.
/// 
/// In normal mode: displays the category's icon, name, and a quick-action button
/// to immediately start logging data. Tapping opens category details.
/// In reorder mode: provides a drag handle and allows repositioning.
class _TemplateCard extends StatelessWidget {
  final Template template;
  final bool isReorderMode;
  final int? reorderIndex;

  const _TemplateCard({
    required this.template,
    this.isReorderMode = false,
    this.reorderIndex,
  });

  void _openCategoryLogs(BuildContext context, Template template) {
    if (GoRouter.maybeOf(context) != null) {
      context.push('/logs', extra: {'templateId': template.id});
    } else {
      final logsBloc = context.read<LogsBloc>();
      final templatesBloc = context.read<TemplatesBloc>();
      TagsBloc? tagsBloc;
      try {
        tagsBloc = context.read<TagsBloc>();
      } catch (_) {}
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              if (tagsBloc != null) BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: LogsScreen(
              initialTemplateId: template.id,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final styles = theme.extension<AppStyles>();
    final radiusMedium = styles?.radiusMedium ?? 14.0;
    final radiusSmall = styles?.radiusSmall ?? 12.0;
    final iconSize = styles?.iconSizeLarge ?? 28.0;

    // Determine card color based on colorSeed
    final cardColor = template.colorSeed != null
        ? Color(template.colorSeed!).withValues(alpha: 0.15)
        : theme.colorScheme.surface;

    final iconColor = template.colorSeed != null
        ? Color(template.colorSeed!)
        : theme.colorScheme.primary;

    Widget cardContent = Card(
      color: cardColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(radiusMedium),
        onTap: isReorderMode
            ? null
            : () {
                AppHaptics.tap();
                if (GoRouter.maybeOf(context) != null) {
                  context.push('/template-detail', extra: template);
                } else {
                  final templatesBloc = context.read<TemplatesBloc>();
                  final logsBloc = context.read<LogsBloc>();
                  Navigator.of(context).push(
                    CardExpansionPageRoute(
                      child: MultiBlocProvider(
                        providers: [
                          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
                          BlocProvider<LogsBloc>.value(value: logsBloc),
                        ],
                        child: TemplateDetailScreen(template: template),
                      ),
                    ),
                  );
                }
              },
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              // Left: Boxed Icon
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(radiusSmall),
                ),
                child: Center(
                  child: Text(
                    template.icon ?? '📁',
                    style: TextStyle(fontSize: iconSize),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Center: Stacked Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CrawlerText(
                      text: template.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      autoCrawl: true,
                    ),
                    if (template.description != null && template.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      CrawlerText(
                        text: template.description!.trim(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        autoCrawl: true,
                      ),
                    ],
                  ],
                ),
              ),

              // Right: Logs Shortcut & Quick Action OR Reorder Drag Handle
              if (isReorderMode && reorderIndex != null)
                ReorderableDragStartListener(
                  index: reorderIndex!,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(radiusSmall),
                    ),
                    child: Icon(Icons.drag_handle, color: iconColor),
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Shortcut to Category Logs
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(radiusSmall),
                      ),
                      child: IconButton(
                        key: Key('category_logs_button_${template.id}'),
                        color: iconColor,
                        icon: const Icon(Icons.history_rounded, size: 20),
                        tooltip: 'Category logs',
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          AppHaptics.tap();
                          _openCategoryLogs(context, template);
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Quick Log
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(radiusSmall),
                      ),
                      child: IconButton(
                        key: Key('category_quick_log_button_${template.id}'),
                        color: iconColor,
                        icon: const Icon(Icons.add, size: 22),
                        tooltip: 'Quick log',
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          AppHaptics.tap();
                          QuickLogBottomSheet.show(context, template: template);
                        },
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );

    if (isReorderMode && reorderIndex != null) {
      return ReorderableDelayedDragStartListener(
        index: reorderIndex!,
        child: cardContent,
      );
    }

    return cardContent;
  }
}
