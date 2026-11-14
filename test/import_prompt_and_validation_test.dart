import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/services/import/category_import_prompt_helper.dart';
import 'package:universal_ledger/services/import/log_import_validator.dart';

void main() {
  final sampleTemplate = Template(
    id: 't-food',
    name: 'Food & Dining',
    description: 'Track daily meals and restaurants',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🍽️',
    colorSeed: 0xFFFF9800,
    numeric1Label: 'Cost',
    unit1Label: '\$',
    numeric2Label: 'Calories',
    unit2Label: 'kcal',
    numeric3Label: 'Tip',
    unit3Label: '\$',
    fieldsConfigJson: jsonEncode({
      'numeric3Formula': 'numeric1 * 0.15',
    }),
    isPinnedToDashboard: false,
  );

  final catTag1 = Tag(id: 'tag-1', templateId: 't-food', name: 'Lunch', icon: '🥪');
  final catTag2 = Tag(id: 'tag-2', templateId: 't-food', name: 'Dinner', icon: '🍝');

  final globalTag1 = Tag(id: 'tag-g1', templateId: 't-gym', name: 'Cheat Meal', icon: '🍕');
  final globalTag2 = Tag(id: 'tag-g2', templateId: 't-work', name: 'Quick', icon: '⏱️');

  group('CategoryImportPromptHelper Tests', () {
    test('Generates comprehensive prompt with schema, formulas, category tags, and global tags', () {
      final prompt = CategoryImportPromptHelper.generatePrompt(
        template: sampleTemplate,
        categoryTags: [catTag1, catTag2],
        globalTags: [globalTag1, globalTag2],
      );

      // Identity & metadata
      expect(prompt, contains('Food & Dining'));
      expect(prompt, contains('🍽️'));
      expect(prompt, contains('Track daily meals and restaurants'));

      // Numeric fields & formulas
      expect(prompt, contains('`numeric1`: "Cost" (Unit: \$)'));
      expect(prompt, contains('`numeric2`: "Calories" (Unit: kcal)'));
      expect(prompt, contains('`numeric3` is calculated by formula: `numeric1 * 0.15`'));

      // Tags
      expect(prompt, contains('**Existing Category Tags**: 🥪 Lunch, 🍝 Dinner'));
      expect(prompt, contains('**Other Tags in User Ledger**: 🍕 Cheat Meal, ⏱️ Quick'));

      // JSON schema and rules
      expect(prompt, contains('"version": 1'));
      expect(prompt, contains('"categoryName": "Food & Dining"'));
      expect(prompt, contains('"newTags"'));
      expect(prompt, contains('"logs"'));
      expect(prompt, contains('Max 4 tags per entry'));
    });
  });

  group('LogImportValidator Tests', () {
    test('extractJsonString strips markdown fences and leading/trailing chatter', () {
      const rawWithFences = '''
Here is your parsed log data:
```json
{
  "version": 1,
  "categoryName": "Food & Dining",
  "logs": [
    {
      "name": "Burger Joint",
      "logTime": "2026-10-15T12:30:00Z",
      "numeric1": 15.5
    }
  ]
}
```
Hope this helps! Let me know if you need more.
''';
      final cleaned = LogImportValidator.extractJsonString(rawWithFences);
      expect(cleaned.startsWith('{'), isTrue);
      expect(cleaned.endsWith('}'), isTrue);
      expect(cleaned, isNot(contains('```')));
      expect(cleaned, isNot(contains('Hope this helps')));
    });

    test('Validates clean JSON and extracts candidates with numerics, dates, and notes', () {
      final raw = jsonEncode({
        'version': 1,
        'categoryName': 'Food & Dining',
        'newTags': [
          {'name': 'Takeout', 'icon': '🥡'},
        ],
        'logs': [
          {
            'name': 'Olive Garden',
            'logTime': '2026-10-15T19:30:00Z',
            'numeric1': 45.5,
            'numeric2': 850,
            'tags': ['Dinner', 'Takeout'],
            'notes': 'Family dinner',
          },
          {
            'name': 'Corner Bakery',
            'logTime': '2026-10-16 08:15',
            'numeric1': '12.25',
            'tags': ['Breakfast'],
            'notes': null,
          },
        ],
      });

      final result = LogImportValidator.validate(
        rawJson: raw,
        template: sampleTemplate,
        categoryTags: [catTag1, catTag2],
        globalTags: [globalTag1, globalTag2],
      );

      expect(result.isValid, isTrue);
      expect(result.fatalErrors, isEmpty);
      expect(result.stagedLogs.length, 2);

      // Log 1
      final log1 = result.stagedLogs[0];
      expect(log1.name, 'Olive Garden');
      expect(log1.numeric1, 45.5);
      expect(log1.numeric2, 850.0);
      expect(log1.notes, 'Family dinner');
      // Tags should include Dinner, Takeout, and automatically added Imported, with Imported first
      expect(log1.tags, contains('Dinner'));
      expect(log1.tags, contains('Takeout'));
      expect(log1.tags, contains('Imported'));
      expect(log1.tags.first, 'Imported');

      // Log 2
      final log2 = result.stagedLogs[1];
      expect(log2.name, 'Corner Bakery');
      expect(log2.numeric1, 12.25);
      expect(log2.logTime.year, 2026);
      expect(log2.logTime.month, 10);
      expect(log2.logTime.day, 16);
      expect(log2.tags, contains('Breakfast'));
      expect(log2.tags, contains('Imported'));
      expect(log2.tags.first, 'Imported');

      // Tags to create should include 'Takeout', 'Breakfast', and 'Imported'
      final tagNames = result.newTagsToCreate.map((t) => t.name).toList();
      expect(tagNames, contains('Takeout'));
      expect(tagNames, contains('Breakfast'));
      expect(tagNames, contains('Imported'));
      final importedTag = result.newTagsToCreate.firstWhere((t) => t.name == 'Imported');
      expect(importedTag.icon, 'file_download_outlined');

      // 'Dinner' already exists in category tags, so it must NOT be re-created
      expect(tagNames, isNot(contains('Dinner')));
    });

    test('Global user tags reuse their global icon when imported into a new category', () {
      final raw = jsonEncode({
        'version': 1,
        'categoryName': 'Food & Dining',
        'logs': [
          {
            'name': 'Fast food cheat meal',
            'logTime': '2026-10-17T13:00:00Z',
            'numeric1': 20.0,
            'tags': ['Cheat Meal'], // Exists in globalTag1 with icon 🍕
          },
        ],
      });

      final result = LogImportValidator.validate(
        rawJson: raw,
        template: sampleTemplate,
        categoryTags: [catTag1, catTag2],
        globalTags: [globalTag1, globalTag2],
      );

      expect(result.isValid, isTrue);
      final cheatTag = result.newTagsToCreate.firstWhere((t) => t.name == 'Cheat Meal');
      expect(cheatTag.icon, '🍕'); // Inherited from globalTag1
    });

    test('Enforces maximum 5 tags per log entry and preserves Imported tag', () {
      final raw = jsonEncode({
        'version': 1,
        'categoryName': 'Food & Dining',
        'logs': [
          {
            'name': 'Over-tagged entry',
            'logTime': '2026-10-18T12:00:00Z',
            'numeric1': 10.0,
            'tags': ['TagA', 'TagB', 'TagC', 'TagD', 'TagE', 'TagF'],
          },
        ],
      });

      final result = LogImportValidator.validate(
        rawJson: raw,
        template: sampleTemplate,
        categoryTags: [catTag1, catTag2],
        globalTags: [globalTag1, globalTag2],
      );

      expect(result.isValid, isTrue);
      final log = result.stagedLogs.first;
      expect(log.tags.length, 5);
      expect(log.tags, contains('Imported'));
      expect(log.tags.first, 'Imported');
      expect(result.warnings, isNotEmpty);
      expect(result.warnings.first, contains('capped at 5 tags'));
    });

    test('Handles missing or unparseable timestamps with current time fallback and warning', () {
      final raw = jsonEncode({
        'version': 1,
        'categoryName': 'Food & Dining',
        'logs': [
          {
            'name': 'Missing date log',
            'numeric1': 5.0,
          },
          {
            'name': 'Malformed date log',
            'logTime': 'invalid-date-string',
            'numeric1': 15.0,
          },
        ],
      });

      final result = LogImportValidator.validate(
        rawJson: raw,
        template: sampleTemplate,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs.length, 2);
      expect(result.warnings.length, 2);
      expect(result.stagedLogs[0].logTime, isNotNull);
      expect(result.stagedLogs[1].logTime, isNotNull);
    });

    test('Detects category name mismatch and records warning', () {
      final raw = jsonEncode({
        'version': 1,
        'categoryName': 'Workout & Fitness', // Mismatch against Food & Dining
        'logs': [
          {
            'name': 'Squat Session',
            'logTime': '2026-10-19T10:00:00Z',
            'numeric1': 100.0,
          },
        ],
      });

      final result = LogImportValidator.validate(
        rawJson: raw,
        template: sampleTemplate,
      );

      expect(result.isValid, isTrue);
      expect(result.categoryNameMismatch, isTrue);
      expect(result.payloadCategoryName, 'Workout & Fitness');
      expect(result.warnings, isNotEmpty);
      expect(result.warnings.first, contains('Workout & Fitness'));
    });

    test('Returns fatal error on invalid JSON syntax or empty logs array', () {
      final invalidSyntax = LogImportValidator.validate(
        rawJson: '{ "version": 1, "categoryName": incomplete',
        template: sampleTemplate,
      );
      expect(invalidSyntax.isValid, isFalse);
      expect(invalidSyntax.fatalErrors.first, contains('Malformed JSON'));

      final emptyLogs = LogImportValidator.validate(
        rawJson: jsonEncode({'version': 1, 'categoryName': 'Food & Dining', 'logs': []}),
        template: sampleTemplate,
      );
      expect(emptyLogs.isValid, isFalse);
      expect(emptyLogs.fatalErrors.first, contains('empty'));
    });
  });
}
