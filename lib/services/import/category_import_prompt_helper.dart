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
      final icon = t.icon != null && t.icon!.trim().isNotEmpty ? '${t.icon} ' : '';
      return '$icon${t.name}';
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
          final icon = t.icon != null && t.icon!.trim().isNotEmpty ? '${t.icon} ' : '';
          return '$icon${t.name}';
        })
        .toSet()
        .toList();

    if (otherGlobalTags.isNotEmpty) {
      buffer.writeln('- **Other Tags in User Ledger**: ${otherGlobalTags.join(', ')}');
    }
    buffer.writeln();

    // 5. Target JSON Schema
    buffer.writeln('## Required JSON Schema Specification');
    buffer.writeln('Return ONLY a valid JSON object formatted as follows:');
    buffer.writeln('```json');
    buffer.writeln('{');
    buffer.writeln('  "version": 1,');
    buffer.writeln('  "categoryName": "${template.name}",');
    buffer.writeln('  "newTags": [');
    buffer.writeln('    { "name": "TagName", "icon": "🏷️" }');
    buffer.writeln('  ],');
    buffer.writeln('  "logs": [');
    buffer.writeln('    {');
    buffer.writeln('      "name": "Entry or Activity Title (optional)",');
    buffer.writeln('      "logTime": "YYYY-MM-DDTHH:MM:SS",');
    for (final entry in exampleFields.entries) {
      buffer.writeln('      "${entry.key}": ${entry.value},');
    }
    buffer.writeln('      "tags": ["Tag1", "Tag2"],');
    buffer.writeln('      "notes": "Any additional descriptive details or null"');
    buffer.writeln('    }');
    buffer.writeln('  ]');
    buffer.writeln('}');
    buffer.writeln('```');
    buffer.writeln();

    // 6. Strict Rules & Guidance
    buffer.writeln('## Conversion Rules & Constraints');
    buffer.writeln('1. **Date & Time**: Parse dates into ISO-8601 (`YYYY-MM-DDTHH:MM:SS` or `YYYY-MM-DD`). If specific time is not known, default to 12:00:00.');
    buffer.writeln('2. **Numeric Fields**: Strip currency symbols, units, commas, or text (e.g. convert "\$45.50" -> `45.50`, "80 kg" -> `80.0`). Set null for unrecorded fields.');
    buffer.writeln('3. **Tagging (Max 4 tags per entry)**:');
    buffer.writeln('   - Prefer using Existing Category Tags or Other Tags from above whenever appropriate.');
    buffer.writeln('   - If new tags are needed to categorize the user\'s entries, define them in the `newTags` array with a clear single emoji `icon`.');
    buffer.writeln('   - Assign up to 4 tags per log in the `tags` array (use exact names without emojis in the `tags` array).');
    buffer.writeln('   - Do not include "Imported" in tags; the application automatically attaches the `Imported` tag (⤓) to all imported entries.');
    buffer.writeln('4. **Notes**: Map qualitative remarks, comments, locations, or descriptions into the `notes` field.');
    buffer.writeln('5. **Output**: Return ONLY the JSON response inside a markdown ````json ... ```` code block. Do NOT include conversational greetings or explanations.');

    return buffer.toString();
  }
}

