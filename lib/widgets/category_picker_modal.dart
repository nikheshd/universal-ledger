import 'package:flutter/material.dart';
import '../database/database.dart';
import '../theme/app_theme.dart';

/// Modal bottom sheet allowing the user to select a template category.
///
/// Follows the design pattern from GoalsSettingsScreen with an icon circle,
/// styled title, chevron, and rounded container tiles.
class CategoryPickerModal {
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
