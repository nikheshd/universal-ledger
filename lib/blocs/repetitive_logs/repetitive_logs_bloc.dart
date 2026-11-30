import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../database/database.dart';
import '../../services/logging/app_logger.dart';
import '../../utils/repetition_calculator.dart';
import 'repetitive_logs_event.dart';
import 'repetitive_logs_state.dart';

class RepetitiveLogsBloc extends Bloc<RepetitiveLogsEvent, RepetitiveLogsState> {
  final AppDatabase database;
  final Uuid uuid;

  RepetitiveLogsBloc({
    required this.database,
    Uuid? uuid,
  })  : uuid = uuid ?? const Uuid(),
        super(const RepetitiveLogsState()) {
    on<LoadRepetitiveLogsRequested>(_onLoadRepetitiveLogs);
    on<CreateRepetitiveLogRequested>(_onCreateRepetitiveLog);
    on<UpdateRepetitiveLogRequested>(_onUpdateRepetitiveLog);
    on<LogInstallmentRequested>(_onLogInstallment);
    on<CancelRepetitiveLogRequested>(_onCancelRepetitiveLog);
  }

  Future<void> _onLoadRepetitiveLogs(
    LoadRepetitiveLogsRequested event,
    Emitter<RepetitiveLogsState> emit,
  ) async {
    emit(state.copyWith(status: RepetitiveLogsStatus.loading));
    try {
      final items = await (database.select(database.repetitiveLogs)
            ..orderBy([(t) => OrderingTerm.asc(t.nextDueDate)]))
          .get();
      emit(state.copyWith(
        status: RepetitiveLogsStatus.success,
        repetitiveLogs: items,
      ));
    } catch (e, st) {
      AppLogger.error('RepetitiveLogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: RepetitiveLogsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _ensureRepetitiveTag(String templateId) async {
    final existing = await (database.select(database.tags)
          ..where((t) => t.templateId.equals(templateId) & t.name.equals('Repetitive')))
        .getSingleOrNull();

    if (existing == null) {
      await database.into(database.tags).insert(
            TagsCompanion.insert(
              templateId: templateId,
              name: 'Repetitive',
              icon: const Value('🔁'),
            ),
          );
    }
  }

  TimeOfDay? _parseTimeOfDay(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return null;
    final parts = timeStr.split(':');
    if (parts.length == 2) {
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) {
        return TimeOfDay(hour: h, minute: m);
      }
    }
    return null;
  }

  Future<void> _onCreateRepetitiveLog(
    CreateRepetitiveLogRequested event,
    Emitter<RepetitiveLogsState> emit,
  ) async {
    try {
      final freq = RepetitionFrequency.fromString(event.frequency);
      final now = DateTime.now();
      final scheduledTime = _parseTimeOfDay(event.scheduledTime);

      final firstDueDate = RepetitionCalculator.computeFirstDueDate(
        now: now,
        frequency: freq,
        dayOfWeek: event.dayOfWeek,
        dayOfMonth: event.dayOfMonth,
        monthOfYear: event.monthOfYear,
        daysOfWeek: RepetitionCalculator.parseDaysOfWeek(event.string2),
        scheduledTime: scheduledTime,
      );

      final logNow = RepetitionCalculator.shouldLogFirstInstallmentNow(
        firstDueDate: firstDueDate,
        frequency: freq,
        now: now,
      );

      final nextDue = firstDueDate;
      final initialCompletedCount = 0;
      final repId = uuid.v4();

      await database.transaction(() async {
        await _ensureRepetitiveTag(event.templateId);

        // Ensure 'Repetitive' tag is included first before any other tags
        final otherTags = [
          event.tag1,
          event.tag2,
          event.tag3,
          event.tag4,
          event.tag5,
          event.tag6,
          event.tag7,
          event.tag8,
          event.tag9,
          event.tag10,
        ]
            .where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'repetitive')
            .cast<String>()
            .toList();
        final repTags = ['Repetitive', ...otherTags.take(9)];

        // 1. Insert Repetitive Schedule
        await database.into(database.repetitiveLogs).insert(
              RepetitiveLogsCompanion.insert(
                id: Value(repId),
                templateId: event.templateId,
                name: Value(event.name),
                frequency: event.frequency,
                dayOfWeek: Value(event.dayOfWeek),
                dayOfMonth: Value(event.dayOfMonth),
                monthOfYear: Value(event.monthOfYear),
                scheduledTime: Value(event.scheduledTime),
                startDate: firstDueDate,
                endDate: Value(event.endDate),
                totalCount: Value(event.totalCount),
                completedCount: Value(initialCompletedCount),
                nextDueDate: nextDue,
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
                tag1: Value(repTags[0]),
                tag2: Value(repTags.length > 1 ? repTags[1] : null),
                tag3: Value(repTags.length > 2 ? repTags[2] : null),
                tag4: Value(repTags.length > 3 ? repTags[3] : null),
                tag5: Value(repTags.length > 4 ? repTags[4] : null),
                tag6: Value(repTags.length > 5 ? repTags[5] : null),
                tag7: Value(repTags.length > 6 ? repTags[6] : null),
                tag8: Value(repTags.length > 7 ? repTags[7] : null),
                tag9: Value(repTags.length > 8 ? repTags[8] : null),
                tag10: Value(repTags.length > 9 ? repTags[9] : null),
              ),
            );

        // 2. Insert 1st Installment in ScheduledLogs ONLY if it is due right now
        if (logNow) {
          final note = 'Installment #1${event.totalCount != null ? ' of ${event.totalCount}' : ''}${event.string1 != null && event.string1!.trim().isNotEmpty ? ' - ${event.string1!.trim()}' : ''}';
          final logMetadata = jsonEncode({
            'repetitiveLogId': repId,
            'installment': 1,
            'totalCount': event.totalCount,
            'frequency': event.frequency,
          });

          await database.into(database.scheduledLogs).insert(
                ScheduledLogsCompanion.insert(
                  templateId: event.templateId,
                  repetitiveLogId: Value(repId),
                  installmentIndex: const Value(1),
                  scheduledDate: firstDueDate,
                  name: Value(event.name),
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
                  string1: Value(note),
                  tag1: Value(repTags[0]),
                  tag2: Value(repTags.length > 1 ? repTags[1] : null),
                  tag3: Value(repTags.length > 2 ? repTags[2] : null),
                  tag4: Value(repTags.length > 3 ? repTags[3] : null),
                  tag5: Value(repTags.length > 4 ? repTags[4] : null),
                  tag6: Value(repTags.length > 5 ? repTags[5] : null),
                  tag7: Value(repTags.length > 6 ? repTags[6] : null),
                  tag8: Value(repTags.length > 7 ? repTags[7] : null),
                  tag9: Value(repTags.length > 8 ? repTags[8] : null),
                  tag10: Value(repTags.length > 9 ? repTags[9] : null),
                  metadataJson: Value(logMetadata),
                ),
              );
        }
      });

      final items = await (database.select(database.repetitiveLogs)
            ..orderBy([(t) => OrderingTerm.asc(t.nextDueDate)]))
          .get();

      emit(state.copyWith(
        status: RepetitiveLogsStatus.success,
        repetitiveLogs: items,
      ));
    } catch (e, st) {
      AppLogger.error('RepetitiveLogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: RepetitiveLogsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onLogInstallment(
    LogInstallmentRequested event,
    Emitter<RepetitiveLogsState> emit,
  ) async {
    try {
      final item = await (database.select(database.repetitiveLogs)
            ..where((t) => t.id.equals(event.repetitiveLogId)))
          .getSingleOrNull();

      if (item == null) return;

      final effectiveLogTime = event.logTime ?? item.nextDueDate;
      final newCompletedCount = item.completedCount + 1;
      final freq = RepetitionFrequency.fromString(item.frequency);

      final nextDue = RepetitionCalculator.calculateNextDueDate(
        currentDate: item.nextDueDate,
        frequency: freq,
        dayOfWeek: item.dayOfWeek,
        dayOfMonth: item.dayOfMonth,
        monthOfYear: item.monthOfYear,
        daysOfWeek: RepetitionCalculator.parseDaysOfWeek(item.string2),
      );

      bool isNowFinished = false;
      if (item.totalCount != null && newCompletedCount >= item.totalCount!) {
        isNowFinished = true;
      }
      if (item.endDate != null && nextDue.isAfter(item.endDate!)) {
        isNowFinished = true;
      }

      await database.transaction(() async {
        await _ensureRepetitiveTag(item.templateId);

        // 1. Insert into scheduledLogs
        final note = 'Installment #$newCompletedCount${item.totalCount != null ? ' of ${item.totalCount}' : ''}${item.string1 != null && item.string1!.trim().isNotEmpty ? ' - ${item.string1!.trim()}' : ''}';
        final logMetadata = jsonEncode({
          'repetitiveLogId': item.id,
          'installment': newCompletedCount,
          'totalCount': item.totalCount,
          'frequency': item.frequency,
        });

        final otherTags = [
          item.tag1,
          item.tag2,
          item.tag3,
          item.tag4,
          item.tag5,
          item.tag6,
          item.tag7,
          item.tag8,
          item.tag9,
          item.tag10,
        ]
            .where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'repetitive')
            .cast<String>()
            .toList();
        final repTags = ['Repetitive', ...otherTags.take(9)];

        await database.into(database.scheduledLogs).insert(
              ScheduledLogsCompanion.insert(
                templateId: item.templateId,
                repetitiveLogId: Value(item.id),
                installmentIndex: Value(newCompletedCount),
                scheduledDate: effectiveLogTime,
                name: Value(item.name),
                numeric1: Value(item.numeric1),
                numeric2: Value(item.numeric2),
                numeric3: Value(item.numeric3),
                numeric4: Value(item.numeric4),
                numeric5: Value(item.numeric5),
                numeric6: Value(item.numeric6),
                numeric7: Value(item.numeric7),
                numeric8: Value(item.numeric8),
                numeric9: Value(item.numeric9),
                numeric10: Value(item.numeric10),
                string1: Value(note),
                tag1: Value(repTags[0]),
                tag2: Value(repTags.length > 1 ? repTags[1] : null),
                tag3: Value(repTags.length > 2 ? repTags[2] : null),
                tag4: Value(repTags.length > 3 ? repTags[3] : null),
                tag5: Value(repTags.length > 4 ? repTags[4] : null),
                tag6: Value(repTags.length > 5 ? repTags[5] : null),
                tag7: Value(repTags.length > 6 ? repTags[6] : null),
                tag8: Value(repTags.length > 7 ? repTags[7] : null),
                tag9: Value(repTags.length > 8 ? repTags[8] : null),
                tag10: Value(repTags.length > 9 ? repTags[9] : null),
                metadataJson: Value(logMetadata),
              ),
            );

        // 2. Update RepetitiveLog schedule
        await (database.update(database.repetitiveLogs)
              ..where((t) => t.id.equals(item.id)))
            .write(
          RepetitiveLogsCompanion(
            completedCount: Value(newCompletedCount),
            nextDueDate: Value(nextDue),
            isActive: Value(!isNowFinished),
            updatedAt: Value(DateTime.now()),
          ),
        );
      });

      final items = await (database.select(database.repetitiveLogs)
            ..orderBy([(t) => OrderingTerm.asc(t.nextDueDate)]))
          .get();

      emit(state.copyWith(
        status: RepetitiveLogsStatus.success,
        repetitiveLogs: items,
      ));
    } catch (e, st) {
      AppLogger.error('RepetitiveLogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: RepetitiveLogsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onUpdateRepetitiveLog(
    UpdateRepetitiveLogRequested event,
    Emitter<RepetitiveLogsState> emit,
  ) async {
    try {
      final existing = await (database.select(database.repetitiveLogs)
            ..where((t) => t.id.equals(event.id)))
          .getSingleOrNull();

      if (existing == null) return;

      final freq = RepetitionFrequency.fromString(event.frequency);
      final daysOfWeek = RepetitionCalculator.parseDaysOfWeek(event.string2);
      DateTime nextDue = event.nextDueDate ??
          RepetitionCalculator.calculateNextDueDate(
            currentDate: event.startDate,
            frequency: freq,
            dayOfWeek: event.dayOfWeek,
            dayOfMonth: event.dayOfMonth,
            monthOfYear: event.monthOfYear,
            daysOfWeek: daysOfWeek,
          );

      if (event.nextDueDate == null) {
        for (int i = 1; i < existing.completedCount; i++) {
          nextDue = RepetitionCalculator.calculateNextDueDate(
            currentDate: nextDue,
            frequency: freq,
            dayOfWeek: event.dayOfWeek,
            dayOfMonth: event.dayOfMonth,
            monthOfYear: event.monthOfYear,
            daysOfWeek: daysOfWeek,
          );
        }
      }

      bool isNowFinished = false;
      if (event.totalCount != null && existing.completedCount >= event.totalCount!) {
        isNowFinished = true;
      }
      if (event.endDate != null && nextDue.isAfter(event.endDate!)) {
        isNowFinished = true;
      }

      final otherTags = [
        event.tag1,
        event.tag2,
        event.tag3,
        event.tag4,
        event.tag5,
        event.tag6,
        event.tag7,
        event.tag8,
        event.tag9,
        event.tag10,
      ]
          .where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'repetitive')
          .cast<String>()
          .toList();
      final repTags = ['Repetitive', ...otherTags.take(9)];

      await (database.update(database.repetitiveLogs)
            ..where((t) => t.id.equals(event.id)))
          .write(
        RepetitiveLogsCompanion(
          name: Value(event.name),
          frequency: Value(event.frequency),
          dayOfWeek: Value(event.dayOfWeek),
          dayOfMonth: Value(event.dayOfMonth),
          monthOfYear: Value(event.monthOfYear),
          scheduledTime: Value(event.scheduledTime),
          startDate: Value(event.startDate),
          endDate: Value(event.endDate),
          totalCount: Value(event.totalCount),
          nextDueDate: Value(nextDue),
          isActive: Value(!isNowFinished),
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
          tag1: Value(repTags[0]),
          tag2: Value(repTags.length > 1 ? repTags[1] : null),
          tag3: Value(repTags.length > 2 ? repTags[2] : null),
          tag4: Value(repTags.length > 3 ? repTags[3] : null),
          tag5: Value(repTags.length > 4 ? repTags[4] : null),
          tag6: Value(repTags.length > 5 ? repTags[5] : null),
          tag7: Value(repTags.length > 6 ? repTags[6] : null),
          tag8: Value(repTags.length > 7 ? repTags[7] : null),
          tag9: Value(repTags.length > 8 ? repTags[8] : null),
          tag10: Value(repTags.length > 9 ? repTags[9] : null),
          updatedAt: Value(DateTime.now()),
        ),
      );

      final items = await (database.select(database.repetitiveLogs)
            ..orderBy([(t) => OrderingTerm.asc(t.nextDueDate)]))
          .get();

      emit(state.copyWith(
        status: RepetitiveLogsStatus.success,
        repetitiveLogs: items,
      ));
    } catch (e, st) {
      AppLogger.error('RepetitiveLogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: RepetitiveLogsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onCancelRepetitiveLog(
    CancelRepetitiveLogRequested event,
    Emitter<RepetitiveLogsState> emit,
  ) async {
    try {
      await (database.update(database.repetitiveLogs)
            ..where((t) => t.id.equals(event.repetitiveLogId)))
          .write(
        RepetitiveLogsCompanion(
          isActive: const Value(false),
          updatedAt: Value(DateTime.now()),
        ),
      );
      final items = await (database.select(database.repetitiveLogs)
            ..orderBy([(t) => OrderingTerm.asc(t.nextDueDate)]))
          .get();

      emit(state.copyWith(
        status: RepetitiveLogsStatus.success,
        repetitiveLogs: items,
      ));
    } catch (e, st) {
      AppLogger.error('RepetitiveLogsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: RepetitiveLogsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }
}

