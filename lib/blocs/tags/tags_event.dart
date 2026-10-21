import 'package:equatable/equatable.dart';
import '../../database/database.dart';

abstract class TagsEvent extends Equatable {
  const TagsEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to load all tags from the database (or optionally filtered by [templateId]).
class LoadTagsRequested extends TagsEvent {
  final String? templateId;

  const LoadTagsRequested({this.templateId});

  @override
  List<Object?> get props => [templateId];
}

/// Dispatched to create and persist a new tag for a specific category [templateId].
class CreateTagRequested extends TagsEvent {
  final String templateId;
  final String name;
  final String? icon;
  final int? colorSeed;

  const CreateTagRequested({
    required this.templateId,
    required this.name,
    this.icon,
    this.colorSeed,
  });

  @override
  List<Object?> get props => [templateId, name, icon, colorSeed];
}

/// Dispatched to update an existing tag's name and/or icon, updating associated logs.
class UpdateTagRequested extends TagsEvent {
  final String tagId;
  final String templateId;
  final String oldName;
  final String newName;
  final String? newIcon;
  final int? newColorSeed;

  const UpdateTagRequested({
    required this.tagId,
    required this.templateId,
    required this.oldName,
    required this.newName,
    this.newIcon,
    this.newColorSeed,
  });

  @override
  List<Object?> get props => [tagId, templateId, oldName, newName, newIcon, newColorSeed];
}

/// Dispatched to delete an existing tag by [tagId].
class DeleteTagRequested extends TagsEvent {
  final String tagId;
  final String? templateId;

  const DeleteTagRequested({
    required this.tagId,
    this.templateId,
  });

  @override
  List<Object?> get props => [tagId, templateId];
}

/// Dispatched to persist multiple tags for a category at once.
class SaveMultipleTagsRequested extends TagsEvent {
  final String templateId;
  final List<TagsCompanion> tags;

  const SaveMultipleTagsRequested({
    required this.templateId,
    required this.tags,
  });

  @override
  List<Object?> get props => [templateId, tags];
}
