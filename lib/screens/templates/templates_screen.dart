import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_state.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../database/database.dart';
import '../logs/quick_log_bottom_sheet.dart';
import 'template_detail_screen.dart';

/// A screen that displays the library of all available tracking templates.
/// 
/// Provides a sticky search bar, dynamic category filter chips, and a grid 
/// of template cards for users to browse and quickly initiate new logs.
class TemplatesScreen extends StatelessWidget {
  const TemplatesScreen({super.key});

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

            if (allTemplates.isEmpty) {
              return const Center(child: Text('No templates found.'));
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0),
              itemCount: allTemplates.length,
              itemBuilder: (context, index) {
                final template = allTemplates[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: _TemplateCard(template: template),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/create-template');
        },
        child: const Icon(Icons.add),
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
                    QuickLogBottomSheet.show(context, template: template);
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





