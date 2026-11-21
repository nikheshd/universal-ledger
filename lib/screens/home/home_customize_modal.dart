import 'package:flutter/material.dart';

import '../../services/home_layout_service.dart';
import '../../theme/app_theme.dart';

/// Modal bottom sheet allowing users to hide, show, and rearrange sections on the Home screen.
class HomeCustomizeModal extends StatefulWidget {
  const HomeCustomizeModal({super.key});

  /// Displays the [HomeCustomizeModal] bottom sheet.
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const HomeCustomizeModal(),
    );
  }

  @override
  State<HomeCustomizeModal> createState() => _HomeCustomizeModalState();
}

class _HomeCustomizeModalState extends State<HomeCustomizeModal> {
  late List<HomeSectionConfig> _sections;

  @override
  void initState() {
    super.initState();
    _sections = List.from(HomeLayoutService.layoutNotifier.value);
  }

  void _onReorderItem(int oldIndex, int newIndex) {
    setState(() {
      final item = _sections.removeAt(oldIndex);
      _sections.insert(newIndex, item);
    });
    HomeLayoutService.saveLayout(_sections);
  }

  void _toggleVisibility(int index, bool isVisible) {
    setState(() {
      _sections[index] = _sections[index].copyWith(isVisible: isVisible);
    });
    HomeLayoutService.saveLayout(_sections);
  }

  void _resetToDefault() {
    setState(() {
      _sections = List.from(HomeLayoutService.defaultSections);
    });
    HomeLayoutService.resetToDefault();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    return Material(
      color: colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Padding(
                padding: EdgeInsets.symmetric(horizontal: styles.spacingMedium, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Customize Home',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Drag to reorder sections. Toggle to hide or show.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('home_customize_reset_button'),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Reset', style: TextStyle(fontSize: 12)),
                      onPressed: _resetToDefault,
                    ),
                  ],
                ),
              ),

              Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 1),

              // Reorderable Section List
              Flexible(
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.symmetric(
                    horizontal: styles.spacingMedium,
                    vertical: styles.spacingSmall,
                  ),
                  itemCount: _sections.length,
                  onReorderItem: _onReorderItem,
                  buildDefaultDragHandles: false,
                  itemBuilder: (context, index) {
                    final section = _sections[index];
                    final def = HomeLayoutService.getDefinition(section.id);
                    if (def == null) return SizedBox.shrink(key: ValueKey(section.id));

                    return Container(
                      key: ValueKey('section_customize_${section.id}'),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(
                          alpha: section.isVisible ? 0.4 : 0.15,
                        ),
                        borderRadius: BorderRadius.circular(styles.radiusMedium),
                        border: Border.all(
                          color: section.isVisible
                              ? colorScheme.outlineVariant.withValues(alpha: 0.3)
                              : colorScheme.outlineVariant.withValues(alpha: 0.1),
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: section.isVisible
                                ? colorScheme.primaryContainer
                                : colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(styles.radiusSmall),
                          ),
                          child: Icon(
                            def.icon,
                            size: 20,
                            color: section.isVisible
                                ? colorScheme.onPrimaryContainer
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                        title: Text(
                          def.title,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: section.isVisible
                                ? colorScheme.onSurface
                                : colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                          ),
                        ),
                        subtitle: Text(
                          def.description,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch.adaptive(
                              key: Key('toggle_section_${section.id}'),
                              value: section.isVisible,
                              onChanged: (val) => _toggleVisibility(index, val),
                            ),
                            ReorderableDragStartListener(
                              index: index,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  Icons.drag_handle_rounded,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 1),

              // Done Button
              Padding(
                padding: EdgeInsets.all(styles.spacingMedium),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('home_customize_done_button'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
