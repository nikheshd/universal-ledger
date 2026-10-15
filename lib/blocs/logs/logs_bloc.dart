import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:drift/drift.dart';

import 'logs_event.dart';
import 'logs_state.dart';

/// The BLoC responsible for the central ledger: viewing and inserting Logs.
class LogsBloc extends Bloc<LogsEvent, LogsState> {
  final AppDatabase _database;

  LogsBloc({required this._database})
      : super(const LogsState()) {
    on<LoadLogsRequested>(_onLoadLogsRequested);
    on<SaveLogRequested>(_onSaveLogRequested);
    on<UpdateLogRequested>(_onUpdateLogRequested);
    on<DeleteLogRequested>(_onDeleteLogRequested);
  }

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

  Future<void> _onSaveLogRequested(
    SaveLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));

    try {
      await _database.into(_database.logs).insert(
        LogsCompanion.insert(
          templateId: event.templateId,
          logTime: event.logTime,
          name: Value(event.name),
          parentLogId: Value(event.parentLogId),
          numeric1: Value(event.numeric1),
          numeric2: Value(event.numeric2),
          numeric3: Value(event.numeric3),
          numeric4: Value(event.numeric4),
          string1: Value(event.string1),
          string2: Value(event.string2),
          string3: Value(event.string3),
          tag1: Value(event.tag1),
          tag2: Value(event.tag2),
          tag3: Value(event.tag3),
          metadataJson: Value(event.metadataJson),
        ),
      );

      // We should technically reload the logs after an insert, 
      // depending on if a filter was previously active we might want to preserve it.
      // For now, we will just emit success. The UI can trigger a reload.
      emit(state.copyWith(status: LogsStatus.success));
      
      // Let's go ahead and trigger a fresh reload without filters to stay updated.
      add(const LoadLogsRequested());

    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onUpdateLogRequested(
    UpdateLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));

    try {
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
          string1: Value(event.string1),
          string2: Value(event.string2),
          string3: Value(event.string3),
          tag1: Value(event.tag1),
          tag2: Value(event.tag2),
          tag3: Value(event.tag3),
          metadataJson: Value(event.metadataJson),
        ),
      );

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onDeleteLogRequested(
    DeleteLogRequested event,
    Emitter<LogsState> emit,
  ) async {
    emit(state.copyWith(status: LogsStatus.loading));

    try {
      await (_database.delete(_database.logs)..where((l) => l.id.equals(event.logId))).go();

      emit(state.copyWith(status: LogsStatus.success));
      add(const LoadLogsRequested());
    } catch (e) {
      emit(state.copyWith(status: LogsStatus.failure, error: e.toString()));
    }
  }
}
