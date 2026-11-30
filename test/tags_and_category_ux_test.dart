import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/tags/tag_manager_modal.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/screens/templates/templates_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/display_format_helper.dart';
import 'package:universal_ledger/services/category_order_service.dart';
import 'package:universal_ledger/widgets/edit_tag_modal.dart';
import 'package:universal_ledger/widgets/icon_picker_modal.dart';
import 'package:universal_ledger/widgets/tag_box.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  FakeTemplatesBloc(this.state);
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;
  FakeLogsBloc(this.state);
  @override
  Stream<LogsState> get stream => const Stream.empty();
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state;
  FakeTagsBloc(this.state);
  @override
  Stream<TagsState> get stream => const Stream.empty();
}

void main() {
  final sampleTemplate = Template(
    id: 't-gym',
    name: 'Gym',
    description: 'Strength training',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🏋️',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
    numeric2Label: 'Reps',
    unit2Label: 'reps',
    displayFormat: '[Weight] [kg] • [Reps] [reps]',
    isPinnedToDashboard: false,
  );

  final sampleLog = Log(
    id: 'l-1',
    templateId: 't-gym',
    name: 'Bench Press',
    numeric1: 100.0,
    numeric2: 10.0,
    logTime: DateTime(2026, 10, 20, 10, 0),
    createdAt: DateTime(2026, 10, 20, 10, 0),
    updatedAt: DateTime(2026, 10, 20, 10, 0),
  );

  group('Category UX & TemplateDetailScreen Tests', () {
    testWidgets('TemplateDetailScreen does not mention standard or grouped category', (tester) async {
      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [sampleTemplate]));
      final logsBloc = FakeLogsBloc(LogsState(logs: [sampleLog]));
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
            child: TemplateDetailScreen(template: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should not mention standard category or grouped sessions
      expect(find.text('Standard Category'), findsNothing);
      expect(find.text('Standard'), findsNothing);
      expect(find.text('Grouped'), findsNothing);
      expect(find.text('Grouped Sessions'), findsNothing);

      // Should not show Upcoming Modules
      expect(find.text('Upcoming Modules'), findsNothing);
      expect(find.text('Goals & Targets'), findsNothing);
      expect(find.text('Insights & Dashboards'), findsNothing);

      // Category name should only appear ONCE in the hero body (not in AppBar title)
      expect(find.text('Gym'), findsOneWidget);
    });

    testWidgets('TemplateDetailScreen renders display format pattern using chips without + or edit buttons', (tester) async {
      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [sampleTemplate]));
      final logsBloc = FakeLogsBloc(LogsState(logs: [sampleLog]));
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
            child: TemplateDetailScreen(template: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      // Display Format Pattern header is present
      expect(find.text('Display Format Pattern'), findsOneWidget);

      // Chips rendered with icons
      expect(find.text('Weight'), findsWidgets);
      expect(find.text('kg'), findsWidgets);
      expect(find.text('Reps'), findsWidgets);
      expect(find.text('reps'), findsWidgets);
      expect(find.byIcon(Icons.tag), findsWidgets);
      expect(find.byIcon(Icons.straighten), findsWidgets);

      // Ensure no raw string or edit/add controls inside display format container
      expect(find.byTooltip('Add text at beginning'), findsNothing);
      expect(find.byTooltip('Delete last chip'), findsNothing);
    });

    testWidgets('Tapping recent log on TemplateDetailScreen opens edit/log sheet with delete icon', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [sampleTemplate]));
      final logsBloc = FakeLogsBloc(LogsState(logs: [sampleLog]));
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
            child: TemplateDetailScreen(template: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap recent log
      await tester.tap(find.text('Bench Press'));
      await tester.pumpAndSettle();

      // Opens QuickLogBottomSheet in edit mode
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
      expect(find.text('Edit Log Entry'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });

    testWidgets('Narrow screen width (320px) does not overflow on TemplateDetailScreen', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [sampleTemplate]));
      final logsBloc = FakeLogsBloc(LogsState(logs: [sampleLog]));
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
            child: TemplateDetailScreen(template: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('TemplateDetailScreen hero banner has compact icon container and compact Log Entry button', (tester) async {
      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [sampleTemplate]));
      final logsBloc = FakeLogsBloc(LogsState(logs: [sampleLog]));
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
            child: TemplateDetailScreen(template: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find icon container with 44x44 dimensions
      final iconFinder = find.byWidgetPredicate(
        (widget) => widget is Text && widget.data == '🏋️' && widget.style?.fontSize == 22.0,
      );
      expect(iconFinder, findsOneWidget);
      final renderBox = tester.renderObject(iconFinder) as RenderBox;
      expect(renderBox.size.height, lessThanOrEqualTo(44.0));

      // Verify Log Entry button is present and compact
      expect(find.text('Log Entry'), findsOneWidget);
      final buttonFinder = find.widgetWithText(FilledButton, 'Log Entry');
      expect(buttonFinder, findsOneWidget);
      final buttonBox = tester.renderObject(buttonFinder) as RenderBox;
      expect(buttonBox.size.height, lessThanOrEqualTo(42.0));
    });

    testWidgets('Tags in category view are displayed compactly as InputChips with small gaps and tapping opens EditTagModal', (tester) async {
      final sampleTag = Tag(id: 'tag-1', templateId: 't-gym', name: 'Chest', icon: '💪');
      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [sampleTemplate]));
      final logsBloc = FakeLogsBloc(LogsState(logs: [sampleLog]));
      final tagsBloc = FakeTagsBloc(TagsState(status: TagsStatus.success, tags: [sampleTag]));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: TemplateDetailScreen(template: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      // Scroll down to Category Tags section
      await tester.scrollUntilVisible(
        find.byType(TagBox),
        200.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      // Find the tag box
      final tagFinder = find.byType(TagBox);
      expect(tagFinder, findsOneWidget);

      // Tap on the tag -> opens EditTagModal
      await tester.tap(tagFinder);
      await tester.pumpAndSettle();

      expect(find.byType(EditTagModal), findsOneWidget);
      expect(find.text('Edit Tag'), findsOneWidget);
      expect(find.text('Chest'), findsWidgets);
      expect(find.text('💪'), findsWidgets);
    });
  });

  group('Log Edit Tags Visibility Tests', () {
    testWidgets('Editing an existing log displays all template tags and selects the log existing tag', (tester) async {
      final templateTags = [
        Tag(id: 'tag-1', templateId: 't-gym', name: 'Chest', icon: '💪'),
        Tag(id: 'tag-2', templateId: 't-gym', name: 'Triceps', icon: '🔥'),
        Tag(id: 'tag-3', templateId: 't-gym', name: 'Warmup', icon: '⚡'),
      ];

      final existingLogWithTag = Log(
        id: 'l-1',
        templateId: 't-gym',
        name: 'Bench Press',
        numeric1: 100.0,
        tag1: 'Chest',
        logTime: DateTime(2026, 10, 20, 10, 0),
        createdAt: DateTime(2026, 10, 20, 10, 0),
        updatedAt: DateTime(2026, 10, 20, 10, 0),
      );

      final tagsBloc = FakeTagsBloc(TagsState(status: TagsStatus.success, tags: templateTags));
      final logsBloc = FakeLogsBloc(LogsState(logs: [existingLogWithTag]));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TagsBloc>.value(value: tagsBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
            ],
            child: Scaffold(
              body: QuickLogBottomSheet(
                template: sampleTemplate,
                existingLog: existingLogWithTag,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all template tags are visible in the edit log bottom sheet
      expect(find.text('Chest'), findsOneWidget);
      expect(find.text('Triceps'), findsOneWidget);
      expect(find.text('Warmup'), findsOneWidget);

      // Verify "Chest" is selected because it was on the existing log
      final chestChip = tester.widget<FilterChip>(
        find.ancestor(of: find.text('Chest'), matching: find.byType(FilterChip)),
      );
      expect(chestChip.selected, isTrue);

      // Verify "Triceps" is unselected and can be selected
      final tricepsChipFinder = find.ancestor(of: find.text('Triceps'), matching: find.byType(FilterChip));
      final tricepsChipBefore = tester.widget<FilterChip>(tricepsChipFinder);
      expect(tricepsChipBefore.selected, isFalse);

      await tester.tap(tricepsChipFinder);
      await tester.pumpAndSettle();

      final tricepsChipAfter = tester.widget<FilterChip>(tricepsChipFinder);
      expect(tricepsChipAfter.selected, isTrue);
    });
  });

  group('TemplatesScreen UX Tests', () {
    testWidgets('TemplatesScreen displays Categories title, allows reorder mode, and has no FAB', (tester) async {
      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [sampleTemplate]));
      final logsBloc = FakeLogsBloc(const LogsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
            ],
            child: const TemplatesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No Standard or Grouped label
      expect(find.text('Standard'), findsNothing);
      expect(find.text('Grouped'), findsNothing);

      // Verify title row elements
      expect(find.text('Categories'), findsOneWidget);
      expect(find.byKey(const Key('add_category_button')), findsOneWidget);
      expect(find.byKey(const Key('reorder_categories_button')), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);

      // Tap reorder button to enter reorder mode
      await tester.tap(find.byKey(const Key('reorder_categories_button')));
      await tester.pumpAndSettle();

      expect(find.text('Rearrange Categories'), findsOneWidget);
      expect(find.byKey(const Key('category_reorder_done_button')), findsOneWidget);
      expect(find.byIcon(Icons.drag_handle), findsOneWidget);

      // Tap done button to exit reorder mode
      await tester.tap(find.byKey(const Key('category_reorder_done_button')));
      await tester.pumpAndSettle();

      expect(find.text('Categories'), findsOneWidget);
      expect(find.byKey(const Key('reorder_categories_button')), findsOneWidget);
    });

    testWidgets('TemplatesScreen category card has dedicated logs shortcut button navigating to category logs', (tester) async {
      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [sampleTemplate]));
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
            child: const TemplatesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Category Card displays category logs shortcut icon button
      final logsShortcutKey = Key('category_logs_button_${sampleTemplate.id}');
      expect(find.byKey(logsShortcutKey), findsOneWidget);
      expect(find.byIcon(Icons.history_rounded), findsOneWidget);

      // Verify Quick Log button is also present
      expect(find.byKey(Key('category_quick_log_button_${sampleTemplate.id}')), findsOneWidget);

      // Tap logs shortcut button -> pushes LogsScreen with initialTemplateId
      await tester.tap(find.byKey(logsShortcutKey));
      await tester.pumpAndSettle();

      expect(find.byType(LogsScreen), findsOneWidget);
    });
  });

  group('Tag Icon Selection & TagManagerModal Tests', () {
    testWidgets('Tapping emoji selector in TagManagerModal opens shared IconPickerModal with custom emoji input and categories', (tester) async {
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: BlocProvider<TagsBloc>.value(
              value: tagsBloc,
              child: const TagManagerModal(templateId: 't-gym', templateName: 'Gym'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Add New Tag button to open new tag sheet
      await tester.tap(find.byKey(const Key('add_new_tag_button')));
      await tester.pumpAndSettle();

      // Tap emoji selector box
      await tester.tap(find.text('🏷️'));
      await tester.pumpAndSettle();

      // Shared IconPickerModal opens with title 'Select Tag Icon'
      expect(find.byType(IconPickerModal), findsOneWidget);
      expect(find.text('Select Tag Icon'), findsOneWidget);
      expect(find.text('+ Add emoji'), findsOneWidget);
      expect(find.text('Search icons & emojis...'), findsOneWidget);

      // Selecting an emoji in IconPickerModal sets it and closes the modal
      final pickerEmoji = find.descendant(
        of: find.byType(IconPickerModal),
        matching: find.text('🥊'),
      );
      expect(pickerEmoji, findsOneWidget);
      await tester.tap(pickerEmoji);
      await tester.pumpAndSettle();

      expect(find.byType(IconPickerModal), findsNothing);
      expect(find.text('🥊'), findsOneWidget);
    });

    testWidgets('TagManagerModal header does not overflow on narrow screens (300px)', (tester) async {
      tester.view.physicalSize = const Size(300, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: BlocProvider<TagsBloc>.value(
              value: tagsBloc,
              child: const TagManagerModal(
                templateId: 't-gym',
                templateName: 'Very Long Category Name That Might Overflow',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('TagManagerModal displays user created tags under "Your Tags" and warns when typing duplicate name', (tester) async {
      final existingUserTag = Tag(
        id: 'tag-cardio',
        templateId: 't-other',
        name: 'Cardio',
        icon: '🏃',
      );
      final currentCategoryTag = Tag(
        id: 'tag-strength',
        templateId: 't-gym',
        name: 'Strength',
        icon: '💪',
      );
      final tagsBloc = FakeTagsBloc(TagsState(tags: [existingUserTag, currentCategoryTag]));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: BlocProvider<TagsBloc>.value(
              value: tagsBloc,
              child: const TagManagerModal(templateId: 't-gym', templateName: 'Gym'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // "Tags from Other Categories" should be displayed with "Cardio" (from other category)
      expect(find.textContaining('Tags from Other Categories'), findsOneWidget);
      expect(find.text('Cardio'), findsOneWidget);

      // Current category tag "Strength" is under "Category Tags"
      expect(find.textContaining('Category Tags'), findsOneWidget);
      expect(find.text('Strength'), findsOneWidget);

      // Search filters tags in real time
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Strength');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TagBox, 'Strength'), findsOneWidget);
      expect(find.text('Cardio'), findsNothing);

      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();

      // Open Add New Tag bottom sheet
      await tester.tap(find.byKey(const Key('add_new_tag_button')));
      await tester.pumpAndSettle();

      final newTagNameField = find.widgetWithText(TextField, 'New tag name...');

      // Type "Strength" (which already exists in this category) and tap Add Tag
      await tester.enterText(newTagNameField, 'Strength');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Add Tag'));
      await tester.pumpAndSettle();

      expect(find.text('Tag "Strength" already exists.'), findsOneWidget);

      // Type "Cardio" (exists in another category) and tap Add Tag
      await tester.enterText(newTagNameField, 'Cardio');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Add Tag'));
      await tester.pumpAndSettle();

      expect(find.text('Tag "Cardio" already exists.'), findsOneWidget);
    });
  });

  group('DisplayFormatHelper Chip Parser Tests', () {
    test('parseFormatChips parses numeric, unit, and separator tokens', () {
      final chips = DisplayFormatHelper.parseFormatChips(
        format: '[Weight] [kg] • [Reps] [reps]',
        numericLabels: ['Weight', 'Reps'],
        unitLabels: ['kg', 'reps'],
      );

      expect(chips.length, 5);
      expect(chips[0].type, FormatChipType.numeric);
      expect(chips[0].label, 'Weight');
      expect(chips[1].type, FormatChipType.unit);
      expect(chips[1].label, 'kg');
      expect(chips[2].type, FormatChipType.text);
      expect(chips[2].label, '•');
      expect(chips[3].type, FormatChipType.numeric);
      expect(chips[3].label, 'Reps');
      expect(chips[4].type, FormatChipType.unit);
      expect(chips[4].label, 'reps');
    });
  });

  group('Tag Edit and Cascade to Logs Tests', () {
    test('UpdateTagRequested updates tag in DB and cascades renamed tag to all logs for that template', () async {
      final database = AppDatabase(NativeDatabase.memory());
      final tagsBloc = TagsBloc(database: database);

      // 1. Create a template
      await database.into(database.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('tpl-1'),
          name: 'Gym',
          templateType: const Value('standard'),
          allowsSelfGrouping: const Value(false),
          isPinnedToDashboard: const Value(false),
        ),
      );

      // 2. Create a tag
      await database.into(database.tags).insert(
        TagsCompanion.insert(
          id: const Value('tag-1'),
          templateId: 'tpl-1',
          name: 'Chest',
          icon: const Value('💪'),
        ),
      );

      // 3. Create logs referencing 'Chest' in tag1, tag2
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-1'),
          templateId: 'tpl-1',
          logTime: DateTime.now(),
          tag1: const Value('Chest'),
          tag2: const Value('Warmup'),
        ),
      );

      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-2'),
          templateId: 'tpl-1',
          logTime: DateTime.now(),
          tag1: const Value('Legs'),
          tag2: const Value('Chest'),
        ),
      );

      // 4. Dispatch UpdateTagRequested
      tagsBloc.add(
        const UpdateTagRequested(
          tagId: 'tag-1',
          templateId: 'tpl-1',
          oldName: 'Chest',
          newName: 'Upper Chest',
          newIcon: '🏋️',
        ),
      );

      // Wait for BLoC processing
      await expectLater(
        tagsBloc.stream,
        emitsThrough(predicate<TagsState>((state) {
          return state.tags.any((t) => t.name == 'Upper Chest' && t.icon == '🏋️');
        })),
      );

      // 5. Verify database.tags
      final updatedTag = await (database.select(database.tags)..where((t) => t.id.equals('tag-1'))).getSingle();
      expect(updatedTag.name, equals('Upper Chest'));
      expect(updatedTag.icon, equals('🏋️'));

      // 6. Verify database.logs: both log-1 and log-2 should have 'Chest' replaced by 'Upper Chest'!
      final log1 = await (database.select(database.logs)..where((l) => l.id.equals('log-1'))).getSingle();
      expect(log1.tag1, equals('Upper Chest'));
      expect(log1.tag2, equals('Warmup'));

      final log2 = await (database.select(database.logs)..where((l) => l.id.equals('log-2'))).getSingle();
      expect(log2.tag1, equals('Legs'));
      expect(log2.tag2, equals('Upper Chest'));

      await tagsBloc.close();
      await database.close();
    });

    test('DeleteTagRequested removes tag from category and cascades deletion to all logs for that template with compaction', () async {
      final database = AppDatabase(NativeDatabase.memory());
      final tagsBloc = TagsBloc(database: database);

      // 1. Create template
      await database.into(database.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('tpl-cat'),
          name: 'Habits',
          templateType: const Value('standard'),
          allowsSelfGrouping: const Value(false),
          isPinnedToDashboard: const Value(false),
        ),
      );

      // 2. Create tags: Morning, Focus, Evening
      await database.into(database.tags).insert(
        TagsCompanion.insert(
          id: const Value('tag-m'),
          templateId: 'tpl-cat',
          name: 'Morning',
        ),
      );
      await database.into(database.tags).insert(
        TagsCompanion.insert(
          id: const Value('tag-f'),
          templateId: 'tpl-cat',
          name: 'Focus',
        ),
      );
      await database.into(database.tags).insert(
        TagsCompanion.insert(
          id: const Value('tag-e'),
          templateId: 'tpl-cat',
          name: 'Evening',
        ),
      );

      // 3. Create log referencing Morning (tag1), Focus (tag2), Evening (tag3)
      await database.into(database.logs).insert(
        LogsCompanion.insert(
          id: const Value('log-habits-1'),
          templateId: 'tpl-cat',
          logTime: DateTime.now(),
          tag1: const Value('Morning'),
          tag2: const Value('Focus'),
          tag3: const Value('Evening'),
        ),
      );

      // 4. Delete 'Focus' tag
      tagsBloc.add(
        const DeleteTagRequested(
          tagId: 'tag-f',
          templateId: 'tpl-cat',
        ),
      );

      // Wait for BLoC processing
      await expectLater(
        tagsBloc.stream,
        emitsThrough(predicate<TagsState>((state) {
          return !state.tags.any((t) => t.id == 'tag-f');
        })),
      );

      // 5. Verify database.tags
      final tagF = await (database.select(database.tags)..where((t) => t.id.equals('tag-f'))).getSingleOrNull();
      expect(tagF, isNull);

      // 6. Verify database.logs: Focus was removed, remaining Morning and Evening compacted to tag1 and tag2
      final log = await (database.select(database.logs)..where((l) => l.id.equals('log-habits-1'))).getSingle();
      expect(log.tag1, equals('Morning'));
      expect(log.tag2, equals('Evening'));
      expect(log.tag3, isNull);
      expect(log.tag4, isNull);
      expect(log.tag5, isNull);

      await tagsBloc.close();
      await database.close();
    });

    testWidgets('QuickLogBottomSheet allows selecting up to 10 tags and warns on 11th', (tester) async {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final database = AppDatabase(NativeDatabase.memory());
      final logsBloc = LogsBloc(database: database);

      final tpl = Template(
        id: 't-multi',
        name: 'MultiTag Category',
        numeric1Label: 'Value',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final testTags = [
        Tag(id: 't1', templateId: 't-multi', name: 'Alpha'),
        Tag(id: 't2', templateId: 't-multi', name: 'Beta'),
        Tag(id: 't3', templateId: 't-multi', name: 'Gamma'),
        Tag(id: 't4', templateId: 't-multi', name: 'Delta'),
        Tag(id: 't5', templateId: 't-multi', name: 'Epsilon'),
        Tag(id: 't6', templateId: 't-multi', name: 'Zeta'),
        Tag(id: 't7', templateId: 't-multi', name: 'Eta'),
        Tag(id: 't8', templateId: 't-multi', name: 'Theta'),
        Tag(id: 't9', templateId: 't-multi', name: 'Iota'),
        Tag(id: 't10', templateId: 't-multi', name: 'Kappa'),
        Tag(id: 't11', templateId: 't-multi', name: 'Lambda'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<LogsBloc>.value(value: logsBloc),
                BlocProvider<TagsBloc>.value(value: FakeTagsBloc(TagsState(tags: testTags))),
              ],
              child: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      QuickLogBottomSheet.show(context, template: tpl);
                    },
                    child: const Text('Open'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Tap first 10 tags
      for (final name in ['Alpha', 'Beta', 'Gamma', 'Delta', 'Epsilon', 'Zeta', 'Eta', 'Theta', 'Iota', 'Kappa']) {
        final chipFinder = find.widgetWithText(FilterChip, name);
        await tester.ensureVisible(chipFinder);
        await tester.pumpAndSettle();
        expect(chipFinder, findsOneWidget);
        await tester.tap(chipFinder);
        await tester.pumpAndSettle();
      }

      // Tap 11th tag 'Lambda'
      final lambdaFinder = find.widgetWithText(FilterChip, 'Lambda');
      await tester.ensureVisible(lambdaFinder);
      await tester.pumpAndSettle();
      expect(lambdaFinder, findsOneWidget);
      await tester.tap(lambdaFinder);
      await tester.pumpAndSettle();

      // Should show maximum 10 tags warning
      expect(find.text('Maximum 10 tags allowed'), findsOneWidget);

      await database.close();
    });

    testWidgets('TemplateDetailScreen and QuickLogBottomSheet hide Imported and Repetitive system tags from category tags', (tester) async {
      final tpl = Template(
        id: 't-sys',
        name: 'System Tag Test',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final systemAndUserTags = [
        const Tag(id: 'tg-1', templateId: 't-sys', name: 'Work', icon: '💼'),
        const Tag(id: 'tg-2', templateId: 't-sys', name: 'Imported', icon: 'file_download_outlined'),
        const Tag(id: 'tg-3', templateId: 't-sys', name: 'Repetitive', icon: 'repeat_rounded'),
      ];

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tpl]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(TagsState(tags: systemAndUserTags));

      // 1. In TemplateDetailScreen
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: TemplateDetailScreen(template: tpl),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      // User tag 'Work' is shown, but system tags 'Imported' and 'Repetitive' are hidden
      expect(find.text('Work'), findsOneWidget);
      expect(find.text('Imported'), findsNothing);
      expect(find.text('Repetitive'), findsNothing);

      // 2. In QuickLogBottomSheet
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<TemplatesBloc>.value(value: templatesBloc),
                BlocProvider<LogsBloc>.value(value: logsBloc),
                BlocProvider<TagsBloc>.value(value: tagsBloc),
              ],
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(context, template: tpl),
                  child: const Text('Open Create'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Create'));
      await tester.pumpAndSettle();

      expect(find.text('Work'), findsOneWidget);
      expect(find.text('Imported'), findsNothing);
      expect(find.text('Repetitive'), findsNothing);
    });

    testWidgets('QuickLogBottomSheet compact search icon opens tag search and filters matching tags', (tester) async {
      final tpl = Template(
        id: 't-search-test',
        name: 'Search Test',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final searchTags = [
        const Tag(id: 's-1', templateId: 't-search-test', name: 'Coffee', icon: '☕'),
        const Tag(id: 's-2', templateId: 't-search-test', name: 'Cold Drink', icon: '🥤'),
        const Tag(id: 's-3', templateId: 't-search-test', name: 'Dinner', icon: '🍽️'),
      ];

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tpl]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(TagsState(tags: searchTags));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<TemplatesBloc>.value(value: templatesBloc),
                BlocProvider<LogsBloc>.value(value: logsBloc),
                BlocProvider<TagsBloc>.value(value: tagsBloc),
              ],
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(context, template: tpl),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Tap compact search icon (located to the left of '+ Tag')
      final searchIconFinder = find.byIcon(Icons.search);
      expect(searchIconFinder, findsOneWidget);
      await tester.tap(searchIconFinder);
      await tester.pumpAndSettle();

      // Search input field is displayed
      final searchFieldFinder = find.byType(TextField);
      expect(find.text('Search tags...'), findsOneWidget);

      // Type 'co' to match 'Coffee' and 'Cold Drink', excluding 'Dinner'
      await tester.enterText(searchFieldFinder.first, 'co');
      await tester.pumpAndSettle();

      expect(find.text('Coffee'), findsWidgets);
      expect(find.text('Cold Drink'), findsWidgets);

      // Tap 'Coffee' to select it
      await tester.tap(find.widgetWithText(FilterChip, 'Coffee').first);
      await tester.pumpAndSettle();

      // Close search mode by tapping toggle icon again
      await tester.tap(find.byKey(const Key('tag_search_toggle_button')));
      await tester.pumpAndSettle();

      // Search input is closed, Coffee remains selected in the horizontal row
      expect(find.text('Search tags...'), findsNothing);
      expect(find.text('Coffee'), findsOneWidget);
    });

    testWidgets('Tapping tag search icon closes numpad and forces focus on tag search field as a single box', (tester) async {
      final tpl = Template(
        id: 't-search-focus',
        name: 'Focus Test',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '🏷️',
        colorSeed: 0xFF4CAF50,
        isPinnedToDashboard: false,
        numeric1Label: 'Amount',
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tpl]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(const TagsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<TemplatesBloc>.value(value: templatesBloc),
                BlocProvider<LogsBloc>.value(value: logsBloc),
                BlocProvider<TagsBloc>.value(value: tagsBloc),
              ],
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(context, template: tpl),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Open numpad first
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);

      // Tap tag search icon
      await tester.tap(find.byKey(const Key('tag_search_toggle_button')));
      await tester.pumpAndSettle();

      // Numpad is dismissed to make room for soft keyboard
      expect(find.byKey(const Key('numpad_tick_button')), findsNothing);

      // Search text field is rendered and focused
      final searchFieldFinder = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'Search tags...',
      );
      expect(searchFieldFinder, findsOneWidget);
      final searchField = tester.widget<TextField>(searchFieldFinder);
      expect(searchField.focusNode?.hasFocus, isTrue);
    });

    testWidgets('Selected tags appear at the start of the list in log view/edit and chips have showCheckmark: false', (tester) async {
      final tpl = Template(
        id: 't-order-test',
        name: 'Daily Food',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '🍔',
        colorSeed: 0xFFFF9800,
        isPinnedToDashboard: false,
      );

      final tags = [
        Tag(id: 'tag-1', templateId: 't-order-test', name: 'Breakfast', icon: '🍳'),
        Tag(id: 'tag-2', templateId: 't-order-test', name: 'Lunch', icon: '🥪'),
        Tag(id: 'tag-3', templateId: 't-order-test', name: 'Dinner', icon: '🍲'),
      ];

      final existingLog = Log(
        id: 'log-existing',
        templateId: 't-order-test',
        name: 'Late Dinner',
        tag1: 'Dinner', // 3rd tag in list is selected
        numeric1: 30.0,
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tpl]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(TagsState(tags: tags));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<TemplatesBloc>.value(value: templatesBloc),
                BlocProvider<LogsBloc>.value(value: logsBloc),
                BlocProvider<TagsBloc>.value(value: tagsBloc),
              ],
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(context, template: tpl, existingLog: existingLog),
                  child: const Text('Edit Log'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Log'));
      await tester.pumpAndSettle();

      // Find FilterChips in the horizontal row
      final chips = tester.widgetList<FilterChip>(find.byType(FilterChip)).toList();
      expect(chips.isNotEmpty, isTrue);

      // Verify showCheckmark is false for all tag FilterChips
      for (final chip in chips) {
        expect(chip.showCheckmark, isFalse);
      }

      // Verify the first tag FilterChip in the list is the selected tag ("Dinner")
      final firstTagChip = chips.first;
      final labelWidget = firstTagChip.label as Text;
      expect(labelWidget.data, 'Dinner');
      expect(firstTagChip.selected, isTrue);

      // Verify tag search button is a rounded box with borderRadius 8
      final searchButtonContainer = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('tag_search_toggle_button')),
          matching: find.byType(Container),
        ),
      );
      final decoration = searchButtonContainer.decoration as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.circular(8));
    });

    testWidgets('"No Tag" is removed from category tag list, log create/edit, and log cards, but preserved in filter', (tester) async {
      final tpl = Template(
        id: 't-notag-test',
        name: 'Untagged Category',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '📁',
        colorSeed: 0xFF4CAF50,
        isPinnedToDashboard: false,
      );

      final systemTags = [
        Tag(id: 't1', templateId: 't-notag-test', name: 'No Tag', icon: '🏷️'),
        Tag(id: 't2', templateId: 't-notag-test', name: 'Work', icon: '💼'),
      ];

      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tpl]));
      final logsBloc = FakeLogsBloc(const LogsState());
      final tagsBloc = FakeTagsBloc(TagsState(tags: systemTags));

      // 1. Verify QuickLogBottomSheet does not display "No Tag" chip when no tags are selected
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<TemplatesBloc>.value(value: templatesBloc),
                BlocProvider<LogsBloc>.value(value: logsBloc),
                BlocProvider<TagsBloc>.value(value: tagsBloc),
              ],
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(context, template: tpl),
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

      // "No Tag" chip must NOT exist in the sheet
      expect(find.widgetWithText(FilterChip, 'No Tag'), findsNothing);
      expect(find.text('Work'), findsOneWidget);

      // Close bottom sheet
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 2. Verify TemplateDetailScreen does not show "No Tag" in category tags
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
            ],
            child: TemplateDetailScreen(template: tpl),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_view_more_button')));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(InputChip, 'No Tag'), findsNothing);
      expect(find.text('Work'), findsOneWidget);

      // 3. Verify LogCard does not show "No Tag" badge for untagged log or log with 'No Tag'
      final logWithNoTagString = Log(
        id: 'l-untagged',
        templateId: 't-notag-test',
        name: 'Untagged Card',
        tag1: 'No Tag',
        numeric1: 10.0,
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogCard.fromLog(
              log: logWithNoTagString,
              template: tpl,
              allTags: systemTags,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Tag'), findsNothing);

      // 4. Verify LogFilterBottomSheet hides tags by default when 0 categories are selected,
      //    and preserves "No Tag" chip once a category is selected.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogFilterBottomSheet(
              templates: [tpl],
              allTags: systemTags,
              initialCriteria: const LogFilterCriteria(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilterChip, 'No Tag'), findsNothing);

      await tester.tap(find.text('Untagged Category'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilterChip, 'No Tag'), findsOneWidget);
    });

    testWidgets('System tags in LogFilterBottomSheet are positioned at the very top of tags list', (tester) async {
      final tpl = Template(
        id: 't-system-top',
        name: 'System Top Category',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final tags = [
        Tag(id: 'tag-zebra', templateId: 't-system-top', name: 'Zebra'),
        Tag(id: 'tag-apple', templateId: 't-system-top', name: 'Apple'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogFilterBottomSheet(
              templates: [tpl],
              allTags: tags,
              initialCriteria: const LogFilterCriteria(selectedCategoryIds: {'t-system-top'}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find all FilterChips in the tags section
      final filterChips = tester.widgetList<FilterChip>(find.byType(FilterChip)).toList();
      final chipLabels = filterChips.map((c) => (c.label as Text).data).toList();

      // System tags: No Tag, Imported, Repetitive must be the first tag chips
      final noTagIdx = chipLabels.indexOf('No Tag');
      final importedIdx = chipLabels.indexOf('Imported');
      final repetitiveIdx = chipLabels.indexOf('Repetitive');
      final appleIdx = chipLabels.indexOf('Apple');
      final zebraIdx = chipLabels.indexOf('Zebra');

      expect(noTagIdx, isNonNegative);
      expect(importedIdx, isNonNegative);
      expect(repetitiveIdx, isNonNegative);
      expect(appleIdx, isNonNegative);
      expect(zebraIdx, isNonNegative);

      // System tags must appear before custom tags
      expect(noTagIdx, lessThan(appleIdx));
      expect(importedIdx, lessThan(appleIdx));
      expect(repetitiveIdx, lessThan(appleIdx));
      expect(noTagIdx, lessThan(zebraIdx));
      expect(importedIdx, lessThan(zebraIdx));
      expect(repetitiveIdx, lessThan(zebraIdx));
    });

    testWidgets('CategoryOrderService sorts templates and TemplatesScreen reflects custom category order', (tester) async {
      final tpl1 = Template(id: 'id-alpha', name: 'Alpha', templateType: 'standard', allowsSelfGrouping: false, isPinnedToDashboard: false);
      final tpl2 = Template(id: 'id-beta', name: 'Beta', templateType: 'standard', allowsSelfGrouping: false, isPinnedToDashboard: false);
      final tpl3 = Template(id: 'id-gamma', name: 'Gamma', templateType: 'standard', allowsSelfGrouping: false, isPinnedToDashboard: false);

      // 1. Initial sort with no order maintains original list
      CategoryOrderService.setCacheForTesting(null);
      final initial = CategoryOrderService.sortTemplates(templates: [tpl1, tpl2, tpl3], getId: (t) => t.id);
      expect(initial.map((t) => t.name).toList(), ['Alpha', 'Beta', 'Gamma']);

      // 2. Set reverse order in CategoryOrderService
      CategoryOrderService.setCacheForTesting(['id-gamma', 'id-beta', 'id-alpha']);
      final sorted = CategoryOrderService.sortTemplates(templates: [tpl1, tpl2, tpl3], getId: (t) => t.id);
      expect(sorted.map((t) => t.name).toList(), ['Gamma', 'Beta', 'Alpha']);

      // 3. Render TemplatesScreen with custom cached order
      final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [tpl1, tpl2, tpl3]));
      final logsBloc = FakeLogsBloc(const LogsState());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
            ],
            child: const TemplatesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find all category card names in order
      final texts = tester.widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .where((data) => data == 'Alpha' || data == 'Beta' || data == 'Gamma')
          .toList();

      expect(texts, ['Gamma', 'Beta', 'Alpha']);

      // Clean up cache
      CategoryOrderService.setCacheForTesting(null);
    });
  });
}
