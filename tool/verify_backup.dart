// ignore_for_file: avoid_print
import 'dart:io';
import 'package:sqlite3/sqlite3.dart';

void main() {
  print('--- Validating test_backup.sqlite with sqlite3 ---');
  final sqliteDb = sqlite3.open('test_backup.sqlite', mode: OpenMode.readOnly);
  
  final tables = sqliteDb.select(
    "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('templates', 'logs');",
  );
  if (tables.length < 2) {
    print('ERROR: Missing templates or logs tables!');
    exit(1);
  }

  final templateCount = sqliteDb.select('SELECT COUNT(*) AS c FROM templates;').first['c'] as int;
  final logCount = sqliteDb.select('SELECT COUNT(*) AS c FROM logs;').first['c'] as int;
  final tagCount = sqliteDb.select('SELECT COUNT(*) AS c FROM tags;').first['c'] as int;
  final repCount = sqliteDb.select('SELECT COUNT(*) AS c FROM repetitive_logs;').first['c'] as int;
  final goalCount = sqliteDb.select('SELECT COUNT(*) AS c FROM goals;').first['c'] as int;
  final versionCount = sqliteDb.select('SELECT COUNT(*) AS c FROM goal_versions;').first['c'] as int;
  final settingsCount = sqliteDb.select('SELECT COUNT(*) AS c FROM app_settings_backup;').first['c'] as int;
  final userVer = sqliteDb.select('PRAGMA user_version;').first['user_version'] as int;

  print('SQLite file checks:');
  print('  user_version:      $userVer');
  print('  Templates count:   $templateCount');
  print('  Logs count:        $logCount');
  print('  Tags count:        $tagCount');
  print('  Repetitive logs:   $repCount');
  print('  Goals count:       $goalCount');
  print('  Goal versions:     $versionCount');
  print('  Settings rows:     $settingsCount');
  sqliteDb.close();

  print('\n--- Validating test_backup.sql execution in fresh DB ---');
  final sqlContent = File('test_backup.sql').readAsStringSync();
  final memDb = sqlite3.openInMemory();
  try {
    memDb.execute(sqlContent);
    print('SQL executed successfully without errors.');
  } catch (e) {
    print('Failed to execute SQL: $e');
    exit(1);
  }

  final sqlTemplateCount = memDb.select('SELECT COUNT(*) as c FROM templates;').first['c'];
  final sqlLogCount = memDb.select('SELECT COUNT(*) as c FROM logs;').first['c'];
  final sqlTagCount = memDb.select('SELECT COUNT(*) as c FROM tags;').first['c'];
  final sqlGoalCount = memDb.select('SELECT COUNT(*) as c FROM goals;').first['c'];
  final sqlSettingsCount = memDb.select('SELECT COUNT(*) as c FROM app_settings_backup;').first['c'];

  print('SQL DB counts:');
  print('  Templates:  $sqlTemplateCount');
  print('  Logs:       $sqlLogCount');
  print('  Tags:       $sqlTagCount');
  print('  Goals:      $sqlGoalCount');
  print('  Settings:   $sqlSettingsCount');

  final homeLayoutRow = memDb.select("SELECT value FROM app_settings_backup WHERE key = 'home_layout_sections_v2';");
  if (homeLayoutRow.isNotEmpty) {
    print('\nHome Layout JSON verified:');
    print('  ${homeLayoutRow.first['value']}');
  } else {
    print('ERROR: home_layout_sections_v2 missing in app_settings_backup!');
    exit(1);
  }

  memDb.close();
  print('\nAll validations passed successfully!');
}
