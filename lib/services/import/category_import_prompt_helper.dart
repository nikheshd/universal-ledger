import '../../database/database.dart';
import '../../utils/formula_evaluator.dart';

/// Helper responsible for generating category-specific AI prompts.
///
/// Tailors the prompt with the exact category schema, units, intra-numeric formulas,
/// existing category tags, and global user tags so that external LLMs produce
/// strictly formatted, deduplicated JSON ready for import into Universal Ledger.
class CategoryImportPromptHelper {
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

    void checkField(int index, String? label, String? unit) {
      if (label != null && label.trim().isNotEmpty) {
        final unitStr = (unit != null && unit.trim().isNotEmpty) ? ' (Unit: $unit)' : '';
        activeNumericFields.add('- `numeric$index`: "$label"$unitStr');
        exampleFields['numeric$index'] = index == 1 ? 45.5 : (index == 2 ? 10.0 : 0.0);
      }
    }

    checkField(1, template.numeric1Label, template.unit1Label);
    checkField(2, template.numeric2Label, template.unit2Label);
    checkField(3, template.numeric3Label, template.unit3Label);
    checkField(4, template.numeric4Label, template.unit4Label);
    checkField(5, template.numeric5Label, template.unit5Label);
    checkField(6, template.numeric6Label, template.unit6Label);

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
    final formulas = FormulaEvaluator.parseFormulasFromConfig(template.fieldsConfigJson);
    if (formulas.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('### Configured Formulas:');
      formulas.forEach((index, formula) {
        buffer.writeln('- `numeric$index` is calculated by formula: `$formula`');
      });
      buffer.writeln('*(Prioritize providing the raw input numeric values so the app can compute or verify the formula).*');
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
    ];
    for (int i = 0; i < labels.length; i++) {
      final l = labels[i];
      if (l != null && l.trim().isNotEmpty) {
        activeNumLabels.add(l.trim());
        activeNumExamples.add(i == 0 ? '45.5' : (i == 1 ? '10' : '5'));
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
    buffer.writeln('# Universal Ledger: ${template.name}');
    buffer.writeln('@tags: Tag1 🏷️, Tag2 📊');
    buffer.writeln('---');
    buffer.writeln('2026-11-15 13:30|Sample Entry|$numValuesExample|Tag1,Tag2|Optional notes');
    buffer.writeln('2026-11-15|Another Log|$numValuesExample|Tag1');
    buffer.writeln('```');
    buffer.writeln();

    // 6. Strict Rules & Guidance
    buffer.writeln('## Rules & Instructions:');
    buffer.writeln('1. **Shrink & Compress**: Use plain pipes `|` without extra spaces around them. Do not add unnecessary whitespace or blank lines. Omit trailing empty pipes if notes or tags are empty.');
    buffer.writeln('2. **Date & Time**: Format as `YYYY-MM-DD` or `YYYY-MM-DD HH:MM`. If specific time is not known, just provide `YYYY-MM-DD`.');
    buffer.writeln('3. **Numerics**: Plain numbers only (e.g. 45.5, not \$45.50 or 45.5kg). Leave empty if not recorded.');
    buffer.writeln('4. **Tags & Icons**:');
    buffer.writeln('   - **Existing tags**: Use the existing tags listed above whenever they fit the data. Use their plain name in the data rows (e.g. `Completed`, `Favourite`), because the app already has their icons configured.');
    buffer.writeln('   - **Creating new tags with icons**: You are strongly encouraged to categorize entries with relevant new tags and matching emojis! You can declare them at the top on `@tags: TagName Emoji` (e.g. `@tags: Action 💥, Multiplayer 👥`), or include them directly in the entries (e.g. `Multiplayer 👥` or `👥 Multiplayer`). The app will automatically extract the emoji and create the new tag with its icon for this category!');
    buffer.writeln('   - Do not include "Imported" tag; the app automatically tags all imported logs.');
    buffer.writeln('5. **Notes**: Any extra context, comments, or remarks. Omit trailing pipe if notes are empty.');
    buffer.writeln('6. **Single Code Block**: Output must be exclusively within a single ```text code block for easy one-click copying.');

    return buffer.toString();
  }
}

