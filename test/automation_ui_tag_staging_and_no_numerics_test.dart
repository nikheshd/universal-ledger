import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/automation_rule.dart';
import 'package:universal_ledger/screens/logs/log_card.dart';
import 'package:universal_ledger/screens/logs/log_detail_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/tags/tag_manager_modal.dart';
import 'package:universal_ledger/screens/templates/automation_bottom_sheet.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  FakeTemplatesBloc([this.state = const TemplatesState()]);
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;
  final List<LogsEvent> events = [];
  FakeLogsBloc([this.state = const LogsState()]);
  @override
  Stream<LogsState> get stream => const Stream.empty();
  @override
  void add(LogsEvent event) => events.add(event);
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state;
  final List<TagsEvent> events = [];
  FakeTagsBloc([this.state = const TagsState()]);
  @override
  Stream<TagsState> get stream => const Stream.empty();
  @override
  void add(TagsEvent event) => events.add(event);
}

class FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  @override
  final RepetitiveLogsState state;
  FakeRepetitiveLogsBloc([this.state = const RepetitiveLogsState()]);
  @override
  Stream<RepetitiveLogsState> get stream => const Stream.empty();
}

void main() {
  group('1. Automation Create/Edit UI & Discard Guard', () {
    late Template parentTemplate;
    late Template childTemplate;

    setUp(() {
      parentTemplate = Template(
        id: 'parent-cat',
        name: 'Workout',
        icon: '🏋️',
        templateType: 'standard',
        allowsSelfGrouping: true,
        colorSeed: 0xFF2196F3, // Blue
        isPinnedToDashboard: false,
        numeric1Label: 'Weight',
        unit1Label: 'kg',
        numeric2Label: 'Reps',
        unit2Label: 'count',
      );

      childTemplate = Template(
        id: 'child-cat',
        name: 'Supplements',
        icon: '💊',
        templateType: 'standard',
        allowsSelfGrouping: false,
        colorSeed: 0xFFFF9800, // Orange
        isPinnedToDashboard: false,
        numeric1Label: 'Dose',
        unit1Label: 'mg',
        numeric2Label: 'Volume',
        unit2Label: 'ml',
      );
    });

    testWidgets('AutomationBottomSheet renders child accent, title, notes, single-row tags, and parent numeric keypad', (tester) async {
      AutomationRule? savedRule;
      final tagsBloc = FakeTagsBloc(TagsState(
        tags: [
          Tag(id: 'tag-1', templateId: 'child-cat', name: 'Creatine', icon: '⚡'),
          Tag(id: 'tag-2', templateId: 'child-cat', name: 'Whey', icon: '🥤'),
        ],
      ));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TagsBloc>.value(
            value: tagsBloc,
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => AutomationBottomSheet.show(
                    context,
                    currentTemplate: parentTemplate,
                    availableTemplates: [childTemplate],
                    onSave: (rule) => savedRule = rule,
                  ),
                  child: const Text('Open Automation'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Automation'));
      await tester.pumpAndSettle();

      // Child Category Dropdown is visible and selected
      expect(find.text('Supplements'), findsWidgets);

      // Title field is present
      expect(find.byType(TextField), findsWidgets);
      await tester.enterText(find.widgetWithText(TextField, 'Automation Log Title (e.g. Auto Supplements)'), 'Post-Workout Shake');
      await tester.pumpAndSettle();

      // Notes section: Add Note button expands to note input
      expect(find.text('Add Note'), findsOneWidget);
      await tester.tap(find.text('Add Note'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Preset notes or comments (optional)'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Preset notes or comments (optional)'), 'Take immediately with cold water');
      await tester.pumpAndSettle();

      // Tags: horizontal single row with search toggle icon, + button, and tag chips
      expect(find.byKey(const Key('tag_search_toggle_button')), findsOneWidget);
      expect(find.byKey(const Key('automation_add_new_tag_button')), findsOneWidget);
      expect(find.text('Creatine'), findsOneWidget);
      expect(find.text('Whey'), findsOneWidget);

      // Verify tag search toggles inline search field
      await tester.tap(find.byKey(const Key('tag_search_toggle_button')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Search tags...'), findsOneWidget);

      // Close search
      await tester.tap(find.byKey(const Key('tag_search_toggle_button')));
      await tester.pumpAndSettle();

      // Select a tag
      await tester.tap(find.text('Creatine'));
      await tester.pumpAndSettle();

      // Numerics: Child category has 2 numeric fields (Dose and Volume) as configured field cards
      expect(find.text('Dose'), findsOneWidget);
      expect(find.text('Volume'), findsOneWidget);

      // Tap numeric card for #1 (Dose) to open dedicated formula editor bottom sheet
      expect(find.byKey(const Key('automation_numeric_card_1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('automation_numeric_card_1')));
      await tester.pumpAndSettle();

      // In formula editor bottom sheet: Parent numerics (Weight, Reps) are displayed WITHOUT P1/P2
      expect(find.text('Formula for Dose'), findsOneWidget);
      expect(find.text('Weight'), findsWidgets);
      expect(find.text('Reps'), findsWidgets);
      expect(find.text('(p1)'), findsNothing);
      expect(find.text('(p2)'), findsNothing);

      // Tap Weight chip, ×, 2, and Save Formula
      await tester.tap(find.widgetWithText(ActionChip, 'Weight'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('×'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save_formula_button')));
      await tester.pumpAndSettle();

      // Save automation rule
      await tester.tap(find.byKey(const Key('save_automation_button')));
      await tester.pumpAndSettle();

      expect(savedRule, isNotNull);
      expect(savedRule!.name, equals('Post-Workout Shake'));
      expect(savedRule!.note, equals('Take immediately with cold water'));
      expect(savedRule!.tags, contains('Creatine'));
      expect(savedRule!.numericFormulas[1], equals('[Weight] * 2'));
    });

    testWidgets('AutomationBottomSheet prompts discard confirmation when modified and close is pressed', (tester) async {
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TagsBloc>.value(
            value: tagsBloc,
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => AutomationBottomSheet.show(
                    context,
                    currentTemplate: parentTemplate,
                    availableTemplates: [childTemplate],
                    onSave: (_) {},
                  ),
                  child: const Text('Open Automation'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Automation'));
      await tester.pumpAndSettle();

      // Clean state: tap close directly dismisses without dialog
      final closeButtonFinder = find.byWidgetPredicate(
        (w) => w is IconButton && (w.tooltip == 'Close' || (w.icon is Icon && (w.icon as Icon).icon == Icons.close)),
      );
      expect(closeButtonFinder, findsOneWidget);

      // Modify title
      await tester.enterText(find.widgetWithText(TextField, 'Automation Log Title (e.g. Auto Supplements)'), 'Modified Title');
      await tester.pumpAndSettle();

      // Tap close -> Discard confirmation dialog appears
      await tester.tap(closeButtonFinder);
      await tester.pumpAndSettle();

      expect(find.text('Discard changes?'), findsOneWidget);
      expect(find.text('You have unsaved changes. Discard changes?'), findsOneWidget);
      expect(find.text('Keep Editing'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);

      // Tap Keep Editing -> Remains open
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('Modified Title'), findsOneWidget);

      // Tap close again -> Tap Discard -> Closes
      await tester.tap(closeButtonFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(find.text('Automation Log Title (e.g. Auto Supplements)'), findsNothing);
    });
  });

  group('2. Category View Tags & TagManagerModal Staging', () {
    late Template template;

    setUp(() {
      template = Template(
        id: 'tpl-tag-test',
        name: 'Books',
        icon: '📚',
        templateType: 'standard',
        allowsSelfGrouping: false,
        colorSeed: 0xFF4CAF50,
        isPinnedToDashboard: false,
      );
    });

    testWidgets('TemplateDetailScreen tags have no delete x and header has edit button', (tester) async {
      final tags = [
        Tag(id: 't1', templateId: 'tpl-tag-test', name: 'Fiction', icon: '📖'),
        Tag(id: 't2', templateId: 'tpl-tag-test', name: 'Sci-Fi', icon: '🚀'),
      ];

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [template]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(TagsState(tags: tags));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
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

      // Verify category tags rendered as TagBox
      expect(find.text('Fiction'), findsOneWidget);
      expect(find.text('Sci-Fi'), findsOneWidget);

      // Verify TagBox does NOT have delete icon
      expect(find.byIcon(Icons.close), findsNothing);

      // Verify header has edit button instead of + button
      expect(find.byKey(const Key('edit_tags_button')), findsOneWidget);
      expect(find.byTooltip('Edit Tags'), findsOneWidget);
      expect(find.byKey(const Key('add_tags_button')), findsNothing);
    });

    testWidgets('TagManagerModal stages changes and requires Save Changes button to persist', (tester) async {
      final categoryTags = [
        Tag(id: 't1', templateId: 'tpl-tag-test', name: 'Fiction', icon: '📖'),
      ];
      final otherTags = [
        Tag(id: 't2', templateId: 'other-cat', name: 'Urgent', icon: '⚡'),
      ];

      final tagsBloc = FakeTagsBloc(TagsState(tags: [...categoryTags, ...otherTags]));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TagsBloc>.value(
            value: tagsBloc,
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => TagManagerModal.show(
                    context,
                    templateId: template.id,
                    templateName: template.name,
                  ),
                  child: const Text('Open Tags'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Tags'));
      await tester.pumpAndSettle();

      // Verify category tags and other tags are visible
      expect(find.text('Fiction'), findsOneWidget);
      expect(find.text('Urgent'), findsOneWidget);

      // Tap Urgent to add it to category (staged)
      await tester.tap(find.text('Urgent'));
      await tester.pumpAndSettle();

      // No DB events dispatched yet
      expect(tagsBloc.events.isEmpty, isTrue);

      // Attempt to close modal via close icon
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Discard confirmation dialog appears
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();

      // Click "Save Changes" button
      expect(find.byKey(const Key('save_tag_changes_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('save_tag_changes_button')));
      await tester.pumpAndSettle();

      // Changes persisted to TagsBloc!
      expect(tagsBloc.events.any((e) => e is CreateTagRequested && e.name == 'Urgent'), isTrue);
    });
  });

  group('3. Hide Numeric Editing for Categories with No Numerics', () {
    testWidgets('QuickLogBottomSheet hides numeric_value_display and numpad when category has no numerics', (tester) async {
      final templateWithoutNumerics = Template(
        id: 'no-num-cat',
        name: 'Quick Thoughts',
        icon: '💡',
        templateType: 'standard',
        allowsSelfGrouping: false,
        colorSeed: 0xFF9C27B0,
        isPinnedToDashboard: false,
        // No numeric1Label..numeric10Label configured
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [templateWithoutNumerics]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(context, template: templateWithoutNumerics),
                  child: const Text('New Log'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('New Log'));
      await tester.pumpAndSettle();

      // Title & note fields are rendered
      expect(find.text('Log Name (e.g. Dining, Lunch)'), findsOneWidget);
      expect(find.text('Add Note'), findsOneWidget);

      // Numeric value display, field selector tabs, and numpad must NOT be present
      expect(find.byKey(const Key('numeric_value_display')), findsNothing);
      expect(find.byKey(const Key('numpad_tick_button')), findsNothing);
      expect(find.text('Tap to edit numeric values'), findsNothing);
    });

    testWidgets('QuickLogBottomSheet renders numeric_value_display when category has configured numerics', (tester) async {
      final templateWithNumerics = Template(
        id: 'with-num-cat',
        name: 'Expenses',
        icon: '💰',
        templateType: 'standard',
        allowsSelfGrouping: false,
        colorSeed: 0xFF4CAF50,
        isPinnedToDashboard: false,
        numeric1Label: 'Amount',
        unit1Label: '\$',
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [templateWithNumerics]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(context, template: templateWithNumerics),
                  child: const Text('New Log'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('New Log'));
      await tester.pumpAndSettle();

      // Numeric display is present and can open numpad
      expect(find.byKey(const Key('numeric_value_display')), findsOneWidget);
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);
    });
  });

  group('4. Category with No Numerics Display & Multiline Notes', () {
    testWidgets('LogCard renders only title and time without duplicate title for category with no numerics', (tester) async {
      final diaryTemplate = Template(
        id: 'diary-cat',
        name: 'Daily Journal',
        icon: '📖',
        templateType: 'standard',
        allowsSelfGrouping: false,
        colorSeed: 0xFF009688,
        isPinnedToDashboard: false,
      );

      final logEntry = Log(
        id: 'journal-log-1',
        templateId: 'diary-cat',
        name: 'Trip to Tokyo',
        logTime: DateTime(2026, 11, 21, 14, 30),
        createdAt: DateTime(2026, 11, 21, 14, 30),
        updatedAt: DateTime(2026, 11, 21, 14, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 350,
                child: LogCard.fromLog(
                  log: logEntry,
                  template: diaryTemplate,
                  formattedTime: '2:30 PM',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Title must be present exactly once
      expect(find.text('Trip to Tokyo'), findsOneWidget);
      // Time must be displayed
      expect(find.text('2:30 PM'), findsOneWidget);
      // Category name should not be repeated in place of numerics
      expect(find.text('Daily Journal'), findsNothing);
    });

    testWidgets('LogDetailScreen renders single title and multiline notes for diary entry', (tester) async {
      final diaryTemplate = Template(
        id: 'diary-cat',
        name: 'Daily Journal',
        icon: '📖',
        templateType: 'standard',
        allowsSelfGrouping: false,
        colorSeed: 0xFF009688,
        isPinnedToDashboard: false,
      );

      const multilineText = 'Day 1 in Kyoto\nVisited Fushimi Inari\nGreat ramen for dinner';

      final logEntry = Log(
        id: 'journal-log-2',
        templateId: 'diary-cat',
        name: 'Kyoto Journey',
        string1: multilineText,
        logTime: DateTime(2026, 11, 21, 15, 0),
        createdAt: DateTime(2026, 11, 21, 15, 0),
        updatedAt: DateTime(2026, 11, 21, 15, 0),
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [diaryTemplate]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: LogDetailScreen(
              log: logEntry,
              template: diaryTemplate,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Title must appear exactly once (headline) without duplication
      expect(find.text('Kyoto Journey'), findsOneWidget);

      // Multiline notes must be rendered completely
      expect(find.text(multilineText), findsOneWidget);
    });

    testWidgets('QuickLogBottomSheet supports entering and saving multiline notes', (tester) async {
      final diaryTemplate = Template(
        id: 'diary-cat',
        name: 'Daily Journal',
        icon: '📖',
        templateType: 'standard',
        allowsSelfGrouping: false,
        colorSeed: 0xFF009688,
        isPinnedToDashboard: false,
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [diaryTemplate]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(context, template: diaryTemplate),
                  child: const Text('Open Diary Log'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Diary Log'));
      await tester.pumpAndSettle();

      // Title
      await tester.enterText(find.widgetWithText(TextField, 'Log Name (e.g. Dining, Lunch)'), 'Memories of Today');
      await tester.pumpAndSettle();

      // Expand Note
      await tester.tap(find.text('Add Note'));
      await tester.pumpAndSettle();

      // Enter multiline note with multiple lines
      const diaryContent = 'Morning coffee at cafe.\nRead a book in the park.\nCooked dinner at night.';
      final noteField = find.widgetWithText(TextField, 'Notes or comments (optional)');
      expect(noteField, findsOneWidget);

      // Check TextField configuration for multiline
      final textFieldWidget = tester.widget<TextField>(noteField);
      expect(textFieldWidget.keyboardType, equals(TextInputType.multiline));
      expect(textFieldWidget.textInputAction, equals(TextInputAction.newline));
      expect(textFieldWidget.maxLines, isNull);
      expect(textFieldWidget.minLines, equals(1));

      await tester.enterText(noteField, diaryContent);
      await tester.pumpAndSettle();

      // Confirm
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm'));
      await tester.pumpAndSettle();

      // Verify event dispatched with multiline note
      final saveEvent = logsBloc.events.firstWhere((e) => e is SaveLogRequested) as SaveLogRequested;
      expect(saveEvent.name, equals('Memories of Today'));
      expect(saveEvent.string1, equals(diaryContent));
    });
  });
}
