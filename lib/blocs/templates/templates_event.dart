import 'package:equatable/equatable.dart';

abstract class TemplatesEvent extends Equatable {
  const TemplatesEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to load or reload the list of templates from the database.
class LoadTemplatesRequested extends TemplatesEvent {}

/// Dispatched when the user finishes the Create Category/Template flow.
class SaveTemplateRequested extends TemplatesEvent {
  final String name;
  final String? description;
  final String templateType;
  final bool allowsSelfGrouping;
  final String? icon;
  final int? colorSeed;
  final String? numeric1Label;
  final String? unit1Label;
  final String? numeric2Label;
  final String? unit2Label;
  final String? numeric3Label;
  final String? unit3Label;
  final String? numeric4Label;
  final String? unit4Label;
  final String? fieldsConfigJson;
  final String? displayFormat;
  final bool isPinnedToDashboard;

  const SaveTemplateRequested({
    required this.name,
    this.description,
    this.templateType = 'standard',
    this.allowsSelfGrouping = false,
    this.icon,
    this.colorSeed,
    this.numeric1Label,
    this.unit1Label,
    this.numeric2Label,
    this.unit2Label,
    this.numeric3Label,
    this.unit3Label,
    this.numeric4Label,
    this.unit4Label,
    this.fieldsConfigJson,
    this.displayFormat,
    this.isPinnedToDashboard = false,
  });

  @override
  List<Object?> get props => [
        name, description, templateType, allowsSelfGrouping, icon, colorSeed,
        numeric1Label, unit1Label, numeric2Label, unit2Label,
        numeric3Label, unit3Label, numeric4Label, unit4Label,
        fieldsConfigJson, displayFormat, isPinnedToDashboard,
      ];
}

/// Dispatched to update an existing template.
class UpdateTemplateRequested extends TemplatesEvent {
  final String id;
  final String name;
  final String? description;
  final String templateType;
  final bool allowsSelfGrouping;
  final String? icon;
  final int? colorSeed;
  final String? numeric1Label;
  final String? unit1Label;
  final String? numeric2Label;
  final String? unit2Label;
  final String? numeric3Label;
  final String? unit3Label;
  final String? numeric4Label;
  final String? unit4Label;
  final String? fieldsConfigJson;
  final String? displayFormat;
  final bool isPinnedToDashboard;

  const UpdateTemplateRequested({
    required this.id,
    required this.name,
    this.description,
    this.templateType = 'standard',
    this.allowsSelfGrouping = false,
    this.icon,
    this.colorSeed,
    this.numeric1Label,
    this.unit1Label,
    this.numeric2Label,
    this.unit2Label,
    this.numeric3Label,
    this.unit3Label,
    this.numeric4Label,
    this.unit4Label,
    this.fieldsConfigJson,
    this.displayFormat,
    this.isPinnedToDashboard = false,
  });

  @override
  List<Object?> get props => [
        id, name, description, templateType, allowsSelfGrouping, icon, colorSeed,
        numeric1Label, unit1Label, numeric2Label, unit2Label,
        numeric3Label, unit3Label, numeric4Label, unit4Label,
        fieldsConfigJson, displayFormat, isPinnedToDashboard,
      ];
}

/// Dispatched to delete a template by ID.
class DeleteTemplateRequested extends TemplatesEvent {
  final String id;

  const DeleteTemplateRequested(this.id);

  @override
  List<Object?> get props => [id];
}
