import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../services/import/log_import_models.dart';
import 'logs_event.dart';
import 'logs_state.dart';

/// The BLoC responsible for the central ledger: viewing and inserting Logs.
class LogsBloc extends Bloc<LogsEvent, LogsState> {
  final AppDatabase _database;

  AppDatabase get database => _database;

  LogsBloc({required this._database})
      : super(const LogsState()) {
    on<LoadLogsRequested>(_onLoadLogsRequested);
    on<SaveLogRequested>(_onSaveLogRequested);
    on<UpdateLogRequested>(_onUpdateLogRequested);
    on<DeleteLogRequested>(_onDeleteLogRequested);
    on<AttachChildLogsRequested>(_onAttachChildLogsRequested);
    on<DetachChildLogRequested>(_onDetachChildLogRequested);
    on<DeleteChildLogInParentRequested>(_onDeleteChildLogInParentRequested);
    on<BatchImportLogsRequested>(_onBatchImportLogsRequested);
    on<BatchDeleteLogsRequested>(_onBatchDeleteLogsRequested);
  }

  /// Handles fetching logs from the database.
  ///
  /// Optionally filters by [LoadLogsRequested.templateId] if specified; otherwise fetches all
  /// chronological records ordered by [Log.logTime] descending.
  Future<void> _onLoadLogsRequested(
    LoadLogsRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));
    try {
      final query = _database.select(_database.logs)
        ..orderBy([(l) => OrderingTerm(expression: l.logTime, mode: OrderingMode.desc)]);

      // Optionally filter to only show history for a specific template
      if (event.templateId != null) {
        query.where((l) => l.templateId.equals(event.templateId!));
      }

      final logs = await query.get();

      emit(state.copyWith(status: LogsStatus.success, logs: logs));
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  /// Handles creating and inserting a new log record into the central ledger.
  ///
  /// Inserts a new row into the `Logs` table with provided numerics, strings, tags, and timestamp,
  /// then triggers a fresh reload to update all UI subscribers.
  Future<void> _onSaveLogRequested(
    SaveLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));

    try {
      final logId = const Uuid().v4();

      // Ensure special tags ('Repetitive', 'Imported') always come before any other tags
      final inputTags = [event.tag1, event.tag2, event.tag3, event.tag4, event.tag5]
          .where((t) => t != null && t.trim().isNotEmpty)
          .cast<String>()
          .toList();
      bool isSpecial(String t) {
        final l = t.trim().toLowerCase();
        return l == 'repetitive' || l == 'imported';
      }
      inputTags.sort((a, b) {
        final aSp = isSpecial(a);
        final bSp = isSpecial(b);
        if (aSp && !bSp) return -1;
        if (!aSp && bSp) return 1;
        return 0;
      });
      final t1 = inputTags.isNotEmpty ? inputTags[0] : null;
      final t2 = inputTags.length > 1 ? inputTags[1] : null;
      final t3 = inputTags.length > 2 ? inputTags[2] : null;
      final t4 = inputTags.length > 3 ? inputTags[3] : null;
      final t5 = inputTags.length > 4 ? inputTags[4] : null;

      await _database.into(_database.logs).insert(
        LogsCompanion.insert(
          id: Value(logId),
          templateId: event.templateId,
          logTime: event.logTime,
          name: Value(event.name),
          parentLogId: Value(event.parentLogId),
          numeric1: Value(event.numeric1),
          numeric2: Value(event.numeric2),
          numeric3: Value(event.numeric3),
          numeric4: Value(event.numeric4),
          numeric5: Value(event.numeric5),
          numeric6: Value(event.numeric6),
          string1: Value(event.string1),
          string2: Value(event.string2),
          string3: Value(event.string3),
          tag1: Value(t1),
          tag2: Value(t2),
          tag3: Value(t3),
          tag4: Value(t4),
          tag5: Value(t5),
          metadataJson: Value(event.metadataJson),
        ),
      );

      // If initial child logs are provided, attach and recalculate parent aggregations
      if (event.initialChildLogIds != null && event.initialChildLogIds!.isNotEmpty) {
        await _database.attachChildLogs(
          parentLogId: logId,
          childLogIds: event.initialChildLogIds!,
        );
      }

      // If this log was created directly inside a parent, attach to the parent
      if (event.parentLogId != null) {
        await _database.attachChildLogs(
          parentLogId: event.parentLogId!,
          childLogIds: [logId],
        );
      }

      emit(state.copyWith(status: LogsStatus.success));
      
      // Trigger fresh reload without filters to keep timeline up to date
      add(const LoadLogsRequested());

    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  /// Handles modifying an existing log record in the database.
  ///
  /// Updates all mutable fields for the matching [UpdateLogRequested.id] record,
  /// refreshes the [Log.updatedAt] timestamp, and dispatches a fresh [LoadLogsRequested].
  Future<void> _onUpdateLogRequested(
    UpdateLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));

    try {
      // Ensure special tags ('Repetitive', 'Imported') always come before any other tags
      final inputTags = [event.tag1, event.tag2, event.tag3, event.tag4, event.tag5]
          .where((t) => t != null && t.trim().isNotEmpty)
          .cast<String>()
          .toList();
      bool isSpecial(String t) {
        final l = t.trim().toLowerCase();
        return l == 'repetitive' || l == 'imported';
      }
      inputTags.sort((a, b) {
        final aSp = isSpecial(a);
        final bSp = isSpecial(b);
        if (aSp && !bSp) return -1;
        if (!aSp && bSp) return 1;
        return 0;
      });
      final t1 = inputTags.isNotEmpty ? inputTags[0] : null;
      final t2 = inputTags.length > 1 ? inputTags[1] : null;
      final t3 = inputTags.length > 2 ? inputTags[2] : null;
      final t4 = inputTags.length > 3 ? inputTags[3] : null;
      final t5 = inputTags.length > 4 ? inputTags[4] : null;

      await (_database.update(_database.logs)..where((l) => l.id.equals(event.id))).write(
        LogsCompanion(
          templateId: Value(event.templateId),
          logTime: Value(event.logTime),
          updatedAt: Value(DateTime.now()),
          name: Value(event.name),
          parentLogId: Value(event.parentLogId),
          numeric1: Value(event.numeric1),
          numeric2: Value(event.numeric2),
          numeric3: Value(event.numeric3),
          numeric4: Value(event.numeric4),
          numeric5: Value(event.numeric5),
          numeric6: Value(event.numeric6),
          string1: Value(event.string1),
          string2: Value(event.string2),
          string3: Value(event.string3),
          tag1: Value(t1),
          tag2: Value(t2),
          tag3: Value(t3),
          tag4: Value(t4),
          tag5: Value(t5),
          metadataJson: Value(event.metadataJson),
        ),
      );

      // If this log is a child of any parents, recalculate those parents
      final parentRelations = await (_database.select(_database.logRelations)
            ..where((r) => r.childLogId.equals(event.id)))
          .get();
      for (final rel in parentRelations) {
        await _database.recalculateParentGroup(rel.parentLogId);
      }

      // If this log is a parent itself, recalculate its own aggregations
      await _database.recalculateParentGroup(event.id);

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  /// Handles permanently deleting a log record from the database.
  ///
  /// Removes the record matching [DeleteLogRequested.logId] from the `Logs` table
  /// and automatically reloads the ledger.
  Future<void> _onDeleteLogRequested(
    DeleteLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));

    try {
      // Find any parent groups this log was part of to re-aggregate them after deletion
      final parentRelations = await (_database.select(_database.logRelations)
            ..where((r) => r.childLogId.equals(event.logId)))
          .get();
      final parentIdsToRecalculate = parentRelations.map((r) => r.parentLogId).toSet();

      // Delete relations where this log is parent or child
      await (_database.delete(_database.logRelations)
            ..where((r) => r.parentLogId.equals(event.logId) | r.childLogId.equals(event.logId)))
          .go();

      // Delete the log entity itself
      await (_database.delete(_database.logs)..where((l) => l.id.equals(event.logId))).go();

      // Recalculate remaining parents
      for (final pId in parentIdsToRecalculate) {
        await _database.recalculateParentGroup(pId);
      }

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  /// Handles attaching existing or newly-created child logs to a parent log.
  Future<void> _onAttachChildLogsRequested(
    AttachChildLogsRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));
    try {
      await _database.attachChildLogs(
        parentLogId: event.parentLogId,
        childLogIds: event.childLogIds,
      );
      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  /// Handles detaching a child log from a specific parent log.
  Future<void> _onDetachChildLogRequested(
    DetachChildLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));
    try {
      await _database.detachChildLog(
        parentLogId: event.parentLogId,
        childLogId: event.childLogId,
      );
      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  /// Handles deleting a child log permanently while viewing a parent log.
  Future<void> _onDeleteChildLogInParentRequested(
    DeleteChildLogInParentRequested event,
    Emitter<LogsState> emit,
  ) async {
    add(DeleteLogRequested(logId: event.childLogId));
  }

  /// Handles deleting multiple logs atomically from database.
  Future<void> _onBatchDeleteLogsRequested(
    BatchDeleteLogsRequested event,
    Emitter<LogsState> emit,
  ) async {
    if (event.logIds.isEmpty) return;
    emit(state.copyWith(status: LogsStatus.loading));
    try {
      await _database.transaction(() async {
        // 1. Delete associated child/parent relations
        await (_database.delete(_database.logRelations)
              ..where((r) => r.childLogId.isIn(event.logIds) | r.parentLogId.isIn(event.logIds)))
            .go();

        // 2. Delete logs
        await (_database.delete(_database.logs)
              ..where((l) => l.id.isIn(event.logIds)))
            .go();
      });

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  /// Atomically commits imported candidate logs and creates any new tags in database.
  Future<void> _onBatchImportLogsRequested(
    BatchImportLogsRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));
    try {
      await _database.transaction(() async {
        // 1. Create all new tags if they do not already exist in the database for this template
        for (final rawTag in event.newTags) {
          final String name;
          final String? icon;
          final int? colorSeed;
          if (rawTag is LogImportTag) {
            name = rawTag.name.trim();
            icon = rawTag.icon;
            colorSeed = rawTag.colorSeed;
          } else if (rawTag is Map<String, dynamic>) {
            name = rawTag['name']?.toString().trim() ?? '';
            icon = rawTag['icon']?.toString();
            colorSeed = rawTag['colorSeed'] as int?;
          } else {
            name = rawTag.toString().trim();
            icon = null;
            colorSeed = null;
          }

          if (name.isEmpty) continue;

          final existing = await (_database.select(_database.tags)
                ..where((t) => t.templateId.equals(event.templateId) & t.name.equals(name)))
              .get();

          if (existing.isEmpty) {
            await _database.into(_database.tags).insert(
              TagsCompanion.insert(
                templateId: event.templateId,
                name: name,
                icon: Value(icon ?? '🏷️'),
                colorSeed: Value(colorSeed),
              ),
            );
          }
        }

        // 2. Insert all staged logs
        final companions = <LogsCompanion>[];
        for (final rawLog in event.candidates) {
          final List<String> rawTagsList;
          if (rawLog is LogImportCandidate) {
            rawTagsList = List<String>.from(rawLog.tags);
          } else if (rawLog is Log) {
            rawTagsList = [rawLog.tag1, rawLog.tag2, rawLog.tag3, rawLog.tag4, rawLog.tag5]
                .where((t) => t != null && t.trim().isNotEmpty)
                .cast<String>()
                .toList();
          } else {
            rawTagsList = const [];
          }

          // Prioritize special tags ('Repetitive', 'Imported') without pushing out user tags
          final nonSpecialTags = rawTagsList.where((t) {
            final l = t.trim().toLowerCase();
            return l != 'repetitive' && l != 'imported';
          }).toList();
          final specialTags = rawTagsList.where((t) {
            final l = t.trim().toLowerCase();
            return l == 'repetitive' || l == 'imported';
          }).toList();

          final List<String> sortedTags;
          if (specialTags.isEmpty) {
            sortedTags = nonSpecialTags.take(5).toList();
          } else if (nonSpecialTags.length >= 5) {
            // User provided 5 full tags; preserve all 5 user tags
            sortedTags = nonSpecialTags.take(5).toList();
          } else {
            // Room for special tag(s) + user tags
            sortedTags = [...specialTags, ...nonSpecialTags].take(5).toList();
          }

          final t1 = sortedTags.isNotEmpty ? sortedTags[0] : null;
          final t2 = sortedTags.length > 1 ? sortedTags[1] : null;
          final t3 = sortedTags.length > 2 ? sortedTags[2] : null;
          final t4 = sortedTags.length > 3 ? sortedTags[3] : null;
          final t5 = sortedTags.length > 4 ? sortedTags[4] : null;

          if (rawLog is LogImportCandidate) {
            companions.add(
              LogsCompanion.insert(
                id: Value(rawLog.id),
                templateId: event.templateId,
                logTime: rawLog.logTime,
                name: Value(rawLog.name),
                numeric1: Value(rawLog.numeric1),
                numeric2: Value(rawLog.numeric2),
                numeric3: Value(rawLog.numeric3),
                numeric4: Value(rawLog.numeric4),
                numeric5: Value(rawLog.numeric5),
                numeric6: Value(rawLog.numeric6),
                string1: Value(rawLog.notes),
                string2: Value(rawLog.string2),
                string3: Value(rawLog.string3),
                tag1: Value(t1),
                tag2: Value(t2),
                tag3: Value(t3),
                tag4: Value(t4),
                tag5: Value(t5),
              ),
            );
          } else if (rawLog is Log) {
            companions.add(
              LogsCompanion.insert(
                id: Value(rawLog.id),
                templateId: event.templateId,
                logTime: rawLog.logTime,
                name: Value(rawLog.name),
                numeric1: Value(rawLog.numeric1),
                numeric2: Value(rawLog.numeric2),
                numeric3: Value(rawLog.numeric3),
                numeric4: Value(rawLog.numeric4),
                numeric5: Value(rawLog.numeric5),
                numeric6: Value(rawLog.numeric6),
                string1: Value(rawLog.string1),
                string2: Value(rawLog.string2),
                string3: Value(rawLog.string3),
                tag1: Value(t1),
                tag2: Value(t2),
                tag3: Value(t3),
                tag4: Value(t4),
                tag5: Value(t5),
              ),
            );
          }
        }

        if (companions.isNotEmpty) {
          await _database.batch((batch) {
            batch.insertAll(_database.logs, companions);
          });
        }
      });

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }
}
