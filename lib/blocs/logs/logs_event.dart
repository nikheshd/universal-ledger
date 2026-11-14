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
  final double? numeric5;
  /// Dedicated count for grouped logs or 6th numeric
  final double? numeric6;
  
  // Generic string fields
  final String? string1;
  final String? string2;
  final String? string3;
  
  // Generic tag fields
  final String? tag1;
  final String? tag2;
  final String? tag3;
  final String? tag4;
  final String? tag5;

  final String? metadataJson;

  /// Optional list of child log IDs to attach to this parent immediately upon creation.
  final List<String>? initialChildLogIds;

  const SaveLogRequested({
    required this.templateId,
    required this.logTime,
    this.name,
    this.parentLogId,
    this.numeric1,
    this.numeric2,
    this.numeric3,
    this.numeric4,
    this.numeric5,
    this.numeric6,
    this.string1,
    this.string2,
    this.string3,
    this.tag1,
    this.tag2,
    this.tag3,
    this.tag4,
    this.tag5,
    this.metadataJson,
    this.initialChildLogIds,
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
        numeric5,
        numeric6,
        string1,
        string2,
        string3,
        tag1,
        tag2,
        tag3,
        tag4,
        tag5,
        metadataJson,
        initialChildLogIds,
      ];
}

/// Dispatched when the user edits and saves an existing Log.
class UpdateLogRequested extends LogsEvent {
  /// The unique identifier of the log being updated.
  final String id;

  /// The parent template identifier defining the structure for this log.
  final String templateId;

  /// When the logged event occurred.
  final DateTime logTime;

  /// Optional specific title or name for the entry (e.g. "Squats", "Dinner").
  final String? name;

  /// Optional parent session log ID for grouped categories.
  final String? parentLogId;

  /// Generic numeric values 1..6 mapped by the category's UI configuration.
  final double? numeric1;
  final double? numeric2;
  final double? numeric3;
  final double? numeric4;
  final double? numeric5;
  final double? numeric6;

  /// Generic string values 1..3 (e.g. custom notes, comments, mood).
  final String? string1;
  final String? string2;
  final String? string3;

  /// Selectable category tags.
  final String? tag1;
  final String? tag2;
  final String? tag3;
  final String? tag4;
  final String? tag5;

  /// Optional JSON metadata for future extensibility.
  final String? metadataJson;

  /// Creates an [UpdateLogRequested] event with modified log values.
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
    this.numeric5,
    this.numeric6,
    this.string1,
    this.string2,
    this.string3,
    this.tag1,
    this.tag2,
    this.tag3,
    this.tag4,
    this.tag5,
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
        numeric5,
        numeric6,
        string1,
        string2,
        string3,
        tag1,
        tag2,
        tag3,
        tag4,
        tag5,
        metadataJson,
      ];
}

/// Dispatched when child logs are attached to a parent log.
class AttachChildLogsRequested extends LogsEvent {
  final String parentLogId;
  final List<String> childLogIds;

  const AttachChildLogsRequested({
    required this.parentLogId,
    required this.childLogIds,
  });

  @override
  List<Object?> get props => [parentLogId, childLogIds];
}

/// Dispatched when a child log is detached from a parent log.
class DetachChildLogRequested extends LogsEvent {
  final String parentLogId;
  final String childLogId;

  const DetachChildLogRequested({
    required this.parentLogId,
    required this.childLogId,
  });

  @override
  List<Object?> get props => [parentLogId, childLogId];
}

/// Dispatched when a child log is permanently deleted while viewing a parent log.
class DeleteChildLogInParentRequested extends LogsEvent {
  final String parentLogId;
  final String childLogId;

  const DeleteChildLogInParentRequested({
    required this.parentLogId,
    required this.childLogId,
  });

  @override
  List<Object?> get props => [parentLogId, childLogId];
}

/// Dispatched when the user deletes an existing Log.
class DeleteLogRequested extends LogsEvent {
  /// The unique identifier of the log to delete.
  final String logId;

  /// Creates a [DeleteLogRequested] event with the given [logId].
  const DeleteLogRequested({
    required this.logId,
  });

  @override
  List<Object?> get props => [logId];
}

/// Dispatched to atomically delete multiple logs by their IDs.
class BatchDeleteLogsRequested extends LogsEvent {
  final List<String> logIds;

  const BatchDeleteLogsRequested({required this.logIds});

  @override
  List<Object?> get props => [logIds];
}

/// Dispatched to atomically insert imported candidate logs and any associated new tags.
class BatchImportLogsRequested extends LogsEvent {
  /// The parent template identifier for the imported logs.
  final String templateId;

  /// Candidate logs staged and confirmed by the user.
  final List<dynamic> candidates;

  /// New tags identified from the import to be created in the database.
  final List<dynamic> newTags;

  const BatchImportLogsRequested({
    required this.templateId,
    required this.candidates,
    required this.newTags,
  });

  @override
  List<Object?> get props => [templateId, candidates, newTags];
}
