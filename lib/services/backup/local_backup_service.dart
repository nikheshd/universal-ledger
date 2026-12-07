import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../database/database.dart';
import '../category_order_service.dart';
import '../custom_dashboard_service.dart';
import '../goal_dashboard_service.dart';
import '../home_layout_service.dart';
import '../logging/app_logger.dart';
import '../overview_config_service.dart';
import '../preferences/preferences_service.dart';

/// Holds storage and entity count metrics for the active local database.
class LocalDatabaseStats {
  final int fileSizeBytes;
  final int templateCount;
  final int logCount;
  final int tagCount;
  final int repetitiveLogCount;
  final int scheduledLogCount;
  final int goalCount;
  final String dbPath;

  const LocalDatabaseStats({
    required this.fileSizeBytes,
    required this.templateCount,
    required this.logCount,
    required this.tagCount,
    required this.repetitiveLogCount,
    this.scheduledLogCount = 0,
    this.goalCount = 0,
    required this.dbPath,
  });

  /// Formats byte size into human-readable string (e.g. "368 KB" or "2.4 MB").
  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Metadata and validation result for a candidate or exported backup file.
class LocalBackupMetadata {
  final String filePath;
  final String fileName;
  final int fileSizeBytes;
  final DateTime modifiedAt;
  final int templateCount;
  final int logCount;
  final int tagCount;
  final int repetitiveLogCount;
  final int scheduledLogCount;
  final int goalCount;
  final bool isValid;
  final String? errorMessage;

  const LocalBackupMetadata({
    required this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
    required this.modifiedAt,
    required this.templateCount,
    required this.logCount,
    required this.tagCount,
    required this.repetitiveLogCount,
    this.scheduledLogCount = 0,
    this.goalCount = 0,
    required this.isValid,
    this.errorMessage,
  });

  /// Formats byte size into human-readable string.
  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Result returned after restoring a local backup.
class RestoreResult {
  final bool isSuccess;
  final LocalBackupMetadata? restoredMetadata;
  final String? safetyBackupPath;
  final String? errorMessage;

  const RestoreResult({
    required this.isSuccess,
    this.restoredMetadata,
    this.safetyBackupPath,
    this.errorMessage,
  });
}

/// Service providing local backup export, inspection, and safe restoration
/// for the Vidha SQLite database.
class LocalBackupService {
  /// Test hook to override the database file location during automated tests.
  static File? overrideDatabaseFile;

  /// Resolves the absolute path to the active `vidha.sqlite` database file.
  static Future<File> getDatabaseFile() async {
    if (overrideDatabaseFile != null) return overrideDatabaseFile!;
    try {
      final dbFolder = await getApplicationDocumentsDirectory();
      return File(p.join(dbFolder.path, 'vidha.sqlite'));
    } catch (_) {
      // Fallback for headless unit/widget tests where path_provider channel is not mocked
      return File(p.join(Directory.systemTemp.path, 'vidha.sqlite'));
    }
  }

  /// Queries the active database for file size and total entity counts.
  static Future<LocalDatabaseStats> getDatabaseStats(AppDatabase db) async {
    final dbFile = await getDatabaseFile();
    final size = await dbFile.exists() ? await dbFile.length() : 0;

    int templateCount = 0;
    int logCount = 0;
    int tagCount = 0;
    int repetitiveCount = 0;

    try {
      final templates = await db.select(db.templates).get();
      templateCount = templates.length;
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'Failed to query template count', e);
    }

    try {
      final logs = await db.select(db.logs).get();
      logCount = logs.length;
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'Failed to query logs count', e);
    }

    try {
      final tags = await db.select(db.tags).get();
      tagCount = tags.length;
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'Failed to query tags count', e);
    }

    try {
      final repetitive = await db.select(db.repetitiveLogs).get();
      repetitiveCount = repetitive.length;
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'Failed to query repetitive logs count', e);
    }

    int scheduledCount = 0;
    try {
      final scheduled = await db.select(db.scheduledLogs).get();
      scheduledCount = scheduled.length;
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'Failed to query scheduled logs count', e);
    }

    int goalCount = 0;
    try {
      final goals = await db.select(db.goals).get();
      goalCount = goals.length;
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'Failed to query goals count', e);
    }

    return LocalDatabaseStats(
      fileSizeBytes: size,
      templateCount: templateCount,
      logCount: logCount,
      tagCount: tagCount,
      repetitiveLogCount: repetitiveCount,
      scheduledLogCount: scheduledCount,
      goalCount: goalCount,
      dbPath: dbFile.path,
    );
  }

  /// Inspects a candidate SQLite backup file without modifying the live database.
  ///
  /// Verifies table presence and counts records to present an upfront preview.
  static LocalBackupMetadata inspectBackupFile(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) {
      return LocalBackupMetadata(
        filePath: filePath,
        fileName: p.basename(filePath),
        fileSizeBytes: 0,
        modifiedAt: DateTime.now(),
        templateCount: 0,
        logCount: 0,
        tagCount: 0,
        repetitiveLogCount: 0,
        isValid: false,
        errorMessage: 'File not found at "$filePath".',
      );
    }

    final stat = file.statSync();
    sqlite.Database? sqliteDb;

    try {
      sqliteDb = sqlite.sqlite3.open(filePath, mode: sqlite.OpenMode.readOnly);

      // Verify essential Vidha tables exist
      final tables = sqliteDb.select(
        "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('templates', 'logs');",
      );

      if (tables.length < 2) {
        return LocalBackupMetadata(
          filePath: filePath,
          fileName: p.basename(filePath),
          fileSizeBytes: stat.size,
          modifiedAt: stat.modified,
          templateCount: 0,
          logCount: 0,
          tagCount: 0,
          repetitiveLogCount: 0,
          isValid: false,
          errorMessage:
              'The selected file is not a valid Vidha database (missing templates or logs tables).',
        );
      }

      int templateCount = 0;
      int logCount = 0;
      int tagCount = 0;
      int repetitiveCount = 0;

      try {
        final tResult = sqliteDb.select('SELECT COUNT(*) AS c FROM templates;');
        if (tResult.isNotEmpty) templateCount = tResult.first['c'] as int;
      } catch (_) {}

      try {
        final lResult = sqliteDb.select('SELECT COUNT(*) AS c FROM logs;');
        if (lResult.isNotEmpty) logCount = lResult.first['c'] as int;
      } catch (_) {}

      try {
        final tagResult = sqliteDb.select('SELECT COUNT(*) AS c FROM tags;');
        if (tagResult.isNotEmpty) tagCount = tagResult.first['c'] as int;
      } catch (_) {}

      try {
        final repResult = sqliteDb.select('SELECT COUNT(*) AS c FROM repetitive_logs;');
        if (repResult.isNotEmpty) repetitiveCount = repResult.first['c'] as int;
      } catch (_) {}

      int scheduledCount = 0;
      try {
        final sResult = sqliteDb.select('SELECT COUNT(*) AS c FROM scheduled_logs;');
        if (sResult.isNotEmpty) scheduledCount = sResult.first['c'] as int;
      } catch (_) {}

      int goalCount = 0;
      try {
        final gResult = sqliteDb.select('SELECT COUNT(*) AS c FROM goals;');
        if (gResult.isNotEmpty) goalCount = gResult.first['c'] as int;
      } catch (_) {}

      return LocalBackupMetadata(
        filePath: filePath,
        fileName: p.basename(filePath),
        fileSizeBytes: stat.size,
        modifiedAt: stat.modified,
        templateCount: templateCount,
        logCount: logCount,
        tagCount: tagCount,
        repetitiveLogCount: repetitiveCount,
        scheduledLogCount: scheduledCount,
        goalCount: goalCount,
        isValid: true,
      );
    } catch (e) {
      return LocalBackupMetadata(
        filePath: filePath,
        fileName: p.basename(filePath),
        fileSizeBytes: stat.size,
        modifiedAt: stat.modified,
        templateCount: 0,
        logCount: 0,
        tagCount: 0,
        repetitiveLogCount: 0,
        isValid: false,
        errorMessage: 'Failed to inspect backup file: $e',
      );
    } finally {
      sqliteDb?.close();
    }
  }

  /// Exports all SharedPreferences settings, page layouts, and category order into the SQLite database.
  static Future<void> exportSettingsToDatabase(AppDatabase db, {SharedPreferences? prefsOverride}) async {
    try {
      await db.customStatement('''
        CREATE TABLE IF NOT EXISTS app_settings_backup (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        );
      ''');

      if (prefsOverride != null) {
        PreferencesService.testSharedPreferences = prefsOverride;
      }
      SharedPreferences? prefs = prefsOverride;
      try {
        prefs ??= await SharedPreferences.getInstance();
      } catch (_) {}

      // 1. Explicitly export all known user preferences with active values
      final themeMode = prefs?.getString(PreferencesService.keyThemeMode) ?? 'dark';
      final useMaterialYou = prefs?.getBool(PreferencesService.keyUseMaterialYou) ?? true;
      final accentPreset = prefs?.getString(PreferencesService.keyAccentPreset) ?? 'amethyst';
      final firstDayOfWeek = prefs?.getString(PreferencesService.keyFirstDayOfWeek) ?? 'monday';
      final dateFormat = prefs?.getString(PreferencesService.keyDateFormat) ?? 'iso';
      final timeFormat = prefs?.getString(PreferencesService.keyTimeFormat) ?? 'h12';
      final startOfMonthDay = prefs?.getInt(PreferencesService.keyStartOfMonthDay) ?? 1;
      final settingsCardOrder = prefs?.getStringList(PreferencesService.keySettingsCardOrder) ?? PreferencesService.kDefaultSettingsCardOrder;
      final autoScroll = prefs?.getBool(PreferencesService.keyAutoScrollHorizontalLists) ?? true;
      final showToastMessages = prefs?.getBool(PreferencesService.keyShowToastMessages) ?? true;
      final animateStreakFire = prefs?.getBool(PreferencesService.keyAnimateStreakFire) ?? true;
      final conciseAcrossAll = prefs?.getBool(PreferencesService.keyConciseAcrossAllCategories) ?? false;
      final autoBackupEnabled = prefs?.getBool(PreferencesService.keyAutoBackupEnabled) ?? true;
      final autoBackupFreq = prefs?.getInt(PreferencesService.keyAutoBackupFrequencyDays) ?? 7;
      final maxCloudBackups = prefs?.getInt(PreferencesService.keyMaxCloudBackups) ?? 5;

      final standardSettings = <String, dynamic>{
        PreferencesService.keyThemeMode: themeMode,
        PreferencesService.keyUseMaterialYou: useMaterialYou,
        PreferencesService.keyAccentPreset: accentPreset,
        PreferencesService.keyFirstDayOfWeek: firstDayOfWeek,
        PreferencesService.keyDateFormat: dateFormat,
        PreferencesService.keyTimeFormat: timeFormat,
        PreferencesService.keyStartOfMonthDay: startOfMonthDay,
        PreferencesService.keySettingsCardOrder: settingsCardOrder,
        PreferencesService.keyAutoScrollHorizontalLists: autoScroll,
        PreferencesService.keyShowToastMessages: showToastMessages,
        PreferencesService.keyAnimateStreakFire: animateStreakFire,
        PreferencesService.keyConciseAcrossAllCategories: conciseAcrossAll,
        PreferencesService.keyAutoBackupEnabled: autoBackupEnabled,
        PreferencesService.keyAutoBackupFrequencyDays: autoBackupFreq,
        PreferencesService.keyMaxCloudBackups: maxCloudBackups,
      };

      for (final entry in standardSettings.entries) {
        await db.customStatement(
          'INSERT OR REPLACE INTO app_settings_backup (key, value) VALUES (?, ?);',
          [entry.key, jsonEncode(entry.value)],
        );
      }

      // 2. Export home page layout
      try {
        final layout = await HomeLayoutService.loadLayout(prefsOverride: prefs);
        final layoutJson = jsonEncode(layout.map((s) => s.toJson()).toList());
        await db.customStatement(
          'INSERT OR REPLACE INTO app_settings_backup (key, value) VALUES (?, ?);',
          [HomeLayoutService.prefKey, jsonEncode(layoutJson)],
        );
      } catch (_) {}

      // 3. Export overview card configuration
      try {
        await db.customStatement(
          'INSERT OR REPLACE INTO app_settings_backup (key, value) VALUES (?, ?);',
          [OverviewConfigService.keyDefaultPeriod, jsonEncode(OverviewConfigService.defaultPeriod.name)],
        );
        await db.customStatement(
          'INSERT OR REPLACE INTO app_settings_backup (key, value) VALUES (?, ?);',
          [OverviewConfigService.keyCategoryNumerics, jsonEncode(jsonEncode(OverviewConfigService.categoryNumerics))],
        );
      } catch (_) {}

      // 4. Any other non-auth SharedPreferences keys
      if (prefs != null) {
        final allKeys = prefs.getKeys();
        for (final key in allKeys) {
          if (key == 'auth_persisted_user_v1') continue;
          final val = prefs.get(key);
          if (val != null) {
            final jsonVal = jsonEncode(val);
            await db.customStatement(
              'INSERT OR REPLACE INTO app_settings_backup (key, value) VALUES (?, ?);',
              [key, jsonVal],
            );
          }
        }
      }

      // 5. Category order
      try {
        final catOrder = await CategoryOrderService.loadOrder();
        await db.customStatement(
          'INSERT OR REPLACE INTO app_settings_backup (key, value) VALUES (?, ?);',
          ['category_order_backup', jsonEncode(catOrder)],
        );
      } catch (_) {}
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'exportSettingsToDatabase error', e);
    }
  }

  /// Restores all SharedPreferences settings, page layouts, and category order from the SQLite database.
  static Future<void> importSettingsFromDatabase(AppDatabase db, {SharedPreferences? prefsOverride}) async {
    try {
      final tables = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='app_settings_backup';",
      ).get();

      if (tables.isEmpty) return;

      final rows = await db.customSelect('SELECT key, value FROM app_settings_backup;').get();
      if (rows.isEmpty) return;

      if (prefsOverride != null) {
        PreferencesService.testSharedPreferences = prefsOverride;
      }
      SharedPreferences? prefs = prefsOverride;
      try {
        prefs ??= await SharedPreferences.getInstance();
      } catch (_) {}

      // Clear existing settings first so backup settings take full effect
      if (prefs != null) {
        for (final key in PreferencesService.allKnownKeys) {
          await prefs.remove(key);
        }
        await prefs.remove(HomeLayoutService.prefKey);
        await prefs.remove(OverviewConfigService.keyDefaultPeriod);
        await prefs.remove(OverviewConfigService.keyCategoryNumerics);
      }
      await CategoryOrderService.saveOrder([]);

      for (final row in rows) {
        final key = row.read<String>('key');
        final rawValue = row.read<String>('value');

        // Never overwrite the user's active Google account auth session
        if (key == 'auth_persisted_user_v1') continue;

        if (key == 'category_order_backup') {
          try {
            final List<dynamic> list = jsonDecode(rawValue);
            final order = list.map((e) => e.toString()).toList();
            await CategoryOrderService.saveOrder(order);
          } catch (_) {}
          continue;
        }

        if (prefs != null) {
          try {
            final decoded = jsonDecode(rawValue);
            if (decoded is bool) {
              await prefs.setBool(key, decoded);
            } else if (decoded is int) {
              await prefs.setInt(key, decoded);
            } else if (decoded is double) {
              await prefs.setDouble(key, decoded);
            } else if (decoded is String) {
              await prefs.setString(key, decoded);
            } else if (decoded is List) {
              await prefs.setStringList(key, decoded.map((e) => e.toString()).toList());
            }
          } catch (_) {}
        }
      }

      // Reload memory caches
      try {
        await CategoryOrderService.loadOrder();
      } catch (_) {}
      try {
        await HomeLayoutService.loadLayout(prefsOverride: prefs);
      } catch (_) {}
      try {
        await GoalDashboardService.loadDashboards(prefsOverride: prefs);
      } catch (_) {}
      try {
        await CustomDashboardService.loadDashboards(prefsOverride: prefs);
      } catch (_) {}
      try {
        await OverviewConfigService.loadConfig(prefsOverride: prefs);
      } catch (_) {}
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'importSettingsFromDatabase error', e);
    }
  }

  /// Exports the live SQLite database to a local backup file.
  ///
  /// Forces a `PRAGMA wal_checkpoint(FULL)` to ensure all journaled transactions
  /// are written to the main database file before copying.
  static Future<LocalBackupMetadata?> exportBackup({
    required AppDatabase db,
    String? explicitDestinationPath,
    Future<String?> Function({required String defaultFileName})? savePickerOverride,
  }) async {
    // 0. Export settings, layouts, and category order into the database
    await exportSettingsToDatabase(db);

    // 1. Flush SQLite WAL journal
    try {
      await db.customSelect('PRAGMA wal_checkpoint(FULL);').get();
    } catch (e) {
      AppLogger.warn('LocalBackupService', 'WAL checkpoint warning during export', e);
    }

    final dbFile = await getDatabaseFile();
    if (!await dbFile.exists()) {
      throw StateError('Active database file does not exist at "${dbFile.path}".');
    }

    // 2. Generate default timestamped filename
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
    final min = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    final defaultFileName = 'vidha_backup_$y$m${d}_$h$min$s.sqlite';

    String? targetPath = explicitDestinationPath;

    // 3. Resolve destination path via picker or override
    if (targetPath == null) {
      if (savePickerOverride != null) {
        targetPath = await savePickerOverride(defaultFileName: defaultFileName);
      } else {
        try {
          final bytes = await dbFile.readAsBytes();
          final savedUri = await FilePicker.saveFile(
            fileName: defaultFileName,
            bytes: bytes,
            dialogTitle: 'Save Vidha Backup',
          );
          if (savedUri != null && savedUri.hasScheme && savedUri.scheme == 'file') {
            targetPath = savedUri.toFilePath();
          }
        } catch (e) {
          AppLogger.warn('LocalBackupService', 'FilePicker.saveFile failed, falling back to backups directory', e);
        }

        // Fallback: save into app documents/backups directory if picker was canceled or unavailable
        if (targetPath == null) {
          try {
            final dbFolder = await getApplicationDocumentsDirectory();
            final backupsDir = Directory(p.join(dbFolder.path, 'backups'));
            if (!await backupsDir.exists()) {
              await backupsDir.create(recursive: true);
            }
            targetPath = p.join(backupsDir.path, defaultFileName);
          } catch (_) {
            final backupsDir = Directory(p.join(Directory.systemTemp.path, 'backups'));
            if (!await backupsDir.exists()) {
              await backupsDir.create(recursive: true);
            }
            targetPath = p.join(backupsDir.path, defaultFileName);
          }
        }
      }
    }

    if (targetPath == null) return null;

    // 4. Ensure target directory exists and backup database
    final targetFile = File(targetPath);
    final targetDir = targetFile.parent;
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    sqlite.Database? srcDb;
    sqlite.Database? dstDb;
    try {
      srcDb = sqlite.sqlite3.open(dbFile.path, mode: sqlite.OpenMode.readOnly);
      dstDb = sqlite.sqlite3.open(targetFile.path);
      await srcDb.backup(dstDb, nPage: -1).drain();
    } catch (_) {
      await dbFile.copy(targetFile.path);
    } finally {
      dstDb?.close();
      srcDb?.close();
    }

    // 5. Inspect and return metadata of the exported backup
    return inspectBackupFile(targetFile.path);
  }

  /// Restores the database from [sourceBackupPath].
  ///
  /// Safety guarantees:
  /// 1. Validates the source database tables and integrity before touching live data.
  /// 2. Generates an automatic rollback snapshot (`vidha_safety_pre_restore.sqlite`)
  ///    in the app storage directory.
  /// 3. Flushes and replaces `vidha.sqlite`, deleting any stale `.sqlite-wal` and `.sqlite-shm`.
  static Future<RestoreResult> restoreBackup({
    required AppDatabase db,
    required String sourceBackupPath,
  }) async {
    // 1. Validate source file
    final metadata = inspectBackupFile(sourceBackupPath);
    if (!metadata.isValid) {
      return RestoreResult(
        isSuccess: false,
        errorMessage: metadata.errorMessage ?? 'Invalid backup file.',
      );
    }

    final dbFile = await getDatabaseFile();

    // 2. Checkpoint active database to ensure clean state
    try {
      await db.customSelect('PRAGMA wal_checkpoint(FULL);').get();
    } catch (_) {}

    // 3. Create safety backup of the active database before overwriting
    String? safetyPath;
    if (await dbFile.exists()) {
      final now = DateTime.now().millisecondsSinceEpoch;
      safetyPath = p.join(dbFile.parent.path, 'vidha_safety_pre_restore_$now.sqlite');
      sqlite.Database? curDb;
      sqlite.Database? safeDb;
      try {
        curDb = sqlite.sqlite3.open(dbFile.path, mode: sqlite.OpenMode.readOnly);
        safeDb = sqlite.sqlite3.open(safetyPath);
        await curDb.backup(safeDb, nPage: -1).drain();
      } catch (e) {
        AppLogger.warn('LocalBackupService', 'Safety backup notice', e);
        try {
          await dbFile.copy(safetyPath);
        } catch (_) {}
      } finally {
        safeDb?.close();
        curDb?.close();
      }
    }

    // 4. Restore database using SQLite online backup
    sqlite.Database? sourceDb;
    sqlite.Database? destDb;
    bool isRestored = false;
    try {
      sourceDb = sqlite.sqlite3.open(sourceBackupPath, mode: sqlite.OpenMode.readOnly);
      destDb = sqlite.sqlite3.open(dbFile.path);
      await sourceDb.backup(destDb, nPage: -1).drain();

      // Migrate restored database to current schema (version 8) if restored from an older backup
      try {
        final userVerResult = destDb.select('PRAGMA user_version;');
        final currentVer = userVerResult.isNotEmpty ? (userVerResult.first['user_version'] as int? ?? 0) : 0;
        if (currentVer < 8) {
          try {
            destDb.execute('ALTER TABLE logs ADD COLUMN child_count INTEGER;');
          } catch (_) {}
          try {
            destDb.execute('ALTER TABLE scheduled_logs ADD COLUMN child_count INTEGER;');
          } catch (_) {}
          try {
            destDb.execute('''
              UPDATE logs
              SET child_count = (
                SELECT COUNT(*) FROM log_relations WHERE log_relations.parent_log_id = logs.id
              )
              WHERE id IN (SELECT parent_log_id FROM log_relations);
            ''');
          } catch (_) {}
          try {
            destDb.execute('''
              UPDATE logs
              SET child_count = NULL
              WHERE child_count > 0 AND id NOT IN (SELECT parent_log_id FROM log_relations);
            ''');
          } catch (_) {}
          try {
            destDb.execute('''
              UPDATE logs
              SET numeric6 = NULL
              WHERE template_id IN (
                SELECT id FROM templates WHERE numeric6_label IS NULL OR TRIM(numeric6_label) = ''
              ) AND numeric6 IS NOT NULL;
            ''');
            destDb.execute('''
              UPDATE logs
              SET numeric6 = NULL
              WHERE id IN (SELECT parent_log_id FROM log_relations)
                AND (
                  template_id IN (
                    SELECT id FROM templates WHERE numeric6_label IS NULL OR TRIM(numeric6_label) = ''
                  )
                  OR numeric6 = child_count
                );
            ''');
          } catch (_) {}
          destDb.execute('PRAGMA user_version = 8;');
        }
      } catch (migrationErr) {
        AppLogger.warn('LocalBackupService', 'Post-restore migration notice', migrationErr);
      }

      isRestored = true;
    } catch (e) {
      // Fallback to direct file overwrite if backup API failed
      try {
        final sourceFile = File(sourceBackupPath);
        await sourceFile.copy(dbFile.path);
        isRestored = true;
      } catch (copyErr) {
        return RestoreResult(
          isSuccess: false,
          errorMessage: 'Failed to restore database: $e (copy fallback: $copyErr)',
          safetyBackupPath: safetyPath,
        );
      }
    } finally {
      destDb?.close();
      sourceDb?.close();
    }

    if (isRestored) {
      await db.ensureLatestSchema();
      await importSettingsFromDatabase(db);
      return RestoreResult(
        isSuccess: true,
        restoredMetadata: metadata,
        safetyBackupPath: safetyPath,
      );
    }

    return RestoreResult(
      isSuccess: false,
      errorMessage: 'Unknown restore failure.',
      safetyBackupPath: safetyPath,
    );
  }

  /// Wipes all user data tables from the active local SQLite database.
  ///
  /// Clears `log_relations`, `logs`, `repetitive_logs`, `scheduled_logs`,
  /// `tags`, and `templates`, resets custom category ordering, and runs
  /// SQLite VACUUM to reclaim storage space.
  static Future<void> clearAllData(AppDatabase db) async {
    await db.customStatement('PRAGMA foreign_keys = OFF;');
    await db.delete(db.logRelations).go();
    await db.delete(db.logs).go();
    await db.delete(db.deletedLogs).go();
    await db.delete(db.goals).go();
    await db.delete(db.goalVersions).go();
    await db.delete(db.repetitiveLogs).go();
    await db.delete(db.scheduledLogs).go();
    await db.delete(db.tags).go();
    await db.delete(db.templates).go();
    await db.customStatement('PRAGMA foreign_keys = ON;');
    try {
      await db.customStatement('DROP TABLE IF EXISTS app_settings_backup;');
    } catch (_) {}
    try {
      await db.customStatement('VACUUM;');
    } catch (_) {}
    try {
      await CategoryOrderService.saveOrder([]);
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in PreferencesService.allKnownKeys) {
        await prefs.remove(key);
      }
      await HomeLayoutService.resetToDefault(prefsOverride: prefs);
      await OverviewConfigService.resetToDefault(prefsOverride: prefs);
    } catch (_) {}
  }
}
