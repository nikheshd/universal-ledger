import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/templates/templates_bloc.dart';
import '../../database/database.dart';
import 'quick_log_bottom_sheet.dart';

/// Modal bottom sheet allowing users to view, edit, and delete an existing log entry.
///
/// Unifies the edit experience with [QuickLogBottomSheet], providing the identical
/// calculator keypad, formula auto-calculation, and guarded delete action.
class EditLogBottomSheet extends StatelessWidget {
  /// The log entry to view, edit, or delete.
  final Log log;

  /// The optional template defining field labels, units, colors, and formulas for this log.
  final Template? template;

  /// Creates an [EditLogBottomSheet] for the specified [log] and optional [template].
  const EditLogBottomSheet({
    super.key,
    required this.log,
    this.template,
  });

  /// Opens the [EditLogBottomSheet] for a given [log] and [template].
  static Future<void> show(
    BuildContext context, {
    required Log log,
    Template? template,
    ValueChanged<Log>? onSaveCustom,
    void Function(Log updatedLog, List<Log> childLogs)? onSaveCustomWithChildren,
    ValueChanged<Log>? onDeleteCustom,
    List<Log>? initialChildLogs,
    List<Log>? initialParentLogs,
  }) {
    Template? resolvedTemplate = template;
    if (resolvedTemplate == null) {
      try {
        final templatesBloc = context.read<TemplatesBloc>();
        final matches = templatesBloc.state.templates.where((t) => t.id == log.templateId);
        if (matches.isNotEmpty) {
          resolvedTemplate = matches.first;
        }
      } catch (_) {}
    }
    resolvedTemplate ??= Template(
      id: log.templateId,
      name: 'Log Entry',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
      icon: '📁',
    );

    return QuickLogBottomSheet.show(
      context,
      template: resolvedTemplate,
      existingLog: log,
      onSaveCustom: onSaveCustom,
      onSaveCustomWithChildren: onSaveCustomWithChildren,
      onDeleteCustom: onDeleteCustom,
      initialChildLogs: initialChildLogs,
      initialParentLogs: initialParentLogs,
    );
  }

  @override
  Widget build(BuildContext context) {
    Template? resolvedTemplate = template;
    if (resolvedTemplate == null) {
      try {
        final templatesBloc = context.read<TemplatesBloc>();
        final matches = templatesBloc.state.templates.where((t) => t.id == log.templateId);
        if (matches.isNotEmpty) {
          resolvedTemplate = matches.first;
        }
      } catch (_) {}
    }
    resolvedTemplate ??= Template(
      id: log.templateId,
      name: 'Log Entry',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
      icon: '📁',
    );

    return QuickLogBottomSheet(
      template: resolvedTemplate,
      existingLog: log,
    );
  }
}
