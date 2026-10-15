import 'package:equatable/equatable.dart';

abstract class LogsEvent extends Equatable {
  const LogsEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to fetch logs. Can optionally filter by a specific templateId.
class LoadLogsRequested extends LogsEvent {
  final String? templateId;

  const LoadLogsRequested({this.templateId});

  @override
  List<Object?> get props => [templateId];
}

/// Dispatched when the user finishes the generic Create Log Flow.
class SaveLogRequested extends LogsEvent {
  final String templateId;
  final DateTime logTime;
  final String? name;
  final String? parentLogId;
  
  // Generic numeric fields mapped by the template's UI config
  final double? numeric1;
  final double? numeric2;
  final double? numeric3;
  final double? numeric4;
  
  // Generic string fields
  final String? string1;
  final String? string2;
  final String? string3;
  
  // Generic tag fields
  final String? tag1;
  final String? tag2;
  final String? tag3;

  final String? metadataJson;

  const SaveLogRequested({
    required this.templateId,
    required this.logTime,
    this.name,
    this.parentLogId,
    this.numeric1,
    this.numeric2,
    this.numeric3,
    this.numeric4,
    this.string1,
    this.string2,
    this.string3,
    this.tag1,
    this.tag2,
    this.tag3,
    this.metadataJson,
  });

  @override
  List<Object?> get props => [
        templateId,
        logTime,
        name,
        parentLogId,
        numeric1,
        numeric2,
        numeric3,
        numeric4,
        string1,
        string2,
        string3,
        tag1,
        tag2,
        tag3,
        metadataJson,
      ];
}

/// Dispatched when the user edits and saves an existing Log.
class UpdateLogRequested extends LogsEvent {
  final String id;
  final String templateId;
  final DateTime logTime;
  final String? name;
  final String? parentLogId;

  // Generic numeric fields mapped by the template's UI config
  final double? numeric1;
  final double? numeric2;
  final double? numeric3;
  final double? numeric4;

  // Generic string fields
  final String? string1;
  final String? string2;
  final String? string3;

  // Generic tag fields
  final String? tag1;
  final String? tag2;
  final String? tag3;

  final String? metadataJson;

  const UpdateLogRequested({
    required this.id,
    required this.templateId,
    required this.logTime,
    this.name,
    this.parentLogId,
    this.numeric1,
    this.numeric2,
    this.numeric3,
    this.numeric4,
    this.string1,
    this.string2,
    this.string3,
    this.tag1,
    this.tag2,
    this.tag3,
    this.metadataJson,
  });

  @override
  List<Object?> get props => [
        id,
        templateId,
        logTime,
        name,
        parentLogId,
        numeric1,
        numeric2,
        numeric3,
        numeric4,
        string1,
        string2,
        string3,
        tag1,
        tag2,
        tag3,
        metadataJson,
      ];
}

/// Dispatched when the user deletes an existing Log.
class DeleteLogRequested extends LogsEvent {
  final String logId;

  const DeleteLogRequested({
    required this.logId,
  });

  @override
  List<Object?> get props => [logId];
}
