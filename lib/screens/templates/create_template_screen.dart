import 'package:flutter/material.dart';

/// A compact, heavily styled form for creating custom tracking categories.
/// 
/// Completely respects the 1.0 Rules by strictly reading from `Theme.of(context)`.
class CreateTemplateScreen extends StatefulWidget {
  const CreateTemplateScreen({super.key});

  @override
  State<CreateTemplateScreen> createState() => _CreateTemplateScreenState();
}

class _CreateTemplateScreenState extends State<CreateTemplateScreen> {
  bool _showAdvanced = false;
  bool _isGrouped = false;
  int _activeNumerics = 0; // 0 means no numerics active. Num1 is shown waiting for '+'.

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_ios_new, size: 20, color: colorScheme.onSurface),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Create Category',
                    style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            
            // Scrollable Form Content
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                children: [
                  // Line 1: Icon, Name, Color
                  Row(
                    children: [
                      _buildSmallBox(context, icon: Icons.category, onTap: () {}),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextInput(context, 'Category Name (e.g. Weight)'),
                      ),
                      const SizedBox(width: 12),
                      _buildSmallBox(context, icon: Icons.color_lens, onTap: () {}),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Line 2: Description
                  _buildTextInput(context, 'Description (Optional)'),
                  const SizedBox(height: 16),

                  // Line 3: Tags
                  _buildBox(
                    context: context,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Tags', style: textTheme.titleMedium?.copyWith(color: colorScheme.onSurfaceVariant)),
                        Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
                      ],
                    ),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Tag creation coming in a later chunk!')),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Active Numerics
                  for (int i = 1; i <= _activeNumerics; i++) ...[
                    _buildNumericRow(context, index: i),
                    const SizedBox(height: 16),
                  ],

                  // Add Numeric Button
                  if (_activeNumerics < 4)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Add Numeric Field'),
                        onPressed: () {
                          setState(() {
                            _activeNumerics++;
                          });
                        },
                      ),
                    ),
                  const SizedBox(height: 8),

                  // Line 5: Advanced Options Toggle
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
                      child: Text(
                        _showAdvanced ? 'Hide Advanced Options' : 'Show Advanced Options',
                        style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  
                  // Line 6+: Advanced Features
                  if (_showAdvanced) ...[
                    const SizedBox(height: 16),
                    _buildSectionHeader(context, 'Log Display Format'),
                    _buildTextInput(context, 'e.g. [Num 1] [Unit 1]'),
                    const SizedBox(height: 24),

                    // Grouping Configuration
                    _buildBox(
                      context: context,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSwitchRow(
                            context,
                            'Grouped Category',
                            'Enable for gym workouts, meals, etc.',
                            _isGrouped,
                            (val) => setState(() => _isGrouped = val),
                          ),
                          if (_isGrouped) ...[
                            Divider(color: colorScheme.outlineVariant),
                            const SizedBox(height: 8),
                            _buildSectionHeader(context, 'Parent Category'),
                            _buildTextInput(context, 'Select Parent (Dropdown later)'),
                          ]
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 100), // Padding for bottom button
                ],
              ),
            ),
          ],
        ),
      ),
      
      // Bottom Anchor: Save Button
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary.withValues(alpha: 0.5),
              foregroundColor: colorScheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Save Category', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  Widget _buildNumericRow(BuildContext context, {required int index}) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: _buildTextInput(context, 'Numeric $index Label'),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 1,
          child: _buildTextInput(context, 'Unit $index'),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: IconButton(
            icon: const Icon(Icons.close),
            color: colorScheme.error,
            onPressed: () {
              setState(() {
                // Remove this numeric (reverts state back to the previous number of active numerics)
                _activeNumerics = index - 1;
              });
            },
          ),
        )
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Text(
        title, 
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.bold,
        )
      ),
    );
  }

  Widget _buildTextInput(BuildContext context, String hint, {bool enabled = true}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: TextField(
        enabled: enabled,
        decoration: InputDecoration(
          hintText: hint,
          border: InputBorder.none,
          hintStyle: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.3)),
        ),
      ),
    );
  }

  Widget _buildSmallBox(BuildContext context, {required IconData icon, required VoidCallback onTap}) {
    return Container(
      height: 54, // Matches typical TextField height
      width: 54,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }

  Widget _buildSwitchRow(BuildContext context, String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurface)),
                Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          Switch(
            value: value, 
            onChanged: onChanged,
            activeTrackColor: colorScheme.primary.withValues(alpha: 0.5),
            activeThumbColor: colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildBox({required BuildContext context, required Widget child, VoidCallback? onTap}) {
    return Card(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: child,
        ),
      ),
    );
  }
}
