import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:drift/native.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/services/backup/local_backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File targetDbFile;
  late File backupV7File;
  late AppDatabase appDb;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('vidha_test_restore_');
    targetDbFile = File(p.join(tempDir.path, 'vidha.sqlite'));
    backupV7File = File(p.join(tempDir.path, 'backup_v7.sqlite'));

    SharedPreferences.setMockInitialValues({});

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => tempDir.path,
    );

    // Create a mock schema version 7 database in backupV7File without child_count column
    final v7Db = sqlite.sqlite3.open(backupV7File.path);
    v7Db.execute('PRAGMA user_version = 7;');
    v7Db.execute('''
      CREATE TABLE templates (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        template_type TEXT NOT NULL DEFAULT 'standard',
        allows_self_grouping INTEGER NOT NULL DEFAULT 1,
        is_pinned_to_dashboard INTEGER NOT NULL DEFAULT 0,
        numeric1_label TEXT,
        numeric6_label TEXT
      );
    ''');
    v7Db.execute('''
      CREATE TABLE logs (
        id TEXT PRIMARY KEY NOT NULL,
        template_id TEXT NOT NULL,
        parent_log_id TEXT,
        log_time INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        numeric1 REAL,
        numeric6 REAL
      );
    ''');
    v7Db.execute('''
      CREATE TABLE scheduled_logs (
        id TEXT PRIMARY KEY NOT NULL,
        template_id TEXT NOT NULL,
        scheduled_date INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
    ''');
    v7Db.execute('''
      CREATE TABLE log_relations (
        id TEXT PRIMARY KEY NOT NULL,
        parent_log_id TEXT NOT NULL,
        child_log_id TEXT NOT NULL,
        created_at INTEGER NOT NULL
      );
    ''');
    v7Db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL
      );
    ''');
    v7Db.execute('''
      CREATE TABLE repetitive_logs (
        id TEXT PRIMARY KEY NOT NULL,
        template_id TEXT NOT NULL,
        start_date INTEGER NOT NULL,
        next_due_date INTEGER NOT NULL
      );
    ''');

    // Seed mock data
    v7Db.execute("INSERT INTO templates (id, name, numeric6_label) VALUES ('fuel-cat', 'Fuel', 'Cost per kilometre');");
    v7Db.execute("INSERT INTO logs (id, template_id, log_time, created_at, updated_at, numeric1, numeric6) VALUES ('fuel-p1', 'fuel-cat', 1700000000, 1700000000, 1700000000, 250.0, 1.0);");
    v7Db.execute("INSERT INTO log_relations (id, parent_log_id, child_log_id, created_at) VALUES ('rel-1', 'fuel-p1', 'child-1', 1700000000);");
    v7Db.close();

    LocalBackupService.overrideDatabaseFile = targetDbFile;
    appDb = AppDatabase(NativeDatabase(targetDbFile));
  });

  tearDown(() async {
    LocalBackupService.overrideDatabaseFile = null;
    await appDb.close();
    try {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  test('LocalBackupService.restoreBackup automatically migrates restored v7 database to v8 with child_count', () async {
    // Perform restore from v7 backup
    final result = await LocalBackupService.restoreBackup(
      db: appDb,
      sourceBackupPath: backupV7File.path,
    );

    expect(result.isSuccess, isTrue);

    // Verify the target database file on disk now has user_version 11 and child_count column
    final restoredSqlite = sqlite.sqlite3.open(targetDbFile.path);
    final userVer = restoredSqlite.select('PRAGMA user_version;').first['user_version'] as int;
    expect(userVer, equals(11));

    final logCols = restoredSqlite.select('PRAGMA table_info(logs);').map((r) => r['name']).toList();
    expect(logCols.contains('child_count'), isTrue);

    final schedCols = restoredSqlite.select('PRAGMA table_info(scheduled_logs);').map((r) => r['name']).toList();
    expect(schedCols.contains('child_count'), isTrue);

    // Verify fuel-p1 has child_count = 1 and numeric6 is cleared (null)
    final fuelRow = restoredSqlite.select('SELECT id, child_count, numeric6 FROM logs WHERE id = ?;', ['fuel-p1']).first;
    expect(fuelRow['child_count'], equals(1));
    expect(fuelRow['numeric6'], isNull);

    restoredSqlite.close();
  });
}
