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
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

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
  group('FormulaEvaluator Non-Editable Derivation Enforcement', () {
    test('validateFormula rejects variables that are not in availableIndices (non-editable)', () {
      final labels = {1: 'Price', 2: 'Tax', 3: 'Total'};
      // Only field 1 (Price) is editable
      final available = [1];

      // Formula using Price (num1) is valid
      final validErr = FormulaEvaluator.validateFormula(
        formula: 'num1 * 1.2',
        targetIndex: 3,
        availableIndices: available,
        fieldLabels: labels,
      );
      expect(validErr, isNull);

      // Formula using Tax (num2), which is non-editable / not in available, must be rejected!
      final invalidErr = FormulaEvaluator.validateFormula(
        formula: 'num1 + num2',
        targetIndex: 3,
        availableIndices: available,
        fieldLabels: labels,
      );
      expect(invalidErr, isNotNull);
      expect(invalidErr, contains('is not editable'));
      expect(invalidErr, contains('Calculation functions can only be derived from editable fields'));
    });
  });

  group('Category Deletion & Cascade Records with Child Detachment Tests', () {
    late AppDatabase db;
    late TemplatesBloc templatesBloc;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      templatesBloc = TemplatesBloc(database: db);
    });

    tearDown(() async {
      await templatesBloc.close();
      await db.close();
    });

    test('Deleting a category deletes all its records and detaches child logs of other categories', () async {
      // 1. Create Template A and Template B
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-a'),
          name: 'Category A',
          templateType: const Value('standard'),
          allowsSelfGrouping: const Value(false),
          numeric1Label: const Value('Amount'),
        ),
      );
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t-b'),
          name: 'Category B',
          templateType: const Value('standard'),
          allowsSelfGrouping: const Value(false),
          numeric1Label: const Value('Score'),
        ),
      );

      // 2. Insert Parent Log in Cat A
      final now = DateTime.now();
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-a-parent'),
          templateId: 't-a',
          logTime: now,
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // 3. Insert Child Log in Cat B whose parent is in Cat A!
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-b-child'),
          templateId: 't-b',
          logTime: now,
          parentLogId: const Value('log-a-parent'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // 4. Insert Child Log in Cat A whose parent is in Cat A
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-a-child'),
          templateId: 't-a',
          logTime: now,
          parentLogId: const Value('log-a-parent'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // 5. Insert Repetitive Schedule and Scheduled Log in Cat A
      await db.into(db.repetitiveLogs).insert(
        RepetitiveLogsCompanion.insert(
          id: const Value('rep-a'),
          templateId: 't-a',
          name: const Value('Rep A'),
          frequency: 'daily',
          startDate: now,
          nextDueDate: now,
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await db.into(db.scheduledLogs).insert(
        ScheduledLogsCompanion.insert(
          id: const Value('sched-a'),
          templateId: 't-a',
          scheduledDate: now,
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Dispatch DeleteTemplateRequested for Category A
      templatesBloc.add(const DeleteTemplateRequested('t-a'));
      await pumpEventQueue();

      // Verify Category A records are completely gone
      final catALogs = await (db.select(db.logs)..where((l) => l.templateId.equals('t-a'))).get();
      expect(catALogs, isEmpty);

      final catARep = await (db.select(db.repetitiveLogs)..where((r) => r.templateId.equals('t-a'))).get();
      expect(catARep, isEmpty);

      final catASched = await (db.select(db.scheduledLogs)..where((s) => s.templateId.equals('t-a'))).get();
      expect(catASched, isEmpty);

      final catATemplate = await (db.select(db.templates)..where((t) => t.id.equals('t-a'))).get();
      expect(catATemplate, isEmpty);

      // Verify Child Log in Category B was NOT deleted, but detached (parentLogId is null)
      final childLogB = await (db.select(db.logs)..where((l) => l.id.equals('log-b-child'))).getSingle();
      expect(childLogB, isNotNull);
      expect(childLogB.parentLogId, isNull);
    });
  });

  group('CreateTemplateScreen Field Modal Add & Discard Behavior', () {
    testWidgets('Field added only after Add Field is tapped; discard confirmation shown when dirty', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: _FakeTemplatesBloc()),
              BlocProvider<TagsBloc>.value(value: _FakeTagsBloc()),
            ],
            child: const CreateTemplateScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Configured fields starts at 0
      expect(find.text('(0)'), findsOneWidget);

      // Tap Add Numeric Field (+) button
      await tester.tap(find.byKey(const Key('add_numeric_field_button')));
      await tester.pumpAndSettle();

      // Modal is open
      expect(find.text('Add Numeric Field #1'), findsOneWidget);

      // Enter field name
      await tester.enterText(find.widgetWithText(TextField, 'Numeric 1 Label'), 'Distance');
      await tester.pumpAndSettle();

      // Tap close button on modal (dirty state triggers discard confirmation)
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      expect(find.text('Discard field changes?'), findsOneWidget);

      // Tap Cancel -> stays in modal
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Add Numeric Field #1'), findsOneWidget);

      // Tap close again, then tap Discard
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      // Field was NOT added! Active numerics remains 0
      expect(find.text('(0)'), findsOneWidget);
      expect(find.byKey(const Key('configured_numeric_card_1')), findsNothing);

      // Now open modal again, enter Distance and tap "Add Field"
      await tester.tap(find.byKey(const Key('add_numeric_field_button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Numeric 1 Label'), 'Distance');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('save_numeric_modal_button')));
      await tester.pumpAndSettle();

      // Now active numerics is 1 and card is rendered
      expect(find.text('(1)'), findsOneWidget);
      expect(find.byKey(const Key('configured_numeric_card_1')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('configured_numeric_card_1')),
          matching: find.text('Distance'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Tapping close button in QuickLogBottomSheet triggers discard when dirty', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final template = Template(
        id: 't-test',
        name: 'Test',
        templateType: 'standard',
        allowsSelfGrouping: false,
        numeric1Label: 'Value',
        isPinnedToDashboard: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    showModalBottomSheet(
                      context: ctx,
                      isScrollControlled: true,
                      enableDrag: false,
                      builder: (_) => MultiBlocProvider(
                        providers: [
                          BlocProvider<LogsBloc>.value(value: _FakeLogsBloc()),
                          BlocProvider<TemplatesBloc>.value(value: _FakeTemplatesBloc()),
                          BlocProvider<TagsBloc>.value(value: _FakeTagsBloc()),
                          BlocProvider<RepetitiveLogsBloc>.value(value: _FakeRepetitiveLogsBloc()),
                        ],
                        child: QuickLogBottomSheet(template: template),
                      ),
                    );
                  },
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open sheet
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Dedicated drag handle is removed
      expect(find.byKey(const Key('quick_log_top_drag_handle')), findsNothing);

      // Enter a title so sheet is dirty
      final titleField = find.widgetWithText(TextField, 'Log Name (e.g. Dining, Lunch)');
      await tester.enterText(titleField, 'Morning Walk');
      await tester.pumpAndSettle();

      // Tapping close button triggers discard confirmation
      await tester.tap(find.byKey(const Key('close_sheet_button')));
      await tester.pumpAndSettle();

      expect(find.text('Discard log?'), findsOneWidget);
    });

    testWidgets('Header card description toggle shows/hides compact description field', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: _FakeTemplatesBloc()),
              BlocProvider<TagsBloc>.value(value: _FakeTagsBloc()),
            ],
            child: const CreateTemplateScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially shows "Add description" button
      expect(find.text('Add description'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Notes or description for this category...'), findsNothing);

      // Tap "Add description"
      await tester.tap(find.text('Add description'));
      await tester.pumpAndSettle();

      // Now description text field is visible
      expect(find.widgetWithText(TextField, 'Notes or description for this category...'), findsOneWidget);

      // Enter description text
      await tester.enterText(find.widgetWithText(TextField, 'Notes or description for this category...'), 'Daily health records');
      await tester.pumpAndSettle();

      // Tap remove description button
      await tester.tap(find.byTooltip('Remove description'));
      await tester.pumpAndSettle();

      // Returns to "Add description"
      expect(find.text('Add description'), findsOneWidget);
    });
  });
}
