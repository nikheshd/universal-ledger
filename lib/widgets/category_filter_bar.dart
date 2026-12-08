import 'package:flutter/material.dart';

import '../database/database.dart';
import '../theme/app_theme.dart';

/// Reusable horizontal category filter bar matching the home tab aesthetics.
///
/// Displays an "All" chip followed by chips for each available [Template],
/// styled with each category's distinct [Template.colorSeed] and [Template.icon].
class CategoryFilterBar extends StatelessWidget {
  final List<Template> templates;
  final String? selectedTemplateId;
  final ValueChanged<String?> onSelectCategory;
  final String keyPrefix;

  const CategoryFilterBar({
    super.key,
    required this.templates,
    required this.selectedTemplateId,
    required this.onSelectCategory,
    this.keyPrefix = 'category_filter',
  });

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: styles.spacingMedium),
        children: [
          // "All" chip
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: FilterChip(
              key: Key('${keyPrefix}_all'),
              selected: selectedTemplateId == null,
              avatar: Icon(
                Icons.apps_rounded,
                size: 16,
                color: selectedTemplateId == null ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
              ),
              label: const Text('All'),
              labelStyle: TextStyle(
                fontWeight: selectedTemplateId == null ? FontWeight.bold : FontWeight.w500,
                color: selectedTemplateId == null ? colorScheme.onPrimary : colorScheme.onSurface,
                fontSize: 13,
              ),
              selectedColor: colorScheme.primary,
              backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              showCheckmark: false,
              side: BorderSide(
                color: selectedTemplateId == null
                    ? Colors.transparent
                    : colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(styles.radiusSmall)),
              onSelected: (_) => onSelectCategory(null),
            ),
          ),

          // Category chips
          for (final template in templates) ...[
            Builder(builder: (context) {
              final chipColor = template.colorSeed != null
                  ? Color(template.colorSeed!)
                  : colorScheme.primary;
              final isSelected = selectedTemplateId == template.id;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: FilterChip(
                  key: Key('${keyPrefix}_${template.id}'),
                  selected: isSelected,
                  avatar: template.icon != null
                      ? Text(template.icon!, style: const TextStyle(fontSize: 14))
                      : null,
                  label: Text(template.name),
                  labelStyle: TextStyle(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
                    fontSize: 13,
                  ),
                  selectedColor: chipColor,
                  backgroundColor: chipColor.withValues(alpha: 0.12),
                  showCheckmark: false,
                  side: BorderSide(
                    color: isSelected ? chipColor : chipColor.withValues(alpha: 0.4),
                    width: isSelected ? 1.5 : 1.0,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(styles.radiusSmall)),
                  onSelected: (_) => onSelectCategory(template.id),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
