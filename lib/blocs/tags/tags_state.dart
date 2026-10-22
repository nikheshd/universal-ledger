import 'package:equatable/equatable.dart';
import '../../database/database.dart';

enum TagsStatus { initial, loading, success, failure }

class TagsState extends Equatable {
  final TagsStatus status;
  final List<Tag> tags;
  final String? error;

  const TagsState({
    this.status = TagsStatus.initial,
    this.tags = const [],
    this.error,
  });

  /// Returns all tags mapped to a given [templateId].
  List<Tag> tagsForTemplate(String templateId) {
    return tags.where((t) => t.templateId == templateId).toList();
  }

  /// Finds a tag by its unique ID.
  Tag? findById(String id) {
    try {
      return tags.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Finds a tag by its name for a given template.
  Tag? findByName(String templateId, String name) {
    try {
      return tags.firstWhere(
        (t) => t.templateId == templateId && t.name.toLowerCase() == name.trim().toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Finds a tag by its name across all templates.
  Tag? findGlobalByName(String name) {
    try {
      return tags.firstWhere(
        (t) => t.name.toLowerCase() == name.trim().toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  TagsState copyWith({
    TagsStatus? status,
    List<Tag>? tags,
    String? error,
  }) {
    return TagsState(
      status: status ?? this.status,
      tags: tags ?? this.tags,
      error: error,
    );
  }

  @override
  List<Object?> get props => [status, tags, error];
}

