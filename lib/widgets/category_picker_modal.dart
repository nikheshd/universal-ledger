import 'package:flutter/material.dart';
import '../database/database.dart';
import '../theme/app_theme.dart';

/// Modal bottom sheet allowing the user to select a template category.
///
/// Follows the design pattern from GoalsSettingsScreen with an icon circle,
/// styled title, chevron, and rounded container tiles.
class CategoryPickerModal {
  /// Opens the category picker supporting single-category tap or "Multi-Category" selection.
  static Future<({bool cancelled, List<Template> templates})> showForDashboard(
    BuildContext context, {
    required List<Template> templates,
    String title = 'Select Category',
  }) async {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final res = await showModalBottomSheet<List<Template>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(styles.radiusLarge)),
      ),
      builder: (bottomSheetContext) {
        bool multiMode = false;
        final selectedIds = <String>{};

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.all(styles.spacingMedium),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          multiMode ? 'Select Categories' : title,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(bottomSheetContext).pop(),
                        ),
                      ],
                    ),
                    SizedBox(height: styles.spacingSmall),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: multiMode ? templates.length : templates.length + 1,
                        separatorBuilder: (_, _) => SizedBox(height: styles.spacingSmall),
                        itemBuilder: (_, idx) {
                          if (!multiMode && idx == 0) {
                            return InkWell(
                              borderRadius: BorderRadius.circular(styles.radiusMedium),
                              onTap: () => setModalState(() => multiMode = true),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: styles.spacingMedium,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(styles.radiusMedium),
                                  border: Border.all(
                                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: colorScheme.primaryContainer,
                                      child: Icon(
                                        Icons.layers_outlined,
                                        size: 18,
                                        color: colorScheme.onPrimaryContainer,
                                      ),
                                    ),
                                    SizedBox(width: styles.spacingMedium),
                                    Expanded(
                                      child: Text(
                                        'Multi-Category',
                                        style: textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: colorScheme.onSurface,
                                        ),
                                      ),
                                    ),
                                    Icon(Icons.chevron_right_rounded, color: colorScheme.onSurfaceVariant),
                                  ],
                                ),
                              ),
                            );
                          }
                          final t = templates[multiMode ? idx : idx - 1];
                          final accentColor = t.colorSeed != null
                              ? Color(t.colorSeed!)
                              : colorScheme.primary;
                          final isChecked = selectedIds.contains(t.id);

                          return InkWell(
                            borderRadius: BorderRadius.circular(styles.radiusMedium),
                            onTap: () {
                              if (multiMode) {
                                setModalState(() {
                                  if (isChecked) {
                                    selectedIds.remove(t.id);
                                  } else {
                                    selectedIds.add(t.id);
                                  }
                                });
                              } else {
                                Navigator.of(bottomSheetContext).pop([t]);
                              }
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: styles.spacingMedium,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isChecked
                                    ? accentColor.withValues(alpha: 0.14)
                                    : colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(styles.radiusMedium),
                                border: Border.all(
                                  color: isChecked
                                      ? accentColor.withValues(alpha: 0.6)
                                      : colorScheme.outlineVariant.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: accentColor.withValues(alpha: 0.15),
                                    child: Text(
                                      t.icon ?? t.name.characters.first.toUpperCase(),
                                      style: TextStyle(color: accentColor),
                                    ),
                                  ),
                                  SizedBox(width: styles.spacingMedium),
                                  Expanded(
                                    child: Text(
                                      t.name,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (multiMode)
                                    Icon(
                                      isChecked
                                          ? Icons.check_circle_rounded
                                          : Icons.circle_outlined,
                                      color: isChecked
                                          ? accentColor
                                          : colorScheme.onSurfaceVariant,
                                    )
                                  else
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (multiMode) ...[
                      SizedBox(height: styles.spacingMedium),
                      FilledButton(
                        onPressed: selectedIds.isEmpty
                            ? null
                            : () {
                                final picked = templates
                                    .where((t) => selectedIds.contains(t.id))
                                    .toList();
                                Navigator.of(bottomSheetContext).pop(picked);
                              },
                        child: Text(
                          selectedIds.isEmpty
                              ? 'Select Categories'
                              : 'Continue (${selectedIds.length})',
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (res == null) return (cancelled: true, templates: const <Template>[]);
    return (cancelled: false, templates: res);
  }

  /// Opens the category picker bottom sheet and returns the selected [Template], or `null` if cancelled.
  static Future<Template?> show(
    BuildContext context, {
    required List<Template> templates,
    String title = 'Select Category',
  }) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return showModalBottomSheet<Template>(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(styles.radiusLarge)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.all(styles.spacingMedium),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(bottomSheetContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (templates.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Text(
                        'No categories found. Create a category first.',
                        style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: templates.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (_, index) {
                        final template = templates[index];
                        final catColor = template.colorSeed != null
                            ? Color(template.colorSeed!)
                            : colorScheme.primary;

                        return ListTile(
                          key: Key('quick_log_cat_option_${template.id}'),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(styles.radiusMedium),
                            side: BorderSide(
                              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                          ),
                          tileColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                template.icon ?? '📁',
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                          title: Text(
                            template.name,
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          onTap: () {
                            Navigator.of(bottomSheetContext).pop(template);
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
    );
  }
}
