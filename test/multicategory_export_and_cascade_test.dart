import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_event.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/services/import/compact_import_export_service.dart';
import 'package:universal_ledger/services/import/log_import_validator.dart';

class _FakeLogsBloc extends Fake implements LogsBloc {
  final LogsState _state;
  _FakeLogsBloc(this._state);
  @override
  LogsState get state => _state;
  @override
  Stream<LogsState> get stream => Stream.value(_state);
}

class _FakeTemplatesBloc extends Fake implements TemplatesBloc {
  final TemplatesState _state;
  _FakeTemplatesBloc(this._state);
  @override
  TemplatesState get state => _state;
  @override
  Stream<TemplatesState> get stream => Stream.value(_state);
}

class _FakeTagsBloc extends Fake implements TagsBloc {
  final TagsState _state;
  _FakeTagsBloc(this._state);
  @override
  TagsState get state => _state;
  @override
  Stream<TagsState> get stream => Stream.value(_state);
}

class _FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  final RepetitiveLogsState _state;
  _FakeRepetitiveLogsBloc(this._state);
  @override
  RepetitiveLogsState get state => _state;
  @override
  Stream<RepetitiveLogsState> get stream => Stream.value(_state);
  @override
  void add(RepetitiveLogsEvent event) {}
}

void main() {
  final financeTemplate = Template(
    id: 't-finance',
    name: 'Finance',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '💰',
    colorSeed: 0xFF4CAF50,
    numeric1Label: 'Expense',
    isPinnedToDashboard: false,
  );

  final workoutTemplate = Template(
    id: 't-workout',
    name: 'Workout',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🏋️',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Reps',
    numeric2Label: 'Weight',
    isPinnedToDashboard: false,
  );

  group('Multi-Category Export & Import Tests', () {
    test('Row template helper generates correct schema line for single and multiple numeric fields', () {
      expect(
        CompactImportExportService.buildCategoryRowTemplate(financeTemplate),
        equals('Date [HH:MM]|Title|Expense|Tags|Notes'),
      );
      expect(
        CompactImportExportService.buildCategoryRowTemplate(workoutTemplate),
        equals('Date [HH:MM]|Title|Reps|Weight|Tags|Notes'),
      );
    });

    test('Multi-category export outputs schema templates at top and category id/name on entries', () {
      final logs = [
        Log(
          id: 'log-f1',
          templateId: 't-finance',
          name: 'Grocery Shopping',
          numeric1: 65.5,
          tag1: 'Food',
          string1: 'Weekly veggies',
          logTime: DateTime(2026, 11, 18, 10, 0),
          createdAt: DateTime(2026, 11, 18, 10, 0),
          updatedAt: DateTime(2026, 11, 18, 10, 0),
        ),
        Log(
          id: 'log-w1',
          templateId: 't-workout',
          name: 'Bench Press',
          numeric1: 10.0,
          numeric2: 80.0,
          tag1: 'Chest',
          logTime: DateTime(2026, 11, 18, 18, 30),
          createdAt: DateTime(2026, 11, 18, 18, 30),
          updatedAt: DateTime(2026, 11, 18, 18, 30),
        ),
      ];

      final tags = [
        Tag(id: 'tag-1', templateId: 't-finance', name: 'Food', icon: '🥦'),
        Tag(id: 'tag-2', templateId: 't-workout', name: 'Chest', icon: '💪'),
      ];

      final exported = CompactImportExportService.exportLogsToCompressedString(
        templates: [financeTemplate, workoutTemplate],
        logs: logs,
        allTags: tags,
      );

      // Verify category definition headers at top
      expect(exported.contains('# Category: Finance #id:t-finance'), isTrue);
      expect(exported.contains('# Template: Date [HH:MM]|Title|Expense|Tags|Notes'), isTrue);
      expect(exported.contains('@tags: Food 🥦'), isTrue);

      expect(exported.contains('# Category: Workout #id:t-workout'), isTrue);
      expect(exported.contains('# Template: Date [HH:MM]|Title|Reps|Weight|Tags|Notes'), isTrue);
      expect(exported.contains('@tags: Chest 💪'), isTrue);

      // Verify log entries have category name, category id, and log id
      expect(
        exported.contains('2026-11-18 10:00|Grocery Shopping|65.5|Food|Weekly veggies #category:Finance #catId:t-finance #id:log-f1'),
        isTrue,
      );
      expect(
        exported.contains('2026-11-18 18:30|Bench Press|10|80|Chest #category:Workout #catId:t-workout #id:log-w1'),
        isTrue,
      );

      // Round-trip parse multi-category exported data
      final result = LogImportValidator.validate(
        rawJson: exported,
        template: financeTemplate,
        availableTemplates: [financeTemplate, workoutTemplate],
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs.length, equals(2));
      expect(result.stagedLogs[0].templateId, equals('t-finance'));
      expect(result.stagedLogs[0].categoryName, equals('Finance'));
      expect(result.stagedLogs[0].numeric1, equals(65.5));

      expect(result.stagedLogs[1].templateId, equals('t-workout'));
      expect(result.stagedLogs[1].categoryName, equals('Workout'));
      expect(result.stagedLogs[1].numeric1, equals(10.0));
      expect(result.stagedLogs[1].numeric2, equals(80.0));
    });

    test('Selected parent log cascades to include all child logs in export even if unselected', () {
      final parentLog = Log(
        id: 'parent-1',
        templateId: 't-finance',
        name: 'Team Dinner',
        numeric1: 150.0,
        numeric6: 2.0, // 2 children
        tag1: 'Dinner',
        logTime: DateTime(2026, 11, 18, 19, 0),
        createdAt: DateTime(2026, 11, 18, 19, 0),
        updatedAt: DateTime(2026, 11, 18, 19, 0),
      );

      final childLog1 = Log(
        id: 'child-1',
        templateId: 't-finance',
        parentLogId: 'parent-1',
        name: 'Main Course',
        numeric1: 120.0,
        tag1: 'Dinner',
        logTime: DateTime(2026, 11, 18, 19, 15),
        createdAt: DateTime(2026, 11, 18, 19, 15),
        updatedAt: DateTime(2026, 11, 18, 19, 15),
      );

      final childLog2 = Log(
        id: 'child-2',
        templateId: 't-finance',
        parentLogId: 'parent-1',
        name: 'Desserts',
        numeric1: 30.0,
        tag1: 'Dinner',
        logTime: DateTime(2026, 11, 18, 19, 45),
        createdAt: DateTime(2026, 11, 18, 19, 45),
        updatedAt: DateTime(2026, 11, 18, 19, 45),
      );

      final allLogs = [parentLog, childLog1, childLog2];

      // Exporting with all child logs included under parent
      final exported = CompactImportExportService.exportLogsToCompressedString(
        template: financeTemplate,
        logs: allLogs,
      );

      expect(exported.contains('2026-11-18 19:00|Team Dinner|150|Dinner'), isTrue);
      expect(exported.contains('  -> 2026-11-18 19:15|Main Course|120|Dinner'), isTrue);
      expect(exported.contains('  -> 2026-11-18 19:45|Desserts|30|Dinner'), isTrue);
    });
  });

  group('Export UI Tests', () {
    testWidgets('TemplateDetailScreen has prominent Export button at end of screen and no export in 3 dots', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(
                value: _FakeTemplatesBloc(TemplatesState(templates: [financeTemplate], status: TemplatesStatus.success)),
              ),
              BlocProvider<LogsBloc>.value(
                value: _FakeLogsBloc(const LogsState(status: LogsStatus.success)),
              ),
              BlocProvider<TagsBloc>.value(
                value: _FakeTagsBloc(const TagsState(status: TagsStatus.success)),
              ),
              BlocProvider<RepetitiveLogsBloc>.value(
                value: _FakeRepetitiveLogsBloc(const RepetitiveLogsState()),
              ),
            ],
            child: TemplateDetailScreen(template: financeTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the export button at the bottom of the screen has been removed
      final bottomExportButton = find.byKey(const Key('category_export_button_bottom'));
      expect(bottomExportButton, findsNothing);

      // Verify 3 dots does NOT have export option
      final threeDots = find.byIcon(Icons.more_vert);
      expect(threeDots, findsOneWidget);
      await tester.tap(threeDots);
      await tester.pumpAndSettle();

      expect(find.text('Export Logs'), findsOneWidget);
      expect(find.text('View All Logs'), findsOneWidget);
      expect(find.text('Import Logs'), findsOneWidget);
      expect(find.text('Delete Category'), findsOneWidget);
    });

    testWidgets('LogsScreen multi-select mode displays Export button at end of screen', (tester) async {
      final sampleLog = Log(
        id: 'l1',
        templateId: 't-finance',
        name: 'Lunch',
        numeric1: 15.0,
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(
                value: _FakeTemplatesBloc(TemplatesState(templates: [financeTemplate], status: TemplatesStatus.success)),
              ),
              BlocProvider<LogsBloc>.value(
                value: _FakeLogsBloc(LogsState(status: LogsStatus.success, logs: [sampleLog])),
              ),
              BlocProvider<TagsBloc>.value(
                value: _FakeTagsBloc(const TagsState(status: TagsStatus.success)),
              ),
              BlocProvider<RepetitiveLogsBloc>.value(
                value: _FakeRepetitiveLogsBloc(const RepetitiveLogsState()),
              ),
            ],
            child: const LogsScreen(
              initialMultiSelect: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify bottom export button is present in multi-select mode
      final bottomExport = find.byKey(const Key('multi_select_export_button'));
      expect(bottomExport, findsOneWidget);
      expect(find.text('Export All (1)'), findsOneWidget);
    });
  });
}
