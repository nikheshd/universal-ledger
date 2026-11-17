import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/services/import/category_import_prompt_helper.dart';
import 'package:universal_ledger/services/import/compact_import_export_service.dart';
import 'package:universal_ledger/services/import/log_import_models.dart';

void main() {
  final testTemplate = Template(
    id: 't-finance',
    name: 'Finance',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '💰',
    colorSeed: 0xFF4CAF50,
    numeric1Label: 'Expense',
    unit1Label: '₹',
    displayFormat: '[Expense] [₹]',
    isPinnedToDashboard: false,
  );

  group('Compact Export Tests', () {
    test('exportLogsToCompressedString produces ultra-compact output without extra whitespaces, comments, or redundant lines', () {
      final logs = [
        Log(
          id: 'l1',
          templateId: 't-finance',
          name: 'Morning Coffee',
          numeric1: 25.5,
          tag1: 'Coffee',
          tag2: 'Breakfast',
          string1: 'At downtown cafe',
          logTime: DateTime(2026, 11, 15, 9, 30),
          createdAt: DateTime(2026, 11, 15, 9, 30),
          updatedAt: DateTime(2026, 11, 15, 9, 30),
        ),
        Log(
          id: 'l2',
          templateId: 't-finance',
          name: 'Bus Ticket',
          numeric1: 15.0,
          tag1: null,
          string1: null,
          logTime: DateTime(2026, 11, 15, 10, 0),
          createdAt: DateTime(2026, 11, 15, 10, 0),
          updatedAt: DateTime(2026, 11, 15, 10, 0),
        ),
      ];

      final tags = [
        Tag(id: 't1', templateId: 't-finance', name: 'Coffee', icon: '☕'),
        Tag(id: 't2', templateId: 't-finance', name: 'Breakfast', icon: '🥐'),
        Tag(id: 't3', templateId: 't-finance', name: 'Transit', icon: '🚌'),
      ];

      final exported = CompactImportExportService.exportLogsToCompressedString(
        template: testTemplate,
        logs: logs,
        categoryTags: tags,
      );

      // Verify no comments like # Exported: or # Total:
      expect(exported.contains('# Exported:'), isFalse);
      expect(exported.contains('# Total:'), isFalse);

      // Verify tags are declared on a single compact @tags: line
      expect(exported.contains('@tags: Coffee ☕, Breakfast 🥐, Transit 🚌'), isTrue);
      expect(exported.contains('@tag:'), isFalse);

      // Verify log lines are tightly formatted with '|' without spaces around pipes
      expect(exported.contains('2026-11-15 09:30|Morning Coffee|25.5|Coffee,Breakfast|At downtown cafe'), isTrue);

      // Verify trailing empty fields are omitted (Bus Ticket has no tags and no notes)
      expect(exported.contains('2026-11-15 10:00|Bus Ticket|15'), isTrue);
      expect(exported.contains('2026-11-15 10:00|Bus Ticket|15||'), isFalse);

      // Verify round-trip parsing of the exported compact text
      final parsed = CompactImportExportService.parseCompressedFormat(
        rawText: exported,
        template: testTemplate,
        categoryTags: tags,
      );

      expect(parsed.isValid, isTrue);
      expect(parsed.stagedLogs.length, equals(2));
      expect(parsed.stagedLogs[0].name, equals('Morning Coffee'));
      expect(parsed.stagedLogs[0].numeric1, equals(25.5));
      expect(parsed.stagedLogs[0].tags, equals(['Imported', 'Coffee', 'Breakfast']));
      expect(parsed.stagedLogs[0].notes, equals('At downtown cafe'));

      expect(parsed.stagedLogs[1].name, equals('Bus Ticket'));
      expect(parsed.stagedLogs[1].numeric1, equals(15.0));
      expect(parsed.stagedLogs[1].tags, equals(['Imported']));
      expect(parsed.stagedLogs[1].notes, isNull);
    });
  });

  group('Import AI Prompt Tests', () {
    test('generatePrompt instructs AI to shrink data and wrap in a text code block for easy one-click copying', () {
      final prompt = CategoryImportPromptHelper.generatePrompt(
        template: testTemplate,
        categoryTags: [
          Tag(id: 't1', templateId: 't-finance', name: 'Food', icon: '🥪'),
        ],
      );

      // Verify instructions to shrink/compress data
      expect(prompt.contains('Shrink and compress the data'), isTrue);
      expect(prompt.contains('do NOT add extra spaces around pipes'), isTrue);

      // Verify instruction to wrap in text code block
      expect(prompt.contains('markdown text code block (```text ... ```)'), isTrue);
      expect(prompt.contains('chat UI\'s "Copy code" button'), isTrue);

      // Verify example output uses ```text code block
      expect(prompt.contains('```text'), isTrue);
      expect(prompt.contains('# Universal Ledger: Finance'), isTrue);
      expect(prompt.contains('@tags: Tag1 🏷️, Tag2 📊'), isTrue);
      expect(prompt.contains('Date [HH:MM]|Title|Expense|Tags|Notes'), isTrue);
    });
  });

  group('Markdown Code Block Parsing Tests', () {
    test('parseCompressedFormat seamlessly parses payload enclosed in markdown ```text ... ``` code fence', () {
      const rawWithFences = '''
```text
# Universal Ledger: Finance
@tags: Dining 🍽️, Grocery 🛒
---
2026-11-15 13:00|Lunch Special|45.5|Dining|Near office
2026-11-15 18:30|Supermarket|120|Grocery|Weekly staples
```
''';

      final result = CompactImportExportService.parseCompressedFormat(
        rawText: rawWithFences,
        template: testTemplate,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs.length, equals(2));
      expect(result.stagedLogs[0].name, equals('Lunch Special'));
      expect(result.stagedLogs[0].numeric1, equals(45.5));
      expect(result.stagedLogs[0].tags, equals(['Imported', 'Dining']));
      expect(result.stagedLogs[0].notes, equals('Near office'));

      expect(result.stagedLogs[1].name, equals('Supermarket'));
      expect(result.stagedLogs[1].numeric1, equals(120.0));
      expect(result.stagedLogs[1].tags, equals(['Imported', 'Grocery']));
      expect(result.stagedLogs[1].notes, equals('Weekly staples'));

      // Verify new tags extracted from @tags:
      expect(result.newTagsToCreate.length, equals(2));
      expect(result.newTagsToCreate[0].name, equals('Dining'));
      expect(result.newTagsToCreate[0].icon, equals('🍽️'));
      expect(result.newTagsToCreate[1].name, equals('Grocery'));
      expect(result.newTagsToCreate[1].icon, equals('🛒'));
    });

    test('parseCompressedFormat maintains backward compatibility with space-padded pipes and @tag lines', () {
      const rawLegacy = '''
# Universal Ledger: Finance
@tag: Coffee ☕
@tag: Snacks 🍪
---
2026-11-15 09:15 | Morning Latte | 35.0 | Coffee | Oat milk
2026-11-15 16:00 | Evening Cookie | 12.5 | Snacks |
''';

      final result = CompactImportExportService.parseCompressedFormat(
        rawText: rawLegacy,
        template: testTemplate,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs.length, equals(2));
      expect(result.stagedLogs[0].name, equals('Morning Latte'));
      expect(result.stagedLogs[0].numeric1, equals(35.0));
      expect(result.stagedLogs[0].tags, equals(['Imported', 'Coffee']));
      expect(result.stagedLogs[0].notes, equals('Oat milk'));

      expect(result.stagedLogs[1].name, equals('Evening Cookie'));
      expect(result.stagedLogs[1].numeric1, equals(12.5));
      expect(result.stagedLogs[1].tags, equals(['Imported', 'Snacks']));
    });

    test('parseCompressedFormat extracts leading emojis from tag tokens and matches existing tags without creating duplicates', () {
      final existingTags = [
        Tag(id: 't-comp', templateId: 't-finance', name: 'Completed', icon: '✅'),
        Tag(id: 't-fav', templateId: 't-finance', name: 'Favourite', icon: '⭐'),
        Tag(id: 't-adv', templateId: 't-finance', name: 'Adventure'),
        Tag(id: 't-sht', templateId: 't-finance', name: 'Shooter'),
      ];

      const rawInput = '''
2026-08-09|007 First Light|15|✅ Completed,⭐ Favourite,Adventure,Shooter
''';

      final result = CompactImportExportService.parseCompressedFormat(
        rawText: rawInput,
        template: testTemplate,
        categoryTags: existingTags,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs.length, equals(1));
      // Tags should be mapped to the clean existing tag names, never creating "✅ Completed" or "⭐ Favourite" duplicates
      expect(result.stagedLogs[0].tags, equals(['Imported', 'Completed', 'Favourite', 'Adventure', 'Shooter']));
      // No duplicate new tags should be created!
      expect(result.newTagsToCreate, isEmpty);

      // Verify toLog preserves all 5 tags into tag1..tag5
      final log = result.stagedLogs[0].toLog('t-finance');
      expect(log.tag1, equals('Imported'));
      expect(log.tag2, equals('Completed'));
      expect(log.tag3, equals('Favourite'));
      expect(log.tag4, equals('Adventure'));
      expect(log.tag5, equals('Shooter'));

      // Verify fromLog reconstructs all 5 tags
      final reconstructed = LogImportCandidate.fromLog(log);
      expect(reconstructed.tags, equals(['Imported', 'Completed', 'Favourite', 'Adventure', 'Shooter']));
    });

    test('parseCompressedFormat caps at 10 tags total with Imported first and preserves up to 9 custom tags', () {
      const rawInput = '''
2026-08-09|007 First Light|15|T1,T2,T3,T4,T5,T6,T7,T8,T9,T10,T11
''';

      final result = CompactImportExportService.parseCompressedFormat(
        rawText: rawInput,
        template: testTemplate,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs[0].tags.length, equals(10));
      expect(result.stagedLogs[0].tags[0], equals('Imported'));
      expect(result.stagedLogs[0].tags.sublist(1), equals(['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'T8', 'T9']));
      final log = result.stagedLogs[0].toLog('t-finance');
      expect(log.tag1, equals('Imported'));
      expect(log.tag2, equals('T1'));
      expect(log.tag10, equals('T9'));
    });

    test('parseCompressedFormat creates new clean tag and extracts icon when an unknown tag has a leading emoji', () {
      const rawInput = '''
2026-08-09|007 First Light|15|🔥 Hardcore
''';

      final result = CompactImportExportService.parseCompressedFormat(
        rawText: rawInput,
        template: testTemplate,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs[0].tags, equals(['Imported', 'Hardcore']));
      expect(result.newTagsToCreate.length, equals(1));
      expect(result.newTagsToCreate[0].name, equals('Hardcore'));
      expect(result.newTagsToCreate[0].icon, equals('🔥'));
    });

    test('parseCompressedFormat creates new clean tag and extracts icon when an unknown tag has a trailing emoji', () {
      const rawInput = '''
2026-08-09|007 First Light|15|Multiplayer 👥, Campaign 🎯
''';

      final result = CompactImportExportService.parseCompressedFormat(
        rawText: rawInput,
        template: testTemplate,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs[0].tags, equals(['Imported', 'Multiplayer', 'Campaign']));
      expect(result.newTagsToCreate.length, equals(2));
      expect(result.newTagsToCreate[0].name, equals('Multiplayer'));
      expect(result.newTagsToCreate[0].icon, equals('👥'));
      expect(result.newTagsToCreate[1].name, equals('Campaign'));
      expect(result.newTagsToCreate[1].icon, equals('🎯'));
    });
  });
}
