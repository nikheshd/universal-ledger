import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../database/database.dart';
import '../../services/category_order_service.dart';
import '../../theme/app_theme.dart';
import '../logs/quick_log_bottom_sheet.dart';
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
  List<String>? _customOrder;

  @override
  void initState() {
    super.initState();
    _loadCustomOrder();
  }

  Future<void> _loadCustomOrder() async {
    final order = await CategoryOrderService.loadOrder();
    if (mounted) {
      setState(() {
        _customOrder = order;
      });
    }
  }

  void _onReorder(int oldIndex, int newIndex, List<Template> currentTemplates) {
    final list = List<Template>.from(currentTemplates);
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    final newIds = list.map((t) => t.id).toList();
    setState(() {
      _customOrder = newIds;
    });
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
      child: Row(
        children: [
          if (Navigator.of(context).canPop()) ...[
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new, size: 20, color: colorScheme.onSurface),
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 4),
          ],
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
              icon: const Icon(Icons.swap_vert),
              tooltip: 'Rearrange categories',
              onPressed: () {
                setState(() {
                  _isReorderMode = true;
                });
              },
            ),
            IconButton(
              key: const Key('add_category_button'),
              icon: const Icon(Icons.add),
              tooltip: 'Add Category',
              onPressed: () {
                context.push('/create-template');
              },
            ),
          ],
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
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              Expanded(
                child: BlocBuilder<TemplatesBloc, TemplatesState>(
                  builder: (context, state) {
                    if (state.status == TemplatesStatus.loading && state.templates.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (state.status == TemplatesStatus.failure) {
                      return Center(child: Text('Error: ${state.error}'));
                    }

                    final allTemplates = state.templates;

                    if (allTemplates.isEmpty) {
                      return const Center(child: Text('No categories found.'));
                    }

                    final orderedTemplates = CategoryOrderService.sortTemplates(
                      templates: allTemplates,
                      getId: (t) => t.id,
                      order: _customOrder,
                    );

                    return ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      padding: EdgeInsets.fromLTRB(
                        styles?.spacingMedium ?? 16.0,
                        styles?.spacingSmall ?? 8.0,
                        styles?.spacingMedium ?? 16.0,
                        24.0,
                      ),
                      itemCount: orderedTemplates.length,
                      onReorderItem: (oldIndex, newIndex) =>
                          _onReorder(oldIndex, newIndex, orderedTemplates),
                      itemBuilder: (context, index) {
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
                ),
              ),
            ],
          ),
        ),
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
                if (GoRouter.maybeOf(context) != null) {
                  context.push('/template-detail', extra: template);
                } else {
                  final templatesBloc = context.read<TemplatesBloc>();
                  final logsBloc = context.read<LogsBloc>();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MultiBlocProvider(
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
                    Text(
                      template.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Right: Quick Action OR Reorder Drag Handle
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
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(radiusSmall),
                  ),
                  child: IconButton(
                    color: iconColor,
                    icon: const Icon(Icons.add, size: 24),
                    tooltip: 'Quick log',
                    onPressed: () {
                      QuickLogBottomSheet.show(context, template: template);
                    },
                  ),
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
