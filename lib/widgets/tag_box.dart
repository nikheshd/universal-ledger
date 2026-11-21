import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'auto_scroll_text.dart';

/// A uniform-sized tag display box that renders an icon, an auto-scrolling label,
/// and optional selection or deletion controls.
class TagBox extends StatelessWidget {
  /// The tag label text.
  final String name;

  /// The emoji or icon string (defaults to '🏷️').
  final String? icon;

  /// Whether this tag is currently selected.
  final bool isSelected;

  /// Optional callback when the tag box is tapped.
  final VoidCallback? onTap;

  /// Optional callback to delete/remove the tag.
  final VoidCallback? onDelete;

  /// Optional callback to edit the tag.
  final VoidCallback? onEdit;

  /// Accent color for selection and border styling.
  final Color? accentColor;

  /// Fixed width for this tag box if specified.
  final double? width;

  /// Fixed height for this tag box (defaults to 36.0).
  final double height;

  const TagBox({
    super.key,
    required this.name,
    this.icon,
    this.isSelected = false,
    this.onTap,
    this.onDelete,
    this.onEdit,
    this.accentColor,
    this.width,
    this.height = 36.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = accentColor ?? colorScheme.primary;

    final isSpecialImported = name.toLowerCase() == 'imported' || icon == 'file_download_outlined' || icon == '⤓';
    final isSpecialRepetitive = name.toLowerCase() == 'repetitive' || icon == 'repeat_rounded' || icon == '🔁';

    Widget iconWidget;
    if (isSpecialImported) {
      iconWidget = Icon(Icons.file_download_outlined, size: 14, color: isSelected ? accent : colorScheme.onSurfaceVariant);
    } else if (isSpecialRepetitive) {
      iconWidget = Icon(Icons.repeat_rounded, size: 14, color: isSelected ? accent : colorScheme.onSurfaceVariant);
    } else {
      iconWidget = Text(
        icon != null && icon!.trim().isNotEmpty ? icon!.trim() : '🏷️',
        style: const TextStyle(fontSize: 13),
      );
    }

    final boxDecoration = BoxDecoration(
      color: isSelected
          ? accent.withValues(alpha: 0.16)
          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
      border: Border.all(
        color: isSelected
            ? accent
            : colorScheme.outlineVariant.withValues(alpha: 0.5),
        width: isSelected ? 1.5 : 1.0,
      ),
    );

    Widget content = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        decoration: boxDecoration,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isBounded = constraints.hasBoundedWidth;
            return Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                iconWidget,
                const SizedBox(width: 6),
                if (isBounded)
                  Expanded(
                    child: AutoScrollText(
                      text: name,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected ? accent : colorScheme.onSurface,
                        fontSize: 12,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160.0),
                    child: AutoScrollText(
                      text: name,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected ? accent : colorScheme.onSurface,
                        fontSize: 12,
                      ),
                    ),
                  ),
            if (onEdit != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.all(2.0),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 13,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onDelete,
                child: Padding(
                  padding: const EdgeInsets.all(2.0),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    ),
  ),
);

    if (width != null) {
      return SizedBox(width: width, height: height, child: content);
    }
    return SizedBox(height: height, child: content);
  }
}

/// Automatically arranges [TagBox] items into a responsive, perfectly aligned uniform grid
/// where every tag box has the exact same dimensions across rows.
class UniformTagGrid extends StatelessWidget {
  final List<Widget> children;
  final double minItemWidth;
  final double itemHeight;
  final double spacing;
  final double runSpacing;

  const UniformTagGrid({
    super.key,
    required this.children,
    this.minItemWidth = 100.0,
    this.itemHeight = 36.0,
    this.spacing = 8.0,
    this.runSpacing = 8.0,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        if (availableWidth <= 0 || availableWidth.isInfinite) {
          return Wrap(
            spacing: spacing,
            runSpacing: runSpacing,
            children: children,
          );
        }

        final columns = math.max(1, ((availableWidth + spacing) / (minItemWidth + spacing)).floor());
        final totalSpacing = (columns - 1) * spacing;
        final itemWidth = (availableWidth - totalSpacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: children.map((child) {
            return SizedBox(
              width: itemWidth,
              height: itemHeight,
              child: child,
            );
          }).toList(),
        );
      },
    );
  }
}
