import 'dart:convert';
import '../../database/database.dart';
import '../../utils/duration_utils.dart';
import 'compact_import_export_service.dart';
import 'log_import_models.dart';

/// Engine that parses, validates, and normalizes AI-generated or external JSON
/// or compact compressed format data into staging candidate logs and new tags
/// ready for persistence.
class LogImportValidator {
  /// Strips markdown code blocks (e.g. ```json ... ``` or ```text ... ```) and extracts raw payload.
  static String extractJsonString(String rawInput) {
    var text = rawInput.trim();

    // Check for markdown code fences
    if (text.contains('```')) {
      final startIndex = text.indexOf('{');
      final endIndex = text.lastIndexOf('}');
      if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
        text = text.substring(startIndex, endIndex + 1).trim();
      } else {
        // Fallback: strip line containing ```
        final lines = text.split('\n');
        final filtered = lines.where((line) => !line.trim().startsWith('```')).join('\n');
        text = filtered.trim();
      }
    }

    return text;
  }

  /// Parses and validates the [rawJson] against [template], existing [categoryTags],
  /// and [globalTags]. Supports both the custom compact delimited format and legacy JSON.
  static LogImportValidationResult validate({
    required String rawJson,
    required Template template,
    List<Tag> categoryTags = const [],
    List<Tag> globalTags = const [],
    List<Log> existingLogs = const [],
    List<Template> availableTemplates = const [],
  }) {
    final cleaned = extractJsonString(rawJson);
    if (cleaned.isEmpty) {
      return const LogImportValidationResult(
        isValid: false,
        fatalErrors: ['Input data is empty. Please paste your logs data.'],
      );
    }

    // Check if the payload is JSON or our compact pipe-delimited format
    final isJson = (cleaned.startsWith('{') || cleaned.contains('"logs"') || cleaned.contains('"categoryName"'));
    if (!isJson) {
      return CompactImportExportService.parseCompressedFormat(
        rawText: cleaned,
        template: template,
        categoryTags: categoryTags,
        globalTags: globalTags,
        existingLogs: existingLogs,
        availableTemplates: availableTemplates,
      );
    }

    final fatalErrors = <String>[];
    final warnings = <String>[];
    final stagedLogs = <LogImportCandidate>[];
    final newTagsToCreate = <LogImportTag>[];

    dynamic decoded;
    try {
      decoded = jsonDecode(cleaned);
    } catch (e) {
      return LogImportValidationResult(
        isValid: false,
        fatalErrors: ['Malformed JSON syntax: ${e.toString()}'],
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return const LogImportValidationResult(
        isValid: false,
        fatalErrors: ['Root JSON structure must be an object enclosing "categoryName" and "logs".'],
      );
    }

    final payload = decoded;

    // 1. Category Mismatch Check
    final payloadCategory = payload['categoryName']?.toString().trim();
    bool categoryMismatch = false;
    if (payloadCategory != null && payloadCategory.isNotEmpty) {
      if (payloadCategory.toLowerCase() != template.name.trim().toLowerCase()) {
        categoryMismatch = true;
        warnings.add(
          'Payload specifies category "$payloadCategory", but current category is "${template.name}".',
        );
      }
    }

    // 2. Validate logs array existence
    final rawLogs = payload['logs'];
    if (rawLogs == null) {
      return LogImportValidationResult(
        isValid: false,
        fatalErrors: ['Missing "logs" array in JSON payload.'],
        categoryNameMismatch: categoryMismatch,
        payloadCategoryName: payloadCategory,
      );
    }

    if (rawLogs is! List) {
      return LogImportValidationResult(
        isValid: false,
        fatalErrors: ['The "logs" field must be an array of log entries.'],
        categoryNameMismatch: categoryMismatch,
        payloadCategoryName: payloadCategory,
      );
    }

    if (rawLogs.isEmpty) {
      return LogImportValidationResult(
        isValid: false,
        fatalErrors: ['The "logs" array is empty. No logs to import.'],
        categoryNameMismatch: categoryMismatch,
        payloadCategoryName: payloadCategory,
      );
    }

    // 3. Tag Management & Resolution
    // Maps for case-insensitive lookup
    final existingCatTagsMap = <String, Tag>{
      for (final t in categoryTags) t.name.trim().toLowerCase(): t,
    };
    final globalTagsMap = <String, Tag>{
      for (final t in globalTags) t.name.trim().toLowerCase(): t,
    };

    // Candidate tags pool to be created for this category
    final Map<String, LogImportTag> tagsToCreateMap = {};

    // Helper to sanitize emoji icon
    String sanitizeIcon(String? icon, {String fallback = '🏷️'}) {
      if (icon == null || icon.trim().isEmpty) return fallback;
      final trimmed = icon.trim();
      return trimmed.isNotEmpty ? trimmed : fallback;
    }

    // Parse explicitly declared newTags
    final rawNewTags = payload['newTags'];
    if (rawNewTags is List) {
      for (final rawTag in rawNewTags) {
        if (rawTag is Map<String, dynamic>) {
          final name = rawTag['name']?.toString().trim() ?? '';
          if (name.isEmpty) {
            warnings.add('Encountered an empty tag name in newTags; skipped.');
            continue;
          }
          final key = name.toLowerCase();

          // If it already exists in the category, no need to recreate
          if (existingCatTagsMap.containsKey(key)) {
            continue;
          }

          // If it exists in global user tags, inherit the global icon
          String effectiveIcon;
          if (globalTagsMap.containsKey(key)) {
            effectiveIcon = sanitizeIcon(globalTagsMap[key]?.icon, fallback: sanitizeIcon(rawTag['icon']?.toString()));
          } else {
            effectiveIcon = sanitizeIcon(rawTag['icon']?.toString());
          }

          tagsToCreateMap[key] = LogImportTag(name: name, icon: effectiveIcon);
        }
      }
    }

    // Helper to resolve tag reference from log entry
    String resolveTag(String rawTagName) {
      final trimmed = rawTagName.trim();
      if (trimmed.isEmpty) return '';
      final key = trimmed.toLowerCase();

      // If exists in category, use canonical name
      if (existingCatTagsMap.containsKey(key)) {
        return existingCatTagsMap[key]!.name;
      }

      // If already staged in tagsToCreate, use staged name
      if (tagsToCreateMap.containsKey(key)) {
        return tagsToCreateMap[key]!.name;
      }

      // If exists in global tags, queue creation for this category reusing global icon
      if (globalTagsMap.containsKey(key)) {
        final globalTag = globalTagsMap[key]!;
        tagsToCreateMap[key] = LogImportTag(
          name: globalTag.name,
          icon: sanitizeIcon(globalTag.icon),
        );
        return globalTag.name;
      }

      // Discovered new tag in log without prior declaration
      tagsToCreateMap[key] = LogImportTag(
        name: trimmed,
        icon: '🏷️',
      );
      return trimmed;
    }

    // 4. Ensure "Imported" Tag Exists
    const importedTagName = 'Imported';
    const importedTagKey = 'imported';
    const importedTagIcon = 'file_download_outlined';

    if (!existingCatTagsMap.containsKey(importedTagKey) && !tagsToCreateMap.containsKey(importedTagKey)) {
      tagsToCreateMap[importedTagKey] = const LogImportTag(
        name: importedTagName,
        icon: importedTagIcon,
      );
    }

    // 5. Parse & Validate Each Candidate Log
    for (int i = 0; i < rawLogs.length; i++) {
      final entry = rawLogs[i];
      final entryIndex = i + 1;

      if (entry is! Map<String, dynamic>) {
        warnings.add('Entry #$entryIndex was not a valid JSON object; skipped.');
        continue;
      }

      final title = entry['name']?.toString().trim();
      final displayName = (title != null && title.isNotEmpty) ? '"$title"' : 'Entry #$entryIndex';

      // Parse Date
      DateTime logTime;
      final rawLogTime = entry['logTime'] ?? entry['date'] ?? entry['timestamp'];
      if (rawLogTime == null || rawLogTime.toString().trim().isEmpty) {
        logTime = DateTime.now();
        warnings.add('$displayName missing date/time; defaulted to now.');
      } else {
        final str = rawLogTime.toString().trim();
        final parsed = _tryParseDateTime(str);
        if (parsed != null) {
          logTime = parsed;
        } else {
          logTime = DateTime.now();
          warnings.add('$displayName had unparseable date "$str"; defaulted to now.');
        }
      }

      // Parse Numerics
      double? parseNumeric(dynamic val, String fieldKey) {
        if (val == null) return null;
        if (val is num) {
          if (val.isNaN || val.isInfinite) return null;
          return val.toDouble();
        }
        if (val is String) {
          final trimmed = val.trim();
          if (trimmed.contains(':') || RegExp(r'\d+\s*[hm]', caseSensitive: false).hasMatch(trimmed)) {
            final dur = DurationUtils.parseDuration(trimmed);
            if (dur != null && !dur.isNaN && !dur.isInfinite) return dur;
          }
          final sanitized = val.replaceAll(RegExp(r'[^0-9.-]'), '').trim();
          if (sanitized.isEmpty) return null;
          final d = double.tryParse(sanitized);
          if (d == null || d.isNaN || d.isInfinite) {
            warnings.add('$displayName has invalid numeric for $fieldKey ("$val"); set to null.');
            return null;
          }
          return d;
        }
        return null;
      }

      final num1 = parseNumeric(entry['numeric1'], 'numeric1');
      final num2 = parseNumeric(entry['numeric2'], 'numeric2');
      final num3 = parseNumeric(entry['numeric3'], 'numeric3');
      final num4 = parseNumeric(entry['numeric4'], 'numeric4');
      final num5 = parseNumeric(entry['numeric5'], 'numeric5');
      final num6 = parseNumeric(entry['numeric6'], 'numeric6');

      // Notes (mapped to string1)
      final rawNotes = entry['notes'] ?? entry['string1'] ?? entry['comment'];
      final notes = rawNotes?.toString().trim();
      final cleanNotes = (notes != null && notes.isNotEmpty) ? notes : null;

      final string2 = entry['string2']?.toString().trim();
      final cleanString2 = (string2 != null && string2.isNotEmpty) ? string2 : null;

      final string3 = entry['string3']?.toString().trim();
      final cleanString3 = (string3 != null && string3.isNotEmpty) ? string3 : null;

      // Tags Resolution & Auto-Imported Tag Injection
      final entryTags = <String>[];
      final rawTagsList = entry['tags'];
      if (rawTagsList is List) {
        for (final item in rawTagsList) {
          if (item != null) {
            final resolved = resolveTag(item.toString());
            if (resolved.isNotEmpty) {
              final key = resolved.toLowerCase();
              if (!entryTags.any((t) => t.toLowerCase() == key)) {
                entryTags.add(resolved);
              }
            }
          }
        }
      }

      // Ensure "Imported" tag is present and placed first before any other tags
      final otherTags = entryTags.where((t) => t.toLowerCase() != importedTagKey).toList();
      final List<String> finalTags;
      if (otherTags.length > 4) {
        finalTags = [importedTagName, ...otherTags.take(4)];
        warnings.add('$displayName had ${entryTags.length} tags; capped at 5 tags with "$importedTagName" first.');
      } else {
        finalTags = [importedTagName, ...otherTags];
      }

      stagedLogs.add(
        LogImportCandidate(
          name: (title != null && title.isNotEmpty) ? title : null,
          logTime: logTime,
          numeric1: num1,
          numeric2: num2,
          numeric3: num3,
          numeric4: num4,
          numeric5: num5,
          numeric6: num6,
          notes: cleanNotes,
          string2: cleanString2,
          string3: cleanString3,
          tags: finalTags,
        ),
      );
    }

    if (stagedLogs.isEmpty) {
      fatalErrors.add('No valid log entries could be extracted from payload.');
    }

    newTagsToCreate.addAll(tagsToCreateMap.values);

    return LogImportValidationResult(
      isValid: fatalErrors.isEmpty,
      fatalErrors: fatalErrors,
      warnings: warnings,
      stagedLogs: stagedLogs,
      newTagsToCreate: newTagsToCreate,
      categoryNameMismatch: categoryMismatch,
      payloadCategoryName: payloadCategory,
    );
  }

  /// Attempts to parse standard ISO-8601, ISO without offset, or standard date formats.
  static DateTime? _tryParseDateTime(String str) {
    final direct = DateTime.tryParse(str);
    if (direct != null) return direct;

    // Support YYYY-MM-DD HH:MM[:SS]
    final withSpace = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})\s+(\d{1,2}):(\d{1,2})(?::(\d{1,2}))?');
    final match = withSpace.firstMatch(str);
    if (match != null) {
      final y = int.parse(match.group(1)!);
      final m = int.parse(match.group(2)!);
      final d = int.parse(match.group(3)!);
      final h = int.parse(match.group(4)!);
      final min = int.parse(match.group(5)!);
      final s = match.group(6) != null ? int.parse(match.group(6)!) : 0;
      return DateTime(y, m, d, h, min, s);
    }

    // Support MM/DD/YYYY or DD/MM/YYYY fallback
    final slashRegex = RegExp(r'^(\d{1,4})[/-](\d{1,2})[/-](\d{1,4})');
    final slashMatch = slashRegex.firstMatch(str);
    if (slashMatch != null) {
      final p1 = int.parse(slashMatch.group(1)!);
      final p2 = int.parse(slashMatch.group(2)!);
      final p3 = int.parse(slashMatch.group(3)!);
      if (p1 > 1000) {
        // YYYY-MM-DD
        return DateTime(p1, p2, p3, 12, 0);
      } else if (p3 > 1000) {
        // MM-DD-YYYY or DD-MM-YYYY
        final month = p1 <= 12 ? p1 : p2;
        final day = p1 <= 12 ? p2 : p1;
        return DateTime(p3, month, day, 12, 0);
      }
    }

    return null;
  }
}

