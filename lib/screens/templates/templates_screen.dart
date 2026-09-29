import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../database/database.dart';

/// A screen that displays the library of all available tracking templates.
/// 
/// Provides a sticky search bar, dynamic category filter chips, and a grid 
/// of template cards for users to browse and quickly initiate new logs.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  String _searchQuery = '';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<TemplatesBloc, TemplatesState>(
        builder: (context, state) {
          if (state.status == TemplatesStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.status == TemplatesStatus.failure) {
            return Center(child: Text('Error: ${state.error}'));
          }

          final allTemplates = state.templates;
          // Filter templates
          final filteredTemplates = allTemplates.where((t) {
            return t.name.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();

          return Column(
            children: [
              // Top Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () {
                        // TODO: Implement search overlay/expansion
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.filter_list),
                      onPressed: () {
                        // TODO: Implement filter bottom sheet
                      },
                    ),
                  ],
                ),
              ),

              // Main Content Area (Vertical List of thick blocks)
              Expanded(
                child: filteredTemplates.isEmpty
                    ? const Center(child: Text('No templates found.'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        itemCount: filteredTemplates.length,
                        itemBuilder: (context, index) {
                          final template = filteredTemplates[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: _TemplateCard(template: template),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      )),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/create-template');
        },
        icon: const Icon(Icons.add),
        label: const Text('Template'),
      ),
    );
  }
}

/// A card widget representing a single template.
/// 
/// Displays the template's icon, name, category, and a quick-action button
/// to immediately start logging data for this template.
class _TemplateCard extends StatelessWidget {
  final Template template;

  const _TemplateCard({required this.template});

  @override
  Widget build(BuildContext context) {
    // Determine card color based on colorSeed
    final cardColor = template.colorSeed != null
        ? Color(template.colorSeed!).withValues(alpha: 0.15)
        : Theme.of(context).colorScheme.surface;

    final iconColor = template.colorSeed != null
        ? Color(template.colorSeed!)
        : Theme.of(context).colorScheme.primary;

    return Card(
      color: cardColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(Theme.of(context).extension<AppStyles>()!.radiusMedium),
        onTap: () {
          context.push('/create-template', extra: template);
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
                  borderRadius: BorderRadius.circular(Theme.of(context).extension<AppStyles>()!.radiusSmall),
                ),
                child: Center(
                  child: Text(
                    template.icon ?? '📁',
                    style: TextStyle(fontSize: Theme.of(context).extension<AppStyles>()!.iconSizeLarge),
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
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          template.templateType == 'grouped'
                              ? Icons.layers
                              : Icons.fiber_manual_record,
                          size: 12,
                          color: iconColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          template.templateType == 'grouped' ? 'Grouped' : 'Standard',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Right: Quick Action
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(Theme.of(context).extension<AppStyles>()!.radiusSmall),
                ),
                child: IconButton(
                  color: iconColor,
                  icon: const Icon(Icons.add, size: 24),
                  onPressed: () {
                    // TODO: Open Create Log Flow for this template
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Quick log for ${template.name} coming soon!')),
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





