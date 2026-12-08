import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../services/import/log_import_models.dart';
import '../../services/logging/app_logger.dart';
import '../../utils/formula_evaluator.dart';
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
    on<ConfirmScheduledLogRequested>(_onConfirmScheduledLogRequested);
    on<DeleteScheduledLogRequested>(_onDeleteScheduledLogRequested);
    on<SaveScheduledLogRequested>(_onSaveScheduledLogRequested);
    on<UpdateScheduledLogRequested>(_onUpdateScheduledLogRequested);
    on<SaveLogWithStagedChildrenRequested>(_onSaveLogWithStagedChildrenRequested);
    on<BatchImportLogsRequested>(_onBatchImportLogsRequested);
    on<BatchDeleteLogsRequested>(_onBatchDeleteLogsRequested);
    on<RestoreLogRequested>(_onRestoreLogRequested);
  }

  List<String> _sortTagsWithSpecial(List<String?> tags) {
    final inputTags = tags.where((t) => t != null && t.trim().isNotEmpty).cast<String>().toList();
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
    return inputTags;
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
      await _database.ensureLatestSchema();
      await _database.checkAndGenerateScheduledRepetitiveInstallments();
      await _database.syncParentChildLogRelations();

      final query = _database.select(_database.logs)
        ..orderBy([(l) => OrderingTerm(expression: l.logTime, mode: OrderingMode.desc)]);

      // Optionally filter to only show history for a specific template
      if (event.templateId != null) {
        query.where((l) => l.templateId.equals(event.templateId!));
      }

      final logs = await query.get();

      final scheduledQuery = _database.select(_database.scheduledLogs)
        ..orderBy([(s) => OrderingTerm(expression: s.scheduledDate, mode: OrderingMode.asc)]);
      if (event.templateId != null) {
        scheduledQuery.where((s) => s.templateId.equals(event.templateId!));
      }
      final scheduledLogs = await scheduledQuery.get();

      emit(state.copyWith(status: LogsStatus.success, logs: logs, scheduledLogs: scheduledLogs));
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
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

      final sortedTags = _sortTagsWithSpecial([
        event.tag1, event.tag2, event.tag3, event.tag4, event.tag5,
        event.tag6, event.tag7, event.tag8, event.tag9, event.tag10,
      ]);
      String? tagAt(int i) => sortedTags.length > i ? sortedTags[i] : null;

      await _database.into(_database.logs).insert(
        LogsCompanion.insert(
          id: Value(logId),
          templateId: event.templateId,
          logTime: event.logTime,
          name: Value(event.name),
          parentLogId: Value(event.parentLogId),
          repetitiveLogId: Value(event.repetitiveLogId),
          installmentIndex: Value(event.installmentIndex),
          childCount: Value(event.childCount),
          numeric1: Value(event.numeric1),
          numeric2: Value(event.numeric2),
          numeric3: Value(event.numeric3),
          numeric4: Value(event.numeric4),
          numeric5: Value(event.numeric5),
          numeric6: Value(event.numeric6),
          numeric7: Value(event.numeric7),
          numeric8: Value(event.numeric8),
          numeric9: Value(event.numeric9),
          numeric10: Value(event.numeric10),
          string1: Value(event.string1),
          string2: Value(event.string2),
          string3: Value(event.string3),
          tag1: Value(tagAt(0)),
          tag2: Value(tagAt(1)),
          tag3: Value(tagAt(2)),
          tag4: Value(tagAt(3)),
          tag5: Value(tagAt(4)),
          tag6: Value(tagAt(5)),
          tag7: Value(tagAt(6)),
          tag8: Value(tagAt(7)),
          tag9: Value(tagAt(8)),
          tag10: Value(tagAt(9)),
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

      await _database.recalculateHistoricalFormulasForTemplate(
        event.templateId,
        afterTime: event.logTime,
      );

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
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
      final sortedTags = _sortTagsWithSpecial([
        event.tag1, event.tag2, event.tag3, event.tag4, event.tag5,
        event.tag6, event.tag7, event.tag8, event.tag9, event.tag10,
      ]);
      String? tagAt(int i) => sortedTags.length > i ? sortedTags[i] : null;

      await (_database.update(_database.logs)..where((l) => l.id.equals(event.id))).write(
        LogsCompanion(
          templateId: Value(event.templateId),
          logTime: Value(event.logTime),
          updatedAt: Value(DateTime.now()),
          name: Value(event.name),
          parentLogId: Value(event.parentLogId),
          repetitiveLogId: Value(event.repetitiveLogId),
          installmentIndex: Value(event.installmentIndex),
          childCount: Value(event.childCount),
          numeric1: Value(event.numeric1),
          numeric2: Value(event.numeric2),
          numeric3: Value(event.numeric3),
          numeric4: Value(event.numeric4),
          numeric5: Value(event.numeric5),
          numeric6: Value(event.numeric6),
          numeric7: Value(event.numeric7),
          numeric8: Value(event.numeric8),
          numeric9: Value(event.numeric9),
          numeric10: Value(event.numeric10),
          string1: Value(event.string1),
          string2: Value(event.string2),
          string3: Value(event.string3),
          tag1: Value(tagAt(0)),
          tag2: Value(tagAt(1)),
          tag3: Value(tagAt(2)),
          tag4: Value(tagAt(3)),
          tag5: Value(tagAt(4)),
          tag6: Value(tagAt(5)),
          tag7: Value(tagAt(6)),
          tag8: Value(tagAt(7)),
          tag9: Value(tagAt(8)),
          tag10: Value(tagAt(9)),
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
      final childRelations = await (_database.select(_database.logRelations)
            ..where((r) => r.parentLogId.equals(event.id)))
          .get();
      if (childRelations.isNotEmpty) {
        await _database.recalculateParentGroup(event.id);
      }

      await _database.recalculateHistoricalFormulasForTemplate(event.templateId);

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onConfirmScheduledLogRequested(
    ConfirmScheduledLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    try {
      await _database.confirmScheduledLog(event.scheduledLogId);
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onDeleteScheduledLogRequested(
    DeleteScheduledLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    try {
      await _database.deleteScheduledLog(event.scheduledLogId);
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onSaveScheduledLogRequested(
    SaveScheduledLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    try {
      final sortedTags = _sortTagsWithSpecial([
        event.tag1, event.tag2, event.tag3, event.tag4, event.tag5,
        event.tag6, event.tag7, event.tag8, event.tag9, event.tag10,
      ]);
      String? tagAt(int i) => sortedTags.length > i ? sortedTags[i] : null;

      final stagedChildren = event.stagedChildren ?? const <SaveScheduledLogRequested>[];
      final parentId = const Uuid().v4();
      final effectiveChildCount = stagedChildren.isNotEmpty
          ? stagedChildren.length
          : event.childCount;

      await _database.into(_database.scheduledLogs).insert(
        ScheduledLogsCompanion.insert(
          id: Value(parentId),
          templateId: event.templateId,
          scheduledDate: event.scheduledDate,
          name: Value(event.name),
          parentLogId: Value(event.parentLogId),
          repetitiveLogId: Value(event.repetitiveLogId),
          installmentIndex: Value(event.installmentIndex),
          childCount: Value(effectiveChildCount),
          numeric1: Value(event.numeric1),
          numeric2: Value(event.numeric2),
          numeric3: Value(event.numeric3),
          numeric4: Value(event.numeric4),
          numeric5: Value(event.numeric5),
          numeric6: Value(event.numeric6),
          numeric7: Value(event.numeric7),
          numeric8: Value(event.numeric8),
          numeric9: Value(event.numeric9),
          numeric10: Value(event.numeric10),
          string1: Value(event.string1),
          string2: Value(event.string2),
          string3: Value(event.string3),
          tag1: Value(tagAt(0)),
          tag2: Value(tagAt(1)),
          tag3: Value(tagAt(2)),
          tag4: Value(tagAt(3)),
          tag5: Value(tagAt(4)),
          tag6: Value(tagAt(5)),
          tag7: Value(tagAt(6)),
          tag8: Value(tagAt(7)),
          tag9: Value(tagAt(8)),
          tag10: Value(tagAt(9)),
          metadataJson: Value(event.metadataJson),
        ),
      );

      for (final child in stagedChildren) {
        final childSortedTags = _sortTagsWithSpecial([
          child.tag1, child.tag2, child.tag3, child.tag4, child.tag5,
          child.tag6, child.tag7, child.tag8, child.tag9, child.tag10,
        ]);
        String? childTagAt(int i) => childSortedTags.length > i ? childSortedTags[i] : null;

        await _database.into(_database.scheduledLogs).insert(
          ScheduledLogsCompanion.insert(
            templateId: child.templateId,
            scheduledDate: child.scheduledDate,
            name: Value(child.name),
            parentLogId: Value(parentId),
            numeric1: Value(child.numeric1),
            numeric2: Value(child.numeric2),
            numeric3: Value(child.numeric3),
            numeric4: Value(child.numeric4),
            numeric5: Value(child.numeric5),
            numeric6: Value(child.numeric6),
            numeric7: Value(child.numeric7),
            numeric8: Value(child.numeric8),
            numeric9: Value(child.numeric9),
            numeric10: Value(child.numeric10),
            string1: Value(child.string1),
            string2: Value(child.string2),
            string3: Value(child.string3),
            tag1: Value(childTagAt(0)),
            tag2: Value(childTagAt(1)),
            tag3: Value(childTagAt(2)),
            tag4: Value(childTagAt(3)),
            tag5: Value(childTagAt(4)),
            tag6: Value(childTagAt(5)),
            tag7: Value(childTagAt(6)),
            tag8: Value(childTagAt(7)),
            tag9: Value(childTagAt(8)),
            tag10: Value(childTagAt(9)),
            metadataJson: Value(child.metadataJson),
          ),
        );
      }
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onUpdateScheduledLogRequested(
    UpdateScheduledLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    try {
      final sortedTags = _sortTagsWithSpecial([
        event.tag1, event.tag2, event.tag3, event.tag4, event.tag5,
        event.tag6, event.tag7, event.tag8, event.tag9, event.tag10,
      ]);
      String? tagAt(int i) => sortedTags.length > i ? sortedTags[i] : null;

      await (_database.update(_database.scheduledLogs)..where((s) => s.id.equals(event.id))).write(
        ScheduledLogsCompanion(
          templateId: Value(event.templateId),
          scheduledDate: Value(event.scheduledDate),
          updatedAt: Value(DateTime.now()),
          name: Value(event.name),
          parentLogId: Value(event.parentLogId),
          repetitiveLogId: Value(event.repetitiveLogId),
          installmentIndex: Value(event.installmentIndex),
          childCount: Value(event.childCount),
          numeric1: Value(event.numeric1),
          numeric2: Value(event.numeric2),
          numeric3: Value(event.numeric3),
          numeric4: Value(event.numeric4),
          numeric5: Value(event.numeric5),
          numeric6: Value(event.numeric6),
          numeric7: Value(event.numeric7),
          numeric8: Value(event.numeric8),
          numeric9: Value(event.numeric9),
          numeric10: Value(event.numeric10),
          string1: Value(event.string1),
          string2: Value(event.string2),
          string3: Value(event.string3),
          tag1: Value(tagAt(0)),
          tag2: Value(tagAt(1)),
          tag3: Value(tagAt(2)),
          tag4: Value(tagAt(3)),
          tag5: Value(tagAt(4)),
          tag6: Value(tagAt(5)),
          tag7: Value(tagAt(6)),
          tag8: Value(tagAt(7)),
          tag9: Value(tagAt(8)),
          tag10: Value(tagAt(9)),
          metadataJson: Value(event.metadataJson),
        ),
      );
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onSaveLogWithStagedChildrenRequested(
    SaveLogWithStagedChildrenRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));
    try {
      final parentId = const Uuid().v4();
      final pEvent = event.parentLog;

      final pSortedTags = _sortTagsWithSpecial([
        pEvent.tag1, pEvent.tag2, pEvent.tag3, pEvent.tag4, pEvent.tag5,
        pEvent.tag6, pEvent.tag7, pEvent.tag8, pEvent.tag9, pEvent.tag10,
      ]);
      String? pTagAt(int i) => pSortedTags.length > i ? pSortedTags[i] : null;

      // 1. Insert parent
      await _database.into(_database.logs).insert(
        LogsCompanion.insert(
          id: Value(parentId),
          templateId: pEvent.templateId,
          logTime: pEvent.logTime,
          name: Value(pEvent.name),
          parentLogId: Value(pEvent.parentLogId),
          numeric1: Value(pEvent.numeric1),
          numeric2: Value(pEvent.numeric2),
          numeric3: Value(pEvent.numeric3),
          numeric4: Value(pEvent.numeric4),
          numeric5: Value(pEvent.numeric5),
          numeric6: Value(pEvent.numeric6),
          numeric7: Value(pEvent.numeric7),
          numeric8: Value(pEvent.numeric8),
          numeric9: Value(pEvent.numeric9),
          numeric10: Value(pEvent.numeric10),
          string1: Value(pEvent.string1),
          string2: Value(pEvent.string2),
          string3: Value(pEvent.string3),
          tag1: Value(pTagAt(0)),
          tag2: Value(pTagAt(1)),
          tag3: Value(pTagAt(2)),
          tag4: Value(pTagAt(3)),
          tag5: Value(pTagAt(4)),
          tag6: Value(pTagAt(5)),
          tag7: Value(pTagAt(6)),
          tag8: Value(pTagAt(7)),
          tag9: Value(pTagAt(8)),
          tag10: Value(pTagAt(9)),
          metadataJson: Value(pEvent.metadataJson),
        ),
      );

      // 2. Insert staged children
      for (final childEvent in event.stagedChildren) {
        final childId = const Uuid().v4();
        final cSortedTags = _sortTagsWithSpecial([
          childEvent.tag1, childEvent.tag2, childEvent.tag3, childEvent.tag4, childEvent.tag5,
          childEvent.tag6, childEvent.tag7, childEvent.tag8, childEvent.tag9, childEvent.tag10,
        ]);
        String? cTagAt(int i) => cSortedTags.length > i ? cSortedTags[i] : null;

        await _database.into(_database.logs).insert(
          LogsCompanion.insert(
            id: Value(childId),
            templateId: childEvent.templateId,
            logTime: childEvent.logTime,
            name: Value(childEvent.name),
            parentLogId: Value(parentId),
            numeric1: Value(childEvent.numeric1),
            numeric2: Value(childEvent.numeric2),
            numeric3: Value(childEvent.numeric3),
            numeric4: Value(childEvent.numeric4),
            numeric5: Value(childEvent.numeric5),
            numeric6: Value(childEvent.numeric6),
            numeric7: Value(childEvent.numeric7),
            numeric8: Value(childEvent.numeric8),
            numeric9: Value(childEvent.numeric9),
            numeric10: Value(childEvent.numeric10),
            string1: Value(childEvent.string1),
            string2: Value(childEvent.string2),
            string3: Value(childEvent.string3),
            tag1: Value(cTagAt(0)),
            tag2: Value(cTagAt(1)),
            tag3: Value(cTagAt(2)),
            tag4: Value(cTagAt(3)),
            tag5: Value(cTagAt(4)),
            tag6: Value(cTagAt(5)),
            tag7: Value(cTagAt(6)),
            tag8: Value(cTagAt(7)),
            tag9: Value(cTagAt(8)),
            tag10: Value(cTagAt(9)),
            metadataJson: Value(childEvent.metadataJson),
          ),
        );

        await _database.into(_database.logRelations).insert(
          LogRelationsCompanion.insert(
            parentLogId: parentId,
            childLogId: childId,
          ),
        );
      }

      // 3. Attach any existing child logs
      if (pEvent.initialChildLogIds != null && pEvent.initialChildLogIds!.isNotEmpty) {
        for (final existingChildId in pEvent.initialChildLogIds!) {
          await _database.into(_database.logRelations).insert(
            LogRelationsCompanion.insert(
              parentLogId: parentId,
              childLogId: existingChildId,
            ),
          );
          await (_database.update(_database.logs)..where((l) => l.id.equals(existingChildId))).write(
            LogsCompanion(parentLogId: Value(parentId)),
          );
        }
      }

      // 4. Recalculate parent and any historical formulas
      await _database.recalculateParentGroup(parentId);
      final touchedTemplates = <String>{
        pEvent.templateId,
        ...event.stagedChildren.map((c) => c.templateId),
      };
      for (final tid in touchedTemplates) {
        await _database.recalculateHistoricalFormulasForTemplate(tid);
      }

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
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
      final deletedLog = await (_database.select(_database.logs)
            ..where((l) => l.id.equals(event.logId)))
          .getSingleOrNull();

      // Find any parent groups this log was part of to re-aggregate them after deletion
      final parentRelations = await (_database.select(_database.logRelations)
            ..where((r) => r.childLogId.equals(event.logId)))
          .get();
      final parentIdsToRecalculate = parentRelations.map((r) => r.parentLogId).toSet();

      // Delete relations where this log is parent or child
      await (_database.delete(_database.logRelations)
            ..where((r) => r.parentLogId.equals(event.logId) | r.childLogId.equals(event.logId)))
          .go();

      // Move log to deleted_logs (trash)
      await _database.moveToDeletedLogs(event.logId);

      // Recalculate remaining parents
      for (final pId in parentIdsToRecalculate) {
        await _database.recalculateParentGroup(pId);
      }

      if (deletedLog != null) {
        await _database.recalculateHistoricalFormulasForTemplate(
          deletedLog.templateId,
          afterTime: deletedLog.logTime,
        );
      }

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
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

        // 2. Move logs to deleted_logs
        for (final id in event.logIds) {
          await _database.moveToDeletedLogs(id);
        }
      });

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  /// Handles restoring a deleted log from trash back to the active ledger.
  Future<void> _onRestoreLogRequested(
    RestoreLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));
    try {
      await _database.restoreFromDeletedLogs(event.logId);
      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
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
        // 0. Ensure all referenced templates exist in database
        final existingTemplates = await _database.select(_database.templates).get();
        final existingTemplateIds = existingTemplates.map((t) => t.id).toSet();
        final existingTemplateNames = {for (final t in existingTemplates) t.name.trim().toLowerCase(): t};

        for (final rawLog in event.candidates) {
          if (rawLog is LogImportCandidate) {
            final tId = rawLog.templateId ?? event.templateId;
            final catName = rawLog.categoryName ?? 'Imported Category';
            if (!existingTemplateIds.contains(tId)) {
              final byName = existingTemplateNames[catName.toLowerCase()];
              if (byName == null) {
                existingTemplateIds.add(tId);
                await _database.into(_database.templates).insert(
                  TemplatesCompanion.insert(
                    id: Value(tId),
                    name: catName,
                    icon: const Value('📁'),
                  ),
                );
              }
            }
          }
        }

        // 1. Create all new tags if they do not already exist in the database for their template
        for (final rawTag in event.newTags) {
          final String name;
          final String? icon;
          final int? colorSeed;
          final String targetTemplateId;
          if (rawTag is LogImportTag) {
            name = rawTag.name.trim();
            icon = rawTag.icon;
            colorSeed = rawTag.colorSeed;
            targetTemplateId = rawTag.templateId ?? event.templateId;
          } else if (rawTag is Map<String, dynamic>) {
            name = rawTag['name']?.toString().trim() ?? '';
            icon = rawTag['icon']?.toString();
            colorSeed = rawTag['colorSeed'] as int?;
            targetTemplateId = rawTag['templateId']?.toString().trim() ?? event.templateId;
          } else {
            name = rawTag.toString().trim();
            icon = null;
            colorSeed = null;
            targetTemplateId = event.templateId;
          }

          if (name.isEmpty) continue;

          final existing = await (_database.select(_database.tags)
                ..where((t) => t.templateId.equals(targetTemplateId) & t.name.equals(name)))
              .get();

          if (existing.isEmpty) {
            await _database.into(_database.tags).insert(
              TagsCompanion.insert(
                templateId: targetTemplateId,
                name: name,
                icon: Value(icon ?? '🏷️'),
                colorSeed: Value(colorSeed),
              ),
            );
          }
        }

        // 2. Map IDs and existing logs to handle updates vs new inserts
        final allDbLogs = await _database.select(_database.logs).get();
        final existingDbIds = allDbLogs.map((l) => l.id).toSet();

        // Map each candidate's ID to its target DB log ID
        final candidateIdToDbId = <String, String>{};
        for (final rawLog in event.candidates) {
          if (rawLog is LogImportCandidate) {
            if (rawLog.existingLogId != null && existingDbIds.contains(rawLog.existingLogId)) {
              candidateIdToDbId[rawLog.id] = rawLog.existingLogId!;
              candidateIdToDbId[rawLog.existingLogId!] = rawLog.existingLogId!;
            } else {
              candidateIdToDbId[rawLog.id] = rawLog.id;
            }
          } else if (rawLog is Log) {
            candidateIdToDbId[rawLog.id] = rawLog.id;
          }
        }

        // Map child logs to parents and parent to children
        final childToParent = <String, String>{};
        final parentToChildren = <String, List<String>>{};
        for (final rawLog in event.candidates) {
          if (rawLog is LogImportCandidate && rawLog.isChild && rawLog.parentCandidateId != null) {
            final childDbId = candidateIdToDbId[rawLog.id];
            final parentDbId = candidateIdToDbId[rawLog.parentCandidateId!];
            if (childDbId != null && parentDbId != null) {
              childToParent[childDbId] = parentDbId;
              (parentToChildren[parentDbId] ??= []).add(childDbId);
            }
          }
        }

        // Process each candidate and insert/update
        for (final rawLog in event.candidates) {
          final String logId;
          final DateTime logTime;
          final String? name;
          final double? num1, num2, num3, num4, num5, num6, num7, num8, num9, num10;
          final int? childCountVal;
          final String? string1, string2, string3;
          final List<String> rawTagsList;

          if (rawLog is LogImportCandidate) {
            logId = candidateIdToDbId[rawLog.id]!;
            logTime = rawLog.logTime;
            name = rawLog.name;
            num1 = rawLog.numeric1;
            num2 = rawLog.numeric2;
            num3 = rawLog.numeric3;
            num4 = rawLog.numeric4;
            num5 = rawLog.numeric5;
            num6 = rawLog.numeric6;
            num7 = rawLog.numeric7;
            num8 = rawLog.numeric8;
            num9 = rawLog.numeric9;
            num10 = rawLog.numeric10;
            childCountVal = parentToChildren[logId] != null
                ? parentToChildren[logId]!.length
                : rawLog.childCount;
            string1 = rawLog.notes;
            string2 = rawLog.string2;
            string3 = rawLog.string3;
            rawTagsList = List<String>.from(rawLog.tags);
          } else if (rawLog is Log) {
            logId = rawLog.id;
            logTime = rawLog.logTime;
            name = rawLog.name;
            num1 = rawLog.numeric1;
            num2 = rawLog.numeric2;
            num3 = rawLog.numeric3;
            num4 = rawLog.numeric4;
            num5 = rawLog.numeric5;
            num6 = rawLog.numeric6;
            num7 = rawLog.numeric7;
            num8 = rawLog.numeric8;
            num9 = rawLog.numeric9;
            num10 = rawLog.numeric10;
            childCountVal = parentToChildren[logId] != null
                ? parentToChildren[logId]!.length
                : rawLog.childCount;
            string1 = rawLog.string1;
            string2 = rawLog.string2;
            string3 = rawLog.string3;
            rawTagsList = [
              rawLog.tag1,
              rawLog.tag2,
              rawLog.tag3,
              rawLog.tag4,
              rawLog.tag5,
              rawLog.tag6,
              rawLog.tag7,
              rawLog.tag8,
              rawLog.tag9,
              rawLog.tag10,
            ].where((t) => t != null && t.trim().isNotEmpty).cast<String>().toList();
          } else {
            continue;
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
          if (!specialTags.any((t) => t.toLowerCase() == 'imported')) {
            specialTags.add('Imported');
          }

          final List<String> sortedTags;
          if (nonSpecialTags.length >= 10) {
            sortedTags = ['Imported', ...nonSpecialTags.take(9)];
          } else {
            sortedTags = [...specialTags, ...nonSpecialTags].take(10).toList();
          }

          String? tagAt(int idx) => sortedTags.length > idx ? sortedTags[idx] : null;

          final parentId = childToParent[logId];

          final targetTemplateId = (rawLog is LogImportCandidate && rawLog.templateId != null)
              ? rawLog.templateId!
              : ((rawLog is Log) ? rawLog.templateId : event.templateId);

          if (existingDbIds.contains(logId)) {
            // Update existing log
            await (_database.update(_database.logs)..where((l) => l.id.equals(logId))).write(
              LogsCompanion(
                name: Value(name),
                templateId: Value(targetTemplateId),
                logTime: Value(logTime),
                parentLogId: Value(parentId),
                childCount: Value(childCountVal),
                numeric1: Value(num1),
                numeric2: Value(num2),
                numeric3: Value(num3),
                numeric4: Value(num4),
                numeric5: Value(num5),
                numeric6: Value(num6),
                numeric7: Value(num7),
                numeric8: Value(num8),
                numeric9: Value(num9),
                numeric10: Value(num10),
                string1: Value(string1),
                string2: Value(string2),
                string3: Value(string3),
                tag1: Value(tagAt(0)),
                tag2: Value(tagAt(1)),
                tag3: Value(tagAt(2)),
                tag4: Value(tagAt(3)),
                tag5: Value(tagAt(4)),
                tag6: Value(tagAt(5)),
                tag7: Value(tagAt(6)),
                tag8: Value(tagAt(7)),
                tag9: Value(tagAt(8)),
                tag10: Value(tagAt(9)),
                updatedAt: Value(DateTime.now()),
              ),
            );
          } else {
            // Insert new log
            await _database.into(_database.logs).insert(
              LogsCompanion.insert(
                id: Value(logId),
                templateId: targetTemplateId,
                logTime: logTime,
                name: Value(name),
                parentLogId: Value(parentId),
                childCount: Value(childCountVal),
                numeric1: Value(num1),
                numeric2: Value(num2),
                numeric3: Value(num3),
                numeric4: Value(num4),
                numeric5: Value(num5),
                numeric6: Value(num6),
                numeric7: Value(num7),
                numeric8: Value(num8),
                numeric9: Value(num9),
                numeric10: Value(num10),
                string1: Value(string1),
                string2: Value(string2),
                string3: Value(string3),
                tag1: Value(tagAt(0)),
                tag2: Value(tagAt(1)),
                tag3: Value(tagAt(2)),
                tag4: Value(tagAt(3)),
                tag5: Value(tagAt(4)),
                tag6: Value(tagAt(5)),
                tag7: Value(tagAt(6)),
                tag8: Value(tagAt(7)),
                tag9: Value(tagAt(8)),
                tag10: Value(tagAt(9)),
              ),
            );
          }
        }

        // Execute enabled automations for imported/modified parent logs unless
        // the import payload already provided/modified that target child log.
        final allTemplates = await _database.select(_database.templates).get();
        final templatesById = {for (final t in allTemplates) t.id: t};
        final touchedTemplateIds = <String>{};

        for (final rawLog in event.candidates) {
          final String dbLogId = (rawLog is LogImportCandidate)
              ? (candidateIdToDbId[rawLog.id] ?? rawLog.existingLogId ?? rawLog.id)
              : (rawLog as Log).id;
          final String targetTemplateId = (rawLog is LogImportCandidate && rawLog.templateId != null)
              ? rawLog.templateId!
              : ((rawLog is Log) ? rawLog.templateId : event.templateId);
          touchedTemplateIds.add(targetTemplateId);

          final isChild = (rawLog is LogImportCandidate &&
                  (rawLog.isChild || rawLog.parentCandidateId != null)) ||
              childToParent.containsKey(dbLogId);
          if (isChild) continue;

          final tpl = templatesById[targetTemplateId];
          if (tpl == null) continue;
          final automations = FormulaEvaluator.parseAutomationsFromConfig(tpl.fieldsConfigJson)
              .where((a) => a.isEnabled)
              .toList();
          if (automations.isEmpty) continue;

          final parentDbLog = await (_database.select(_database.logs)
                ..where((l) => l.id.equals(dbLogId)))
              .getSingleOrNull();
          if (parentDbLog == null) continue;

          final previousLogs = await (_database.select(_database.logs)
                ..where((l) => l.templateId.equals(targetTemplateId)))
              .get()
            ..removeWhere((l) => l.id == dbLogId || !l.logTime.isBefore(parentDbLog.logTime));

          final parentNumerics = <int, double?>{
            1: parentDbLog.numeric1,
            2: parentDbLog.numeric2,
            3: parentDbLog.numeric3,
            4: parentDbLog.numeric4,
            5: parentDbLog.numeric5,
            6: parentDbLog.numeric6,
            7: parentDbLog.numeric7,
            8: parentDbLog.numeric8,
            9: parentDbLog.numeric9,
            10: parentDbLog.numeric10,
          };
          final parentLabels = AppDatabase.fieldLabelsForTemplate(tpl);

          final desiredChildIds = parentToChildren.putIfAbsent(dbLogId, () => []);
          final desiredChildrenRows = desiredChildIds.isEmpty
              ? <Log>[]
              : await (_database.select(_database.logs)..where((l) => l.id.isIn(desiredChildIds))).get();

          final existingChildRels = existingDbIds.contains(dbLogId)
              ? await (_database.select(_database.logRelations)
                    ..where((r) => r.parentLogId.equals(dbLogId)))
                  .get()
              : const <LogRelation>[];
          final existingChildIds = existingChildRels.map((r) => r.childLogId).toList();
          final existingChildRows = existingChildIds.isEmpty
              ? <Log>[]
              : await (_database.select(_database.logs)..where((l) => l.id.isIn(existingChildIds))).get();

          for (final rule in automations) {
            touchedTemplateIds.add(rule.targetTemplateId);
            if (desiredChildrenRows.any((c) => c.templateId == rule.targetTemplateId)) {
              continue;
            }

            final childNumerics = FormulaEvaluator.evaluateAutomationRuleNumerics(
              rule: rule,
              parentNumerics: parentNumerics,
              parentLabels: parentLabels,
              previousLogs: previousLogs,
            );

            final existingMatch = existingChildRows
                .where((c) => c.templateId == rule.targetTemplateId)
                .cast<Log?>()
                .firstOrNull;

            if (existingMatch != null) {
              await (_database.update(_database.logs)..where((l) => l.id.equals(existingMatch.id))).write(
                LogsCompanion(
                  logTime: Value(parentDbLog.logTime),
                  updatedAt: Value(DateTime.now()),
                  numeric1: childNumerics.containsKey(1) ? Value(childNumerics[1]) : const Value.absent(),
                  numeric2: childNumerics.containsKey(2) ? Value(childNumerics[2]) : const Value.absent(),
                  numeric3: childNumerics.containsKey(3) ? Value(childNumerics[3]) : const Value.absent(),
                  numeric4: childNumerics.containsKey(4) ? Value(childNumerics[4]) : const Value.absent(),
                  numeric5: childNumerics.containsKey(5) ? Value(childNumerics[5]) : const Value.absent(),
                  numeric6: childNumerics.containsKey(6) ? Value(childNumerics[6]) : const Value.absent(),
                  numeric7: childNumerics.containsKey(7) ? Value(childNumerics[7]) : const Value.absent(),
                  numeric8: childNumerics.containsKey(8) ? Value(childNumerics[8]) : const Value.absent(),
                  numeric9: childNumerics.containsKey(9) ? Value(childNumerics[9]) : const Value.absent(),
                  numeric10: childNumerics.containsKey(10) ? Value(childNumerics[10]) : const Value.absent(),
                ),
              );
              if (!desiredChildIds.contains(existingMatch.id)) {
                desiredChildIds.add(existingMatch.id);
              }
            } else {
              final childId = const Uuid().v4();
              final cSortedTags = _sortTagsWithSpecial(rule.tags);
              String? cTagAt(int i) => cSortedTags.length > i ? cSortedTags[i] : null;
              await _database.into(_database.logs).insert(
                LogsCompanion.insert(
                  id: Value(childId),
                  templateId: rule.targetTemplateId,
                  logTime: parentDbLog.logTime,
                  name: Value(rule.name.isNotEmpty ? rule.name : null),
                  parentLogId: Value(dbLogId),
                  numeric1: Value(childNumerics[1]),
                  numeric2: Value(childNumerics[2]),
                  numeric3: Value(childNumerics[3]),
                  numeric4: Value(childNumerics[4]),
                  numeric5: Value(childNumerics[5]),
                  numeric6: Value(childNumerics[6]),
                  numeric7: Value(childNumerics[7]),
                  numeric8: Value(childNumerics[8]),
                  numeric9: Value(childNumerics[9]),
                  numeric10: Value(childNumerics[10]),
                  string1: Value(rule.note),
                  tag1: Value(cTagAt(0)),
                  tag2: Value(cTagAt(1)),
                  tag3: Value(cTagAt(2)),
                  tag4: Value(cTagAt(3)),
                  tag5: Value(cTagAt(4)),
                  tag6: Value(cTagAt(5)),
                  tag7: Value(cTagAt(6)),
                  tag8: Value(cTagAt(7)),
                  tag9: Value(cTagAt(8)),
                  tag10: Value(cTagAt(9)),
                ),
              );
              desiredChildIds.add(childId);
              childToParent[childId] = dbLogId;
            }
          }
        }

        // Clean up obsolete relations for all modified existing logs (complete replacement)
        final importedExistingLogIds = candidateIdToDbId.values.where((id) => existingDbIds.contains(id)).toSet();
        for (final existingId in importedExistingLogIds) {
          final desiredChildIds = parentToChildren[existingId] ?? <String>[];
          final prevChildRels = await (_database.select(_database.logRelations)
                ..where((r) => r.parentLogId.equals(existingId)))
              .get();
          final obsoleteChildIds = prevChildRels
              .map((r) => r.childLogId)
              .where((cId) => !desiredChildIds.contains(cId))
              .toList();

          for (final remId in obsoleteChildIds) {
            await (_database.delete(_database.logRelations)
                  ..where((r) => r.parentLogId.equals(existingId) & r.childLogId.equals(remId)))
                .go();
            await (_database.update(_database.logs)
                  ..where((l) => l.id.equals(remId) & l.parentLogId.equals(existingId)))
                .write(const LogsCompanion(parentLogId: Value(null)));
          }

          if (desiredChildIds.isEmpty && prevChildRels.isNotEmpty) {
            await (_database.update(_database.logs)..where((l) => l.id.equals(existingId))).write(
              const LogsCompanion(childCount: Value(0), numeric6: Value(null)),
            );
          }

          final desiredParentId = childToParent[existingId];
          final prevParentRels = await (_database.select(_database.logRelations)
                ..where((r) => r.childLogId.equals(existingId)))
              .get();
          for (final prevRel in prevParentRels) {
            if (prevRel.parentLogId != desiredParentId) {
              await (_database.delete(_database.logRelations)..where((r) => r.id.equals(prevRel.id))).go();
              await _database.recalculateParentGroup(prevRel.parentLogId);
            }
          }
          if (desiredParentId == null && prevParentRels.isNotEmpty) {
            await (_database.update(_database.logs)..where((l) => l.id.equals(existingId))).write(
              const LogsCompanion(parentLogId: Value(null)),
            );
          }
        }

        // Insert logRelations for all parent-child pairs
        for (final entry in parentToChildren.entries) {
          final parentDbId = entry.key;
          for (final childDbId in entry.value) {
            // If child was previously linked to another parent, remove the old relation and recalculate old parent
            final oldRels = await (_database.select(_database.logRelations)
                  ..where((r) => r.childLogId.equals(childDbId) & r.parentLogId.isNotValue(parentDbId)))
                .get();
            for (final oldRel in oldRels) {
              await (_database.delete(_database.logRelations)
                    ..where((r) => r.id.equals(oldRel.id)))
                  .go();
              await _database.recalculateParentGroup(oldRel.parentLogId);
            }

            final existingRel = await (_database.select(_database.logRelations)
                  ..where((r) => r.parentLogId.equals(parentDbId) & r.childLogId.equals(childDbId)))
                .get();
            if (existingRel.isEmpty) {
              await _database.into(_database.logRelations).insert(
                LogRelationsCompanion.insert(
                  parentLogId: parentDbId,
                  childLogId: childDbId,
                ),
              );
            }
            await (_database.update(_database.logs)..where((l) => l.id.equals(childDbId))).write(
              LogsCompanion(parentLogId: Value(parentDbId)),
            );
          }
          await _database.recalculateParentGroup(parentDbId);
        }

        for (final tid in touchedTemplateIds) {
          await _database.recalculateHistoricalFormulasForTemplate(tid);
        }
      });

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e, st) {
      AppLogger.error('LogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }
}
