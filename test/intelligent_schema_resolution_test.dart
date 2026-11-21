import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_event.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class _FakeTemplatesBloc extends Fake implements TemplatesBloc {
  final TemplatesState _state = const TemplatesState();
  @override
  TemplatesState get state => _state;
  @override
  Stream<TemplatesState> get stream => Stream.value(_state);
  @override
  void add(TemplatesEvent event) {}
}

class _FakeLogsBloc extends Fake implements LogsBloc {
  final LogsState _state = const LogsState();
  @override
  LogsState get state => _state;
  @override
  Stream<LogsState> get stream => Stream.value(_state);
}

class _FakeTagsBloc extends Fake implements TagsBloc {
  final TagsState _state = const TagsState();
  @override
  TagsState get state => _state;
  @override
  Stream<TagsState> get stream => Stream.value(_state);
  @override
  void add(TagsEvent event) {}
}

class _FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  final RepetitiveLogsState _state = const RepetitiveLogsState();
  @override
  RepetitiveLogsState get state => _state;
  @override
  Stream<RepetitiveLogsState> get stream => Stream.value(_state);
  @override
  void add(RepetitiveLogsEvent event) {}
}

void main() {
  late AppDatabase db;
  late _FakeTemplatesBloc fakeTemplatesBloc;
  late _FakeLogsBloc fakeLogsBloc;
  late _FakeTagsBloc fakeTagsBloc;
  late _FakeRepetitiveLogsBloc fakeRepetitiveLogsBloc;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    fakeTemplatesBloc = _FakeTemplatesBloc();
    fakeLogsBloc = _FakeLogsBloc();
    fakeTagsBloc = _FakeTagsBloc();
    fakeRepetitiveLogsBloc = _FakeRepetitiveLogsBloc();
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildApp(Widget child) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
        BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
        BlocProvider<TagsBloc>.value(value: fakeTagsBloc),
        BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepetitiveLogsBloc),
      ],
      child: RepositoryProvider<AppDatabase>.value(
        value: db,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: child,
        ),
      ),
    );
  }

  group('Intelligent Incompatible Schema Resolution Tests', () {
    testWidgets('Adding a new numeric field does not break existing logs and saves directly without dialog', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Seed category with 2 fields
      const template = Template(
        id: 'tpl-runs',
        name: 'Running',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        numeric1Label: 'Distance',
        unit1Label: 'km',
        numeric2Label: 'Duration',
        unit2Label: 'min',
      );
      await db.into(db.templates).insert(template);

      // Insert existing logs with values for Distance and Duration
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-1'),
          templateId: 'tpl-runs',
          logTime: DateTime.now(),
          numeric1: const Value(5.0),
          numeric2: const Value(30.0),
        ),
      );

      await tester.pumpWidget(buildApp(const CreateTemplateScreen(existingTemplate: template)));
      await tester.pumpAndSettle();

      // Add a 3rd field: "Heart Rate"
      await tester.tap(find.byKey(const Key('add_numeric_field_button')));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'Numeric 3 Label'), 'Heart Rate');
      await tester.tap(find.byKey(const Key('save_numeric_modal_button')));
      await tester.pumpAndSettle();

      // Save Changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // Should save directly with NO incompatible dialog
      expect(find.text('Incompatible Schema Changes'), findsNothing);

      // Check log in database: still intact with numeric1 & numeric2, and numeric3 is null
      final logs = await (db.select(db.logs)..where((l) => l.templateId.equals('tpl-runs'))).get();
      expect(logs.length, 1);
      expect(logs.first.numeric1, 5.0);
      expect(logs.first.numeric2, 30.0);
      expect(logs.first.numeric3, isNull);
    });

    testWidgets('Deleting a field that has NO logged values saves directly without dialog', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Category with 3 fields, but numeric3 was never logged
      const template = Template(
        id: 'tpl-runs-2',
        name: 'Running 2',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        numeric1Label: 'Distance',
        numeric2Label: 'Duration',
        numeric3Label: 'Heart Rate',
      );
      await db.into(db.templates).insert(template);

      // Log only has values in numeric1 and numeric2, numeric3 is NULL
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-clean'),
          templateId: 'tpl-runs-2',
          logTime: DateTime.now(),
          numeric1: const Value(10.0),
          numeric2: const Value(60.0),
          numeric3: const Value(null),
        ),
      );

      await tester.pumpWidget(buildApp(const CreateTemplateScreen(existingTemplate: template)));
      await tester.pumpAndSettle();

      // Delete Field #3
      await tester.tap(find.byKey(const Key('configured_numeric_card_3')));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Save changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // No incompatible dialog shown because 0 logs had values in numeric3
      expect(find.text('Incompatible Schema Changes'), findsNothing);

      final logs = await (db.select(db.logs)..where((l) => l.templateId.equals('tpl-runs-2'))).get();
      expect(logs.length, 1);
      expect(logs.first.numeric1, 10.0);
      expect(logs.first.numeric2, 60.0);
    });

    testWidgets('Deleting a field with logged values displays exact breakdown with groupby counts', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const template = Template(
        id: 'tpl-break',
        name: 'Breaking Test',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        numeric1Label: 'Price',
        numeric2Label: 'Tax',
      );
      await db.into(db.templates).insert(template);

      // Insert 2 normal logs and 1 repetitive schedule with Tax (numeric2) populated
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-break-1'),
          templateId: 'tpl-break',
          logTime: DateTime.now(),
          numeric1: const Value(100.0),
          numeric2: const Value(18.0),
        ),
      );
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-break-2'),
          templateId: 'tpl-break',
          logTime: DateTime.now(),
          numeric1: const Value(200.0),
          numeric2: const Value(36.0),
        ),
      );
      await db.into(db.repetitiveLogs).insert(
        RepetitiveLogsCompanion.insert(
          id: const Value('rep-break-1'),
          templateId: 'tpl-break',
          frequency: 'monthly',
          startDate: DateTime.now(),
          nextDueDate: DateTime.now().add(const Duration(days: 30)),
          numeric1: const Value(50.0),
          numeric2: const Value(9.0),
        ),
      );

      await tester.pumpWidget(buildApp(const CreateTemplateScreen(existingTemplate: template)));
      await tester.pumpAndSettle();

      // Delete Field #2 ("Tax")
      await tester.tap(find.byKey(const Key('configured_numeric_card_2')));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Try to save changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // Incompatible dialog MUST appear with exact breakdown
      expect(find.text('Incompatible Schema Changes'), findsOneWidget);
      expect(find.textContaining("Field #2 ('Tax') deleted:"), findsOneWidget);
      expect(find.textContaining('2 logs, 1 repetitive schedule have logged values'), findsOneWidget);
      expect(find.textContaining('Total breaking records: 3'), findsOneWidget);

      // Verify available resolution choices
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Clear Field Values'), findsOneWidget);
      final clearBtn = tester.widget<FilledButton>(
        find.ancestor(of: find.text('Clear Field Values'), matching: find.byType(FilledButton)),
      );
      expect(clearBtn.style?.backgroundColor?.resolve({}), AppTheme.lightTheme.colorScheme.error);
      expect(find.text('Delete Breaking Records'), findsOneWidget);
    });

    testWidgets('Choosing "Clear Field Values" retains logs and clears the deleted field', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const template = Template(
        id: 'tpl-clear',
        name: 'Clear Values Test',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        numeric1Label: 'Calories',
        numeric2Label: 'Fat',
      );
      await db.into(db.templates).insert(template);

      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-clear-1'),
          templateId: 'tpl-clear',
          logTime: DateTime.now(),
          numeric1: const Value(500.0),
          numeric2: const Value(20.0),
        ),
      );

      await tester.pumpWidget(buildApp(const CreateTemplateScreen(existingTemplate: template)));
      await tester.pumpAndSettle();

      // Delete Field #2 ("Fat")
      await tester.tap(find.byKey(const Key('configured_numeric_card_2')));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Save changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // Tap "Clear Field Values"
      await tester.tap(find.text('Clear Field Values'));
      await tester.pumpAndSettle();

      // Log must still exist, with numeric1 preserved and numeric2 set to null!
      final logs = await (db.select(db.logs)..where((l) => l.templateId.equals('tpl-clear'))).get();
      expect(logs.length, 1);
      expect(logs.first.numeric1, 500.0);
      expect(logs.first.numeric2, isNull);
    });

    testWidgets('Choosing "Delete Breaking Records" deletes only records that had the field', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const template = Template(
        id: 'tpl-selective-delete',
        name: 'Selective Delete Test',
        templateType: 'standard',
        allowsSelfGrouping: true,
        isPinnedToDashboard: false,
        numeric1Label: 'Score',
        numeric2Label: 'Bonus',
      );
      await db.into(db.templates).insert(template);

      // Log 1 HAS bonus (breaking)
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-has-bonus'),
          templateId: 'tpl-selective-delete',
          logTime: DateTime.now(),
          numeric1: const Value(100.0),
          numeric2: const Value(50.0),
        ),
      );

      // Log 2 DOES NOT have bonus (numeric2 is null) -> safe!
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-no-bonus'),
          templateId: 'tpl-selective-delete',
          logTime: DateTime.now(),
          numeric1: const Value(80.0),
          numeric2: const Value(null),
        ),
      );

      await tester.pumpWidget(buildApp(const CreateTemplateScreen(existingTemplate: template)));
      await tester.pumpAndSettle();

      // Delete Field #2 ("Bonus")
      await tester.tap(find.byKey(const Key('configured_numeric_card_2')));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Save changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // Breakdown reports only 1 breaking log
      expect(find.textContaining('1 log has logged values'), findsOneWidget);

      // Tap "Delete Breaking Records"
      await tester.tap(find.text('Delete Breaking Records'));
      await tester.pumpAndSettle();

      // Log 1 (which had bonus) was deleted, but Log 2 (which had no bonus) survives!
      final logs = await (db.select(db.logs)..where((l) => l.templateId.equals('tpl-selective-delete'))).get();
      expect(logs.length, 1);
      expect(logs.first.id, 'log-no-bonus');
      expect(logs.first.numeric1, 80.0);
    });
  });
}
