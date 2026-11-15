import 'package:uuid/uuid.dart';
import '../../database/database.dart';

const _uuid = Uuid();

/// Model representing a tag to be imported or created alongside logs.
class LogImportTag {
  /// The user-facing tag name (e.g. "Dinner", "Bench").
  final String name;

  /// Emoji or icon representation for this tag (e.g. "🍽️", "🏋️").
  final String? icon;

  /// Optional color seed for theme tinting.
  final int? colorSeed;

  const LogImportTag({
    required this.name,
    this.icon,
    this.colorSeed,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    if (icon != null) 'icon': icon,
    if (colorSeed != null) 'colorSeed': colorSeed,
  };

  factory LogImportTag.fromJson(Map<String, dynamic> json) {
    return LogImportTag(
      name: (json['name'] ?? '').toString().trim(),
      icon: json['icon']?.toString().trim(),
      colorSeed: json['colorSeed'] is int ? json['colorSeed'] as int : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LogImportTag &&
          runtimeType == other.runtimeType &&
          name.trim().toLowerCase() == other.name.trim().toLowerCase();

  @override
  int get hashCode => name.trim().toLowerCase().hashCode;

  @override
  String toString() => 'LogImportTag($name, icon: $icon)';
}

/// Represents an in-memory candidate log parsed from imported data,
/// staged for user review, live preview, and in-memory editing.
class LogImportCandidate {
  /// Unique temporary client-side identifier for UI list keys and editing.
  final String id;

  /// Optional specific entry title or note (e.g. "Bench Press", "Olive Garden").
  final String? name;

  /// When the event actually took place.
  final DateTime logTime;

  /// Generic numeric values (1..6) matching category fields.
  final double? numeric1;
  final double? numeric2;
  final double? numeric3;
  final double? numeric4;
  final double? numeric5;
  final double? numeric6;

  /// Primary notes string (mapped to `string1`).
  final String? notes;

  /// Secondary string field.
  final String? string2;

  /// Tertiary string field.
  final String? string3;

  /// List of tag names assigned to this entry (max 5 in SQLite).
  final List<String> tags;

  LogImportCandidate({
    String? id,
    this.name,
    required this.logTime,
    this.numeric1,
    this.numeric2,
    this.numeric3,
    this.numeric4,
    this.numeric5,
    this.numeric6,
    this.notes,
    this.string2,
    this.string3,
    this.tags = const [],
  }) : id = id ?? _uuid.v4();

  /// Converts this candidate log into a Drift [Log] database row companion or entity.
  Log toLog(String templateId) {
    return Log(
      id: id,
      templateId: templateId,
      logTime: logTime,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      name: name,
      numeric1: numeric1,
      numeric2: numeric2,
      numeric3: numeric3,
      numeric4: numeric4,
      numeric5: numeric5,
      numeric6: numeric6,
      string1: notes,
      string2: string2,
      string3: string3,
      tag1: tags.isNotEmpty ? tags[0] : null,
      tag2: tags.length > 1 ? tags[1] : null,
      tag3: tags.length > 2 ? tags[2] : null,
      tag4: tags.length > 3 ? tags[3] : null,
      tag5: tags.length > 4 ? tags[4] : null,
    );
  }

  /// Creates a [LogImportCandidate] from an existing [Log] entity.
  factory LogImportCandidate.fromLog(Log log) {
    final t = [log.tag1, log.tag2, log.tag3, log.tag4, log.tag5]
        .where((tag) => tag != null && tag.trim().isNotEmpty)
        .cast<String>()
        .toList();

    return LogImportCandidate(
      id: log.id,
      name: log.name,
      logTime: log.logTime,
      numeric1: log.numeric1,
      numeric2: log.numeric2,
      numeric3: log.numeric3,
      numeric4: log.numeric4,
      numeric5: log.numeric5,
      numeric6: log.numeric6,
      notes: log.string1,
      string2: log.string2,
      string3: log.string3,
      tags: t,
    );
  }

  /// Returns a copy of this candidate with modified fields.
  LogImportCandidate copyWith({
    String? name,
    DateTime? logTime,
    double? numeric1,
    double? numeric2,
    double? numeric3,
    double? numeric4,
    double? numeric5,
    double? numeric6,
    String? notes,
    String? string2,
    String? string3,
    List<String>? tags,
  }) {
    return LogImportCandidate(
      id: id,
      name: name ?? this.name,
      logTime: logTime ?? this.logTime,
      numeric1: numeric1 ?? this.numeric1,
      numeric2: numeric2 ?? this.numeric2,
      numeric3: numeric3 ?? this.numeric3,
      numeric4: numeric4 ?? this.numeric4,
      numeric5: numeric5 ?? this.numeric5,
      numeric6: numeric6 ?? this.numeric6,
      notes: notes ?? this.notes,
      string2: string2 ?? this.string2,
      string3: string3 ?? this.string3,
      tags: tags ?? this.tags,
    );
  }
}

/// Parsed wrapper for the complete AI import payload.
class LogImportPayload {
  final int version;
  final String categoryName;
  final List<LogImportTag> newTags;
  final List<LogImportCandidate> logs;

  const LogImportPayload({
    required this.version,
    required this.categoryName,
    required this.newTags,
    required this.logs,
  });
}

/// Result of evaluating and validating an incoming import JSON payload.
class LogImportValidationResult {
  /// Whether the payload has zero fatal syntax/structural errors and at least one staged entry.
  final bool isValid;

  /// Fatal errors preventing the import from proceeding (e.g. malformed JSON, missing fields).
  final List<String> fatalErrors;

  /// Non-fatal warnings (e.g. unparseable date defaulted to now, category name mismatch, tag capped).
  final List<String> warnings;

  /// Staged candidate logs ready for in-memory preview and editing.
  final List<LogImportCandidate> stagedLogs;

  /// New tags identified from the payload that need to be created in the database.
  final List<LogImportTag> newTagsToCreate;

  /// Whether the JSON payload specified a category name different from the target category.
  final bool categoryNameMismatch;

  /// The category name present in the payload, if any.
  final String? payloadCategoryName;

  const LogImportValidationResult({
    required this.isValid,
    this.fatalErrors = const [],
    this.warnings = const [],
    this.stagedLogs = const [],
    this.newTagsToCreate = const [],
    this.categoryNameMismatch = false,
    this.payloadCategoryName,
  });
}

