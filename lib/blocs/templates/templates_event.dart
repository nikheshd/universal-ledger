import 'package:equatable/equatable.dart';
import '../../database/database.dart';
import '../../models/default_templates.dart';

abstract class TemplatesEvent extends Equatable {
  const TemplatesEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to load or reload the list of templates from the database.
class LoadTemplatesRequested extends TemplatesEvent {}

/// Dispatched when the user finishes the Create Category/Template flow.
class SaveTemplateRequested extends TemplatesEvent {
  /// The user-defined name of this category.
  final String name;

  /// Optional description for the category.
  final String? description;

  /// The category structure type (`'standard'` or `'grouped'`).
  final String templateType;

  /// Whether logs in this template can be grouped into sub-sessions.
  final bool allowsSelfGrouping;

  /// Emoji or icon glyph for this category.
  final String? icon;

  /// Integer seed used to derive the category color theme.
  final int? colorSeed;

  /// Label for numeric slot 1 (e.g. `'Weight'`).
  final String? numeric1Label;

  /// Unit for numeric slot 1 (e.g. `'kg'`).
  final String? unit1Label;

  /// Label for numeric slot 2 (e.g. `'Reps'`).
  final String? numeric2Label;

  /// Unit for numeric slot 2 (e.g. `'reps'`).
  final String? unit2Label;

  /// Label for numeric slot 3.
  final String? numeric3Label;

  /// Unit for numeric slot 3.
  final String? unit3Label;

  /// Label for numeric slot 4.
  final String? numeric4Label;

  /// Unit for numeric slot 4.
  final String? unit4Label;

  /// Label for numeric slot 5.
  final String? numeric5Label;

  /// Unit for numeric slot 5.
  final String? unit5Label;

  /// Label for numeric slot 6 (optional/reserved for count).
  final String? numeric6Label;

  /// Unit for numeric slot 6.
  final String? unit6Label;

  /// Label for numeric slot 7.
  final String? numeric7Label;

  /// Unit for numeric slot 7.
  final String? unit7Label;

  /// Label for numeric slot 8.
  final String? numeric8Label;

  /// Unit for numeric slot 8.
  final String? unit8Label;

  /// Label for numeric slot 9.
  final String? numeric9Label;

  /// Unit for numeric slot 9.
  final String? unit9Label;

  /// Label for numeric slot 10.
  final String? numeric10Label;

  /// Unit for numeric slot 10.
  final String? unit10Label;

  /// Serialized JSON string containing numeric formulas and grouped configs.
  final String? fieldsConfigJson;

  /// Custom formatted pattern string for log summary cards.
  final String? displayFormat;

  /// Whether this category is pinned to the quick dashboard.
  final bool isPinnedToDashboard;

  /// Optional initial tags to persist alongside the created template.
  final List<TagsCompanion>? initialTags;

  /// Creates a [SaveTemplateRequested] event with the given template configuration.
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
    this.numeric5Label,
    this.unit5Label,
    this.numeric6Label,
    this.unit6Label,
    this.numeric7Label,
    this.unit7Label,
    this.numeric8Label,
    this.unit8Label,
    this.numeric9Label,
    this.unit9Label,
    this.numeric10Label,
    this.unit10Label,
    this.fieldsConfigJson,
    this.displayFormat,
    this.isPinnedToDashboard = false,
    this.initialTags,
  });

  @override
  List<Object?> get props => [
        name, description, templateType, allowsSelfGrouping, icon, colorSeed,
        numeric1Label, unit1Label, numeric2Label, unit2Label,
        numeric3Label, unit3Label, numeric4Label, unit4Label,
        numeric5Label, unit5Label, numeric6Label, unit6Label,
        numeric7Label, unit7Label, numeric8Label, unit8Label,
        numeric9Label, unit9Label, numeric10Label, unit10Label,
        fieldsConfigJson, displayFormat, isPinnedToDashboard, initialTags,
      ];
}

/// Dispatched to update an existing template.
class UpdateTemplateRequested extends TemplatesEvent {
  /// The unique identifier of the template to update.
  final String id;

  /// The updated name of this category.
  final String name;

  /// Optional description for the category.
  final String? description;

  /// The category structure type (`'standard'` or `'grouped'`).
  final String templateType;

  /// Whether logs in this template can be grouped into sub-sessions.
  final bool allowsSelfGrouping;

  /// Emoji or icon glyph for this category.
  final String? icon;

  /// Integer seed used to derive the category color theme.
  final int? colorSeed;

  /// Label for numeric slot 1.
  final String? numeric1Label;

  /// Unit for numeric slot 1.
  final String? unit1Label;

  /// Label for numeric slot 2.
  final String? numeric2Label;

  /// Unit for numeric slot 2.
  final String? unit2Label;

  /// Label for numeric slot 3.
  final String? numeric3Label;

  /// Unit for numeric slot 3.
  final String? unit3Label;

  /// Label for numeric slot 4.
  final String? numeric4Label;

  /// Unit for numeric slot 4.
  final String? unit4Label;

  /// Label for numeric slot 5.
  final String? numeric5Label;

  /// Unit for numeric slot 5.
  final String? unit5Label;

  /// Label for numeric slot 6 (optional/reserved for count).
  final String? numeric6Label;

  /// Unit for numeric slot 6.
  final String? unit6Label;

  /// Label for numeric slot 7.
  final String? numeric7Label;

  /// Unit for numeric slot 7.
  final String? unit7Label;

  /// Label for numeric slot 8.
  final String? numeric8Label;

  /// Unit for numeric slot 8.
  final String? unit8Label;

  /// Label for numeric slot 9.
  final String? numeric9Label;

  /// Unit for numeric slot 9.
  final String? unit9Label;

  /// Label for numeric slot 10.
  final String? numeric10Label;

  /// Unit for numeric slot 10.
  final String? unit10Label;

  /// Serialized JSON string containing numeric formulas and grouped configs.
  final String? fieldsConfigJson;

  /// Custom formatted pattern string for log summary cards.
  final String? displayFormat;

  /// Whether this category is pinned to the quick dashboard.
  final bool isPinnedToDashboard;

  /// Creates an [UpdateTemplateRequested] event with updated template parameters.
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
    this.numeric5Label,
    this.unit5Label,
    this.numeric6Label,
    this.unit6Label,
    this.numeric7Label,
    this.unit7Label,
    this.numeric8Label,
    this.unit8Label,
    this.numeric9Label,
    this.unit9Label,
    this.numeric10Label,
    this.unit10Label,
    this.fieldsConfigJson,
    this.displayFormat,
    this.isPinnedToDashboard = false,
  });

  @override
  List<Object?> get props => [
        id, name, description, templateType, allowsSelfGrouping, icon, colorSeed,
        numeric1Label, unit1Label, numeric2Label, unit2Label,
        numeric3Label, unit3Label, numeric4Label, unit4Label,
        numeric5Label, unit5Label, numeric6Label, unit6Label,
        numeric7Label, unit7Label, numeric8Label, unit8Label,
        numeric9Label, unit9Label, numeric10Label, unit10Label,
        fieldsConfigJson, displayFormat, isPinnedToDashboard,
      ];
}

/// Dispatched to delete a template by ID.
class DeleteTemplateRequested extends TemplatesEvent {
  /// The unique identifier of the template to delete.
  final String id;

  /// Creates a [DeleteTemplateRequested] event for [id].
  const DeleteTemplateRequested(this.id);

  @override
  List<Object?> get props => [id];
}

/// Dispatched to batch-save one or more starter category presets.
class SaveDefaultPresetsRequested extends TemplatesEvent {
  /// The list of presets to persist into the database.
  final List<DefaultTemplatePreset> presets;

  /// Creates a [SaveDefaultPresetsRequested] event.
  const SaveDefaultPresetsRequested(this.presets);

  @override
  List<Object?> get props => [presets];
}

/// Dispatched to resync categories and tags with official Pixel 11 defaults.
class ResyncDefaultPresetsRequested extends TemplatesEvent {
  const ResyncDefaultPresetsRequested();
}
