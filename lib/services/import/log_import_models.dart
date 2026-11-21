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

  /// Optional template/category identifier this tag belongs to.
  final String? templateId;

  const LogImportTag({
    required this.name,
    this.icon,
    this.colorSeed,
    this.templateId,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    if (icon != null) 'icon': icon,
    if (colorSeed != null) 'colorSeed': colorSeed,
    if (templateId != null) 'templateId': templateId,
  };

  factory LogImportTag.fromJson(Map<String, dynamic> json) {
    return LogImportTag(
      name: (json['name'] ?? '').toString().trim(),
      icon: json['icon']?.toString().trim(),
      colorSeed: json['colorSeed'] is int ? json['colorSeed'] as int : null,
      templateId: json['templateId']?.toString().trim(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LogImportTag &&
          runtimeType == other.runtimeType &&
          name.trim().toLowerCase() == other.name.trim().toLowerCase() &&
          templateId == other.templateId;

  @override
  int get hashCode => Object.hash(name.trim().toLowerCase(), templateId);

  @override
  String toString() => 'LogImportTag($name, icon: $icon, templateId: $templateId)';
}

/// Represents an in-memory candidate log parsed from imported data,
/// staged for user review, live preview, and in-memory editing.
class LogImportCandidate {
  /// Unique temporary client-side identifier for UI list keys and editing.
  final String id;

  /// Category / template identifier this log belongs to.
  final String? templateId;

  /// Category name this log belongs to.
  final String? categoryName;

  /// Optional specific entry title or note (e.g. "Bench Press", "Olive Garden").
  final String? name;

  /// When the event actually took place.
  final DateTime logTime;

  /// Generic numeric values (1..10) matching category fields.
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

  /// Primary notes string (mapped to `string1`).
  final String? notes;

  /// Secondary string field.
  final String? string2;

  /// Tertiary string field.
  final String? string3;

  /// List of tag names assigned to this entry (max 10 in SQLite).
  final List<String> tags;

  /// ID of an existing log if this candidate represents an edit/modification.
  final String? existingLogId;

  /// Whether this entry is a nested child log under another entry.
  final bool isChild;

  /// Temporary ID of the parent candidate log if this entry is a child.
  final String? parentCandidateId;

  /// Cached child count for parent logs.
  final int? childCount;

  LogImportCandidate({
    String? id,
    this.templateId,
    this.categoryName,
    this.name,
    required this.logTime,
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
    this.notes,
    this.string2,
    this.string3,
    this.tags = const [],
    this.existingLogId,
    this.isChild = false,
    this.parentCandidateId,
    this.childCount,
  }) : id = id ?? _uuid.v4();

  /// Converts this candidate log into a Drift [Log] database row companion or entity.
  Log toLog(String fallbackTemplateId) {
    return Log(
      id: existingLogId ?? id,
      templateId: templateId ?? fallbackTemplateId,
      logTime: logTime,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      name: name,
      parentLogId: (isChild && parentCandidateId != null) ? parentCandidateId : null,
      childCount: childCount,
      numeric1: numeric1,
      numeric2: numeric2,
      numeric3: numeric3,
      numeric4: numeric4,
      numeric5: numeric5,
      numeric6: numeric6,
      numeric7: numeric7,
      numeric8: numeric8,
      numeric9: numeric9,
      numeric10: numeric10,
      string1: notes,
      string2: string2,
      string3: string3,
      tag1: tags.isNotEmpty ? tags[0] : null,
      tag2: tags.length > 1 ? tags[1] : null,
      tag3: tags.length > 2 ? tags[2] : null,
      tag4: tags.length > 3 ? tags[3] : null,
      tag5: tags.length > 4 ? tags[4] : null,
      tag6: tags.length > 5 ? tags[5] : null,
      tag7: tags.length > 6 ? tags[6] : null,
      tag8: tags.length > 7 ? tags[7] : null,
      tag9: tags.length > 8 ? tags[8] : null,
      tag10: tags.length > 9 ? tags[9] : null,
    );
  }

  /// Creates a [LogImportCandidate] from an existing [Log] entity.
  factory LogImportCandidate.fromLog(Log log) {
    final t = [
      log.tag1,
      log.tag2,
      log.tag3,
      log.tag4,
      log.tag5,
      log.tag6,
      log.tag7,
      log.tag8,
      log.tag9,
      log.tag10,
    ]
        .where((tag) => tag != null && tag.trim().isNotEmpty)
        .cast<String>()
        .toList();

    return LogImportCandidate(
      id: log.id,
      templateId: log.templateId,
      existingLogId: log.id,
      name: log.name,
      logTime: log.logTime,
      numeric1: log.numeric1,
      numeric2: log.numeric2,
      numeric3: log.numeric3,
      numeric4: log.numeric4,
      numeric5: log.numeric5,
      numeric6: log.numeric6,
      numeric7: log.numeric7,
      numeric8: log.numeric8,
      numeric9: log.numeric9,
      numeric10: log.numeric10,
      notes: log.string1,
      string2: log.string2,
      string3: log.string3,
      tags: t,
      childCount: log.childCount,
      isChild: log.parentLogId != null,
      parentCandidateId: log.parentLogId,
    );
  }

  /// Returns a copy of this candidate with modified fields.
  LogImportCandidate copyWith({
    String? id,
    String? templateId,
    String? categoryName,
    String? name,
    DateTime? logTime,
    double? numeric1,
    double? numeric2,
    double? numeric3,
    double? numeric4,
    double? numeric5,
    double? numeric6,
    double? numeric7,
    double? numeric8,
    double? numeric9,
    double? numeric10,
    String? notes,
    String? string2,
    String? string3,
    List<String>? tags,
    String? existingLogId,
    bool? isChild,
    String? parentCandidateId,
    int? childCount,
  }) {
    return LogImportCandidate(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      categoryName: categoryName ?? this.categoryName,
      name: name ?? this.name,
      logTime: logTime ?? this.logTime,
      numeric1: numeric1 ?? this.numeric1,
      numeric2: numeric2 ?? this.numeric2,
      numeric3: numeric3 ?? this.numeric3,
      numeric4: numeric4 ?? this.numeric4,
      numeric5: numeric5 ?? this.numeric5,
      numeric6: numeric6 ?? this.numeric6,
      numeric7: numeric7 ?? this.numeric7,
      numeric8: numeric8 ?? this.numeric8,
      numeric9: numeric9 ?? this.numeric9,
      numeric10: numeric10 ?? this.numeric10,
      notes: notes ?? this.notes,
      string2: string2 ?? this.string2,
      string3: string3 ?? this.string3,
      tags: tags ?? this.tags,
      existingLogId: existingLogId ?? this.existingLogId,
      isChild: isChild ?? this.isChild,
      parentCandidateId: parentCandidateId ?? this.parentCandidateId,
      childCount: childCount ?? this.childCount,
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

  /// Unique category names/IDs detected in the imported data.
  final List<String> detectedCategories;

  const LogImportValidationResult({
    required this.isValid,
    this.fatalErrors = const [],
    this.warnings = const [],
    this.stagedLogs = const [],
    this.newTagsToCreate = const [],
    this.categoryNameMismatch = false,
    this.payloadCategoryName,
    this.detectedCategories = const [],
  });
}

