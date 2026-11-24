import 'dart:io';
import 'package:bloc_test/bloc_test.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/settings/settings_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/settings/settings_screen.dart';
import 'package:universal_ledger/services/backup/local_backup_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class FakeSettingsBloc extends Fake implements SettingsBloc {
  SettingsEvent? lastAddedEvent;
  @override
  final SettingsState state;

  FakeSettingsBloc({this.state = const SettingsState()});

  @override
  Stream<SettingsState> get stream => const Stream.empty();

  @override
  void add(SettingsEvent event) {
    lastAddedEvent = event;
  }

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File dbFile;
  late AppDatabase database;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('vidha_backup_test_');
    dbFile = File(p.join(tempDir.path, 'vidha.sqlite'));
    database = AppDatabase(NativeDatabase(dbFile));

    LocalBackupService.overrideDatabaseFile = dbFile;

    // Seed test template and log
    await database.into(database.templates).insert(
      TemplatesCompanion.insert(
        id: const Value('t-coffee'),
        name: 'Coffee Tracker',
        icon: const Value('☕'),
        numeric1Label: const Value('Cups'),
        unit1Label: const Value('cups'),
      ),
    );

    await database.into(database.logs).insert(
      LogsCompanion.insert(
        templateId: 't-coffee',
        name: const Value('Espresso Shot'),
        numeric1: const Value(2.0),
        logTime: DateTime(2026, 11, 17, 10, 0),
      ),
    );

    await database.into(database.tags).insert(
      TagsCompanion.insert(
        id: const Value('tag-morning'),
        templateId: 't-coffee',
        name: 'Morning',
        icon: const Value('🌅'),
      ),
    );
  });

  tearDown(() async {
    LocalBackupService.overrideDatabaseFile = null;
    await database.close();
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {}
  });

  group('LocalBackupService Unit Tests', () {
    test('getDatabaseStats returns correct counts from database', () async {
      final stats = await LocalBackupService.getDatabaseStats(database);

      expect(stats.templateCount, equals(1));
      expect(stats.logCount, equals(1));
      expect(stats.tagCount, equals(1));
      expect(stats.dbPath, equals(dbFile.path));
    });

    test('clearAllData wipes all user records and resets order', () async {
      await LocalBackupService.clearAllData(database);

      final stats = await LocalBackupService.getDatabaseStats(database);
      expect(stats.templateCount, equals(0));
      expect(stats.logCount, equals(0));
      expect(stats.tagCount, equals(0));
      expect(stats.repetitiveLogCount, equals(0));
    });

    test('inspectBackupFile correctly inspects and counts records in a valid Vidha backup', () async {
      // Force WAL checkpoint
      await database.customSelect('PRAGMA wal_checkpoint(FULL);').get();

      final metadata = LocalBackupService.inspectBackupFile(dbFile.path);

      expect(metadata.isValid, isTrue);
      expect(metadata.templateCount, equals(1));
      expect(metadata.logCount, equals(1));
      expect(metadata.tagCount, equals(1));
      expect(metadata.fileName, equals('vidha.sqlite'));
      expect(metadata.fileSizeBytes, greaterThan(0));
    });

    test('inspectBackupFile returns isValid: false for non-existent file', () {
      final metadata = LocalBackupService.inspectBackupFile(p.join(tempDir.path, 'missing.sqlite'));

      expect(metadata.isValid, isFalse);
      expect(metadata.errorMessage, contains('File not found'));
    });

    test('inspectBackupFile returns isValid: false for invalid non-Vidha file', () {
      final invalidFile = File(p.join(tempDir.path, 'random.sqlite'));
      invalidFile.writeAsStringSync('This is not a SQLite database file.');

      final metadata = LocalBackupService.inspectBackupFile(invalidFile.path);

      expect(metadata.isValid, isFalse);
      expect(metadata.errorMessage, isNotNull);
    });

    test('exportBackup exports database file and creates valid backup metadata', () async {
      final exportTarget = p.join(tempDir.path, 'exported_vidha.sqlite');

      final exported = await LocalBackupService.exportBackup(
        db: database,
        explicitDestinationPath: exportTarget,
      );

      expect(exported, isNotNull);
      expect(exported!.isValid, isTrue);
      expect(exported.templateCount, equals(1));
      expect(exported.logCount, equals(1));
      expect(File(exportTarget).existsSync(), isTrue);
    });

    test('restoreBackup restores valid backup and generates pre-restore safety snapshot', () async {
      // 1. Export valid backup
      final validBackupPath = p.join(tempDir.path, 'valid_backup.sqlite');
      await LocalBackupService.exportBackup(
        db: database,
        explicitDestinationPath: validBackupPath,
      );

      // 2. Perform restore
      final result = await LocalBackupService.restoreBackup(
        db: database,
        sourceBackupPath: validBackupPath,
      );

      expect(result.isSuccess, isTrue);
      expect(result.restoredMetadata, isNotNull);
      expect(result.restoredMetadata!.logCount, equals(1));
    });

    test('Settings, layout, and category order are exported to database and restored', () async {
      SharedPreferences.setMockInitialValues({
        'pref_concise_across_all_categories': true,
        'home_sections_layout_v1': '[{"id":"quickActions","isVisible":true}]',
        'category_order_backup': '["t-coffee"]',
      });

      final prefs = await SharedPreferences.getInstance();
      await LocalBackupService.exportSettingsToDatabase(database, prefsOverride: prefs);

      // Verify app_settings_backup table contains keys
      final rows = await database.customSelect('SELECT key, value FROM app_settings_backup;').get();
      expect(rows.any((r) => r.read<String>('key') == 'pref_concise_across_all_categories'), isTrue);

      // Mutate preferences
      await prefs.setBool('pref_concise_across_all_categories', false);
      expect(prefs.getBool('pref_concise_across_all_categories'), isFalse);

      // Restore from database
      await LocalBackupService.importSettingsFromDatabase(database, prefsOverride: prefs);

      // Verify restored value
      expect(prefs.getBool('pref_concise_across_all_categories'), isTrue);
    });
  });

  group('SettingsBloc Tests', () {
    late TemplatesBloc templatesBloc;
    late LogsBloc logsBloc;
    late RepetitiveLogsBloc repetitiveLogsBloc;
    late TagsBloc tagsBloc;

    setUp(() {
      templatesBloc = TemplatesBloc(database: database);
      logsBloc = LogsBloc(database: database);
      repetitiveLogsBloc = RepetitiveLogsBloc(database: database);
      tagsBloc = TagsBloc(
        database: database,
        logsBloc: logsBloc,
        repetitiveLogsBloc: repetitiveLogsBloc,
      );
    });

    tearDown(() async {
      await templatesBloc.close();
      await logsBloc.close();
      await repetitiveLogsBloc.close();
      await tagsBloc.close();
    });

    blocTest<SettingsBloc, SettingsState>(
      'emits updated stats when LoadSettingsRequested is added',
      build: () => SettingsBloc(
        database: database,
        templatesBloc: templatesBloc,
        logsBloc: logsBloc,
        tagsBloc: tagsBloc,
        repetitiveLogsBloc: repetitiveLogsBloc,
      ),
      act: (bloc) => bloc.add(const LoadSettingsRequested()),
      wait: const Duration(milliseconds: 100),
      expect: () => [
        isA<SettingsState>().having((s) => s.isLoadingStats, 'isLoadingStats', isTrue),
        isA<SettingsState>()
            .having((s) => s.isLoadingStats, 'isLoadingStats', isFalse)
            .having((s) => s.stats?.templateCount, 'templateCount', equals(1))
            .having((s) => s.stats?.logCount, 'logCount', equals(1)),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'stages backup metadata when SelectBackupFileForRestoreRequested is added with a valid file',
      build: () => SettingsBloc(
        database: database,
        templatesBloc: templatesBloc,
        logsBloc: logsBloc,
        tagsBloc: tagsBloc,
        repetitiveLogsBloc: repetitiveLogsBloc,
      ),
      act: (bloc) => bloc.add(SelectBackupFileForRestoreRequested(filePath: dbFile.path)),
      wait: const Duration(milliseconds: 100),
      expect: () => [
        isA<SettingsState>()
            .having((s) => s.stagedBackup?.isValid, 'isValid', isTrue)
            .having((s) => s.stagedBackup?.templateCount, 'templateCount', equals(1)),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'exports backup when ExportBackupRequested is added with custom destination',
      build: () => SettingsBloc(
        database: database,
        templatesBloc: templatesBloc,
        logsBloc: logsBloc,
        tagsBloc: tagsBloc,
        repetitiveLogsBloc: repetitiveLogsBloc,
      ),
      act: (bloc) {
        final target = p.join(tempDir.path, 'bloc_export.sqlite');
        bloc.add(ExportBackupRequested(destinationPath: target));
      },
      wait: const Duration(milliseconds: 300),
      expect: () => [
        isA<SettingsState>().having((s) => s.isExporting, 'isExporting', isTrue),
        isA<SettingsState>()
            .having((s) => s.isExporting, 'isExporting', isFalse)
            .having((s) => s.lastExportedBackup?.isValid, 'isValid', isTrue)
            .having((s) => s.feedbackMessage, 'feedbackMessage', equals('Backup saved locally')),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'ClearAllDataRequested clears local database and refreshes stats and feedback',
      build: () => SettingsBloc(
        database: database,
        templatesBloc: templatesBloc,
        logsBloc: logsBloc,
        tagsBloc: tagsBloc,
        repetitiveLogsBloc: repetitiveLogsBloc,
      ),
      act: (bloc) => bloc.add(const ClearAllDataRequested()),
      wait: const Duration(milliseconds: 300),
      expect: () => [
        isA<SettingsState>().having((s) => s.isClearing, 'isClearing', isTrue),
        isA<SettingsState>()
            .having((s) => s.isClearing, 'isClearing', isFalse)
            .having((s) => s.stats?.templateCount, 'templates', 0)
            .having((s) => s.stats?.logCount, 'logs', 0)
            .having((s) => s.feedbackMessage, 'feedbackMessage', equals('All data cleared')),
      ],
    );
  });

  group('SettingsScreen Widget Tests', () {
    testWidgets('renders compact section boxes for Data, Cloud, Customization, and About', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakeSettingsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeBloc,
            child: const SettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Data & Storage'), findsOneWidget);
      expect(find.text('Cloud & Account'), findsOneWidget);
      expect(find.text('Customization'), findsOneWidget);
      expect(find.text('About Vidha'), findsOneWidget);
    });

    testWidgets('tapping Data & Storage opens dedicated page with storage footprint', (tester) async {
      final fakeBloc = FakeSettingsBloc(
        state: const SettingsState(
          stats: LocalDatabaseStats(
            fileSizeBytes: 204800,
            templateCount: 4,
            logCount: 42,
            tagCount: 8,
            repetitiveLogCount: 2,
            dbPath: '/test/vidha.sqlite',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeBloc,
            child: const SettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Data & Storage section box
      await tester.tap(find.text('Data & Storage'));
      await tester.pumpAndSettle();

      expect(find.text('Storage Footprint'), findsOneWidget);
      expect(find.text('200.0 KB'), findsOneWidget);
      expect(find.text('Export Local Backup'), findsOneWidget);
      expect(find.text('Restore from Backup'), findsOneWidget);
    });

    testWidgets('tapping Export in Data & Storage dispatches ExportBackupRequested', (tester) async {
      final fakeBloc = FakeSettingsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeBloc,
            child: const SettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Data & Storage'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Export Local Backup'));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<ExportBackupRequested>());
    });

    testWidgets('tapping Restore in Data & Storage dispatches SelectBackupFileForRestoreRequested', (tester) async {
      final fakeBloc = FakeSettingsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeBloc,
            child: const SettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Data & Storage'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Restore from Backup'));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<SelectBackupFileForRestoreRequested>());
    });

    testWidgets('Clear All Data button opens confirmation dialog mentioning safe cloud backups', (tester) async {
      final fakeBloc = FakeSettingsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeBloc,
            child: const SettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('Data & Storage'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('clear_all_data_tile')), findsOneWidget);
      await tester.tap(find.byKey(const Key('clear_all_data_tile')));
      await tester.pumpAndSettle();

      expect(find.text('Clear All Local Data?'), findsOneWidget);
      expect(find.textContaining('Google Drive and your exported backup files will remain safe'), findsOneWidget);

      // Cancel dialog
      fakeBloc.lastAddedEvent = null;
      await tester.tap(find.byKey(const Key('cancel_clear_all_data_button')));
      await tester.pumpAndSettle();
      expect(find.text('Clear All Local Data?'), findsNothing);
      expect(fakeBloc.lastAddedEvent, isNull);

      // Open again and confirm
      await tester.tap(find.byKey(const Key('clear_all_data_tile')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_clear_all_data_button')));
      await tester.pumpAndSettle();

      expect(fakeBloc.lastAddedEvent, isA<ClearAllDataRequested>());
    });

    testWidgets('renders cleanly on narrow mobile screen (300px width) without right overflow', (tester) async {
      tester.view.physicalSize = const Size(300, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakeSettingsBloc(
        state: const SettingsState(
          stats: LocalDatabaseStats(
            fileSizeBytes: 204800,
            templateCount: 4,
            logCount: 42,
            tagCount: 8,
            repetitiveLogCount: 2,
            dbPath: '/test/vidha.sqlite',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeBloc,
            child: const SettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Open Data & Storage
      await tester.tap(find.text('Data & Storage'));
      await tester.pumpAndSettle();

      expect(find.text('Storage Footprint'), findsOneWidget);
      // Verify no overflow exception occurred
      expect(tester.takeException(), isNull);
    });
  });
}
