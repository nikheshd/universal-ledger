import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';

class CreateTemplateScreen extends StatefulWidget {
  final Template? existingTemplate;

  const CreateTemplateScreen({super.key, this.existingTemplate});

  @override
  State<CreateTemplateScreen> createState() => _CreateTemplateScreenState();
}

class _CreateTemplateScreenState extends State<CreateTemplateScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _displayFormatController = TextEditingController();
  
  final List<TextEditingController> _numLabelControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];
  
  final List<TextEditingController> _unitLabelControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  bool _showAdvanced = false;
  String _templateType = 'standard';
  bool _allowsSelfGrouping = false;
  int _activeNumerics = 0; 
  String _icon = '📁';
  int _colorSeed = 0xFF4CAF50;

  @override
  void initState() {
    super.initState();
    if (widget.existingTemplate != null) {
      final t = widget.existingTemplate!;
      _nameController.text = t.name;
      _descController.text = t.description ?? '';
      _displayFormatController.text = t.displayFormat ?? '';
      _templateType = t.templateType;
      _allowsSelfGrouping = t.allowsSelfGrouping;
      _icon = t.icon ?? '📁';
      _colorSeed = t.colorSeed ?? 0xFF4CAF50;
      
      if (t.numeric1Label != null) { _activeNumerics = 1; _numLabelControllers[0].text = t.numeric1Label!; _unitLabelControllers[0].text = t.unit1Label ?? ''; }
      if (t.numeric2Label != null) { _activeNumerics = 2; _numLabelControllers[1].text = t.numeric2Label!; _unitLabelControllers[1].text = t.unit2Label ?? ''; }
      if (t.numeric3Label != null) { _activeNumerics = 3; _numLabelControllers[2].text = t.numeric3Label!; _unitLabelControllers[2].text = t.unit3Label ?? ''; }
      if (t.numeric4Label != null) { _activeNumerics = 4; _numLabelControllers[3].text = t.numeric4Label!; _unitLabelControllers[3].text = t.unit4Label ?? ''; }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _displayFormatController.dispose();
    for (var c in _numLabelControllers) { c.dispose(); }
    for (var c in _unitLabelControllers) { c.dispose(); }
    super.dispose();
  }

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name is required.')));
      return;
    }

    String? getNum(int i) => _activeNumerics > i && _numLabelControllers[i].text.trim().isNotEmpty ? _numLabelControllers[i].text.trim() : null;
    String? getUnit(int i) => _activeNumerics > i && _unitLabelControllers[i].text.trim().isNotEmpty ? _unitLabelControllers[i].text.trim() : null;

    final event = widget.existingTemplate == null
        ? SaveTemplateRequested(
            name: _nameController.text.trim(),
            description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
            templateType: _templateType,
            allowsSelfGrouping: _allowsSelfGrouping,
            icon: _icon,
            colorSeed: _colorSeed,
            numeric1Label: getNum(0), unit1Label: getUnit(0),
            numeric2Label: getNum(1), unit2Label: getUnit(1),
            numeric3Label: getNum(2), unit3Label: getUnit(2),
            numeric4Label: getNum(3), unit4Label: getUnit(3),
            displayFormat: _displayFormatController.text.trim().isEmpty ? null : _displayFormatController.text.trim(),
            fieldsConfigJson: null, // Formula building goes here later
            isPinnedToDashboard: false,
          )
        : UpdateTemplateRequested(
            id: widget.existingTemplate!.id,
            name: _nameController.text.trim(),
            description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
            templateType: _templateType,
            allowsSelfGrouping: _allowsSelfGrouping,
            icon: _icon,
            colorSeed: _colorSeed,
            numeric1Label: getNum(0), unit1Label: getUnit(0),
            numeric2Label: getNum(1), unit2Label: getUnit(1),
            numeric3Label: getNum(2), unit3Label: getUnit(2),
            numeric4Label: getNum(3), unit4Label: getUnit(3),
            displayFormat: _displayFormatController.text.trim().isEmpty ? null : _displayFormatController.text.trim(),
            fieldsConfigJson: widget.existingTemplate!.fieldsConfigJson,
            isPinnedToDashboard: widget.existingTemplate!.isPinnedToDashboard,
          );

    context.read<TemplatesBloc>().add(event);
    Navigator.of(context).pop();
  }

  void _delete() {
    if (widget.existingTemplate == null) return;
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category'),
        content: const Text('Are you sure? This will delete the category. (Deleting associated logs is not yet implemented).'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              context.read<TemplatesBloc>().add(DeleteTemplateRequested(widget.existingTemplate!.id));
              Navigator.of(ctx).pop(); // pop dialog
              Navigator.of(context).pop(); // pop screen
            },
            child: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isEditing = widget.existingTemplate != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.all(Theme.of(context).extension<AppStyles>()!.spacingMedium),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_ios_new, size: 20, color: colorScheme.onSurface),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isEditing ? 'Edit Category' : 'Create Category',
                      style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (isEditing)
                    IconButton(
                      icon: Icon(Icons.delete, color: colorScheme.error),
                      onPressed: _delete,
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
                        child: _buildTextInput(context, 'Category Name (e.g. Weight)', controller: _nameController),
                      ),
                      const SizedBox(width: 12),
                      _buildSmallBox(context, icon: Icons.color_lens, onTap: () {}),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Line 2: Description
                  _buildTextInput(context, 'Description (Optional)', controller: _descController),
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
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tag creation coming in a later chunk!')));
                    },
                  ),
                  const SizedBox(height: 16),

                  // Active Numerics
                  for (int i = 0; i < _activeNumerics; i++) ...[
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
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: colorScheme.primary, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  
                  // Line 6+: Advanced Features
                  if (_showAdvanced) ...[
                    const SizedBox(height: 16),
                    _buildSectionHeader(context, 'Log Display Format'),
                    _buildTextInput(context, 'e.g. [Num 1] [Unit 1]', controller: _displayFormatController),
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
                            _templateType == 'grouped',
                            (val) => setState(() => _templateType = val ? 'grouped' : 'standard'),
                          ),
                          if (_templateType == 'grouped') ...[
                            Divider(color: colorScheme.outlineVariant),
                            const SizedBox(height: 8),
                            _buildSectionHeader(context, 'Parent Category'),
                            _buildTextInput(context, 'Select Parent (Dropdown later)'),
                          ],
                          if (_templateType == 'standard') ...[
                            Divider(color: colorScheme.outlineVariant),
                            _buildSwitchRow(
                              context,
                              'Self-Grouped Sessions',
                              'Log multiple entries of this category in one timer session.',
                              _allowsSelfGrouping,
                              (val) => setState(() => _allowsSelfGrouping = val),
                            ),
                          ],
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
            onPressed: _save,
            child: Text(isEditing ? 'Save Changes' : 'Save Category'),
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
          child: _buildTextInput(context, 'Numeric ${index + 1} Label', controller: _numLabelControllers[index]),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 1,
          child: _buildTextInput(context, 'Unit', controller: _unitLabelControllers[index]),
        ),
        const SizedBox(width: 8),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Theme.of(context).extension<AppStyles>()!.radiusSmall),
          ),
          child: IconButton(
            icon: const Icon(Icons.close),
            color: colorScheme.error,
            onPressed: () {
              setState(() {
                _numLabelControllers[index].clear();
                _unitLabelControllers[index].clear();
                _activeNumerics = index; 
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

  Widget _buildTextInput(BuildContext context, String hint, {bool enabled = true, TextEditingController? controller}) {
    return TextField(
      enabled: enabled,
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
      ),
    );
  }

  Widget _buildSmallBox(BuildContext context, {required IconData icon, required VoidCallback onTap}) {
    final styles = Theme.of(context).extension<AppStyles>()!;
    return SizedBox(
      height: 54, 
      width: 54,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(styles.radiusSmall),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(styles.radiusSmall),
          onTap: onTap,
          child: Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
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
          ),
        ],
      ),
    );
  }

  Widget _buildBox({required BuildContext context, required Widget child, VoidCallback? onTap}) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Theme.of(context).extension<AppStyles>()!.radiusMedium),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(Theme.of(context).extension<AppStyles>()!.spacingMedium),
          child: child,
        ),
      ),
    );
  }
}







