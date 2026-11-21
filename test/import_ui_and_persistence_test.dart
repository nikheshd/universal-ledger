import 'dart:convert';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/templates/import_logs_modal.dart';
import 'package:universal_ledger/screens/templates/import_preview_screen.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/services/import/compact_import_export_service.dart';
import 'package:universal_ledger/services/import/log_import_models.dart';
import 'package:universal_ledger/services/import/log_import_validator.dart';
import 'package:universal_ledger/theme/app_theme.dart';

void main() {
  late AppDatabase db;
  late LogsBloc logsBloc;
  late TagsBloc tagsBloc;
  late TemplatesBloc templatesBloc;

  final testTemplate = Template(
    id: 't-food',
    name: 'Food & Dining',
    description: 'Track daily meals and calories',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🍽️',
    colorSeed: 0xFFFF9800,
    numeric1Label: 'Cost',
    unit1Label: '\$',
    numeric2Label: 'Calories',
    unit2Label: 'kcal',
    displayFormat: '[Cost] [\$] • [Calories] [kcal]',
    isPinnedToDashboard: false,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    logsBloc = LogsBloc(database: db);
    tagsBloc = TagsBloc(database: db);
    templatesBloc = TemplatesBloc(database: db);

    // Seed test template into DB
    await db.into(db.templates).insert(
      TemplatesCompanion.insert(
        id: Value(testTemplate.id),
        name: testTemplate.name,
        icon: Value(testTemplate.icon),
        colorSeed: Value(testTemplate.colorSeed),
        numeric1Label: Value(testTemplate.numeric1Label),
        unit1Label: Value(testTemplate.unit1Label),
        numeric2Label: Value(testTemplate.numeric2Label),
        unit2Label: Value(testTemplate.unit2Label),
        displayFormat: Value(testTemplate.displayFormat),
      ),
    );

    // Seed existing category tag
    await db.into(db.tags).insert(
      TagsCompanion.insert(
        templateId: testTemplate.id,
        name: 'Lunch',
        icon: const Value('🥪'),
      ),
    );

    templatesBloc.add(LoadTemplatesRequested());
    tagsBloc.add(const LoadTagsRequested());
    logsBloc.add(const LoadLogsRequested());
    await logsBloc.stream.firstWhere((s) => s.status == LogsStatus.success);
  });

  tearDown(() async {
    await logsBloc.close();
    await tagsBloc.close();
    await templatesBloc.close();
    await db.close();
  });

  Widget buildTestApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          BlocProvider<LogsBloc>.value(value: logsBloc),
          BlocProvider<TagsBloc>.value(value: tagsBloc),
        ],
        child: child,
      ),
    );
  }

  group('Import UI & Integration Tests', () {
    testWidgets('TemplateDetailScreen provides Import and Export cards and overflow menu', (tester) async {
      await tester.pumpWidget(buildTestApp(TemplateDetailScreen(template: testTemplate)));
      await tester.pumpAndSettle();

      // Category cards has Import and Export cards
      expect(find.byKey(const Key('category_import_card')), findsOneWidget);
      expect(find.byKey(const Key('category_export_card')), findsOneWidget);

      // Overflow menu has "Import Logs" and "Export Logs"
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      expect(find.text('Import Logs'), findsOneWidget);
      expect(find.text('Export Logs'), findsOneWidget);
    });

    testWidgets('Tapping Import card opens ImportLogsModal with prompt box and paste data', (tester) async {
      await tester.pumpWidget(buildTestApp(TemplateDetailScreen(template: testTemplate)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_import_card')));
      await tester.pumpAndSettle();

      // Modal is visible
      expect(find.text('Import Logs'), findsAtLeastNWidgets(1));
      expect(find.widgetWithText(Tab, 'Paste Data'), findsOneWidget);
      expect(find.text('Prompt'), findsOneWidget);
      expect(find.text('Copy Prompt'), findsOneWidget);
      expect(find.text('Validate & Preview'), findsOneWidget);
    });

    testWidgets('Tapping Export card opens export state in LogsScreen and shows Export option in actions menu', (tester) async {
      await tester.pumpWidget(buildTestApp(TemplateDetailScreen(template: testTemplate)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_export_card')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Navigated to LogsScreen in multi-select mode with category selected
      expect(find.byType(LogsScreen), findsOneWidget);
      expect(find.byKey(const Key('multi_select_export_button')), findsOneWidget);
      expect(find.byKey(const Key('multi_select_delete_button')), findsOneWidget);
      expect(find.byKey(const Key('multi_select_all_toggle_button')), findsOneWidget);
      expect(find.byKey(const Key('multi_select_exit_button')), findsOneWidget);
    });

    testWidgets('Validating invalid data displays error messages in ImportLogsModal', (tester) async {
      await tester.pumpWidget(buildTestApp(ImportLogsModal(template: testTemplate)));
      await tester.pumpAndSettle();

      // Switch to Paste Data tab
      await tester.tap(find.widgetWithText(Tab, 'Paste Data'), warnIfMissed: false);
      await tester.pumpAndSettle();

      // Tap Validate without entering text
      await tester.tap(find.text('Validate & Preview'));
      await tester.pumpAndSettle();

      expect(find.text('• Please paste your logs data first.'), findsOneWidget);

      // Enter malformed JSON
      await tester.enterText(find.byType(TextField), '{ malformed: 123 ');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Validate & Preview'));
      await tester.pumpAndSettle();

      expect(find.text('Validation Errors'), findsOneWidget);
    });

    testWidgets('ImportPreviewScreen renders staged candidates with LogCard, grouped by day', (tester) async {
      final now = DateTime.now();
      final validJson = jsonEncode({
        'version': 1,
        'categoryName': 'Food & Dining',
        'newTags': [
          {'name': 'Dinner', 'icon': '🍝'},
          {'name': 'Dessert', 'icon': '🍰'},
        ],
        'logs': [
          {
            'name': 'Pasta Dinner',
            'logTime': now.toIso8601String(),
            'numeric1': 24.50,
            'numeric2': 750.0,
            'tags': ['Dinner'],
            'notes': 'Homemade pasta',
          },
          {
            'name': 'Ice Cream',
            'logTime': now.subtract(const Duration(days: 1)).toIso8601String(),
            'numeric1': 6.0,
            'numeric2': 320.0,
            'tags': ['Dessert'],
          },
        ],
      });

      final validationResult = LogImportValidator.validate(
        rawJson: validJson,
        template: testTemplate,
        categoryTags: [Tag(id: 't-1', templateId: testTemplate.id, name: 'Lunch', icon: '🥪')],
      );

      await tester.pumpWidget(
        buildTestApp(
          ImportPreviewScreen(
            template: testTemplate,
            validationResult: validationResult,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header summary
      expect(find.text('2 entries ready'), findsOneWidget);
      // New tags include Dinner, Dessert, and automatically injected Imported
      expect(find.text('3 new tags to create'), findsOneWidget);

      // Tag chips & card tags
      expect(find.text('🍝 Dinner'), findsNWidgets(2));
      expect(find.text('🍰 Dessert'), findsNWidgets(2));
      expect(find.text('Imported'), findsOneWidget);
      expect(find.byIcon(Icons.file_download_outlined), findsNWidgets(3));

      // Day headers
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);

      // LogCards
      expect(find.byType(LogCard), findsNWidgets(2));
      expect(find.text('Pasta Dinner'), findsOneWidget);
      expect(find.text('Ice Cream'), findsOneWidget);

      // Sticky confirmation button
      expect(find.text('Confirm Import (2 Logs)'), findsOneWidget);
    });

    testWidgets('ImportPreviewScreen renders all tags on candidate LogCard without truncation', (tester) async {
      const rawText = '''
2026-08-09|007 First Light|15|Completed,Favourite,Adventure,Shooter
''';

      final validationResult = CompactImportExportService.parseCompressedFormat(
        rawText: rawText,
        template: testTemplate,
      );

      await tester.pumpWidget(
        buildTestApp(
          ImportPreviewScreen(
            template: testTemplate,
            validationResult: validationResult,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // All 4 custom tags + Imported icon must be rendered on the LogCard in ImportPreviewScreen
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Favourite'), findsOneWidget);
      expect(find.text('Adventure'), findsOneWidget);
      expect(find.text('Shooter'), findsOneWidget);
      expect(find.byIcon(Icons.file_download_outlined), findsAtLeastNWidgets(1));
    });

    testWidgets('Swiping candidate does not dismiss it from import preview', (tester) async {
      final now = DateTime.now();
      final validJson = jsonEncode({
        'version': 1,
        'categoryName': 'Food & Dining',
        'logs': [
          {
            'name': 'Log To Keep',
            'logTime': now.toIso8601String(),
            'numeric1': 10.0,
          },
        ],
      });

      final validationResult = LogImportValidator.validate(
        rawJson: validJson,
        template: testTemplate,
      );

      await tester.pumpWidget(
        buildTestApp(
          ImportPreviewScreen(
            template: testTemplate,
            validationResult: validationResult,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 entry ready'), findsOneWidget);
      expect(find.byType(Dismissible), findsNothing);

      // Attempt swipe
      await tester.drag(find.text('Log To Keep'), const Offset(-500.0, 0.0));
      await tester.pumpAndSettle();

      // Card is still present and not dismissed
      expect(find.text('Log To Keep'), findsOneWidget);
      expect(find.text('1 entry ready'), findsOneWidget);
      expect(find.text('Confirm Import (1 Log)'), findsOneWidget);
    });

    test('Confirming import persists logs and new tags to database with Imported tag', () async {
      final now = DateTime.now();
      final candidate1 = LogImportCandidate(
        name: 'Avocado Toast',
        logTime: now,
        numeric1: 14.50,
        numeric2: 450.0,
        notes: 'Delicious breakfast',
        tags: ['Breakfast', 'Imported'],
      );
      final candidate2 = LogImportCandidate(
        name: 'Coffee',
        logTime: now,
        numeric1: 4.0,
        numeric2: 50.0,
        tags: ['Imported'],
      );

      final newTags = [
        const LogImportTag(name: 'Breakfast', icon: '🥑'),
        const LogImportTag(name: 'Imported', icon: '⤓'),
      ];

      // Dispatch BatchImportLogsRequested
      logsBloc.add(
        BatchImportLogsRequested(
          templateId: testTemplate.id,
          candidates: [candidate1, candidate2],
          newTags: newTags,
        ),
      );

      // Allow BLoC and DB transaction to complete
      await Future.delayed(const Duration(milliseconds: 300));

      // Verify logs in database
      final logsInDb = await (db.select(db.logs)
            ..where((l) => l.templateId.equals(testTemplate.id)))
          .get();

      expect(logsInDb.length, 2);
      final logNames = logsInDb.map((l) => l.name).toList();
      expect(logNames, contains('Avocado Toast'));
      expect(logNames, contains('Coffee'));

      // Verify that every imported log has the 'Imported' tag
      for (final l in logsInDb) {
        final tags = [l.tag1, l.tag2, l.tag3];
        expect(tags, contains('Imported'));
      }

      // Verify new tags created in database
      final tagsInDb = await (db.select(db.tags)
            ..where((t) => t.templateId.equals(testTemplate.id)))
          .get();

      final dbTagNames = tagsInDb.map((t) => t.name).toList();
      expect(dbTagNames, contains('Breakfast'));
      expect(dbTagNames, contains('Imported'));
      expect(dbTagNames, contains('Lunch')); // Pre-existing

      final breakfastTag = tagsInDb.firstWhere((t) => t.name == 'Breakfast');
      expect(breakfastTag.icon, '🥑');

      final importedTag = tagsInDb.firstWhere((t) => t.name == 'Imported');
      expect(importedTag.icon, '⤓');
    });
  });
}
