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
  bool _isBackfilling = false;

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
      var items = await (database.select(database.repetitiveLogs)
            ..orderBy([(t) => OrderingTerm.asc(t.nextDueDate)]))
          .get();

      bool didBackfill = false;
      if (!_isBackfilling) {
        _isBackfilling = true;
        try {
          for (final rep in items) {
            if (!rep.isActive) continue;

            // Deduplicate any duplicate scheduled logs for the same (repetitiveLogId, scheduledDate)
            final existingSched = await database.getScheduledLogsForRepetitive(rep.id);
            if (existingSched.isNotEmpty) {
              final seenKeys = <String>{};
              final duplicateIds = <String>[];
              for (final s in existingSched) {
                final key = '${s.scheduledDate.toIso8601String()}_${s.installmentIndex ?? ''}';
                if (!seenKeys.add(key)) {
                  duplicateIds.add(s.id);
                }
              }
              if (duplicateIds.isNotEmpty) {
                await (database.delete(database.scheduledLogs)
                      ..where((s) => s.id.isIn(duplicateIds)))
                    .go();
                didBackfill = true;
              }
              continue;
            }

            final remainingCount = rep.totalCount != null
                ? (rep.totalCount! - rep.completedCount).clamp(0, rep.totalCount!)
                : null;
            final freq = RepetitionFrequency.fromString(rep.frequency);
            final scheduledTime = _parseTimeOfDay(rep.scheduledTime);
            final daysOfWeek = RepetitionCalculator.parseDaysOfWeek(rep.string2);

            final dueDates = (remainingCount == 0)
                ? <DateTime>[]
                : RepetitionCalculator.generateAllDueDates(
                    firstDueDate: rep.nextDueDate,
                    frequency: freq,
                    dayOfWeek: rep.dayOfWeek,
                    dayOfMonth: rep.dayOfMonth,
                    monthOfYear: rep.monthOfYear,
                    daysOfWeek: daysOfWeek,
                    scheduledTime: scheduledTime,
                    totalCount: remainingCount,
                    endDate: rep.endDate,
                  );

            if (dueDates.isEmpty) {
              await (database.update(database.repetitiveLogs)
                    ..where((t) => t.id.equals(rep.id)))
                  .write(RepetitiveLogsCompanion(
                isActive: const Value(false),
                updatedAt: Value(DateTime.now()),
              ));
              didBackfill = true;
              continue;
            }

            final otherTags = [
              rep.tag1, rep.tag2, rep.tag3, rep.tag4, rep.tag5,
              rep.tag6, rep.tag7, rep.tag8, rep.tag9, rep.tag10,
            ]
                .where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'repetitive')
                .cast<String>()
                .toList();
            final repTags = ['Repetitive', ...otherTags.take(9)];
            final note = rep.string1 != null && rep.string1!.trim().isNotEmpty
                ? rep.string1!.trim()
                : null;

            await database.transaction(() async {
              final recheck = await database.getScheduledLogsForRepetitive(rep.id);
              if (recheck.isNotEmpty) return;

              for (int i = 0; i < dueDates.length; i++) {
                final installmentNum = rep.completedCount + i + 1;
                final logMetadata = jsonEncode({
                  'repetitiveLogId': rep.id,
                  'installment': installmentNum,
                  'totalCount': rep.totalCount,
                  'frequency': rep.frequency,
                });
                await database.into(database.scheduledLogs).insert(
                      ScheduledLogsCompanion.insert(
                        templateId: rep.templateId,
                        repetitiveLogId: Value(rep.id),
                        installmentIndex: Value(installmentNum),
                        scheduledDate: dueDates[i],
                        name: Value(rep.name),
                        numeric1: Value(rep.numeric1),
                        numeric2: Value(rep.numeric2),
                        numeric3: Value(rep.numeric3),
                        numeric4: Value(rep.numeric4),
                        numeric5: Value(rep.numeric5),
                        numeric6: Value(rep.numeric6),
                        numeric7: Value(rep.numeric7),
                        numeric8: Value(rep.numeric8),
                        numeric9: Value(rep.numeric9),
                        numeric10: Value(rep.numeric10),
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
            didBackfill = true;
          }
        } finally {
          _isBackfilling = false;
        }
      }

      if (didBackfill) {
        items = await (database.select(database.repetitiveLogs)
              ..orderBy([(t) => OrderingTerm.asc(t.nextDueDate)]))
            .get();
      }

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

      final allDueDates = RepetitionCalculator.generateAllDueDates(
        firstDueDate: firstDueDate,
        frequency: freq,
        dayOfWeek: event.dayOfWeek,
        dayOfMonth: event.dayOfMonth,
        monthOfYear: event.monthOfYear,
        daysOfWeek: RepetitionCalculator.parseDaysOfWeek(event.string2),
        scheduledTime: scheduledTime,
        totalCount: event.totalCount,
        endDate: event.endDate,
      );

      final scheduledDates = logNow && allDueDates.isNotEmpty
          ? allDueDates.skip(1).toList()
          : allDueDates;
      final nextDue = scheduledDates.isNotEmpty ? scheduledDates.first : firstDueDate;
      final initialCompletedCount = logNow ? 1 : 0;
      final isNowFinished = scheduledDates.isEmpty;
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
              ),
            );

        // 2. If 1st installment is due right now, insert directly as a standalone Log
        if (logNow && allDueDates.isNotEmpty) {
          await database.into(database.logs).insert(
                LogsCompanion.insert(
                  templateId: event.templateId,
                  logTime: now,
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
        }

        // 3. Materialize all subsequent child ScheduledLogs linked to this RepetitiveLog
        for (int i = 0; i < scheduledDates.length; i++) {
          final dueDate = scheduledDates[i];
          final installmentNum = initialCompletedCount + i + 1;
          final note = event.string1 != null && event.string1!.trim().isNotEmpty
              ? event.string1!.trim()
              : null;
          final logMetadata = jsonEncode({
            'repetitiveLogId': repId,
            'installment': installmentNum,
            'totalCount': event.totalCount,
            'frequency': event.frequency,
          });

          await database.into(database.scheduledLogs).insert(
                ScheduledLogsCompanion.insert(
                  templateId: event.templateId,
                  repetitiveLogId: Value(repId),
                  installmentIndex: Value(installmentNum),
                  scheduledDate: dueDate,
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

      final normalizedEnd = event.endDate != null
          ? DateTime(event.endDate!.year, event.endDate!.month, event.endDate!.day, 23, 59, 59, 999)
          : null;

      bool isNowFinished = false;
      if (event.totalCount != null && existing.completedCount >= event.totalCount!) {
        isNowFinished = true;
      }
      if (normalizedEnd != null && nextDue.isAfter(normalizedEnd)) {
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

      final scheduledTime = _parseTimeOfDay(event.scheduledTime);
      final remainingCount = event.totalCount != null
          ? (event.totalCount! - existing.completedCount).clamp(0, event.totalCount!)
          : null;

      final remainingDueDates = (remainingCount == 0)
          ? <DateTime>[]
          : RepetitionCalculator.generateAllDueDates(
              firstDueDate: nextDue,
              frequency: freq,
              dayOfWeek: event.dayOfWeek,
              dayOfMonth: event.dayOfMonth,
              monthOfYear: event.monthOfYear,
              daysOfWeek: daysOfWeek,
              scheduledTime: scheduledTime,
              totalCount: remainingCount,
              endDate: event.endDate,
            );

      final effectiveNextDue = remainingDueDates.isNotEmpty ? remainingDueDates.first : nextDue;
      final bool finalFinished = isNowFinished || remainingDueDates.isEmpty;

      await database.transaction(() async {
        // Delete all existing child ScheduledLogs for this repetitive rule and regenerate
        await (database.delete(database.scheduledLogs)
              ..where((s) => s.repetitiveLogId.equals(event.id)))
            .go();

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
            nextDueDate: Value(effectiveNextDue),
            isActive: Value(!finalFinished),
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

        final note = event.string1 != null && event.string1!.trim().isNotEmpty
            ? event.string1!.trim()
            : null;
        for (int i = 0; i < remainingDueDates.length; i++) {
          final dueDate = remainingDueDates[i];
          final installmentNum = existing.completedCount + i + 1;
          final logMetadata = jsonEncode({
            'repetitiveLogId': event.id,
            'installment': installmentNum,
            'totalCount': event.totalCount,
            'frequency': event.frequency,
          });

          await database.into(database.scheduledLogs).insert(
                ScheduledLogsCompanion.insert(
                  templateId: existing.templateId,
                  repetitiveLogId: Value(event.id),
                  installmentIndex: Value(installmentNum),
                  scheduledDate: dueDate,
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

  Future<void> _onCancelRepetitiveLog(
    CancelRepetitiveLogRequested event,
    Emitter<RepetitiveLogsState> emit,
  ) async {
    try {
      await database.transaction(() async {
        await (database.delete(database.scheduledLogs)
              ..where((s) => s.repetitiveLogId.equals(event.repetitiveLogId)))
            .go();
        await (database.update(database.repetitiveLogs)
              ..where((t) => t.id.equals(event.repetitiveLogId)))
            .write(
          RepetitiveLogsCompanion(
            isActive: const Value(false),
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
}

