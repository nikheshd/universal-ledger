import '../../database/database.dart';
import '../../utils/formula_evaluator.dart';
import 'log_import_models.dart';

/// Service responsible for exporting category logs into an ultra-compact,
/// human- and AI-friendly delimited ledger format without JSON boilerplate ({ } " ' =),
/// and parsing/validating compressed format strings back into staging candidates.
class CompactImportExportService {
  /// Formats all [logs] belonging to [template] into a clean, human-readable,
  /// token-efficient compressed ledger format.
  static String exportLogsToCompressedString({
    required Template template,
    required List<Log> logs,
    List<Tag> categoryTags = const [],
  }) {
    final buffer = StringBuffer();

    // 1. Header with category metadata
    buffer.writeln('# Universal Ledger: ${template.name}');

    // 2. Category tags declarations (compact, single line)
    final exportedTags = categoryTags.where((t) {
      final l = t.name.trim().toLowerCase();
      return l != 'imported' && l != 'repetitive';
    }).toList();

    if (exportedTags.isNotEmpty) {
      final tagStrings = exportedTags.map((tag) {
        final iconStr = (tag.icon != null && tag.icon!.trim().isNotEmpty) ? ' ${tag.icon!.trim()}' : '';
        return '${tag.name.trim()}$iconStr';
      }).join(', ');
      buffer.writeln('@tags: $tagStrings');
    }

    buffer.writeln('---');

    // 3. Entries (sorted chronologically)
    final sortedLogs = List<Log>.from(logs)..sort((a, b) => a.logTime.compareTo(b.logTime));

    for (final log in sortedLogs) {
      final line = formatSingleLogLine(log: log, template: template);
      buffer.writeln(line);
    }

    return buffer.toString().trim();
  }

  /// Formats a single [log] into a pipe-delimited line.
  static String formatSingleLogLine({
    required Log log,
    required Template template,
  }) {
    final t = log.logTime;
    final timeStr = (t.hour == 0 && t.minute == 0 && t.second == 0)
        ? '${t.year}-${_twoDigits(t.month)}-${_twoDigits(t.day)}'
        : '${t.year}-${_twoDigits(t.month)}-${_twoDigits(t.day)} ${_twoDigits(t.hour)}:${_twoDigits(t.minute)}';

    final nameStr = log.name?.trim() ?? '';

    // Active numeric columns based on template configuration
    final numCols = <String>[];
    numCols.add(log.numeric1 != null ? _formatNumber(log.numeric1!) : '');
    if (_hasField(template.numeric2Label)) numCols.add(log.numeric2 != null ? _formatNumber(log.numeric2!) : '');
    if (_hasField(template.numeric3Label)) numCols.add(log.numeric3 != null ? _formatNumber(log.numeric3!) : '');
    if (_hasField(template.numeric4Label)) numCols.add(log.numeric4 != null ? _formatNumber(log.numeric4!) : '');
    if (_hasField(template.numeric5Label)) numCols.add(log.numeric5 != null ? _formatNumber(log.numeric5!) : '');
    if (_hasField(template.numeric6Label)) numCols.add(log.numeric6 != null ? _formatNumber(log.numeric6!) : '');

    // Tags (excluding system tags)
    final tags = [log.tag1, log.tag2, log.tag3, log.tag4, log.tag5]
        .where((t) => t != null && t.trim().isNotEmpty)
        .map((t) => t!.trim())
        .where((t) {
          final lt = t.toLowerCase();
          return lt != 'imported' &&
              lt != 'repetitive' &&
              lt != 'repeat_rounded' &&
              lt != 'repeat' &&
              lt != '🔁' &&
              lt != '⤓';
        })
        .join(',');

    // Notes
    final notes = log.string1?.trim() ?? '';

    final parts = [
      timeStr,
      nameStr,
      ...numCols,
      tags,
      notes,
    ];

    // Trim trailing empty pipes for clean, compact output
    final minTokens = 2 + numCols.length;
    while (parts.length > minTokens && parts.last.isEmpty) {
      parts.removeLast();
    }

    return parts.join('|');
  }

  /// Splits raw input into individual logical lines, even if newlines were collapsed
  /// into spaces or multiple entries were concatenated on single lines.
  static List<String> normalizeAndSplitLines(String rawText) {
    if (rawText.trim().isEmpty) return [];

    var text = rawText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    // 0. Strip markdown code fences if present (e.g. ```text or ```)
    text = text.replaceAll(RegExp(r'^\s*```[a-zA-Z]*\s*$', multiLine: true), '');

    // 1. Ensure newlines before and after divider lines (---, ===, ___)
    text = text.replaceAllMapped(
      RegExp(r'\s*(---+|===+|___+)\s*'),
      (m) => '\n${m[1]}\n',
    );

    // 2. Ensure newlines before @tag: or @tags: declarations
    text = text.replaceAllMapped(
      RegExp(r'\s+(@tags?:)', caseSensitive: false),
      (m) => '\n${m[1]}',
    );

    // 3. Ensure newlines before log entries starting with YYYY-MM-DD or YYYY/MM/DD
    // followed by optional time and a pipe delimiter
    text = text.replaceAllMapped(
      RegExp(r'\s+(\d{4}[-/]\d{1,2}[-/]\d{1,2}(?:\s+\d{1,2}:\d{1,2}(?::\d{1,2})?)?\s*\|)'),
      (m) => '\n${m[1]}',
    );

    return text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !l.startsWith('```'))
        .toList();
  }

  /// Parses compressed ledger text into a [LogImportValidationResult].
  static LogImportValidationResult parseCompressedFormat({
    required String rawText,
    required Template template,
    List<Tag> categoryTags = const [],
    List<Tag> globalTags = const [],
  }) {
    final fatalErrors = <String>[];
    final warnings = <String>[];
    final stagedLogs = <LogImportCandidate>[];
    final newTagsToCreate = <LogImportTag>[];

    final lines = normalizeAndSplitLines(rawText);
    if (lines.isEmpty || rawText.trim().isEmpty) {
      return const LogImportValidationResult(
        isValid: false,
        fatalErrors: ['Input data is empty. Please paste your logs data.'],
      );
    }

    String? payloadCategory;
    bool categoryMismatch = false;

    // Track known tag names (lowercase for O(1) comparison) and map to existing Tag objects
    final existingTagsMap = <String, Tag>{};
    for (final t in [...globalTags, ...categoryTags]) {
      final clean = _extractTagEmojiAndName(t.name).cleanName.toLowerCase();
      if (clean.isNotEmpty) {
        existingTagsMap[clean] = t;
      }
      existingTagsMap[t.name.trim().toLowerCase()] = t;
    }
    final stagedNewTagNames = <String>{};

    // Number of configured numeric fields on template (minimum 1)
    final activeNumericCount = [
      template.numeric1Label,
      template.numeric2Label,
      template.numeric3Label,
      template.numeric4Label,
      template.numeric5Label,
      template.numeric6Label,
    ].where((l) => l != null && l.trim().isNotEmpty).length;
    final expectedNumericCols = activeNumericCount > 0 ? activeNumericCount : 1;

    final formulas = FormulaEvaluator.parseFormulasFromConfig(template.fieldsConfigJson);

    int entryIndex = 0;

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty || line.startsWith('```')) continue;

      // Handle comments & header
      if (line.startsWith('#')) {
        final lower = line.toLowerCase();
        if (lower.startsWith('# universal ledger:') || lower.startsWith('# category:') || lower.startsWith('# ledger:')) {
          final colonIdx = line.indexOf(':');
          if (colonIdx != -1) {
            payloadCategory = line.substring(colonIdx + 1).trim();
            if (payloadCategory.isNotEmpty &&
                payloadCategory.toLowerCase() != template.name.trim().toLowerCase()) {
              categoryMismatch = true;
              warnings.add(
                'Data specifies category "$payloadCategory", but importing into "${template.name}".',
              );
            }
          }
        }
        continue;
      }

      // Handle divider lines
      if (line == '---' || line == '===' || line == '___') {
        continue;
      }

      // Handle tag declarations: @tag: Name Emoji
      if (line.toLowerCase().startsWith('@tag:') || line.toLowerCase().startsWith('@tags:')) {
        final colonIdx = line.indexOf(':');
        final tagDefs = line.substring(colonIdx + 1).split(RegExp(r'[,|]'));
        for (final tagDef in tagDefs) {
          final trimmed = tagDef.trim();
          if (trimmed.isEmpty) continue;
          final extracted = _extractTagEmojiAndName(trimmed);
          final tagName = extracted.cleanName;
          final icon = extracted.emoji;
          final lt = tagName.toLowerCase();

          if (tagName.isNotEmpty && !existingTagsMap.containsKey(lt) && !stagedNewTagNames.contains(lt)) {
            stagedNewTagNames.add(lt);
            newTagsToCreate.add(LogImportTag(name: tagName, icon: icon));
            existingTagsMap[lt] = Tag(id: '', templateId: template.id, name: tagName, icon: icon);
          }
        }
        continue;
      }

      // Parse log entry line
      entryIndex++;
      final separator = line.contains('|') ? '|' : (line.contains('\t') ? '\t' : ',');
      final rawTokens = line.split(separator).map((s) => s.trim()).toList();

      if (rawTokens.isEmpty || (rawTokens.length == 1 && rawTokens.first.isEmpty)) {
        continue;
      }

      // Token 0: Date
      final rawDate = rawTokens[0];
      final parsedDate = _parseDate(rawDate);
      if (parsedDate == null) {
        fatalErrors.add('Line ${i + 1} (Entry #$entryIndex): Invalid date format "$rawDate". Expected YYYY-MM-DD or YYYY-MM-DD HH:MM.');
        continue;
      }

      // Tokens parsing
      String? name;
      final numericValues = <int, double>{};
      String? tagsStr;
      String? notes;

      int tokenPtr = 1;

      // Determine if tokenPtr is title or numeric
      if (tokenPtr < rawTokens.length) {
        final currentToken = rawTokens[tokenPtr];
        final asNum = _tryParseNumber(currentToken);

        // If token 1 is numeric and there are few tokens, it could be amount directly without title
        if (asNum != null && (rawTokens.length - tokenPtr <= expectedNumericCols + 1)) {
          numericValues[1] = asNum;
          tokenPtr++;
        } else {
          // It's the title/name
          name = currentToken.isNotEmpty ? currentToken : null;
          tokenPtr++;
        }
      }

      // Extract numeric values for configured numeric fields
      for (int n = (numericValues.containsKey(1) ? 2 : 1); n <= expectedNumericCols; n++) {
        if (tokenPtr < rawTokens.length) {
          final numToken = rawTokens[tokenPtr];
          if (numToken.isNotEmpty) {
            final val = _tryParseNumber(numToken);
            if (val != null) {
              numericValues[n] = val;
              tokenPtr++;
            } else {
              // Non-empty token that is NOT a number.
              // Remaining tokens are tags / notes.
              break;
            }
          } else {
            // Explicitly empty pipe (e.g. | |)
            tokenPtr++;
          }
        }
      }

      // Next token: Tags
      if (tokenPtr < rawTokens.length) {
        final candidateTags = rawTokens[tokenPtr];
        // Ensure this token isn't purely notes (if notes is the only thing left)
        if (tokenPtr == rawTokens.length - 1 && !candidateTags.contains(',') && candidateTags.length > 30) {
          notes = candidateTags;
        } else {
          tagsStr = candidateTags.isNotEmpty ? candidateTags : null;
          tokenPtr++;
        }
      }

      // Remaining tokens: Notes
      if (tokenPtr < rawTokens.length) {
        final remainingNotes = rawTokens.sublist(tokenPtr).join(' | ').trim();
        if (remainingNotes.isNotEmpty) {
          notes = remainingNotes;
        }
      }

      // Process tags
      final entryTags = <String>[];
      if (tagsStr != null && tagsStr.isNotEmpty) {
        final splitTags = tagsStr.split(RegExp(r'[,;]')).map((t) => t.trim()).where((t) => t.isNotEmpty);
        for (final t in splitTags) {
          final extracted = _extractTagEmojiAndName(t);
          final cleanTagName = extracted.cleanName;
          final lt = cleanTagName.toLowerCase();

          if (lt == 'imported' ||
              lt == 'repetitive' ||
              lt == 'repeat_rounded' ||
              lt == 'repeat' ||
              lt == '🔁' ||
              lt == '⤓') {
            continue;
          }

          if (existingTagsMap.containsKey(lt)) {
            final matched = existingTagsMap[lt]!;
            final targetName = _extractTagEmojiAndName(matched.name).cleanName;
            if (entryTags.length < 5 && !entryTags.contains(targetName)) {
              entryTags.add(targetName);
            }
          } else if (stagedNewTagNames.contains(lt)) {
            if (entryTags.length < 5 && !entryTags.contains(cleanTagName)) {
              entryTags.add(cleanTagName);
            }
          } else {
            stagedNewTagNames.add(lt);
            newTagsToCreate.add(LogImportTag(name: cleanTagName, icon: extracted.emoji));
            existingTagsMap[lt] = Tag(id: '', templateId: template.id, name: cleanTagName, icon: extracted.emoji);
            if (entryTags.length < 5 && !entryTags.contains(cleanTagName)) {
              entryTags.add(cleanTagName);
            }
          }
        }
      }

      // Ensure 'Imported' system tag is present and placed first (max 5 tags per schema)
      final otherTags = entryTags.where((t) => t.toLowerCase() != 'imported').toList();
      final List<String> finalTags;
      if (otherTags.length > 4) {
        finalTags = ['Imported', ...otherTags.take(4)];
      } else {
        finalTags = ['Imported', ...otherTags];
      }

      // Evaluate intra-numeric formulas
      if (formulas.isNotEmpty) {
        formulas.forEach((targetIndex, formula) {
          if (!numericValues.containsKey(targetIndex)) {
            final computed = FormulaEvaluator.evaluate(
              formula: formula,
              numericValues: numericValues,
            );
            if (computed != null) {
              numericValues[targetIndex] = computed;
            }
          }
        });
      }

      final candidate = LogImportCandidate(
        name: name,
        logTime: parsedDate,
        numeric1: numericValues[1],
        numeric2: numericValues[2],
        numeric3: numericValues[3],
        numeric4: numericValues[4],
        numeric5: numericValues[5],
        numeric6: numericValues[6],
        notes: notes,
        tags: finalTags,
      );

      stagedLogs.add(candidate);
    }

    if (stagedLogs.isEmpty && fatalErrors.isEmpty) {
      fatalErrors.add('No valid log entries found in the input data.');
    }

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

  static bool _hasField(String? label) => label != null && label.trim().isNotEmpty;

  static String _twoDigits(int n) => n >= 10 ? '$n' : '0$n';

  static String _formatNumber(double val) {
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toString();
  }

  static double? _tryParseNumber(String s) {
    if (s.trim().isEmpty) return null;
    final cleaned = s.replaceAll(RegExp(r'[\$,₹,€,£]'), '').trim();
    return double.tryParse(cleaned);
  }

  static DateTime? _parseDate(String raw) {
    final cleaned = raw.trim().replaceAll('/', '-');
    if (cleaned.isEmpty) return null;

    // Direct ISO attempt
    final directIso = DateTime.tryParse(cleaned);
    if (directIso != null) return directIso;

    // Handle YYYY-MM-DD HH:MM
    final spaceParts = cleaned.split(' ');
    if (spaceParts.length == 2) {
      final datePart = spaceParts[0];
      final timePart = spaceParts[1];
      final dt = DateTime.tryParse('${datePart}T$timePart:00');
      if (dt != null) return dt;
      final dtDirect = DateTime.tryParse('${datePart}T$timePart');
      if (dtDirect != null) return dtDirect;
    }

    return null;
  }

  static bool _isEmojiRune(int r) {
    return (r >= 0x1F300 && r <= 0x1FAFF) ||
        (r >= 0x1F600 && r <= 0x1F64F) ||
        (r >= 0x1F680 && r <= 0x1F6FF) ||
        (r >= 0x2600 && r <= 0x27BF) ||
        (r >= 0x2B00 && r <= 0x2BFF) ||
        (r >= 0x2300 && r <= 0x23FF) ||
        (r >= 0x2190 && r <= 0x21FF) ||
        (r >= 0x2900 && r <= 0x297F) ||
        (r >= 0x3200 && r <= 0x32FF);
  }

  /// Extracts leading or trailing emoji icon and clean tag name from [raw].
  ///
  /// Examples:
  /// - `"✅ Completed"` -> `cleanName: "Completed", emoji: "✅"`
  /// - `"⭐ Favourite"` -> `cleanName: "Favourite", emoji: "⭐"`
  /// - `"Completed ✅"` -> `cleanName: "Completed", emoji: "✅"`
  /// - `"Adventure"` -> `cleanName: "Adventure", emoji: null`
  static ({String cleanName, String? emoji}) _extractTagEmojiAndName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return (cleanName: '', emoji: null);

    final runes = trimmed.runes.toList();

    // Check for leading emoji
    int leadingEmojiEnd = 0;
    while (leadingEmojiEnd < runes.length) {
      final r = runes[leadingEmojiEnd];
      if (_isEmojiRune(r) || r == 0xFE0F || r == 0xFE0E || r == 0x200D) {
        leadingEmojiEnd++;
      } else {
        break;
      }
    }

    if (leadingEmojiEnd > 0) {
      final emoji = String.fromCharCodes(runes.sublist(0, leadingEmojiEnd)).trim();
      final rest = String.fromCharCodes(runes.sublist(leadingEmojiEnd)).trim();
      if (rest.isNotEmpty) {
        return (cleanName: rest, emoji: emoji);
      } else {
        return (cleanName: emoji, emoji: emoji);
      }
    }

    // Check for trailing emoji
    int trailingEmojiStart = runes.length;
    while (trailingEmojiStart > 0) {
      final r = runes[trailingEmojiStart - 1];
      if (_isEmojiRune(r) || r == 0xFE0F || r == 0xFE0E || r == 0x200D) {
        trailingEmojiStart--;
      } else {
        break;
      }
    }

    if (trailingEmojiStart < runes.length) {
      final emoji = String.fromCharCodes(runes.sublist(trailingEmojiStart)).trim();
      final rest = String.fromCharCodes(runes.sublist(0, trailingEmojiStart)).trim();
      if (rest.isNotEmpty) {
        return (cleanName: rest, emoji: emoji);
      }
    }

    return (cleanName: trimmed, emoji: null);
  }
}
