import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Preset categories of emojis for categories and tags.
const Map<String, List<String>> kCategorizedEmojiPresets = {
  'Fitness & Health': [
    '⚖️', '🏋️', '🏃', '🚴', '🏊', '🧘', '🚶', '🧗', '🥊', '⚽',
    '🏀', '🎾', '🥋', '🤸', '🥩', '💊', '🩺', '❤️', '🩸', '🧬',
  ],
  'Food & Nutrition': [
    '🥗', '🍎', '🥑', '🍳', '☕', '🍵', '💧', '🥤', '🍞', '🍗',
    '🍚', '🥛', '🥪', '🍕', '🍲', '🍪', '🍫', '🍏', '🍉', '🍇',
  ],
  'Productivity & Work': [
    '📚', '💻', '📝', '⏱️', '🎯', '📊', '📅', '📌', '✉️', '🧠',
    '💡', '⏰', '📈', '💼', '🔨', '⚙️', '🔍', '🚀', '🎓', '📖',
  ],
  'Finance & Money': [
    '💰', '💳', '💵', '🪙', '🧾', '🛒', '🏦', '🏷️', '💎', '💸',
    '📉', '💹', '👛',
  ],
  'Lifestyle & Habits': [
    '💤', '🌿', '🌱', '☀️', '🌙', '⭐', '🏠', '🚗', '✈️', '🎮',
    '🎵', '🎨', '📸', '🐶', '🐱', '🧹', '🚿', '🚬', '🍷', '🍺',
  ],
};

/// A shared, comprehensive icon and emoji picker modal bottom sheet.
///
/// Supports instant preset selection from curated categories as well as
/// custom single-emoji input (paste/type with validation).
class IconPickerModal extends StatefulWidget {
  /// The initially selected icon / emoji.
  final String initialIcon;

  /// Callback when an icon is selected and confirmed.
  final ValueChanged<String> onSelected;

  /// Modal title (defaults to `'Select Icon'`).
  final String title;

  /// Accent color for selection indicators.
  final Color? accentColor;

  const IconPickerModal({
    super.key,
    required this.initialIcon,
    required this.onSelected,
    this.title = 'Select Icon',
    this.accentColor,
  });

  /// Displays the icon picker modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String initialIcon,
    required ValueChanged<String> onSelected,
    String title = 'Select Icon',
    Color? accentColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(styles?.radiusLarge ?? 28.0),
        ),
      ),
      builder: (ctx) => IconPickerModal(
        initialIcon: initialIcon,
        onSelected: onSelected,
        title: title,
        accentColor: accentColor,
      ),
    );
  }

  /// Validates whether [str] is a single emoji grapheme cluster without alphabetic or numeric characters.
  static bool isSingleEmoji(String str) {
    final trimmed = str.trim();
    if (trimmed.isEmpty) return false;
    // Disallow alphabetic letters or numeric digits from any language
    if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(trimmed)) {
      return false;
    }
    // Must be a single grapheme cluster
    return trimmed.characters.length == 1;
  }

  @override
  State<IconPickerModal> createState() => _IconPickerModalState();
}

class _IconPickerModalState extends State<IconPickerModal> {
  late final TextEditingController _customEmojiController;
  late String _selectedIcon;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _selectedIcon = widget.initialIcon;
    _customEmojiController = TextEditingController();
  }

  @override
  void dispose() {
    _customEmojiController.dispose();
    super.dispose();
  }

  void _selectAndClose(String emoji) {
    widget.onSelected(emoji);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = widget.accentColor ?? colorScheme.primary;

    final viewInsets = MediaQuery.of(context).viewInsets;
    final isKeyboardOpen = viewInsets.bottom > 0;
    final screenHeight = MediaQuery.of(context).size.height;
    final maxSheetHeight = isKeyboardOpen
        ? (screenHeight - viewInsets.bottom - (MediaQuery.of(context).padding.top + 20)).clamp(280.0, screenHeight)
        : screenHeight * 0.85;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              styles?.spacingMedium ?? 16.0,
              styles?.spacingSmall ?? 8.0,
              styles?.spacingMedium ?? 16.0,
              styles?.spacingMedium ?? 16.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Grab Handle
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Header
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Scrollable Body
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      // Top Preview Container
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                                border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.5),
                              ),
                              child: Center(
                                child: Text(_selectedIcon, style: const TextStyle(fontSize: 22)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Selected Icon',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Choose a preset below or type a custom emoji',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Custom Emoji Input
                      TextField(
                        controller: _customEmojiController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (val) {
                          final trimmed = val.trim();
                          if (IconPickerModal.isSingleEmoji(trimmed)) {
                            _selectAndClose(trimmed);
                          } else {
                            FocusScope.of(context).unfocus();
                          }
                        },
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'[\p{L}\p{N}]', unicode: true)),
                        ],
                        decoration: InputDecoration(
                          hintText: 'Type or paste a single emoji...',
                          errorText: _inputError,
                          suffixIcon: IconPickerModal.isSingleEmoji(_customEmojiController.text.trim())
                              ? IconButton(
                                  icon: Icon(Icons.check, color: colorScheme.primary),
                                  tooltip: 'Confirm emoji',
                                  onPressed: () {
                                    _selectAndClose(_customEmojiController.text.trim());
                                  },
                                )
                              : null,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: styles?.spacingMedium ?? 16.0,
                            vertical: styles?.spacingSmall ?? 8.0,
                          ),
                        ),
                        onChanged: (val) {
                          setState(() {
                            final trimmed = val.trim();
                            if (trimmed.isEmpty) {
                              _inputError = null;
                            } else if (!IconPickerModal.isSingleEmoji(trimmed)) {
                              _inputError = 'Only a single emoji is allowed (no words)';
                            } else {
                              _inputError = null;
                              _selectedIcon = trimmed;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),

                      // Categorized Presets
                      ...kCategorizedEmojiPresets.entries.map((entry) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6.0),
                              child: Text(
                                entry.key,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: entry.value.map((emoji) {
                                final isSelected = _selectedIcon == emoji;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                                  onTap: () => _selectAndClose(emoji),
                                  child: Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? accent.withValues(alpha: 0.25)
                                          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
                                      border: isSelected
                                          ? Border.all(color: accent, width: 2)
                                          : null,
                                    ),
                                    child: Center(
                                      child: Text(emoji, style: const TextStyle(fontSize: 22)),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 8),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

