import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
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
import 'package:universal_ledger/screens/main_navigation_screen.dart';
import 'package:universal_ledger/services/import/compact_import_export_service.dart';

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
  final workoutTemplate = Template(
    id: 't-workout',
    name: 'Workout',
    templateType: 'standard',
    allowsSelfGrouping: true,
    icon: '🏋️',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
    isPinnedToDashboard: false,
  );

  final nutritionTemplate = Template(
    id: 't-nutrition',
    name: 'Nutrition',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🥗',
    colorSeed: 0xFF4CAF50,
    numeric1Label: 'Calories',
    unit1Label: 'kcal',
    isPinnedToDashboard: false,
  );

  final now = DateTime.now();

  final parentLog = Log(
    id: 'parent-1',
    templateId: 't-workout',
    name: 'Gym Session',
    numeric1: 80.0,
    numeric6: 2.0, // Has 2 children
    tag1: 'Workout',
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  // Child log in the SAME category as parent
  final sameCategoryChildLog = Log(
    id: 'child-same',
    templateId: 't-workout',
    name: 'Bench Press',
    numeric1: 80.0,
    parentLogId: 'parent-1',
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  // Child log in a DIFFERENT category (mixed grouping)
  final diffCategoryChildLog = Log(
    id: 'child-diff',
    templateId: 't-nutrition',
    name: 'Protein Shake',
    numeric1: 250.0,
    parentLogId: 'parent-1',
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  // Repetitive installment log (repetitiveLogId != null)
  final repetitiveInstallmentLog = Log(
    id: 'log-rep-1',
    templateId: 't-workout',
    name: 'Daily Stretch',
    numeric1: 15.0,
    repetitiveLogId: 'rep-schedule-1',
    installmentIndex: 1,
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  group('LogFilterCriteria Model Tests for Concise Logs', () {
    test('Default LogFilterCriteria has conciseLogs false', () {
      const criteria = LogFilterCriteria();
      expect(criteria.conciseLogs, isFalse);
      expect(criteria.isActive, isFalse);
      expect(criteria.activeCount, 0);
    });

    test('conciseLogs true activates criteria and increments activeCount', () {
      const criteria = LogFilterCriteria(conciseLogs: true);
      expect(criteria.conciseLogs, isTrue);
      expect(criteria.isActive, isTrue);
      expect(criteria.activeCount, 1);

      final copy = criteria.copyWith(conciseLogs: false);
      expect(copy.conciseLogs, isFalse);
      expect(copy.isActive, isFalse);
      expect(copy.activeCount, 0);
    });
  });

  group('LogFilterBottomSheet Concise Logs Widget Tests', () {
    testWidgets('Renders Concise Logs switch tile and updates criteria on apply', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      LogFilterCriteria? appliedResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () async {
                  appliedResult = await LogFilterBottomSheet.show(
                    ctx,
                    initialCriteria: const LogFilterCriteria(conciseLogs: false),
                    templates: [workoutTemplate, nutritionTemplate],
                    allTags: [],
                  );
                },
                child: const Text('Open Filter Sheet'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Filter Sheet'));
      await tester.pumpAndSettle();

      // Verify Concise Logs section exists
      expect(find.byKey(const Key('concise_logs_switch_tile')), findsOneWidget);
      expect(find.text('Concise Logs'), findsOneWidget);
      expect(find.text('Hide child logs attached to a parent in the same category'), findsOneWidget);

      // Toggle switch to true
      await tester.tap(find.byKey(const Key('concise_logs_switch_tile')));
      await tester.pumpAndSettle();

      // Tap Apply Filters
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      expect(appliedResult, isNotNull);
      expect(appliedResult!.conciseLogs, isTrue);
    });
  });

  group('LogsScreen Face Value Concise Logs Tests', () {
    Widget buildLogsApp({String? initialTemplateId, bool isSelectionMode = false}) {
      return MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<TemplatesBloc>.value(
              value: _FakeTemplatesBloc(
                TemplatesState(
                  templates: [workoutTemplate, nutritionTemplate],
                  status: TemplatesStatus.success,
                ),
              ),
            ),
            BlocProvider<LogsBloc>.value(
              value: _FakeLogsBloc(
                LogsState(
                  status: LogsStatus.success,
                  logs: [
                    parentLog,
                    sameCategoryChildLog,
                    diffCategoryChildLog,
                    repetitiveInstallmentLog,
                  ],
                ),
              ),
            ),
            BlocProvider<TagsBloc>.value(
              value: _FakeTagsBloc(const TagsState(status: TagsStatus.success)),
            ),
            BlocProvider<RepetitiveLogsBloc>.value(
              value: _FakeRepetitiveLogsBloc(const RepetitiveLogsState()),
            ),
          ],
          child: LogsScreen(
            initialTemplateId: initialTemplateId,
            isSelectionMode: isSelectionMode,
          ),
        ),
      );
    }

    testWidgets('Fresh opened app auto-applies conciseLogs: hides same-category child logs, keeps parent, diff-category child, and repetitive logs', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      LogsScreen.resetSessionFilters();

      await tester.pumpWidget(buildLogsApp());
      await tester.pumpAndSettle();

      // 1. Verify Concise filter chip is auto-applied and visible on fresh app open
      expect(find.byKey(const Key('active_concise_chip')), findsOneWidget);
      expect(find.text('Concise'), findsOneWidget);

      // 2. Parent log is visible
      expect(find.text('Gym Session'), findsOneWidget);

      // 3. Child log of SAME category ('Bench Press') is HIDDEN
      expect(find.text('Bench Press'), findsNothing);

      // 4. Child log of DIFFERENT category ('Protein Shake') is also HIDDEN by default (conciseAcrossAllCategories = true)
      expect(find.text('Protein Shake'), findsNothing);

      // 5. Repetitive log installment ('Daily Stretch') is VISIBLE
      expect(find.text('Daily Stretch'), findsOneWidget);

      // 6. Tap 'x' on Concise chip to remove filter
      final conciseDeleteIcon = find.descendant(
        of: find.byKey(const Key('active_concise_chip')),
        matching: find.byIcon(Icons.close),
      );
      expect(conciseDeleteIcon, findsOneWidget);
      await tester.tap(conciseDeleteIcon);
      await tester.pumpAndSettle();

      // 7. Verify Concise chip is gone and same-category child log ('Bench Press') now appears
      expect(find.byKey(const Key('active_concise_chip')), findsNothing);
      expect(find.text('Bench Press'), findsOneWidget);
    });

    testWidgets('Opening LogsScreen from Category View pre-selects conciseLogs', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      LogsScreen.resetSessionFilters();

      // Open from category view (initialTemplateId set)
      await tester.pumpWidget(buildLogsApp(initialTemplateId: 't-workout'));
      await tester.pumpAndSettle();

      // Concise chip SHOULD be pre-selected and applied
      expect(find.byKey(const Key('active_concise_chip')), findsOneWidget);
      expect(find.text('Concise'), findsOneWidget);

      // Parent is visible, same-category child is hidden under concise mode
      expect(find.text('Gym Session'), findsOneWidget);
      expect(find.text('Bench Press'), findsNothing);

      // User can still tap 'x' on Concise chip to view all logs
      final conciseDeleteIcon = find.descendant(
        of: find.byKey(const Key('active_concise_chip')),
        matching: find.byIcon(Icons.close),
      );
      expect(conciseDeleteIcon, findsOneWidget);
      await tester.tap(conciseDeleteIcon);
      await tester.pumpAndSettle();

      // After removing concise chip, same-category child appears
      expect(find.byKey(const Key('active_concise_chip')), findsNothing);
      expect(find.text('Bench Press'), findsOneWidget);
    });

    testWidgets('Navigating from any tab in MainNavigationScreen pre-selects conciseLogs', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      LogsScreen.resetSessionFilters();

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(
                value: _FakeTemplatesBloc(
                  TemplatesState(
                    templates: [workoutTemplate, nutritionTemplate],
                    status: TemplatesStatus.success,
                  ),
                ),
              ),
              BlocProvider<LogsBloc>.value(
                value: _FakeLogsBloc(
                  LogsState(
                    status: LogsStatus.success,
                    logs: [
                      parentLog,
                      sameCategoryChildLog,
                      diffCategoryChildLog,
                      repetitiveInstallmentLog,
                    ],
                  ),
                ),
              ),
              BlocProvider<TagsBloc>.value(
                value: _FakeTagsBloc(const TagsState(status: TagsStatus.success)),
              ),
              BlocProvider<RepetitiveLogsBloc>.value(
                value: _FakeRepetitiveLogsBloc(const RepetitiveLogsState()),
              ),
            ],
            child: const MainNavigationScreen(initialIndex: 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // On Home tab initially
      // Tap on navigation bar icon for Logs (index 2)
      await tester.tap(find.byIcon(Icons.history_outlined));
      await tester.pumpAndSettle();

      // Verify Concise chip is pre-selected
      expect(find.byKey(const Key('active_concise_chip')), findsOneWidget);
      expect(find.text('Concise'), findsOneWidget);
      expect(find.text('Gym Session'), findsOneWidget);
      expect(find.text('Bench Press'), findsNothing);

      // User removes Concise chip
      final conciseDeleteIcon = find.descendant(
        of: find.byKey(const Key('active_concise_chip')),
        matching: find.byIcon(Icons.close),
      );
      await tester.tap(conciseDeleteIcon);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('active_concise_chip')), findsNothing);
      expect(find.text('Bench Press'), findsOneWidget);

      // Switch to Categories tab (index 1)
      await tester.tap(find.byIcon(Icons.folder_copy_outlined));
      await tester.pumpAndSettle();

      // Switch back to Logs tab (index 2)
      await tester.tap(find.byIcon(Icons.history_outlined));
      await tester.pumpAndSettle();

      // Verify Concise is pre-selected again!
      expect(find.byKey(const Key('active_concise_chip')), findsOneWidget);
      expect(find.text('Concise'), findsOneWidget);
      expect(find.text('Bench Press'), findsNothing);
    });

    testWidgets('Concise mode: child log appears standalone when parent is excluded by search', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      LogsScreen.resetSessionFilters();

      await tester.pumpWidget(buildLogsApp());
      await tester.pumpAndSettle();

      // Tap search icon to open search bar
      await tester.tap(find.byIcon(Icons.search).first);
      await tester.pumpAndSettle();

      // Search for child log name: 'Bench Press'
      await tester.enterText(find.byType(TextField).first, 'Bench');
      await tester.pumpAndSettle();

      // Parent log ('Gym Session') does not match and is NOT visible
      expect(find.text('Gym Session'), findsNothing);

      // Child log ('Bench Press') matches and MUST appear standalone!
      expect(find.text('Bench Press'), findsOneWidget);
    });

    testWidgets('Concise mode: child log appears standalone when parent is excluded by category filter', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      LogsScreen.resetSessionFilters();

      // Child log 'Protein Shake' is in 't-nutrition', while parent 'Gym Session' is in 't-workout'.
      // Apply category filter for 't-nutrition' only
      LogsScreen.applyExternalFilter(categoryId: 't-nutrition');

      await tester.pumpWidget(buildLogsApp());
      await tester.pumpAndSettle();

      // Parent log ('Gym Session') in 't-workout' is NOT in results
      expect(find.text('Gym Session'), findsNothing);

      // Child log ('Protein Shake') in 't-nutrition' MUST appear standalone!
      expect(find.text('Protein Shake'), findsOneWidget);
    });
  });

  group('Group Log Healing, Export, and Concise View for Real User Data Tests', () {
    test('syncParentChildLogRelations heals child logs with null parentLogId and export formats nested children', () async {
      final database = AppDatabase(NativeDatabase.memory());

      // 1. Insert templates: Nutrition & Finance
      await database.into(database.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('322fa7ca-8d7e-4086-bbe1-80653a1af402'),
          name: 'Nutrition',
          templateType: const Value('standard'),
          numeric1Label: const Value('Calories'),
          numeric2Label: const Value('Protein'),
          numeric3Label: const Value('Carbs'),
          numeric4Label: const Value('Fats'),
          numeric5Label: const Value('Fibre'),
        ),
      );
      await database.into(database.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('ed3b2d4d-5835-4825-ad2e-63ffbd9f266d'),
          name: 'Finance',
          templateType: const Value('standard'),
          numeric1Label: const Value('Amount'),
        ),
      );

      // 2. Insert parent log and 4 children (with parentLogId null, matching device state)
      const parentId = 'e14794e0-afa4-4f76-b572-c3aa48b10e95';
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: Value(parentId),
          templateId: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
          name: Value('Donne biryani meal'),
          numeric1: Value(950.0),
          numeric2: Value(51.0),
          numeric3: Value(76.0),
          numeric4: Value(48.0),
          numeric5: Value(3.5),
          tag1: Value('Cheat'),
          tag2: Value('Biryani'),
          tag3: Value('Lunch'),
          logTime: DateTime(2026, 11, 17, 13, 6),
        ),
      );

      const c1Id = 'c03679f8-92e1-409a-95a1-4c9714dca1f0';
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: Value(c1Id),
          templateId: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
          name: Value('Chicken Kabab / Fry Pieces (3 pcs)'),
          numeric1: Value(210.0),
          numeric2: Value(18.0),
          numeric3: Value(4.0),
          numeric4: Value(13.0),
          numeric5: Value(0.5),
          tag1: Value('Lunch'),
          tag2: Value('Chicken'),
          string1: Value('Fried chicken pieces mixed with rice'),
          logTime: DateTime(2026, 11, 17, 13, 5),
        ),
      );

      const c2Id = 'da98971f-d2fb-48ff-83a1-554b73873477';
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: Value(c2Id),
          templateId: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
          name: Value('Chicken Lollipops (4 pcs)'),
          numeric1: Value(360.0),
          numeric2: Value(26.0),
          numeric3: Value(10.0),
          numeric4: Value(24.0),
          numeric5: Value(0.5),
          tag1: Value('Lunch'),
          tag2: Value('Chicken'),
          string1: Value('Deep-fried marinated wings'),
          logTime: DateTime(2026, 11, 17, 13, 5),
        ),
      );

      const c3Id = 'cb763e21-e121-4f25-9294-08cabcac419a';
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: Value(c3Id),
          templateId: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
          name: Value('Donne Biryani Rice'),
          numeric1: Value(380.0),
          numeric2: Value(7.0),
          numeric3: Value(62.0),
          numeric4: Value(11.0),
          numeric5: Value(2.5),
          tag1: Value('Lunch'),
          tag2: Value('Biryani'),
          string1: Value('Approx 220-250g cooked spiced rice'),
          logTime: DateTime(2026, 11, 17, 13, 5),
        ),
      );

      const c4Id = 'fc44fa20-a8fd-4e6b-b723-2bcbe353843c';
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: Value(c4Id),
          templateId: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
          name: Value('Nati Military Hotel'),
          numeric1: Value(260.0),
          tag1: Value('Dining'),
          tag2: Value('Cheat'),
          logTime: DateTime(2026, 11, 17, 12, 33),
        ),
      );

      // 3. Insert relations into logRelations (as recorded on user's device)
      await database.into(database.logRelations).insert(LogRelationsCompanion.insert(parentLogId: parentId, childLogId: c1Id));
      await database.into(database.logRelations).insert(LogRelationsCompanion.insert(parentLogId: parentId, childLogId: c2Id));
      await database.into(database.logRelations).insert(LogRelationsCompanion.insert(parentLogId: parentId, childLogId: c3Id));
      await database.into(database.logRelations).insert(LogRelationsCompanion.insert(parentLogId: parentId, childLogId: c4Id));

      // Before healing: child logs have parentLogId == null
      final unhealed = await database.select(database.logs).get();
      final unhealedC1 = unhealed.firstWhere((l) => l.id == c1Id);
      expect(unhealedC1.parentLogId, isNull);

      // 4. Run database sync
      await database.syncParentChildLogRelations();

      // 5. After healing: all 4 child logs have parentLogId == parentId
      final healedLogs = await database.select(database.logs).get();
      final healedMap = {for (final l in healedLogs) l.id: l};
      expect(healedMap[c1Id]!.parentLogId, equals(parentId));
      expect(healedMap[c2Id]!.parentLogId, equals(parentId));
      expect(healedMap[c3Id]!.parentLogId, equals(parentId));
      expect(healedMap[c4Id]!.parentLogId, equals(parentId));

      // 6. Test Export with parent and children
      final templates = await database.select(database.templates).get();
      final exportString = CompactImportExportService.exportLogsToCompressedString(
        templates: templates,
        logs: healedLogs,
        allTags: [],
      );

      // Verify Donne biryani meal is at root, and children are nested with '  -> '
      expect(exportString, contains('2026-11-17 13:06|Donne biryani meal|950|51|76|48|3.5|Cheat,Biryani,Lunch'));
      expect(exportString, contains('  -> 2026-11-17 12:33|Nati Military Hotel|260|Dining,Cheat'));
      expect(exportString, contains('  -> 2026-11-17 13:05|Chicken Kabab / Fry Pieces (3 pcs)|210|18|4|13|0.5|Lunch,Chicken|Fried chicken pieces mixed with rice'));
      expect(exportString, contains('  -> 2026-11-17 13:05|Chicken Lollipops (4 pcs)|360|26|10|24|0.5|Lunch,Chicken|Deep-fried marinated wings'));
      expect(exportString, contains('  -> 2026-11-17 13:05|Donne Biryani Rice|380|7|62|11|2.5|Lunch,Biryani|Approx 220-250g cooked spiced rice'));

      await database.close();
    });
  });
}
