import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../database/database.dart';
import 'tags_event.dart';
import 'tags_state.dart';

export 'tags_event.dart';
export 'tags_state.dart';

/// The BLoC responsible for managing category-specific tags.
class TagsBloc extends Bloc<TagsEvent, TagsState> {
  final AppDatabase database;

  TagsBloc({required this.database})
      : super(const TagsState()) {
    on<LoadTagsRequested>(_onLoadTagsRequested);
    on<CreateTagRequested>(_onCreateTagRequested);
    on<DeleteTagRequested>(_onDeleteTagRequested);
    on<SaveMultipleTagsRequested>(_onSaveMultipleTagsRequested);
  }

  /// Handles fetching all tags from the database.
  Future<void> _onLoadTagsRequested(
    LoadTagsRequested event,
    Emitter<TagsState> emit,
  ) async {
    emit(state.copyWith(status: TagsStatus.loading));
    try {
      final allTags = await (database.select(database.tags)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TagsStatus.success, tags: allTags));
    } catch (e) {
      emit(state.copyWith(status: TagsStatus.failure, error: e.toString()));
    }
  }

  /// Handles creating and inserting a new tag for a category.
  Future<void> _onCreateTagRequested(
    CreateTagRequested event,
    Emitter<TagsState> emit,
  ) async {
    final trimmedName = event.name.trim();
    if (trimmedName.isEmpty) return;

    try {
      // Check if tag already exists for this category
      final existing = await (database.select(database.tags)
            ..where((t) => t.templateId.equals(event.templateId) & t.name.equals(trimmedName)))
          .get();

      if (existing.isNotEmpty) {
        // Tag already exists, reload to be sure
        add(const LoadTagsRequested());
        return;
      }

      await database.into(database.tags).insert(
        TagsCompanion.insert(
          templateId: event.templateId,
          name: trimmedName,
          icon: Value(event.icon),
          colorSeed: Value(event.colorSeed),
        ),
      );

      final allTags = await (database.select(database.tags)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TagsStatus.success, tags: allTags));
    } catch (e) {
      emit(state.copyWith(status: TagsStatus.failure, error: e.toString()));
    }
  }

  /// Handles deleting a tag from the database.
  Future<void> _onDeleteTagRequested(
    DeleteTagRequested event,
    Emitter<TagsState> emit,
  ) async {
    try {
      await (database.delete(database.tags)..where((t) => t.id.equals(event.tagId))).go();

      final allTags = await (database.select(database.tags)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TagsStatus.success, tags: allTags));
    } catch (e) {
      emit(state.copyWith(status: TagsStatus.failure, error: e.toString()));
    }
  }

  /// Handles inserting multiple tags for a category in a single batch.
  Future<void> _onSaveMultipleTagsRequested(
    SaveMultipleTagsRequested event,
    Emitter<TagsState> emit,
  ) async {
    try {
      await database.batch((batch) {
        batch.insertAll(database.tags, event.tags);
      });

      final allTags = await (database.select(database.tags)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TagsStatus.success, tags: allTags));
    } catch (e) {
      emit(state.copyWith(status: TagsStatus.failure, error: e.toString()));
    }
  }
}
