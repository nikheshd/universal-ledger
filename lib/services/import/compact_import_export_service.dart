import 'dart:convert';
import '../../database/database.dart';
import '../../models/goal_models.dart';
import '../../utils/duration_utils.dart';
import '../../utils/formula_evaluator.dart';
import 'log_import_models.dart';

/// Service responsible for exporting category logs into an ultra-compact,
/// human- and AI-friendly delimited ledger format without JSON boilerplate ({ } " ' =),
/// and parsing/validating compressed format strings back into staging candidates.
class CompactImportExportService {
  /// Generates the human-readable row template definition for a category.
  static String buildCategoryRowTemplate(Template template) {
    final activeNumLabels = <String>[];
    final labels = [
      template.numeric1Label,
      template.numeric2Label,
      template.numeric3Label,
      template.numeric4Label,
      template.numeric5Label,
      template.numeric6Label,
      template.numeric7Label,
      template.numeric8Label,
      template.numeric9Label,
      template.numeric10Label,
    ];
    for (int i = 0; i < labels.length; i++) {
      final l = labels[i];
      if (l != null && l.trim().isNotEmpty) {
        activeNumLabels.add(l.trim());
      } else if (i == 0) {
        activeNumLabels.add('Amount');
      }
    }
    final numColumns = activeNumLabels.join('|');
    return 'Date [HH:MM]|Title|$numColumns|Tags|Notes';
  }

  /// Formats all [logs] belonging to [template] (or multiple [templates]) into a clean,
  /// human-readable, token-efficient compressed ledger format.
  static String exportLogsToCompressedString({
    Template? template,
    List<Template>? templates,
    required List<Log> logs,
    List<Tag> categoryTags = const [],
    List<Tag> allTags = const [],
  }) {
    final buffer = StringBuffer();

    // Map of all known templates
    final allKnownTemplates = <String, Template>{};
    if (templates != null) {
      for (final t in templates) {
        allKnownTemplates[t.id] = t;
      }
    }
    if (template != null) {
      allKnownTemplates[template.id] = template;
    }

    // Identify which templates are needed
    final usedTemplateIds = logs.map((l) => l.templateId).toSet();
    final templatesToExport = <Template>[];
    for (final id in usedTemplateIds) {
      if (allKnownTemplates.containsKey(id)) {
        templatesToExport.add(allKnownTemplates[id]!);
      }
    }
    if (templatesToExport.isEmpty) {
      if (template != null) {
        templatesToExport.add(template);
      } else if (templates != null && templates.isNotEmpty) {
        templatesToExport.addAll(templates);
      }
    }

    final defaultTemplate = templatesToExport.isNotEmpty
        ? templatesToExport.first
        : (template ??
            const Template(
              id: 'unknown',
              name: 'General',
              templateType: 'standard',
              allowsSelfGrouping: false,
              isPinnedToDashboard: false,
            ));

    // Tags mapped by template ID
    final tagsByTemplateId = <String, List<Tag>>{};
    for (final t in allTags) {
      (tagsByTemplateId[t.templateId] ??= []).add(t);
    }
    if (template != null && categoryTags.isNotEmpty) {
      tagsByTemplateId[template.id] = categoryTags;
    }

    String formatTagsForTemplate(String tId) {
      final tTags = tagsByTemplateId[tId] ?? [];
      final exportedTags = tTags.where((t) {
        final l = t.name.trim().toLowerCase();
        return l != 'imported' && l != 'repetitive';
      }).toList();
      if (exportedTags.isEmpty) return '';
      return exportedTags.map((tag) {
        final iconStr = (tag.icon != null && tag.icon!.trim().isNotEmpty) ? ' ${tag.icon!.trim()}' : '';
        return '${tag.name.trim()}$iconStr';
      }).join(', ');
    }

    // 1. Headers with category metadata and row template definitions
    if (templatesToExport.length == 1) {
      final t = templatesToExport.first;
      buffer.writeln('# Universal Ledger: ${t.name} #id:${t.id}');
      if (t.description != null && t.description!.trim().isNotEmpty) {
        buffer.writeln('# Description: ${t.description!.trim()}');
      }
      buffer.writeln('# Template: ${buildCategoryRowTemplate(t)}');
      final tagsStr = formatTagsForTemplate(t.id);
      if (tagsStr.isNotEmpty) {
        buffer.writeln('@tags: $tagsStr');
      }
    } else {
      buffer.writeln('# Universal Ledger');
      for (int i = 0; i < templatesToExport.length; i++) {
        final t = templatesToExport[i];
        buffer.writeln('# Category: ${t.name} #id:${t.id}');
        if (t.description != null && t.description!.trim().isNotEmpty) {
          buffer.writeln('# Description: ${t.description!.trim()}');
        }
        buffer.writeln('# Template: ${buildCategoryRowTemplate(t)}');
        final tagsStr = formatTagsForTemplate(t.id);
        if (tagsStr.isNotEmpty) {
          buffer.writeln('@tags: $tagsStr');
        }
        if (i < templatesToExport.length - 1) {
          buffer.writeln();
        }
      }
    }

    buffer.writeln('---');

    // 2. Entries (sorted chronologically)
    final sortedLogs = List<Log>.from(logs)..sort((a, b) => a.logTime.compareTo(b.logTime));

    final logsById = {for (final l in sortedLogs) l.id: l};
    final childrenByParentId = <String, List<Log>>{};
    final topLevelLogs = <Log>[];

    for (final log in sortedLogs) {
      if (log.parentLogId != null && logsById.containsKey(log.parentLogId)) {
        (childrenByParentId[log.parentLogId!] ??= []).add(log);
      } else {
        topLevelLogs.add(log);
      }
    }

    for (final log in topLevelLogs) {
      final t = allKnownTemplates[log.templateId] ?? defaultTemplate;
      final line = formatSingleLogLine(log: log, template: t);
      buffer.writeln(line);
      final children = childrenByParentId[log.id];
      if (children != null) {
        for (final child in children) {
          final ct = allKnownTemplates[child.templateId] ?? t;
          final childLine = formatSingleLogLine(log: child, template: ct);
          buffer.writeln('  -> $childLine');
        }
      }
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

    final durationFields = FormulaEvaluator.parseDurationNumericsFromConfig(
      template.fieldsConfigJson,
    );

    String fmtNum(int slot, double? val) {
      if (val == null) return '';
      if (durationFields[slot] == true) return DurationUtils.formatMinutes(val);
      return _formatNumber(val);
    }

    // Active numeric columns based on template configuration (up to 10)
    final numCols = <String>[];
    numCols.add(fmtNum(1, log.numeric1));
    if (_hasField(template.numeric2Label)) numCols.add(fmtNum(2, log.numeric2));
    if (_hasField(template.numeric3Label)) numCols.add(fmtNum(3, log.numeric3));
    if (_hasField(template.numeric4Label)) numCols.add(fmtNum(4, log.numeric4));
    if (_hasField(template.numeric5Label)) numCols.add(fmtNum(5, log.numeric5));
    if (_hasField(template.numeric6Label)) numCols.add(fmtNum(6, log.numeric6));
    if (_hasField(template.numeric7Label)) numCols.add(fmtNum(7, log.numeric7));
    if (_hasField(template.numeric8Label)) numCols.add(fmtNum(8, log.numeric8));
    if (_hasField(template.numeric9Label)) numCols.add(fmtNum(9, log.numeric9));
    if (_hasField(template.numeric10Label)) numCols.add(fmtNum(10, log.numeric10));

    // Tags (excluding system tags, up to 10)
    final tags = [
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

    final baseLine = parts.join('|');
    return '$baseLine #category:${template.name} #catId:${template.id} #id:${log.id}';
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

    // 3. Ensure newlines before nested child arrow indicators (-> or ↳) when on the same line
    text = text.replaceAllMapped(
      RegExp(r'([^\n\r])\s*(->|↳)\s*'),
      (m) => '${m[1]}\n${m[2]} ',
    );

    // 4. Ensure newlines before log entries starting with YYYY-MM-DD or YYYY/MM/DD
    // followed by optional time and a pipe delimiter (do not split if preceded by child arrow -> or ↳)
    text = text.replaceAllMapped(
      RegExp(r'([^\n\r>↳\s])\s*(\d{4}[-/]\d{1,2}[-/]\d{1,2}(?:\s+\d{1,2}:\d{1,2}(?::\d{1,2})?)?\s*\|)'),
      (m) => '${m[1]}\n${m[2]}',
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
    List<Log> existingLogs = const [],
    List<Template> availableTemplates = const [],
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

    final templatesById = <String, Template>{};
    final templatesByName = <String, Template>{};

    for (final t in availableTemplates) {
      templatesById[t.id] = t;
      templatesByName[t.name.trim().toLowerCase()] = t;
    }
    templatesById[template.id] = template;
    templatesByName[template.name.trim().toLowerCase()] = template;

    final detectedCategories = <String>{};
    Template? currentCategoryHeader;

    final existingLogsMap = {for (final l in existingLogs) l.id: l};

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

    int entryIndex = 0;
    LogImportCandidate? lastTopLevelCandidate;

    for (int i = 0; i < lines.length; i++) {
      var line = lines[i].trim();
      if (line.isEmpty || line.startsWith('```')) continue;

      // Handle comments & header
      if (line.startsWith('#')) {
        final lower = line.toLowerCase();
        if (lower.startsWith('# template:')) {
          // Row template definition comment, skip
          continue;
        }

        if (lower.startsWith('# universal ledger:') ||
            lower.startsWith('# category:') ||
            lower.startsWith('# ledger:')) {
          final colonIdx = line.indexOf(':');
          if (colonIdx != -1) {
            String remainder = line.substring(colonIdx + 1).trim();
            String? parsedCatId;
            final idMatch = RegExp(r'#id:([a-zA-Z0-9_\-]+)').firstMatch(remainder);
            if (idMatch != null) {
              parsedCatId = idMatch.group(1);
              remainder = remainder.replaceFirst(idMatch.group(0)!, '').trim();
            }

            final parsedName = remainder.trim();
            if (parsedName.isNotEmpty) {
              payloadCategory = parsedName;
              detectedCategories.add(parsedName);

              Template matched;
              if (parsedCatId != null && templatesById.containsKey(parsedCatId)) {
                matched = templatesById[parsedCatId]!;
              } else if (templatesByName.containsKey(parsedName.toLowerCase())) {
                matched = templatesByName[parsedName.toLowerCase()]!;
              } else {
                matched = Template(
                  id: parsedCatId ?? parsedName.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
                  name: parsedName,
                  templateType: 'standard',
                  allowsSelfGrouping: false,
                  isPinnedToDashboard: false,
                );
                templatesById[matched.id] = matched;
                templatesByName[matched.name.toLowerCase()] = matched;
              }
              currentCategoryHeader = matched;

              if (availableTemplates.isEmpty &&
                  parsedName.toLowerCase() != template.name.trim().toLowerCase()) {
                categoryMismatch = true;
                warnings.add(
                  'Data specifies category "$parsedName", but importing into "${template.name}".',
                );
              }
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
        final targetCat = currentCategoryHeader ?? template;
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
            newTagsToCreate.add(LogImportTag(name: tagName, icon: icon, templateId: targetCat.id));
            existingTagsMap[lt] = Tag(id: '', templateId: targetCat.id, name: tagName, icon: icon);
          }
        }
        continue;
      }

      // Parse log entry line
      entryIndex++;

      bool isChildEntry = false;
      if (line.startsWith('->') || line.startsWith('↳')) {
        isChildEntry = true;
        line = line.replaceFirst(RegExp(r'^(->|↳)\s*'), '').trim();
      }

      // Extract metadata tokens: #category:, #cat:, #catId:, #categoryId:, #id:
      String? entryCategoryName;
      final catMatch = RegExp(r'#(?:category|cat):([^#|]+?)(?=\s+#|$)', caseSensitive: false).firstMatch(line);
      if (catMatch != null) {
        entryCategoryName = catMatch.group(1)?.trim();
        line = line.replaceFirst(catMatch.group(0)!, '').trim();
      }

      String? entryCategoryId;
      final catIdMatch = RegExp(r'#(?:catId|categoryId):([a-zA-Z0-9_\-]+)', caseSensitive: false).firstMatch(line);
      if (catIdMatch != null) {
        entryCategoryId = catIdMatch.group(1)?.trim();
        line = line.replaceFirst(catIdMatch.group(0)!, '').trim();
      }

      String? parsedLogId;
      final idMatch = RegExp(r'#id:([a-zA-Z0-9_\-]+)').firstMatch(line);
      if (idMatch != null) {
        parsedLogId = idMatch.group(1);
        line = line.replaceFirst(idMatch.group(0)!, '').trim();
      }

      while (line.endsWith('|')) {
        line = line.substring(0, line.length - 1).trim();
      }

      // Determine entry template
      Template entryTemplate;
      if (entryCategoryId != null && templatesById.containsKey(entryCategoryId)) {
        entryTemplate = templatesById[entryCategoryId]!;
      } else if (entryCategoryName != null && templatesByName.containsKey(entryCategoryName.toLowerCase())) {
        entryTemplate = templatesByName[entryCategoryName.toLowerCase()]!;
      } else if (currentCategoryHeader != null) {
        entryTemplate = currentCategoryHeader;
      } else {
        entryTemplate = template;
      }

      detectedCategories.add(entryTemplate.name);

      final labelList = [
        entryTemplate.numeric1Label,
        entryTemplate.numeric2Label,
        entryTemplate.numeric3Label,
        entryTemplate.numeric4Label,
        entryTemplate.numeric5Label,
        entryTemplate.numeric6Label,
        entryTemplate.numeric7Label,
        entryTemplate.numeric8Label,
        entryTemplate.numeric9Label,
        entryTemplate.numeric10Label,
      ];
      final configuredSlots = <int>[];
      for (int s = 0; s < labelList.length; s++) {
        if (labelList[s] != null && labelList[s]!.trim().isNotEmpty) {
          configuredSlots.add(s + 1);
        }
      }
      if (configuredSlots.isEmpty) {
        configuredSlots.add(1);
      }
      final expectedNumericCols = configuredSlots.length;
      final entryFormulas = FormulaEvaluator.parseFormulasFromConfig(entryTemplate.fieldsConfigJson);
      final entryEditableMap = FormulaEvaluator.parseEditableFromConfig(entryTemplate.fieldsConfigJson);
      final editableSlots = configuredSlots.where((s) => entryEditableMap[s] ?? true).toList();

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

      // Extract numeric values for configured numeric fields, supporting both
      // full positional rows (including blank `||` or calculated non-editable
      // columns) and editable-only rows matching the AI import prompt.
      final startOffset = numericValues.containsKey(1) ? 1 : 0;
      final remConfigured = configuredSlots.sublist(startOffset);
      final remEditable = editableSlots
          .where((s) => !numericValues.containsKey(1) || s > 1)
          .toList();

      final scanTokens = <String>[];
      while (tokenPtr + scanTokens.length < rawTokens.length &&
          scanTokens.length < remConfigured.length) {
        final tok = rawTokens[tokenPtr + scanTokens.length];
        if (tok.isNotEmpty && _tryParseNumber(tok) == null) {
          break;
        }
        scanTokens.add(tok);
      }

      List<int> targetSlots = remConfigured;
      if (remEditable.isNotEmpty && remEditable.length < remConfigured.length) {
        if (scanTokens.length <= remEditable.length) {
          targetSlots = remEditable;
        } else if (scanTokens.length == remEditable.length + 1 &&
            scanTokens.last.isEmpty &&
            tokenPtr + scanTokens.length < rawTokens.length) {
          // Trailing empty token is an empty Tags column before Notes.
          scanTokens.removeLast();
          targetSlots = remEditable;
        }
      }

      final countToConsume =
          scanTokens.length < targetSlots.length ? scanTokens.length : targetSlots.length;
      for (int k = 0; k < countToConsume; k++) {
        final numToken = scanTokens[k];
        if (numToken.isNotEmpty) {
          final val = _tryParseNumber(numToken);
          if (val != null) {
            numericValues[targetSlots[k]] = val;
          }
        }
      }
      tokenPtr += countToConsume;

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
            if (entryTags.length < 10 && !entryTags.contains(targetName)) {
              entryTags.add(targetName);
            }
          } else if (stagedNewTagNames.contains(lt)) {
            if (entryTags.length < 10 && !entryTags.contains(cleanTagName)) {
              entryTags.add(cleanTagName);
            }
          } else {
            stagedNewTagNames.add(lt);
            newTagsToCreate.add(LogImportTag(name: cleanTagName, icon: extracted.emoji, templateId: entryTemplate.id));
            existingTagsMap[lt] = Tag(id: '', templateId: entryTemplate.id, name: cleanTagName, icon: extracted.emoji);
            if (entryTags.length < 10 && !entryTags.contains(cleanTagName)) {
              entryTags.add(cleanTagName);
            }
          }
        }
      }

      if (parsedLogId != null && existingLogsMap.containsKey(parsedLogId)) {
        final existingDbLog = existingLogsMap[parsedLogId]!;
        if (name == null || name.isEmpty) {
          name = existingDbLog.name;
        }
        for (int n = 1; n <= expectedNumericCols; n++) {
          if (n == 6 && !_hasField(entryTemplate.numeric6Label)) continue;
          if (!numericValues.containsKey(n)) {
            final val = _getExistingNumeric(existingDbLog, n);
            if (val != null) {
              numericValues[n] = val;
            }
          }
        }
        if (tagsStr == null) {
          final existingLogTags = [
            existingDbLog.tag1,
            existingDbLog.tag2,
            existingDbLog.tag3,
            existingDbLog.tag4,
            existingDbLog.tag5,
            existingDbLog.tag6,
            existingDbLog.tag7,
            existingDbLog.tag8,
            existingDbLog.tag9,
            existingDbLog.tag10,
          ].where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'imported').cast<String>().toList();
          for (final t in existingLogTags) {
            if (!entryTags.contains(t) && entryTags.length < 9) {
              entryTags.add(t);
            }
          }
        }
        notes ??= existingDbLog.string1;
      }

      // Ensure 'Imported' system tag is present and placed first (max 10 tags per schema)
      final otherTags = entryTags.where((t) => t.toLowerCase() != 'imported').toList();
      final List<String> finalTags;
      if (otherTags.length > 9) {
        finalTags = ['Imported', ...otherTags.take(9)];
      } else {
        finalTags = ['Imported', ...otherTags];
      }

      // Evaluate intra-numeric formulas
      if (entryFormulas.isNotEmpty) {
        final editableMap = FormulaEvaluator.parseEditableFromConfig(entryTemplate.fieldsConfigJson);
        entryFormulas.forEach((targetIndex, formula) {
          final isEditable = editableMap[targetIndex] ?? true;
          // Non-editable fields are strictly derived and cannot be manually overridden
          if (!isEditable || !numericValues.containsKey(targetIndex)) {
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
        templateId: entryTemplate.id,
        categoryName: entryTemplate.name,
        name: name,
        logTime: parsedDate,
        numeric1: numericValues[1],
        numeric2: numericValues[2],
        numeric3: numericValues[3],
        numeric4: numericValues[4],
        numeric5: numericValues[5],
        numeric6: numericValues[6],
        numeric7: numericValues[7],
        numeric8: numericValues[8],
        numeric9: numericValues[9],
        numeric10: numericValues[10],
        notes: notes,
        tags: finalTags,
        existingLogId: parsedLogId,
        isChild: isChildEntry,
        parentCandidateId: isChildEntry ? lastTopLevelCandidate?.id : null,
      );

      if (!isChildEntry) {
        lastTopLevelCandidate = candidate;
      }

      stagedLogs.add(candidate);
    }

    // Post-process parent candidates: set numeric6 (child count) and compute category aggregations
    final childCandidatesByParent = <String, List<LogImportCandidate>>{};
    for (final c in stagedLogs) {
      if (c.parentCandidateId != null) {
        (childCandidatesByParent[c.parentCandidateId!] ??= []).add(c);
      }
    }

    if (childCandidatesByParent.isNotEmpty) {
      for (int i = 0; i < stagedLogs.length; i++) {
        final parent = stagedLogs[i];
        final children = childCandidatesByParent[parent.id];
        if (children != null && children.isNotEmpty) {
          final parentTemplate = templatesById[parent.templateId] ?? template;
          final sameCategoryChildren = children
              .where((c) => (c.templateId ?? parentTemplate.id) == parentTemplate.id)
              .toList();

          Map<String, dynamic> aggregations = {};
          final configJson = parentTemplate.fieldsConfigJson;
          if (configJson != null && configJson.trim().isNotEmpty) {
            try {
              final decoded = jsonDecode(configJson) as Map<String, dynamic>;
              if (decoded.containsKey('aggregations') && decoded['aggregations'] is Map) {
                aggregations = Map<String, dynamic>.from(decoded['aggregations'] as Map);
              }
            } catch (_) {}
          }

          double? aggregateField(int index, List<double?> values) {
            final valid = values.whereType<double>().toList();
            if (valid.isEmpty) return null;
            final aggRule = (aggregations['numeric$index'] ?? 'SUM').toString().toUpperCase();
            switch (aggRule) {
              case 'AVG':
                return valid.reduce((a, b) => a + b) / valid.length;
              case 'MIN':
                return valid.reduce((a, b) => a < b ? a : b);
              case 'MAX':
                return valid.reduce((a, b) => a > b ? a : b);
              case 'COUNT':
                return valid.length.toDouble();
              case 'LAST':
                return valid.last;
              case 'SUM':
              default:
                return valid.reduce((a, b) => a + b);
            }
          }

          double? num1 = parent.numeric1;
          double? num2 = parent.numeric2;
          double? num3 = parent.numeric3;
          double? num4 = parent.numeric4;
          double? num5 = parent.numeric5;
          double? num6 = parent.numeric6;
          double? num7 = parent.numeric7;
          double? num8 = parent.numeric8;
          double? num9 = parent.numeric9;
          double? num10 = parent.numeric10;

          if (sameCategoryChildren.isNotEmpty && aggregations.isNotEmpty) {
            num1 = aggregateField(1, sameCategoryChildren.map((c) => c.numeric1).toList()) ?? num1;
            num2 = aggregateField(2, sameCategoryChildren.map((c) => c.numeric2).toList()) ?? num2;
            num3 = aggregateField(3, sameCategoryChildren.map((c) => c.numeric3).toList()) ?? num3;
            num4 = aggregateField(4, sameCategoryChildren.map((c) => c.numeric4).toList()) ?? num4;
            num5 = aggregateField(5, sameCategoryChildren.map((c) => c.numeric5).toList()) ?? num5;
            num6 = aggregateField(6, sameCategoryChildren.map((c) => c.numeric6).toList()) ?? num6;
            num7 = aggregateField(7, sameCategoryChildren.map((c) => c.numeric7).toList()) ?? num7;
            num8 = aggregateField(8, sameCategoryChildren.map((c) => c.numeric8).toList()) ?? num8;
            num9 = aggregateField(9, sameCategoryChildren.map((c) => c.numeric9).toList()) ?? num9;
            num10 = aggregateField(10, sameCategoryChildren.map((c) => c.numeric10).toList()) ?? num10;
          }

          stagedLogs[i] = parent.copyWith(
            numeric1: num1,
            numeric2: num2,
            numeric3: num3,
            numeric4: num4,
            numeric5: num5,
            numeric6: num6,
            numeric7: num7,
            numeric8: num8,
            numeric9: num9,
            numeric10: num10,
            childCount: children.length,
          );
        }
      }
    }

    // Chronological pass for derived formulas (including historical functions like LAST, MAX, MIN, AVG)
    // across both existing DB logs and newly imported logs in this batch.
    if (stagedLogs.isNotEmpty) {
      final indicesByTemplate = <String, List<int>>{};
      for (int i = 0; i < stagedLogs.length; i++) {
        final tid = stagedLogs[i].templateId;
        if (tid != null) {
          indicesByTemplate.putIfAbsent(tid, () => []).add(i);
        }
      }

      for (final entry in indicesByTemplate.entries) {
        final tpl = templatesById[entry.key];
        if (tpl == null) continue;
        final formulas = FormulaEvaluator.parseFormulasFromConfig(tpl.fieldsConfigJson);
        if (formulas.isEmpty) continue;

        final editableMap = FormulaEvaluator.parseEditableFromConfig(tpl.fieldsConfigJson);
        final fieldLabels = <int, String>{
          if (tpl.numeric1Label != null && tpl.numeric1Label!.trim().isNotEmpty) 1: tpl.numeric1Label!.trim(),
          if (tpl.numeric2Label != null && tpl.numeric2Label!.trim().isNotEmpty) 2: tpl.numeric2Label!.trim(),
          if (tpl.numeric3Label != null && tpl.numeric3Label!.trim().isNotEmpty) 3: tpl.numeric3Label!.trim(),
          if (tpl.numeric4Label != null && tpl.numeric4Label!.trim().isNotEmpty) 4: tpl.numeric4Label!.trim(),
          if (tpl.numeric5Label != null && tpl.numeric5Label!.trim().isNotEmpty) 5: tpl.numeric5Label!.trim(),
          if (tpl.numeric6Label != null && tpl.numeric6Label!.trim().isNotEmpty) 6: tpl.numeric6Label!.trim(),
          if (tpl.numeric7Label != null && tpl.numeric7Label!.trim().isNotEmpty) 7: tpl.numeric7Label!.trim(),
          if (tpl.numeric8Label != null && tpl.numeric8Label!.trim().isNotEmpty) 8: tpl.numeric8Label!.trim(),
          if (tpl.numeric9Label != null && tpl.numeric9Label!.trim().isNotEmpty) 9: tpl.numeric9Label!.trim(),
          if (tpl.numeric10Label != null && tpl.numeric10Label!.trim().isNotEmpty) 10: tpl.numeric10Label!.trim(),
        };

        final sortedIndices = List<int>.from(entry.value)
          ..sort((a, b) => stagedLogs[a].logTime.compareTo(stagedLogs[b].logTime));

        final modifiedExistingIds = sortedIndices
            .map((i) => stagedLogs[i].existingLogId)
            .whereType<String>()
            .toSet();
        final dbLogsForTpl = existingLogs
            .where((l) => l.templateId == entry.key && !modifiedExistingIds.contains(l.id))
            .toList();
        final batchProcessed = <LogImportCandidate>[];

        for (final idx in sortedIndices) {
          final c = stagedLogs[idx];
          final numericValues = <int, double?>{
            1: c.numeric1,
            2: c.numeric2,
            3: c.numeric3,
            4: c.numeric4,
            5: c.numeric5,
            6: c.numeric6,
            7: c.numeric7,
            8: c.numeric8,
            9: c.numeric9,
            10: c.numeric10,
          };

          final previousLogs = <dynamic>[
            ...dbLogsForTpl.where((l) => l.logTime.isBefore(c.logTime)),
            ...batchProcessed.where((prev) => prev.logTime.isBefore(c.logTime)),
          ];

          final sortedFormulaEntries = formulas.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
          for (final fEntry in sortedFormulaEntries) {
            final targetIndex = fEntry.key;
            final formula = fEntry.value;
            final isEditable = editableMap[targetIndex] ?? true;
            if (!isEditable || numericValues[targetIndex] == null) {
              final computed = FormulaEvaluator.evaluate(
                formula: formula,
                numericValues: numericValues,
                fieldLabels: fieldLabels,
                previousLogs: previousLogs,
              );
              if (computed != null) {
                numericValues[targetIndex] = computed;
              }
            }
          }

          final updated = c.copyWith(
            numeric1: numericValues[1],
            numeric2: numericValues[2],
            numeric3: numericValues[3],
            numeric4: numericValues[4],
            numeric5: numericValues[5],
            numeric6: numericValues[6],
            numeric7: numericValues[7],
            numeric8: numericValues[8],
            numeric9: numericValues[9],
            numeric10: numericValues[10],
          );
          stagedLogs[idx] = updated;
          batchProcessed.add(updated);
        }
      }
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
      detectedCategories: detectedCategories.toList(),
    );
  }

  static double? _getExistingNumeric(Log log, int index) {
    switch (index) {
      case 1:
        return log.numeric1;
      case 2:
        return log.numeric2;
      case 3:
        return log.numeric3;
      case 4:
        return log.numeric4;
      case 5:
        return log.numeric5;
      case 6:
        return log.numeric6;
      case 7:
        return log.numeric7;
      case 8:
        return log.numeric8;
      case 9:
        return log.numeric9;
      case 10:
        return log.numeric10;
      default:
        return null;
    }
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
    final trimmed = s.trim();
    if (trimmed.contains(':') || RegExp(r'\d+\s*[hm]', caseSensitive: false).hasMatch(trimmed)) {
      final dur = DurationUtils.parseDuration(trimmed);
      if (dur != null) return dur;
    }
    final cleaned = trimmed.replaceAll(RegExp(r'[\$,₹,€,£]'), '').trim();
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

  /// Exports a [goal], its metrics/targets, selectable [selectedEvaluations] status history,
  /// optional [milestoneEvaluation], and deduplicated contributing logs into an AI-friendly
  /// compact text format.
  static String exportGoalToCompressedString({
    required Goal goal,
    required Template template,
    GoalVersion? activeVersion,
    List<GoalVersion> allVersions = const [],
    List<GoalPeriodEvaluation> selectedEvaluations = const [],
    MilestoneEvaluation? milestoneEvaluation,
    bool includeTargetVersions = true,
    bool includeContributingLogs = true,
    List<Tag> categoryTags = const [],
    List<Tag> allTags = const [],
  }) {
    final buffer = StringBuffer();
    String fmtDate(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    String fmtTarget(GoalCondition cond, GoalMetricTarget t) {
      final v = t.targetValue ?? (cond == GoalCondition.atMost ? t.maxTarget ?? t.minTarget : t.minTarget ?? t.maxTarget);
      return '${cond.symbol} ${GoalMetricDefinition.formatNumber(v)}';
    }

    final metrics = GoalMetricDefinition.parseList(
      goal.metricsJson,
      fallbackTitle: goal.title,
      fallbackFormula: goal.formula,
      fallbackUnit: goal.unitLabel,
      fallbackCondition: goal.targetCondition,
    );
    final unit = goal.unitLabel?.trim();
    final unitSuffix = (unit != null && unit.isNotEmpty) ? ' $unit' : '';

    // 1. Goal Details
    buffer.writeln('=== GOAL DETAILS ===');
    buffer.writeln('Title: ${goal.title}');
    buffer.writeln('Category: ${template.name}');
    buffer.writeln('Type: ${goal.goalType}');
    if (goal.frequency != null && goal.frequency!.isNotEmpty) {
      buffer.writeln('Frequency: ${goal.frequency}');
    }
    buffer.writeln('Status: ${goal.status}');
    if (unit != null && unit.isNotEmpty) {
      buffer.writeln('Unit: $unit');
    }
    final tagFilterMode = TagFilterMode.fromString(goal.tagFilterMode);
    if (tagFilterMode != TagFilterMode.none) {
      final tags = _parseTagList(goal.tagFiltersJson);
      buffer.writeln('Tag Filter: ${tagFilterMode.label}${tags.isNotEmpty ? ' (${tags.join(', ')})' : ''}');
    }
    if (goal.notes != null && goal.notes!.trim().isNotEmpty) {
      buffer.writeln('Notes: ${goal.notes!.trim()}');
    }
    buffer.writeln('Created: ${fmtDate(goal.createdAt)}');
    buffer.writeln();

    // 2. Metrics & Active Targets
    buffer.writeln('=== GOAL METRICS & TARGETS ===');
    final activeTargets = activeVersion != null
        ? GoalMetricTarget.parseMap(
            activeVersion.metricsTargetsJson,
            fallbackTarget: activeVersion.targetValue,
            fallbackMin: activeVersion.minTarget,
            fallbackMax: activeVersion.maxTarget,
            fallbackStart: activeVersion.startValue,
          )
        : <String, GoalMetricTarget>{};

    for (final m in metrics) {
      final t = activeTargets[m.id] ?? activeTargets['default'] ?? const GoalMetricTarget();
      final cond = t.condition ?? m.targetCondition;
      final targetStr = activeVersion != null ? fmtTarget(cond, t) : 'No active target';
      final startStr = (goal.goalType == 'milestone' && (t.startValue ?? activeVersion?.startValue) != null)
          ? ' | Start: ${GoalMetricDefinition.formatNumber(t.startValue ?? activeVersion?.startValue)}$unitSuffix'
          : '';
      buffer.writeln('${m.name} | Formula: ${m.formula} | Target: $targetStr$unitSuffix$startStr');
    }
    if (activeVersion?.targetDate != null) {
      buffer.writeln('Target Date: ${fmtDate(activeVersion!.targetDate!)}');
    }
    buffer.writeln();

    // 3. Target Versions (optional)
    if (includeTargetVersions && allVersions.isNotEmpty) {
      buffer.writeln('=== TARGET VERSIONS (${allVersions.length}) ===');
      for (final v in allVersions) {
        final fromStr = fmtDate(v.effectiveFrom);
        final toStr = v.effectiveTo != null ? fmtDate(v.effectiveTo!) : 'Present';
        final vTargets = GoalMetricTarget.parseMap(
          v.metricsTargetsJson,
          fallbackTarget: v.targetValue,
          fallbackMin: v.minTarget,
          fallbackMax: v.maxTarget,
          fallbackStart: v.startValue,
        );
        final parts = metrics.map((m) {
          final t = vTargets[m.id] ?? vTargets['default'] ?? const GoalMetricTarget();
          final cond = t.condition ?? m.targetCondition;
          return '${m.name}: ${fmtTarget(cond, t)}$unitSuffix';
        }).join(', ');
        buffer.writeln('$fromStr..$toStr | $parts');
      }
      buffer.writeln();
    }

    // 4. Milestone Progress (if milestone goal)
    if (milestoneEvaluation != null) {
      buffer.writeln('=== MILESTONE PROGRESS ===');
      buffer.writeln(
        'Start: ${GoalMetricDefinition.formatNumber(milestoneEvaluation.startValue)}$unitSuffix | '
        'Current: ${GoalMetricDefinition.formatNumber(milestoneEvaluation.currentValue)}$unitSuffix | '
        'Target: ${GoalMetricDefinition.formatNumber(milestoneEvaluation.targetValue)}$unitSuffix | '
        'Progress: ${milestoneEvaluation.progressPercentage.toStringAsFixed(1)}% | '
        'Days Left: ${milestoneEvaluation.daysRemaining}',
      );
      for (final me in milestoneEvaluation.metricEvaluations) {
        final cond = me.target.condition ?? me.metric.targetCondition;
        buffer.writeln(
          '  ${me.metric.name}: ${GoalMetricDefinition.formatNumber(me.evaluatedValue)}$unitSuffix '
          '(${fmtTarget(cond, me.target)}$unitSuffix) [${me.status.name}]',
        );
      }
      buffer.writeln();
    }

    // 5. Selectable Status History (for recurring goals)
    if (selectedEvaluations.isNotEmpty) {
      buffer.writeln('=== GOAL STATUS HISTORY (${selectedEvaluations.length} periods) ===');
      for (final ev in selectedEvaluations) {
        final range = '${fmtDate(ev.period.start)}..${fmtDate(ev.period.end)}';
        final metricParts = ev.metricEvaluations.isNotEmpty
            ? ev.metricEvaluations.map((me) {
                final cond = me.target.condition ?? me.metric.targetCondition;
                return '${me.metric.name}: ${GoalMetricDefinition.formatNumber(me.evaluatedValue)}$unitSuffix (${fmtTarget(cond, me.target)}$unitSuffix, ${me.status.name})';
              }).join('; ')
            : 'Value: ${GoalMetricDefinition.formatNumber(ev.evaluatedValue)}$unitSuffix';
        buffer.writeln(
          '${ev.period.label} ($range) | ${ev.status.name} | ${(ev.progress * 100).toStringAsFixed(0)}% | '
          'Logs: ${ev.contributingLogs.length} | $metricParts',
        );
      }
      buffer.writeln();
    }

    // 6. Contributing Logs (compressed format matching normal log export)
    if (includeContributingLogs) {
      final seenIds = <String>{};
      final contributing = <Log>[];
      for (final ev in selectedEvaluations) {
        for (final l in ev.contributingLogs) {
          if (seenIds.add(l.id)) {
            contributing.add(l);
          }
        }
      }
      if (milestoneEvaluation != null) {
        for (final l in milestoneEvaluation.consideredLogs) {
          if (seenIds.add(l.id)) {
            contributing.add(l);
          }
        }
      }
      contributing.sort((a, b) => b.logTime.compareTo(a.logTime));

      buffer.writeln('=== CONTRIBUTING LOGS (${contributing.length}) ===');
      if (contributing.isEmpty) {
        buffer.writeln('(No contributing logs in selected scope)');
      } else {
        buffer.write(
          exportLogsToCompressedString(
            template: template,
            templates: [template],
            logs: contributing,
            categoryTags: categoryTags,
            allTags: allTags,
          ),
        );
      }
    }

    return buffer.toString().trimRight();
  }

  static List<String> _parseTagList(String? jsonStr) {
    if (jsonStr == null || jsonStr.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        return decoded.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
      }
    } catch (_) {}
    return const [];
  }
}
