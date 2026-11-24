import 'package:equatable/equatable.dart';

/// Base event for repetitive logs management.
abstract class RepetitiveLogsEvent extends Equatable {
  const RepetitiveLogsEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to load all repetitive logs from the database.
class LoadRepetitiveLogsRequested extends RepetitiveLogsEvent {
  const LoadRepetitiveLogsRequested();
}

/// Dispatched when creating a new repetitive schedule alongside its first installment.
class CreateRepetitiveLogRequested extends RepetitiveLogsEvent {
  final String templateId;
  final String? name;
  final String frequency; // 'daily', 'weekly', 'monthly', 'yearly'
  final int? dayOfWeek;
  final int? dayOfMonth;
  final int? monthOfYear;
  final String? scheduledTime;
  final DateTime startDate;
  final DateTime? endDate;
  final int? totalCount;
  final double? numeric1;
  final double? numeric2;
  final double? numeric3;
  final double? numeric4;
  final double? numeric5;
  final double? numeric6;
  final double? numeric7;
  final double? numeric8;
  final double? numeric9;
  final double? numeric10;
  final String? string1;
  final String? string2;
  final String? tag1;
  final String? tag2;
  final String? tag3;
  final String? tag4;
  final String? tag5;
  final String? tag6;
  final String? tag7;
  final String? tag8;
  final String? tag9;
  final String? tag10;

  const CreateRepetitiveLogRequested({
    required this.templateId,
    this.name,
    required this.frequency,
    this.dayOfWeek,
    this.dayOfMonth,
    this.monthOfYear,
    this.scheduledTime,
    required this.startDate,
    this.endDate,
    this.totalCount,
    this.numeric1,
    this.numeric2,
    this.numeric3,
    this.numeric4,
    this.numeric5,
    this.numeric6,
    this.numeric7,
    this.numeric8,
    this.numeric9,
    this.numeric10,
    this.string1,
    this.string2,
    this.tag1,
    this.tag2,
    this.tag3,
    this.tag4,
    this.tag5,
    this.tag6,
    this.tag7,
    this.tag8,
    this.tag9,
    this.tag10,
  });

  @override
  List<Object?> get props => [
        templateId,
        name,
        frequency,
        dayOfWeek,
        dayOfMonth,
        monthOfYear,
        scheduledTime,
        startDate,
        endDate,
        totalCount,
        numeric1,
        numeric2,
        numeric3,
        numeric4,
        numeric5,
        numeric6,
        numeric7,
        numeric8,
        numeric9,
        numeric10,
        string1,
        string2,
        tag1,
        tag2,
        tag3,
        tag4,
        tag5,
        tag6,
        tag7,
        tag8,
        tag9,
        tag10,
      ];
}

/// Dispatched when updating an existing repetitive schedule.
class UpdateRepetitiveLogRequested extends RepetitiveLogsEvent {
  final String id;
  final String templateId;
  final String? name;
  final String frequency;
  final int? dayOfWeek;
  final int? dayOfMonth;
  final int? monthOfYear;
  final String? scheduledTime;
  final DateTime startDate;
  final DateTime? nextDueDate;
  final DateTime? endDate;
  final int? totalCount;
  final double? numeric1;
  final double? numeric2;
  final double? numeric3;
  final double? numeric4;
  final double? numeric5;
  final double? numeric6;
  final double? numeric7;
  final double? numeric8;
  final double? numeric9;
  final double? numeric10;
  final String? string1;
  final String? string2;
  final String? tag1;
  final String? tag2;
  final String? tag3;
  final String? tag4;
  final String? tag5;
  final String? tag6;
  final String? tag7;
  final String? tag8;
  final String? tag9;
  final String? tag10;

  const UpdateRepetitiveLogRequested({
    required this.id,
    required this.templateId,
    this.name,
    required this.frequency,
    this.dayOfWeek,
    this.dayOfMonth,
    this.monthOfYear,
    this.scheduledTime,
    required this.startDate,
    this.nextDueDate,
    this.endDate,
    this.totalCount,
    this.numeric1,
    this.numeric2,
    this.numeric3,
    this.numeric4,
    this.numeric5,
    this.numeric6,
    this.numeric7,
    this.numeric8,
    this.numeric9,
    this.numeric10,
    this.string1,
    this.string2,
    this.tag1,
    this.tag2,
    this.tag3,
    this.tag4,
    this.tag5,
    this.tag6,
    this.tag7,
    this.tag8,
    this.tag9,
    this.tag10,
  });

  @override
  List<Object?> get props => [
        id,
        templateId,
        name,
        frequency,
        dayOfWeek,
        dayOfMonth,
        monthOfYear,
        scheduledTime,
        startDate,
        nextDueDate,
        endDate,
        totalCount,
        numeric1,
        numeric2,
        numeric3,
        numeric4,
        numeric5,
        numeric6,
        numeric7,
        numeric8,
        numeric9,
        numeric10,
        string1,
        string2,
        tag1,
        tag2,
        tag3,
        tag4,
        tag5,
        tag6,
        tag7,
        tag8,
        tag9,
        tag10,
      ];
}

/// Dispatched when the user clicks the reload/action button to manually log an upcoming/due installment.
class LogInstallmentRequested extends RepetitiveLogsEvent {
  final String repetitiveLogId;
  final DateTime? logTime;

  const LogInstallmentRequested({
    required this.repetitiveLogId,
    this.logTime,
  });

  @override
  List<Object?> get props => [repetitiveLogId, logTime];
}

/// Dispatched to cancel or pause an active repetitive schedule.
class CancelRepetitiveLogRequested extends RepetitiveLogsEvent {
  final String repetitiveLogId;

  const CancelRepetitiveLogRequested({required this.repetitiveLogId});

  @override
  List<Object?> get props => [repetitiveLogId];
}
