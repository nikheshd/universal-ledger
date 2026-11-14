import 'dart:convert';
import 'dart:io';
import 'package:sqlite3/sqlite3.dart';

import '../../database/database.dart';
import 'log_import_models.dart';

/// Specialized service for extracting and normalizing transaction data from
/// Cashew personal finance app SQLite backup dumps (.sql or .db).
class CashewImportService {
  /// Default mapping of Cashew categories to emoji icons.
  static const Map<String, String> defaultCategoryIcons = {
    'Dining': '🍽️',
    'Groceries': '🛒',
    'Shopping': '🛍️',
    'Bike': '🏍️',
    'Bills & Fees': '🧾',
    'Entertainment': '🍿',
    'Fuel': '⛽',
    'Vacation': '🏖️',
    'Travel': '✈️',
    'Gifts': '🎁',
    'Fitness': '🏋️',
    'Transit': '🚇',
    'Medical': '🏥',
    'Parties': '🎉',
    'Charity': '🤝',
    'Balance Correction': '⚖️',
    'Food & Treats': '🍬',
    'Gear': '🧢',
    'Maintenance': '🔧',
    'Work': '💼',
    'Investments': '📈',
    'Home': '🏠',
    'Beauty': '💅',
    'Credit': '💳',
    'Income': '💵',
  };

  /// Default mapping of payment wallets to emoji icons.
  static const Map<String, String> defaultWalletIcons = {
    'Cash': '💵',
    'Splitwise': '👥',
    'SBI Cashback': '💳',
    'Swiggy card': '💳',
    'Tata Neu': '💳',
    'SBI': '💳',
    'CBI': '💳',
    'Misc': '💳',
    'Kiwi': '💳',
  };

  /// Validates and parses a Cashew SQLite database file at [filePath] into
  /// staged [LogImportCandidate]s and [LogImportTag]s for [template].
  static LogImportValidationResult importFromSqliteFile({
    required String filePath,
    required Template template,
    List<Tag> categoryTags = const [],
    List<Tag> globalTags = const [],
  }) {
    final file = File(filePath);
    if (!file.existsSync()) {
      return LogImportValidationResult(
        isValid: false,
        fatalErrors: ['Cashew database file not found at "$filePath".'],
      );
    }

    Database? db;
    try {
      db = sqlite3.open(filePath);

      // Verify necessary tables exist
      final tables = db.select(
        "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('transactions', 'categories');",
      );
      if (tables.length < 2) {
        return const LogImportValidationResult(
          isValid: false,
          fatalErrors: ['The specified file is not a valid Cashew database (missing transactions or categories tables).'],
        );
      }

      // Query all paid expenses (paid = 1 AND income = 0)
      final rows = db.select('''
        SELECT 
          t.name,
          t.amount,
          t.note,
          t.date_created,
          c.name as category_name,
          sub.name as subcategory_name,
          w.name as wallet_name
        FROM transactions t
        LEFT JOIN categories c ON t.category_fk = c.category_pk
        LEFT JOIN categories sub ON t.sub_category_fk = sub.category_pk
        LEFT JOIN wallets w ON t.wallet_fk = w.wallet_pk
        WHERE t.paid = 1 AND t.income = 0
        ORDER BY t.date_created DESC;
      ''');

      if (rows.isEmpty) {
        return const LogImportValidationResult(
          isValid: false,
          fatalErrors: ['No paid expense records found in this Cashew database.'],
        );
      }

      // Existing category tag lookup (case-insensitive)
      final existingCatTagNames = categoryTags.map((t) => t.name.trim().toLowerCase()).toSet();
      final globalTagsMap = <String, Tag>{
        for (final t in globalTags) t.name.trim().toLowerCase(): t,
      };

      final tagsToCreateMap = <String, LogImportTag>{};

      // Helper to register new tag
      void ensureTag(String tagName, String defaultIcon) {
        final key = tagName.trim().toLowerCase();
        if (key.isEmpty || existingCatTagNames.contains(key) || tagsToCreateMap.containsKey(key)) {
          return;
        }

        if (globalTagsMap.containsKey(key)) {
          final globalTag = globalTagsMap[key]!;
          tagsToCreateMap[key] = LogImportTag(
            name: globalTag.name,
            icon: (globalTag.icon != null && globalTag.icon!.trim().isNotEmpty)
                ? globalTag.icon!.trim()
                : defaultIcon,
          );
        } else {
          tagsToCreateMap[key] = LogImportTag(name: tagName.trim(), icon: defaultIcon);
        }
      }

      final stagedLogs = <LogImportCandidate>[];

      for (final r in rows) {
        final rawName = (r['name'] as String? ?? '').trim();
        final cat = (r['category_name'] as String? ?? 'Expense').trim();
        final title = rawName.isNotEmpty ? rawName : cat;

        final rawAmount = (r['amount'] as num).toDouble();
        final amount = rawAmount.abs();

        final sec = r['date_created'] as int;
        final logTime = DateTime.fromMillisecondsSinceEpoch(sec * 1000);

        final rawNote = (r['note'] as String? ?? '').trim();
        final note = rawNote.isNotEmpty ? rawNote : null;

        // Tags assignment:
        // Tag 1: Cashew Category
        // Tag 2: Subcategory (if present) or Wallet
        // Tag 3: Imported (⤓)
        final tags = <String>[];
        if (cat.isNotEmpty) {
          tags.add(cat);
          ensureTag(cat, defaultCategoryIcons[cat] ?? '🏷️');
        }

        final sub = (r['subcategory_name'] as String? ?? '').trim();
        final wallet = (r['wallet_name'] as String? ?? '').trim();
        final secondTag = sub.isNotEmpty ? sub : wallet;

        if (secondTag.isNotEmpty && !tags.any((t) => t.toLowerCase() == secondTag.toLowerCase())) {
          tags.add(secondTag);
          final defaultIcon = sub.isNotEmpty
              ? (defaultCategoryIcons[sub] ?? '🏷️')
              : (defaultWalletIcons[wallet] ?? '💳');
          ensureTag(secondTag, defaultIcon);
        }

        // Add mandatory Imported tag
        const importedTagName = 'Imported';
        const importedTagKey = 'imported';
        const importedTagIcon = 'file_download_outlined';
        if (!tags.any((t) => t.toLowerCase() == importedTagKey)) {
          tags.add(importedTagName);
        }
        if (!existingCatTagNames.contains(importedTagKey) && !tagsToCreateMap.containsKey(importedTagKey)) {
          tagsToCreateMap[importedTagKey] = const LogImportTag(
            name: importedTagName,
            icon: importedTagIcon,
          );
        }

        // Cap tags cleanly at 5 per database schema, with Imported tag ALWAYS first
        final otherTags = tags.where((t) => t.toLowerCase() != importedTagKey).toList();
        final cappedTags = [importedTagName, ...otherTags.take(4)];

        stagedLogs.add(
          LogImportCandidate(
            name: title,
            logTime: logTime,
            numeric1: amount,
            tags: cappedTags,
            notes: note,
          ),
        );
      }

      return LogImportValidationResult(
        isValid: true,
        stagedLogs: stagedLogs,
        newTagsToCreate: tagsToCreateMap.values.toList(),
      );
    } catch (e) {
      return LogImportValidationResult(
        isValid: false,
        fatalErrors: ['Failed to read Cashew SQLite file: ${e.toString()}'],
      );
    } finally {
      db?.close();
    }
  }

  /// Exports the Cashew database at [filePath] into the canonical Universal Ledger JSON format string.
  static String exportToJsonString({
    required String filePath,
    required String categoryName,
  }) {
    final validation = importFromSqliteFile(
      filePath: filePath,
      template: Template(
        id: 'temp',
        name: categoryName,
        templateType: 'standard',
        allowsSelfGrouping: false,
        numeric1Label: 'Expense',
        isPinnedToDashboard: false,
      ),
    );

    if (!validation.isValid) {
      throw Exception(validation.fatalErrors.join(', '));
    }

    final payload = {
      'version': 1,
      'categoryName': categoryName,
      'newTags': validation.newTagsToCreate
          .where((t) => t.name.toLowerCase() != 'imported')
          .map((t) => {'name': t.name, 'icon': t.icon})
          .toList(),
      'logs': validation.stagedLogs.map((l) {
        return {
          'name': l.name,
          'logTime': l.logTime.toIso8601String(),
          'numeric1': l.numeric1,
          'tags': l.tags.where((t) => t.toLowerCase() != 'imported').toList(),
          if (l.notes != null) 'notes': l.notes,
        };
      }).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }
}
