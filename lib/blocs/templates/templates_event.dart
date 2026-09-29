import 'package:equatable/equatable.dart';

abstract class TemplatesEvent extends Equatable {
  const TemplatesEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to load or reload the list of templates from the database.
class LoadTemplatesRequested extends TemplatesEvent {}

/// Dispatched when the user finishes the Create Template Flow.
class SaveTemplateRequested extends TemplatesEvent {
  final String name;
  final String category;
  final String? icon;
  final int? colorSeed;
  final String? fieldsConfigJson;
  final bool isPinnedToDashboard;

  const SaveTemplateRequested({
    required this.name,
    required this.category,
    this.icon,
    this.colorSeed,
    this.fieldsConfigJson,
    this.isPinnedToDashboard = false,
  });

  @override
  List<Object?> get props => [
        name,
        category,
        icon,
        colorSeed,
        fieldsConfigJson,
        isPinnedToDashboard,
      ];
}
