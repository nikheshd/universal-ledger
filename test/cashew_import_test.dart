import 'dart:convert';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/templates/import_logs_modal.dart';
import 'package:universal_ledger/services/import/cashew_import_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';

void main() {
  const cashewDbPath = r'C:\Users\user\Downloads\Mobile Devices\cashew-db-v48-Pixel112026-11-14-11-49-46-250Z.sql';

  final financeTemplate = Template(
    id: 't-finance',
    name: 'Finance',
    templateType: 'standard',
    allowsSelfGrouping: false,
    numeric1Label: 'Expense',
    unit1Label: '₹',
    displayFormat: '[Expense] [₹]',
    colorSeed: 0xFF4CAF50,
    isPinnedToDashboard: false,
  );

  final otherTemplate = Template(
    id: 't-other',
    name: 'Weight',
    templateType: 'standard',
    allowsSelfGrouping: false,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
    displayFormat: '[Weight] [kg]',
    colorSeed: 0xFF2196F3,
    isPinnedToDashboard: false,
  );

  group('CashewImportService Tests', () {
    test('Returns fatal error when file does not exist', () {
      final res = CashewImportService.importFromSqliteFile(
        filePath: 'non_existent_file.sql',
        template: financeTemplate,
      );
      expect(res.isValid, isFalse);
      expect(res.fatalErrors.first, contains('not found'));
    });

    test('Parses real Cashew SQLite database and extracts all 939 paid expenses', () {
      if (!File(cashewDbPath).existsSync()) {
        // Skip if file not on this host
        return;
      }

      final res = CashewImportService.importFromSqliteFile(
        filePath: cashewDbPath,
        template: financeTemplate,
      );

      expect(res.isValid, isTrue);
      expect(res.fatalErrors, isEmpty);
      expect(res.stagedLogs.length, 939);

      // Verify every log has positive amount and <= 3 tags, with Imported tag first
      for (final log in res.stagedLogs) {
        expect(log.numeric1, isNotNull);
        expect(log.numeric1!, greaterThanOrEqualTo(0.0));
        expect(log.tags.length, inInclusiveRange(1, 3));
        expect(log.tags, contains('Imported'));
        expect(log.tags.first, 'Imported');
      }

      // Verify new tags include category icons and 'Imported' with file_download_outlined
      final importedTag = res.newTagsToCreate.firstWhere((t) => t.name == 'Imported');
      expect(importedTag.icon, 'file_download_outlined');

      final diningTag = res.newTagsToCreate.firstWhere((t) => t.name == 'Dining');
      expect(diningTag.icon, '🍽️');

      final groceriesTag = res.newTagsToCreate.firstWhere((t) => t.name == 'Groceries');
      expect(groceriesTag.icon, '🛒');
    });

    test('exportToJsonString generates valid JSON payload with 939 logs', () {
      if (!File(cashewDbPath).existsSync()) return;

      final jsonStr = CashewImportService.exportToJsonString(
        filePath: cashewDbPath,
        categoryName: 'Finance',
      );

      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['version'], 1);
      expect(decoded['categoryName'], 'Finance');
      expect(decoded['logs'] is List, isTrue);
      expect((decoded['logs'] as List).length, 939);
    });
  });

  group('ImportLogsModal Category-Specific Cashew Tab Tests', () {
    late AppDatabase memoryDb;
    late LogsBloc logsBloc;
    late TagsBloc tagsBloc;

    setUp(() {
      memoryDb = AppDatabase(NativeDatabase.memory());
      logsBloc = LogsBloc(database: memoryDb);
      tagsBloc = TagsBloc(database: memoryDb);
    });

    tearDown(() async {
      await logsBloc.close();
      await tagsBloc.close();
      await memoryDb.close();
    });

    testWidgets('Cashew DB tab is NOT shown for non-finance category', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: Scaffold(
              body: ImportLogsModal(template: otherTemplate),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // For "Weight" template, only single tab exists: Paste Data
      expect(find.widgetWithText(Tab, 'Cashew DB'), findsNothing);
      expect(find.widgetWithText(Tab, 'AI Prompt'), findsNothing);
      expect(find.widgetWithText(Tab, 'Paste Data'), findsOneWidget);
    });

    testWidgets('Cashew DB tab IS shown exclusively when category is Finance', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: Scaffold(
              body: ImportLogsModal(template: financeTemplate),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // For "Finance" template, 2 tabs exist: Cashew DB and Paste Data
      expect(find.widgetWithText(Tab, 'Cashew DB'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'AI Prompt'), findsNothing);
      expect(find.widgetWithText(Tab, 'Paste Data'), findsOneWidget);

      // Verify Cashew tab contents - file selection option is shown, not text input
      expect(find.text('Direct Cashew Backup Import'), findsOneWidget);
      expect(find.text('Add Cashew Backup File'), findsOneWidget);
      expect(find.text('Choose File'), findsOneWidget);
      expect(find.text('Cashew Database File Path'), findsNothing);
      expect(find.text('Load & Preview Expenses'), findsOneWidget);

      // Button is disabled when no file is added
      final loadButton = tester.widget<FilledButton>(find.byKey(const Key('load_cashew_button')));
      expect(loadButton.onPressed, isNull);
    });

    testWidgets('User can add, change, and remove file using file selection option', (tester) async {
      String? mockPickedPath;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: Scaffold(
              body: ImportLogsModal(
                template: financeTemplate,
                filePickerOverride: () async => mockPickedPath,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially shows Add File option
      expect(find.byKey(const Key('add_cashew_file_button')), findsOneWidget);
      expect(find.byKey(const Key('selected_cashew_file_card')), findsNothing);

      // Simulate user selecting a file
      mockPickedPath = r'C:\Users\test\backup\my_cashew_backup.sql';
      await tester.tap(find.byKey(const Key('add_cashew_file_button')));
      await tester.pumpAndSettle();

      // Card is now shown with file name and status
      expect(find.byKey(const Key('selected_cashew_file_card')), findsOneWidget);
      expect(find.text('my_cashew_backup.sql'), findsOneWidget);
      expect(find.text('File ready to import'), findsOneWidget);
      expect(find.byKey(const Key('change_cashew_file_button')), findsOneWidget);

      // Load & Preview Expenses button is now enabled
      final loadBtn = tester.widget<FilledButton>(find.byKey(const Key('load_cashew_button')));
      expect(loadBtn.onPressed, isNotNull);

      // User changes file
      mockPickedPath = r'C:\Users\test\backup\new_cashew.db';
      await tester.tap(find.byKey(const Key('change_cashew_file_button')));
      await tester.pumpAndSettle();

      expect(find.text('new_cashew.db'), findsOneWidget);

      // User removes file
      await tester.tap(find.byKey(const Key('remove_cashew_file_button')));
      await tester.pumpAndSettle();

      // Reverts back to Add File button
      expect(find.byKey(const Key('add_cashew_file_button')), findsOneWidget);
      expect(find.byKey(const Key('selected_cashew_file_card')), findsNothing);
      expect(tester.widget<FilledButton>(find.byKey(const Key('load_cashew_button'))).onPressed, isNull);
    });

    testWidgets('Gracefully handles MissingPluginException with clear restart instructions and no manual path entry', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: Scaffold(
              body: ImportLogsModal(
                template: financeTemplate,
                filePickerOverride: () async {
                  throw MissingPluginException('No implementation found for method any on channel ...filepicker');
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Add File
      await tester.tap(find.byKey(const Key('add_cashew_file_button')));
      await tester.pumpAndSettle();

      // Error message explains that native file picker requires app restart
      expect(find.textContaining('restart'), findsOneWidget);
      expect(find.byKey(const Key('manual_cashew_path_field')), findsNothing);
      expect(find.byKey(const Key('attach_manual_path_button')), findsNothing);
    });
  });
}
