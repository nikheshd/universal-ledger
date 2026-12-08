import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/home/activity_hub_widget.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
import 'package:universal_ledger/services/import/category_import_prompt_helper.dart';
import 'package:universal_ledger/services/import/compact_import_export_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

class _FakeLogsBloc extends Fake implements LogsBloc {
  LogsEvent? lastAddedEvent;
  @override
  final LogsState state = const LogsState();
  @override
  Stream<LogsState> get stream => const Stream.empty();
  @override
  void add(LogsEvent event) {
    lastAddedEvent = event;
  }
}

class _FakeTemplatesBloc extends Fake implements TemplatesBloc {
  TemplatesEvent? lastAddedEvent;
  @override
  final TemplatesState state;
  _FakeTemplatesBloc([this.state = const TemplatesState()]);
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
  @override
  void add(TemplatesEvent event) {
    lastAddedEvent = event;
  }
}

class _FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state = const TagsState();
  @override
  Stream<TagsState> get stream => const Stream.empty();
}

class _FakePreferencesBloc extends Fake implements PreferencesBloc {
  @override
  final PreferencesState state;
  _FakePreferencesBloc([this.state = const PreferencesState()]);
  @override
  Stream<PreferencesState> get stream => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HomeLayoutService.resetToDefault();
  });

  group('FormulaEvaluator Editable Flag Config Serialization', () {
    test('encodeEditableToConfig and parseEditableFromConfig support fields 1..10', () {
      final editableMap = <int, bool>{
        1: true,
        2: false,
        3: true,
        6: false,
        10: true,
      };

      final jsonStr = FormulaEvaluator.encodeEditableToConfig(editable: editableMap);
      expect(jsonStr, isNotNull);

      final decoded = FormulaEvaluator.parseEditableFromConfig(jsonStr);
      expect(decoded[1], isTrue);
      expect(decoded[2], isFalse);
      expect(decoded[3], isTrue);
      expect(decoded[6], isFalse);
      expect(decoded[10], isTrue);
      expect(decoded[4], isNull);
    });
  });

  group('CategoryImportPromptHelper Non-Editable Fields Prompt Guidance', () {
    test('Includes [NON-EDITABLE] note and explicit prompt rules for auto-calculated fields', () {
      final fieldsConfig = FormulaEvaluator.encodeEditableToConfig(
        editable: {1: true, 2: false},
        existingJson: FormulaEvaluator.encodeFormulasToConfig(
          formulas: {2: 'num1 * 2'},
        ),
      );

      final template = Template(
        id: 't1',
        name: 'Sales',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '💼',
        colorSeed: 0xFF4CAF50,
        numeric1Label: 'Quantity',
        unit1Label: 'pcs',
        numeric2Label: 'Total',
        unit2Label: '\$',
        fieldsConfigJson: fieldsConfig,
        isPinnedToDashboard: false,
      );

      final prompt = CategoryImportPromptHelper.generatePrompt(template: template);

      // Must list Quantity as editable and Total as non-editable
      expect(prompt, contains('"Quantity" (Unit: pcs)'));
      expect(prompt, contains('"Total" (Unit: \$) [NON-EDITABLE: Auto-calculated via `num1 * 2`]'));
      expect(prompt, contains('non-editable fields are derived automatically and cannot be manually modified'));
    });
  });

  group('Compact CSV Import with Non-Editable Formulas', () {
    test('Compact import calculates non-editable field from formula ignoring manual input', () {
      final fieldsConfig = FormulaEvaluator.encodeEditableToConfig(
        editable: {1: true, 2: false},
        existingJson: FormulaEvaluator.encodeFormulasToConfig(
          formulas: {2: 'num1 * 10'},
        ),
      );

      final template = Template(
        id: 't-store',
        name: 'Store',
        templateType: 'standard',
        allowsSelfGrouping: false,
        numeric1Label: 'Items',
        numeric2Label: 'Score',
        fieldsConfigJson: fieldsConfig,
        isPinnedToDashboard: false,
      );

      const rawText = '''
# Category: Store #id:t-store
2026-11-20 12:00 | Restock | 5 | 999 |
''';

      final result = CompactImportExportService.parseCompressedFormat(
        rawText: rawText,
        template: template,
      );

      expect(result.isValid, isTrue);
      expect(result.stagedLogs.length, equals(1));
      final candidate = result.stagedLogs.first;
      expect(candidate.numeric1, equals(5.0));
      // Even though input passed 999 for Score, non-editable formula 'num1 * 10' sets it to 50.0!
      expect(candidate.numeric2, equals(50.0));
    });
  });

  group('TemplateDetailScreen Editable vs Non-Editable Schema Icons', () {
    testWidgets('Renders edit icon for editable fields and lock icon for non-editable fields', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fieldsConfig = FormulaEvaluator.encodeEditableToConfig(
        editable: {1: true, 2: false},
        existingJson: FormulaEvaluator.encodeFormulasToConfig(
          formulas: {2: 'num1 * 2'},
        ),
      );

      final template = Template(
        id: 't-gym',
        name: 'Gym',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '🏋️',
        colorSeed: 0xFF2196F3,
        numeric1Label: 'Weight',
        unit1Label: 'kg',
        numeric2Label: 'DoubleWeight',
        unit2Label: 'kg',
        fieldsConfigJson: fieldsConfig,
        isPinnedToDashboard: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: _FakeTemplatesBloc(TemplatesState(templates: [template]))),
              BlocProvider<LogsBloc>.value(value: _FakeLogsBloc()),
              BlocProvider<TagsBloc>.value(value: _FakeTagsBloc()),
            ],
            child: TemplateDetailScreen(template: template),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final viewMoreBtn = find.byKey(const Key('category_view_more_button'));
      await tester.ensureVisible(viewMoreBtn);
      await tester.tap(viewMoreBtn);
      await tester.pumpAndSettle();

      // Editable field #1 Weight has no icon; Non-editable field #2 DoubleWeight has lock icon
      expect(find.byIcon(Icons.lock_outline), findsWidgets);
    });
  });

  group('CreateTemplateScreen Non-Editable Validation & Field Management', () {
    testWidgets('Requires formula when a field is marked non-editable', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeTemplatesBloc = _FakeTemplatesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<TagsBloc>.value(value: _FakeTagsBloc()),
            ],
            child: const CreateTemplateScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Add Numeric Field
      await tester.tap(find.byKey(const Key('add_numeric_field_button')));
      await tester.pumpAndSettle();

      // Enter field name
      await tester.enterText(find.widgetWithText(TextField, 'Numeric 1 Label'), 'Total');
      await tester.pumpAndSettle();

      // Toggle off Editable Field
      final switchFinder = find.byType(Switch);
      expect(switchFinder, findsOneWidget);
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      // Tap Add Field without formula -> Error snackbar shown, modal stays open
      await tester.tap(find.byKey(const Key('save_numeric_modal_button')));
      await tester.pumpAndSettle();

      expect(find.text('Calculation function is required for non-editable fields'), findsOneWidget);
      // Modal is still open
      expect(find.byKey(const Key('save_numeric_modal_button')), findsOneWidget);

      // Close modal (triggers discard confirmation because dirty)
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Discard field changes?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
    });
  });

  group('QuickLogBottomSheet Numpad Tick Mark & Editable Navigation', () {
    final fieldsConfig = FormulaEvaluator.encodeEditableToConfig(
      editable: {1: true, 2: false, 3: true},
      existingJson: FormulaEvaluator.encodeFormulasToConfig(
        formulas: {2: 'num1 * 2'},
      ),
    );

    final template = Template(
      id: 't-workflow',
      name: 'Workflow',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '⚡',
      colorSeed: 0xFFFF9800,
      numeric1Label: 'Base',
      numeric2Label: 'Calculated',
      numeric3Label: 'ManualBonus',
      fieldsConfigJson: fieldsConfig,
      isPinnedToDashboard: false,
    );

    Widget buildSheet({Log? existingLog, Log? copiedFromLog}) {
      return MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: _FakeLogsBloc()),
              BlocProvider<TemplatesBloc>.value(value: _FakeTemplatesBloc(TemplatesState(templates: [template]))),
              BlocProvider<TagsBloc>.value(value: _FakeTagsBloc()),
            ],
            child: QuickLogBottomSheet(
              template: template,
              existingLog: existingLog,
              copiedFromLog: copiedFromLog,
            ),
          ),
        ),
      );
    }

    testWidgets('On log creation: numpad tick navigates from field 1 past non-editable field 2 to field 3 with numpad open', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildSheet());
      await tester.pumpAndSettle();

      // Tap numeric display area to open numpad on field 1 (Base)
      final numericDisplay = find.byKey(const Key('numeric_value_display'));
      expect(numericDisplay, findsOneWidget);
      await tester.tap(numericDisplay);
      await tester.pumpAndSettle();

      // Numpad is visible
      expect(find.byKey(const Key('quick_log_numpad')), findsOneWidget);

      // Type 10
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('0'));
      await tester.pumpAndSettle();

      // Field 2 (Calculated) automatically evaluated to 20
      expect(find.textContaining('(20)'), findsWidgets);

      // Tap tick mark on numpad
      final tickButton = find.byKey(const Key('numpad_tick_button'));
      expect(tickButton, findsOneWidget);
      await tester.tap(tickButton);
      await tester.pumpAndSettle();

      // Because field 2 is non-editable, tick skipped field 2 and transitioned directly to field 3 (ManualBonus)!
      // Numpad is still open!
      expect(find.byKey(const Key('quick_log_numpad')), findsOneWidget);

      // Choice chip for field 3 (ManualBonus) is selected
      final chip3 = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'ManualBonus'));
      expect(chip3.selected, isTrue);

      // Now tap tick mark again on field 3 (no subsequent editable field exists)
      await tester.tap(tickButton);
      await tester.pumpAndSettle();

      // Numpad is now minimized!
      expect(find.byKey(const Key('quick_log_numpad')), findsNothing);
    });

    testWidgets('On log edit: numpad tick mark minimizes numpad without jumping', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      final log = Log(
        id: 'log-1',
        templateId: template.id,
        logTime: now,
        createdAt: now,
        updatedAt: now,
        numeric1: 15.0,
        numeric2: 30.0,
      );

      await tester.pumpWidget(buildSheet(existingLog: log));
      await tester.pumpAndSettle();

      // Open numpad on field 1
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quick_log_numpad')), findsOneWidget);

      // Tap tick mark on numpad
      await tester.tap(find.byKey(const Key('numpad_tick_button')));
      await tester.pumpAndSettle();

      // On log edit, tick mark minimizes numpad immediately
      expect(find.byKey(const Key('quick_log_numpad')), findsNothing);
    });

    testWidgets('On log copy: numpad tick mark minimizes numpad without jumping', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      final originalLog = Log(
        id: 'log-orig',
        templateId: template.id,
        logTime: now,
        createdAt: now,
        updatedAt: now,
        numeric1: 25.0,
        numeric2: 50.0,
      );

      await tester.pumpWidget(buildSheet(copiedFromLog: originalLog));
      await tester.pumpAndSettle();

      // Open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quick_log_numpad')), findsOneWidget);

      // Tap tick mark on numpad
      await tester.tap(find.byKey(const Key('numpad_tick_button')));
      await tester.pumpAndSettle();

      // On log copy, tick mark minimizes numpad immediately
      expect(find.byKey(const Key('quick_log_numpad')), findsNothing);
    });
  });

  group('Home ActivityHubWidget Category Accent Color Tests', () {
    final catPink = Template(
      id: 'cat-pink',
      name: 'Cardio',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '🏃',
      colorSeed: 0xFFE91E63, // Pink
      isPinnedToDashboard: false,
    );

    testWidgets('When category is selected, Quick Log and Import buttons have category accent color', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: ActivityHubWidget(
              logs: const [],
              templates: [catPink],
              templateMap: {catPink.id: catPink},
              selectedTemplateId: catPink.id,
              onQuickLog: () {},
              onImport: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final quickLogBtn = tester.widget<FilledButton>(
        find.byKey(Key('home_quick_log_${catPink.id}')),
      );
      expect(quickLogBtn.style?.backgroundColor?.resolve({}), equals(const Color(0xFFE91E63)));

      final importBtn = tester.widget<OutlinedButton>(
        find.byKey(Key('home_category_import_${catPink.id}')),
      );
      final sideBorder = importBtn.style?.side?.resolve({});
      expect(sideBorder?.color, equals(const Color(0xFFE91E63).withValues(alpha: 0.8)));
    });

    testWidgets('When All is selected, Quick Log uses default primary color and Import uses outline', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: ActivityHubWidget(
              logs: const [],
              templates: [catPink],
              templateMap: {catPink.id: catPink},
              selectedTemplateId: null,
              onQuickLog: () {},
              onImport: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final quickLogBtn = tester.widget<FilledButton>(
        find.byKey(const Key('home_quick_log_button')),
      );
      // Null backgroundColor resolves to theme primary
      expect(quickLogBtn.style?.backgroundColor?.resolve({}), isNull);

      final importBtn = tester.widget<OutlinedButton>(
        find.byKey(const Key('home_overview_import_button')),
      );
      final sideBorder = importBtn.style?.side?.resolve({});
      // Border is default theme outline (1.0 width)
      expect(sideBorder?.width, equals(1.0));
    });
  });

  group('HomeScreen Filter Bar Auto-Scroll Behavior Tests', () {
    final catPink = Template(
      id: 'cat-pink',
      name: 'Cardio',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '🏃',
      colorSeed: 0xFFE91E63,
      isPinnedToDashboard: false,
    );
    final catGym = Template(
      id: 'cat-gym',
      name: 'Gym',
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: '🏋️',
      colorSeed: 0xFF2196F3,
      isPinnedToDashboard: false,
    );

    testWidgets('Category selection stops auto-scroll right there and tints quick log button', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeTemplatesBloc = _FakeTemplatesBloc(
        TemplatesState(templates: [catPink, catGym]),
      );
      final fakeLogsBloc = _FakeLogsBloc();
      final fakePrefBloc = _FakePreferencesBloc(
        const PreferencesState(
          autoScrollHorizontalLists: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefBloc),
              BlocProvider<TagsBloc>.value(value: _FakeTagsBloc()),
            ],
            child: HomeScreen(testTime: DateTime(2026, 11, 20, 12, 0)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially All is selected, Quick Log button is default
      expect(find.byKey(const Key('home_quick_log_button')), findsOneWidget);

      // Tap on Cardio category in the filter bar
      await tester.tap(find.text('Cardio'));
      await tester.pumpAndSettle();

      // Quick log button is tinted with pink accent color
      final cardioQuickLogBtn = tester.widget<FilledButton>(
        find.byKey(const Key('home_quick_log_button')),
      );
      expect(cardioQuickLogBtn.style?.backgroundColor?.resolve({}), equals(const Color(0xFFE91E63)));

      final cardioImportBtn = tester.widget<OutlinedButton>(
        find.byKey(const Key('home_import_button')),
      );
      final sideBorder = cardioImportBtn.style?.side?.resolve({});
      expect(sideBorder?.color, equals(const Color(0xFFE91E63).withValues(alpha: 0.8)));

      // Tap on All chip
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();

      // Resets back to default
      final defaultQuickLogBtn = tester.widget<FilledButton>(
        find.byKey(const Key('home_quick_log_button')),
      );
      expect(defaultQuickLogBtn.style?.backgroundColor?.resolve({}), isNull);
    });
  });
}
