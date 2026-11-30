import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../database/database.dart';
import '../../services/logging/app_logger.dart';
import '../logs/logs_bloc.dart';
import '../logs/logs_event.dart';
import '../repetitive_logs/repetitive_logs_bloc.dart';
import '../repetitive_logs/repetitive_logs_event.dart';
import 'tags_event.dart';
import 'tags_state.dart';

export 'tags_event.dart';
export 'tags_state.dart';

/// The BLoC responsible for managing category-specific tags.
class TagsBloc extends Bloc<TagsEvent, TagsState> {
  final AppDatabase database;
  final LogsBloc? logsBloc;
  final RepetitiveLogsBloc? repetitiveLogsBloc;

  TagsBloc({
    required this.database,
    this.logsBloc,
    this.repetitiveLogsBloc,
  }) : super(const TagsState()) {
    on<LoadTagsRequested>(_onLoadTagsRequested);
    on<CreateTagRequested>(_onCreateTagRequested);
    on<UpdateTagRequested>(_onUpdateTagRequested);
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
    } catch (e, st) {
      AppLogger.error('TagsBloc', 'Operation failed', e, st);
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
    } catch (e, st) {
      AppLogger.error('TagsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TagsStatus.failure, error: e.toString()));
    }
  }

  /// Handles updating a tag's name and/or icon, and cascading the rename to all existing logs for this template.
  Future<void> _onUpdateTagRequested(
    UpdateTagRequested event,
    Emitter<TagsState> emit,
  ) async {
    final trimmedNewName = event.newName.trim();
    if (trimmedNewName.isEmpty) return;

    try {
      // 1. Update the tag in database.tags
      await (database.update(database.tags)..where((t) => t.id.equals(event.tagId))).write(
        TagsCompanion(
          name: Value(trimmedNewName),
          icon: Value(event.newIcon),
          colorSeed: Value(event.newColorSeed),
        ),
      );

      // 2. Cascade rename to all existing logs and repetitive logs of this template where oldName was saved
      final trimmedOldName = event.oldName.trim();
      if (trimmedOldName.isNotEmpty && trimmedOldName.toLowerCase() != trimmedNewName.toLowerCase()) {
        await (database.update(database.logs)
              ..where((l) => l.templateId.equals(event.templateId) & l.tag1.equals(trimmedOldName)))
            .write(LogsCompanion(tag1: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.logs)
              ..where((l) => l.templateId.equals(event.templateId) & l.tag2.equals(trimmedOldName)))
            .write(LogsCompanion(tag2: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.logs)
              ..where((l) => l.templateId.equals(event.templateId) & l.tag3.equals(trimmedOldName)))
            .write(LogsCompanion(tag3: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.logs)
              ..where((l) => l.templateId.equals(event.templateId) & l.tag4.equals(trimmedOldName)))
            .write(LogsCompanion(tag4: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.logs)
              ..where((l) => l.templateId.equals(event.templateId) & l.tag5.equals(trimmedOldName)))
            .write(LogsCompanion(tag5: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.repetitiveLogs)
              ..where((r) => r.templateId.equals(event.templateId) & r.tag1.equals(trimmedOldName)))
            .write(RepetitiveLogsCompanion(tag1: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.repetitiveLogs)
              ..where((r) => r.templateId.equals(event.templateId) & r.tag2.equals(trimmedOldName)))
            .write(RepetitiveLogsCompanion(tag2: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.repetitiveLogs)
              ..where((r) => r.templateId.equals(event.templateId) & r.tag3.equals(trimmedOldName)))
            .write(RepetitiveLogsCompanion(tag3: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.repetitiveLogs)
              ..where((r) => r.templateId.equals(event.templateId) & r.tag4.equals(trimmedOldName)))
            .write(RepetitiveLogsCompanion(tag4: Value(trimmedNewName), updatedAt: Value(DateTime.now())));

        await (database.update(database.repetitiveLogs)
              ..where((r) => r.templateId.equals(event.templateId) & r.tag5.equals(trimmedOldName)))
            .write(RepetitiveLogsCompanion(tag5: Value(trimmedNewName), updatedAt: Value(DateTime.now())));
      }

      // 3. Re-fetch all tags
      final allTags = await (database.select(database.tags)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      logsBloc?.add(const LoadLogsRequested());
      repetitiveLogsBloc?.add(const LoadRepetitiveLogsRequested());

      emit(state.copyWith(status: TagsStatus.success, tags: allTags));
    } catch (e, st) {
      AppLogger.error('TagsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TagsStatus.failure, error: e.toString()));
    }
  }

  /// Handles deleting a tag from the database, cascading removal to associated logs and repetitive logs.
  Future<void> _onDeleteTagRequested(
    DeleteTagRequested event,
    Emitter<TagsState> emit,
  ) async {
    try {
      await database.removeTagFromCategory(
        tagId: event.tagId,
        templateId: event.templateId,
      );

      final allTags = await (database.select(database.tags)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      logsBloc?.add(const LoadLogsRequested());
      repetitiveLogsBloc?.add(const LoadRepetitiveLogsRequested());

      emit(state.copyWith(status: TagsStatus.success, tags: allTags));
    } catch (e, st) {
      AppLogger.error('TagsBloc', 'Operation failed', e, st);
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
    } catch (e, st) {
      AppLogger.error('TagsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TagsStatus.failure, error: e.toString()));
    }
  }
}
