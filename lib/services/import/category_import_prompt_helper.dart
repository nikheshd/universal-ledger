import '../../database/database.dart';
import '../../utils/formula_evaluator.dart';

/// Helper responsible for generating category-specific AI prompts.
///
/// Tailors the prompt with the exact category schema, units, intra-numeric formulas,
/// existing category tags, and global user tags so that external LLMs produce
/// strictly formatted, deduplicated JSON ready for import into Universal Ledger.
class CategoryImportPromptHelper {
  /// Generates a comprehensive AI migration prompt covering ALL categories in [templates].
  static String generateMultiCategoryPrompt({
    required List<Template> templates,
    List<Tag> allTags = const [],
  }) {
    final buffer = StringBuffer();

    // 1. Role and Target
    buffer.writeln('# AI Data Importer for Universal Ledger (All Categories)');
    buffer.writeln();
    buffer.writeln('You are an expert data migration assistant. Your job is to convert unstructured or semi-structured user data (spreadsheets, SMS receipts, journal entries, CSV exports, or notes) into a strict token-efficient text ledger payload matching the user\'s categories below.');
    buffer.writeln();

    // 2. Categories Specifications
    buffer.writeln('## Available Categories & Schemas');
    buffer.writeln();

    for (final template in templates) {
      final iconStr = (template.icon != null && template.icon!.trim().isNotEmpty) ? '${template.icon!} ' : '';
      buffer.writeln('### Category: $iconStr${template.name} (#id:${template.id})');
      if (template.description != null && template.description!.trim().isNotEmpty) {
        buffer.writeln('- **Description**: ${template.description!.trim()}');
      }

      // Fields
      final activeFields = <String>[];
      final activeLabels = <String>[];
      final numLabels = [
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
      final unitLabels = [
        template.unit1Label,
        template.unit2Label,
        template.unit3Label,
        template.unit4Label,
        template.unit5Label,
        template.unit6Label,
        template.unit7Label,
        template.unit8Label,
        template.unit9Label,
        template.unit10Label,
      ];
      final formulas = FormulaEvaluator.parseFormulasFromConfig(template.fieldsConfigJson);
      final editableMap = FormulaEvaluator.parseEditableFromConfig(template.fieldsConfigJson);
      final durationMap = FormulaEvaluator.parseDurationNumericsFromConfig(template.fieldsConfigJson);

      for (int i = 0; i < numLabels.length; i++) {
        final l = numLabels[i];
        if (l != null && l.trim().isNotEmpty) {
          final isDuration = durationMap[i + 1] == true;
          final u = isDuration
              ? ' (Duration: h:mm or total minutes, e.g. 1:30 or 90)'
              : ((unitLabels[i] != null && unitLabels[i]!.trim().isNotEmpty)
                  ? ' (Unit: ${unitLabels[i]!.trim()})'
                  : '');
          final isEditable = editableMap[i + 1] ?? true;
          final formula = formulas[i + 1];
          final editTag = !isEditable
              ? ' [NON-EDITABLE: Auto-calculated${formula != null ? ' via `$formula`' : ''}]'
              : '';
          activeFields.add('- `numeric${i + 1}`: "$l"$u$editTag');
          if (isEditable) {
            activeLabels.add(l.trim());
          }
        }
      }
      if (activeFields.isEmpty) {
        buffer.writeln('- Fields: None configured (default value)');
        activeLabels.add('Amount');
      } else {
        buffer.writeln('- **Numeric Fields**:');
        for (final f in activeFields) {
          buffer.writeln('  $f');
        }
      }

      // Row format
      final numCols = activeLabels.join('|');
      buffer.writeln('- **Row Template**: `Date [HH:MM]|Title|$numCols|Tags|Notes`');
      if (editableMap.values.any((e) => e == false)) {
        buffer.writeln('  *(Note: Non-editable fields are derived automatically by formula and cannot be manually edited or entered).*');
      }

      // Tags for this category
      final catTags = allTags.where((t) => t.templateId == template.id).toList();
      if (catTags.isNotEmpty) {
        final tagNames = catTags.map((t) => t.icon != null && t.icon!.trim().isNotEmpty ? '${t.name} ${t.icon}' : t.name).join(', ');
        buffer.writeln('- **Category Tags**: $tagNames');
      }

      final tagDescriptions = FormulaEvaluator.parseTagDescriptionsFromConfig(template.fieldsConfigJson);
      if (tagDescriptions.isNotEmpty) {
        buffer.writeln('- **Tag Slot Guidelines**:');
        tagDescriptions.forEach((slot, desc) {
          buffer.writeln('  - Tag $slot: $desc');
        });
      }
      buffer.writeln();
    }

    // 3. Output Format & Examples
    buffer.writeln('## Compressed Format Specification');
    buffer.writeln('Do NOT return JSON. Do NOT use braces { }, quotes " \', or = signs.');
    buffer.writeln('Output each log entry on a single line separated by pipes `|`:');
    buffer.writeln('`Date [HH:MM]|Title|NumericValues|Tags|Notes #category:CategoryName #catId:CategoryId`');
    buffer.writeln();
    buffer.writeln('### One-Click Copy Requirement:');
    buffer.writeln('Always wrap the entire output in a single markdown text code block (```text ... ```) so that the user can copy all data with one tap.');
    buffer.writeln('Output ONLY this code block. Do NOT include any commentary outside the code block.');
    buffer.writeln('If the output is too large for the clipboard limit, provide it as a downloadable `.txt` file instead (using the exact same format).');
    buffer.writeln();
    buffer.writeln('### Example Multi-Category Output:');
    buffer.writeln('```text');
    buffer.writeln('# Universal Ledger');
    if (templates.isNotEmpty) {
      for (final t in templates.take(3)) {
        buffer.writeln('# Category: ${t.name} #id:${t.id}');
      }
      buffer.writeln('---');
      for (final t in templates.take(3)) {
        buffer.writeln('2026-11-18 12:30|Sample ${t.name} Entry|45.5|Tag1|Sample note #category:${t.name} #catId:${t.id}');
      }
    } else {
      buffer.writeln('---');
      buffer.writeln('2026-11-18 12:30|Sample Entry|45.5|Tag1|Sample note');
    }
    buffer.writeln('```');
    buffer.writeln();

    // 4. Strict Rules & Guidance
    buffer.writeln('## Rules & Instructions:');
    buffer.writeln('1. **Assign Category per Line**: Include `#category:CategoryName #catId:CategoryId` at the end of every log row so the app routes each entry to its exact category.');
    buffer.writeln('2. **Shrink & Compress**: Use plain pipes `|` without extra spaces around them. Omit trailing empty pipes if notes or tags are empty.');
    buffer.writeln('3. **Date & Time**: Format as `YYYY-MM-DD` or `YYYY-MM-DD HH:MM`. If specific time is not known, just provide `YYYY-MM-DD`.');
    buffer.writeln('4. **Grouped / Nested Logs**: Indent child logs beneath a parent with `  -> `:');
    buffer.writeln('   `2026-11-18 12:00|Parent Entry|100|Tag|Note #category:CategoryName #catId:CategoryId`');
    buffer.writeln('   `  -> 2026-11-18 12:05|Child Sub-Entry|20|Tag|Detail #category:CategoryName #catId:CategoryId`');
    buffer.writeln('5. **Numerics**: Plain numbers only (e.g. 45.5, not \$45.50 or 45.5kg). Leave empty if not recorded.');
    buffer.writeln('6. **Tags & Icons**: Use existing tags when fitting, or introduce new emojis on tags (e.g. `Tag 🏷️`). Do not add "Imported" tag.');
    buffer.writeln('7. **Single Code Block**: Output must be exclusively within a single ```text code block.');
    buffer.writeln('8. **Tag Slot Guidelines**: When tag slot guidelines are provided, output tags strictly in the designated slot order.');

    return buffer.toString();
  }

  /// Generates a complete AI prompt tailored for [template].
  ///
  /// [categoryTags] contains tags belonging to this category.
  /// [globalTags] contains tags across the user's other categories to encourage reuse.
  static String generatePrompt({
    required Template template,
    List<Tag> categoryTags = const [],
    List<Tag> globalTags = const [],
  }) {
    final buffer = StringBuffer();

    // 1. Role and Target
    buffer.writeln('# AI Data Importer for "${template.name}" in Universal Ledger');
    buffer.writeln();
    buffer.writeln('You are an expert data migration assistant. Your job is to convert unstructured or semi-structured user data (spreadsheets, SMS receipts, journal entries, CSV exports, or notes) into a strict JSON payload matching the category schema below.');
    buffer.writeln();

    // 2. Category Specification
    buffer.writeln('## Category Information');
    buffer.writeln('- **Category Name**: ${template.name}');
    if (template.icon != null && template.icon!.trim().isNotEmpty) {
      buffer.writeln('- **Icon**: ${template.icon}');
    }
    if (template.description != null && template.description!.trim().isNotEmpty) {
      buffer.writeln('- **Description**: ${template.description!.trim()}');
    }
    buffer.writeln();

    // 3. Numeric Fields Schema
    final activeNumericFields = <String>[];
    final exampleFields = <String, dynamic>{};
    final formulas = FormulaEvaluator.parseFormulasFromConfig(template.fieldsConfigJson);
    final editableMap = FormulaEvaluator.parseEditableFromConfig(template.fieldsConfigJson);
    final durationMap = FormulaEvaluator.parseDurationNumericsFromConfig(template.fieldsConfigJson);

    void checkField(int index, String? label, String? unit) {
      if (label != null && label.trim().isNotEmpty) {
        final isDuration = durationMap[index] == true;
        final unitStr = isDuration
            ? ' (Duration: h:mm or total minutes, e.g. 1:30 or 90)'
            : ((unit != null && unit.trim().isNotEmpty) ? ' (Unit: $unit)' : '');
        final isEditable = editableMap[index] ?? true;
        final formula = formulas[index];
        final editTag = !isEditable
            ? ' [NON-EDITABLE: Auto-calculated${formula != null ? ' via `$formula`' : ''}]'
            : '';
        activeNumericFields.add('- `numeric$index`: "$label"$unitStr$editTag');
        exampleFields['numeric$index'] = index == 1 ? 45.5 : (index == 2 ? 10.0 : 0.0);
      }
    }

    checkField(1, template.numeric1Label, template.unit1Label);
    checkField(2, template.numeric2Label, template.unit2Label);
    checkField(3, template.numeric3Label, template.unit3Label);
    checkField(4, template.numeric4Label, template.unit4Label);
    checkField(5, template.numeric5Label, template.unit5Label);
    checkField(6, template.numeric6Label, template.unit6Label);
    checkField(7, template.numeric7Label, template.unit7Label);
    checkField(8, template.numeric8Label, template.unit8Label);
    checkField(9, template.numeric9Label, template.unit9Label);
    checkField(10, template.numeric10Label, template.unit10Label);

    buffer.writeln('## Configured Numeric Fields');
    if (activeNumericFields.isEmpty) {
      buffer.writeln('- `numeric1`: "${template.name}" value (Unit: none configured)');
      exampleFields['numeric1'] = 10.0;
    } else {
      for (final field in activeNumericFields) {
        buffer.writeln(field);
      }
    }

    // Formulas
    if (formulas.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('### Configured Formulas:');
      formulas.forEach((index, formula) {
        final isEditable = editableMap[index] ?? true;
        final nonEditNote = !isEditable ? ' [NON-EDITABLE: strictly derived]' : '';
        buffer.writeln('- `numeric$index` is calculated by formula: `$formula`$nonEditNote');
      });
      buffer.writeln('*(Provide the raw input numeric values; non-editable fields are derived automatically and cannot be manually modified).*');
    }
    buffer.writeln();

    // 4. Tags
    buffer.writeln('## Available Tags');

    final categoryTagList = categoryTags.map((t) {
      if (t.icon != null && t.icon!.trim().isNotEmpty) {
        return '${t.name} (${t.icon})';
      }
      return t.name;
    }).toList();

    if (categoryTagList.isNotEmpty) {
      buffer.writeln('- **Existing Category Tags**: ${categoryTagList.join(', ')}');
    } else {
      buffer.writeln('- **Existing Category Tags**: None yet');
    }

    // Exclude category tags from global tags to prevent duplicates in list
    final categoryTagNames = categoryTags.map((t) => t.name.trim().toLowerCase()).toSet();
    final otherGlobalTags = globalTags
        .where((t) => !categoryTagNames.contains(t.name.trim().toLowerCase()))
        .map((t) {
          if (t.icon != null && t.icon!.trim().isNotEmpty) {
            return '${t.name} (${t.icon})';
          }
          return t.name;
        })
        .toSet()
        .toList();

    if (otherGlobalTags.isNotEmpty) {
      buffer.writeln('- **Other Tags in User Ledger**: ${otherGlobalTags.join(', ')}');
    }

    final tagDescriptions = FormulaEvaluator.parseTagDescriptionsFromConfig(template.fieldsConfigJson);
    if (tagDescriptions.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('### Tag Slot Guidelines:');
      buffer.writeln('Assign tags strictly in this slot order:');
      tagDescriptions.forEach((slot, desc) {
        buffer.writeln('- Tag $slot: $desc');
      });
    }
    buffer.writeln();

    // 5. Target Schema & Format
    final activeNumLabels = <String>[];
    final activeNumExamples = <String>[];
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
        final isEditable = editableMap[i + 1] ?? true;
        if (isEditable) {
          activeNumLabels.add(l.trim());
          activeNumExamples.add(i == 0 ? '45.5' : (i == 1 ? '10' : '5'));
        }
      }
    }
    if (activeNumLabels.isEmpty) {
      activeNumLabels.add('Amount');
      activeNumExamples.add('45.5');
    }
    final numColumnsExample = activeNumLabels.join('|');
    final numValuesExample = activeNumExamples.join('|');

    buffer.writeln('## Compressed Format Specification');
    buffer.writeln('Do NOT return JSON. Do NOT use braces { }, quotes " \', or = signs.');
    buffer.writeln('Shrink and compress the data: do NOT add extra spaces around pipes or commas, and omit trailing empty pipes.');
    buffer.writeln('Output each log entry on a single line separated by pipes `|`:');
    buffer.writeln('`Date [HH:MM]|Title|$numColumnsExample|Tags|Notes`');
    buffer.writeln();
    buffer.writeln('### One-Click Copy Requirement:');
    buffer.writeln('Always wrap the entire output in a single markdown text code block (```text ... ```) so that the user can copy all data with one tap using the chat UI\'s "Copy code" button.');
    buffer.writeln('Output ONLY this code block. Do NOT include any text, greetings, explanations, or commentary outside the code block.');
    buffer.writeln();
    buffer.writeln('### Example Output:');
    buffer.writeln('```text');
    buffer.writeln('# Universal Ledger: ${template.name} #id:${template.id}');
    buffer.writeln('# Template: Date [HH:MM]|Title|$numColumnsExample|Tags|Notes');
    buffer.writeln('@tags: Tag1 🏷️, Tag2 📊');
    buffer.writeln('---');
    buffer.writeln('2026-11-15 13:30|Sample Entry|$numValuesExample|Tag1,Tag2|Optional notes #category:${template.name} #catId:${template.id} #id:existing-id-123');
    buffer.writeln('  -> 2026-11-15 13:35|Sub-entry|$numValuesExample|Tag1|Sublog detail #category:${template.name} #catId:${template.id}');
    buffer.writeln('2026-11-15|Another Log|$numValuesExample|Tag1 #category:${template.name} #catId:${template.id}');
    buffer.writeln('```');
    buffer.writeln();

    // 6. Strict Rules & Guidance
    buffer.writeln('## Rules & Instructions:');
    buffer.writeln('1. **Shrink & Compress**: Use plain pipes `|` without extra spaces around them. Do not add unnecessary whitespace or blank lines. Omit trailing empty pipes if notes or tags are empty.');
    buffer.writeln('2. **Date & Time**: Format as `YYYY-MM-DD` or `YYYY-MM-DD HH:MM`. If specific time is not known, just provide `YYYY-MM-DD`.');
    buffer.writeln('3. **Modifying Existing Logs (Complete Replacement)**: If editing previously exported logs, keep the `#id:<logId>` token at the end of the line. Universal Ledger updates the existing entry in place instead of creating duplicates. **The new imported log replaces the old log completely**: if an existing parent log is imported without child sub-logs (`  -> `), it is converted into a normal standalone log and its previous child logs are detached. If creating a brand new log, simply omit `#id:`.');
    buffer.writeln('4. **Grouped / Nested Logs**: To create or maintain grouped child sub-logs under a parent log, place child lines directly beneath the parent line, indented with `  -> `:');
    buffer.writeln('   `2026-11-15 12:00|Parent Log|...`');
    buffer.writeln('   `  -> 2026-11-15 12:05|Child Sub-Log 1|...`');
    buffer.writeln('   `  -> 2026-11-15 12:10|Child Sub-Log 2|...`');
    buffer.writeln('   If modifying an existing parent log and you want to keep its child sub-logs, you must include the child lines under it (using their `#id:<childId>` if existing). Any child logs omitted from the parent will be detached.');
    buffer.writeln('   **Hierarchy limit**: A parent log cannot be a child log to another log (maximum 1 level of nesting: parent -> child; no recursive or multi-level nesting).');
    buffer.writeln('5. **Multi-Category Import & Export**: You can export and import logs across multiple categories in one payload. Each category has its header with `# Category: <Name> #id:<id>` and `# Template: Date [HH:MM]|Title|<Columns>|Tags|Notes` and `@tags: ...` at the top. Each log entry line specifies its category via `#category:<Name> #catId:<id>`.');
    buffer.writeln('6. **Numerics**: Plain numbers only (e.g. 45.5, not \$45.50 or 45.5kg). Leave empty if not recorded. Categories support up to 10 numeric slots.');
    buffer.writeln('7. **Tags & Icons**:');
    buffer.writeln('   - **Existing tags**: Use the existing tags listed above whenever they fit the data. Use their plain name in the data rows (e.g. `Completed`, `Favourite`), because the app already has their icons configured.');
    buffer.writeln('   - **Creating new tags with icons**: You are strongly encouraged to categorize entries with relevant new tags and matching emojis! You can declare them at the top on `@tags: TagName Emoji` (e.g. `@tags: Action 💥, Multiplayer 👥`), or include them directly in the entries (e.g. `Multiplayer 👥` or `👥 Multiplayer`). The app will automatically extract the emoji and create the new tag with its icon for this category! Supports up to 10 tags per entry.');
    buffer.writeln('   - Do not include "Imported" tag; the app automatically tags all imported logs.');
    buffer.writeln('8. **Notes**: Any extra context, comments, or remarks. Omit trailing pipe if notes are empty.');
    buffer.writeln('9. **Single Code Block**: Output must be exclusively within a single ```text code block for easy one-click copying. If the output is too large for the clipboard limit, provide it as a downloadable `.txt` file instead (using the exact same format).');

    return buffer.toString();
  }
}

