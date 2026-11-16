import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_event.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/screens/templates/templates_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/card_expansion_page_route.dart';

class FakeLogsBloc extends Fake implements LogsBloc {
  LogsEvent? lastAddedEvent;
  final List<LogsEvent> allEvents = [];
  @override
  LogsState state;
  @override
  Stream<LogsState> get stream => const Stream.empty();

  FakeLogsBloc({this.state = const LogsState()});

  @override
  void add(LogsEvent event) {
    lastAddedEvent = event;
    allEvents.add(event);
  }
}

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  TemplatesState state;
  @override
  Stream<TemplatesState> get stream => const Stream.empty();

  FakeTemplatesBloc({this.state = const TemplatesState()});
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state = const TagsState();
  @override
  Stream<TagsState> get stream => const Stream.empty();
}

class FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  @override
  final RepetitiveLogsState state;
  @override
  Stream<RepetitiveLogsState> get stream => const Stream.empty();
  @override
  void add(RepetitiveLogsEvent event) {}

  FakeRepetitiveLogsBloc({this.state = const RepetitiveLogsState()});
}

void main() {
  final testTemplate = Template(
    id: 'tpl-expenses',
    name: 'Expenses',
    icon: '💰',
    colorSeed: Colors.amber.toARGB32(),
    numeric1Label: 'Amount',
    unit1Label: '\$',
    numeric2Label: 'Tax',
    unit2Label: '\$',
    templateType: 'standard',
    allowsSelfGrouping: true,
    isPinnedToDashboard: false,
  );

  final testLog = Log(
    id: 'log-original',
    templateId: 'tpl-expenses',
    name: 'Dinner with friends',
    numeric1: 75.50,
    numeric2: 6.25,
    string1: 'Great restaurant',
    tag1: 'Dining',
    tag2: 'Social',
    logTime: DateTime(2026, 11, 10, 19, 30),
    createdAt: DateTime(2026, 11, 10, 19, 30),
    updatedAt: DateTime(2026, 11, 10, 19, 30),
  );

  group('Log Copy Feature Tests', () {
    testWidgets('QuickLogBottomSheet shows copy icon in edit mode and prepares creation screen without immediate save', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeLogsBloc = FakeLogsBloc();
      final beforeCopy = DateTime.now();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
              BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
            ],
            child: Scaffold(
              body: QuickLogBottomSheet(
                template: testTemplate,
                existingLog: testLog,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify copy icon button is visible in header
      final copyBtn = find.byKey(const Key('copy_log_button'));
      expect(copyBtn, findsOneWidget);

      // Verify close (x) button is removed on edit view
      expect(find.byKey(const Key('close_sheet_button')), findsNothing);

      // Tap copy icon button
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();

      // Should NOT save automatically
      expect(fakeLogsBloc.allEvents.whereType<SaveLogRequested>(), isEmpty);

      // Should have switched to creation mode with Confirm button
      final confirmBtn = find.text('Confirm');
      expect(confirmBtn, findsOneWidget);

      // Now tap confirm to create the duplicate
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(fakeLogsBloc.allEvents.whereType<SaveLogRequested>(), isNotEmpty);
      final saveEvent = fakeLogsBloc.allEvents.whereType<SaveLogRequested>().first;
      expect(saveEvent.templateId, testLog.templateId);
      expect(saveEvent.name, testLog.name);
      expect(saveEvent.numeric1, testLog.numeric1);
      expect(saveEvent.numeric2, testLog.numeric2);
      expect(saveEvent.string1, testLog.string1);
      expect(saveEvent.tag1, testLog.tag1);
      expect(saveEvent.tag2, testLog.tag2);
      // logTime should be DateTime.now(), strictly after beforeCopy
      expect(saveEvent.logTime.isAfter(beforeCopy.subtract(const Duration(seconds: 1))), isTrue);
    });

    testWidgets('LogDetailScreen shows copy icon in AppBar and opens QuickLogBottomSheet in creation mode', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeLogsBloc = FakeLogsBloc();
      final beforeCopy = DateTime.now();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
              BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
            ],
            child: LogDetailScreen(
              log: testLog,
              template: testTemplate,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final copyBtn = find.byKey(const Key('copy_log_button'));
      expect(copyBtn, findsOneWidget);

      await tester.tap(copyBtn);
      await tester.pumpAndSettle();

      // Should open creation screen with prefilled values
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
      expect(find.text('Confirm'), findsOneWidget);
      expect(find.text('Dinner with friends'), findsWidgets);

      // Should NOT have created a log automatically
      expect(fakeLogsBloc.allEvents.whereType<SaveLogRequested>(), isEmpty);

      // Confirm to save
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(fakeLogsBloc.allEvents.whereType<SaveLogRequested>(), isNotEmpty);
      final saveEvent = fakeLogsBloc.allEvents.whereType<SaveLogRequested>().first;
      expect(saveEvent.name, testLog.name);
      expect(saveEvent.numeric1, testLog.numeric1);
      expect(saveEvent.logTime.isAfter(beforeCopy.subtract(const Duration(seconds: 1))), isTrue);
    });
  });

  group('Single Category Sort Feature Tests', () {
    test('LogFilterCriteria handles sortField and sortOrder', () {
      const defaultCriteria = LogFilterCriteria();
      expect(defaultCriteria.sortField, LogSortField.logTime);
      expect(defaultCriteria.sortOrder, LogSortOrder.desc);
      expect(defaultCriteria.isCustomSort, isFalse);

      final customCriteria = defaultCriteria.copyWith(
        sortField: LogSortField.numeric1,
        sortOrder: LogSortOrder.asc,
      );
      expect(customCriteria.sortField, LogSortField.numeric1);
      expect(customCriteria.sortOrder, LogSortOrder.asc);
      expect(customCriteria.isCustomSort, isTrue);
      expect(customCriteria.activeCount, 1);
    });

    testWidgets('LogFilterBottomSheet hides Sort section when 0 categories selected, shows when 1 selected', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      LogFilterCriteria? returnedCriteria;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  returnedCriteria = await LogFilterBottomSheet.show(
                    context,
                    initialCriteria: const LogFilterCriteria(),
                    templates: [testTemplate],
                    allTags: [],
                  );
                },
                child: const Text('Open Filter'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Filter'));
      await tester.pumpAndSettle();

      // Initially no category is selected -> Sort section is not visible
      expect(find.textContaining('Sort Logs'), findsNothing);

      // Select testTemplate (Expenses)
      await tester.tap(find.text('Expenses'));
      await tester.pumpAndSettle();

      // Now exactly 1 category is selected -> Sort section appears
      expect(find.text('Sort Logs (Expenses)'), findsOneWidget);
      expect(find.text('Log Time'), findsOneWidget);
      expect(find.text('Amount'), findsOneWidget);
      expect(find.text('Tax'), findsOneWidget);
      expect(find.text('Desc'), findsOneWidget);
      expect(find.text('Asc'), findsOneWidget);

      // Select 'Amount' field and 'Asc' order
      await tester.tap(find.byKey(const Key('sort_field_numeric1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sort_order_asc')));
      await tester.pumpAndSettle();

      // Apply
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      expect(returnedCriteria, isNotNull);
      expect(returnedCriteria!.selectedCategoryIds, contains('tpl-expenses'));
      expect(returnedCriteria!.sortField, LogSortField.numeric1);
      expect(returnedCriteria!.sortOrder, LogSortOrder.asc);
    });

    testWidgets('LogsScreen renders active sort chip and sorts logs by numeric value descending', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final logLow = Log(
        id: 'log-low',
        templateId: 'tpl-expenses',
        name: 'Coffee',
        numeric1: 5.0,
        logTime: DateTime(2026, 11, 15, 10, 0),
        createdAt: DateTime(2026, 11, 15, 10, 0),
        updatedAt: DateTime(2026, 11, 15, 10, 0),
      );
      final logHigh = Log(
        id: 'log-high',
        templateId: 'tpl-expenses',
        name: 'Groceries',
        numeric1: 150.0,
        logTime: DateTime(2026, 11, 14, 10, 0),
        createdAt: DateTime(2026, 11, 14, 10, 0),
        updatedAt: DateTime(2026, 11, 14, 10, 0),
      );

      final fakeLogsBloc = FakeLogsBloc(
        state: LogsState(
          status: LogsStatus.success,
          logs: [logLow, logHigh],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
              BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
            ],
            child: const Scaffold(
              body: LogsScreen(
                initialTemplateId: 'tpl-expenses',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open filter bottom sheet
      await tester.tap(find.byKey(const Key('filter_button')));
      await tester.pumpAndSettle();

      // Sort by Amount Desc
      await tester.tap(find.byKey(const Key('sort_field_numeric1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sort_order_desc')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // Active sort chip should be visible
      expect(find.byKey(const Key('active_sort_chip')), findsOneWidget);
      expect(find.text('Amount (Desc)'), findsOneWidget);

      // Groceries (150.0) should appear before Coffee (5.0) in the list even though Coffee is newer
      final groceriesOffset = tester.getTopLeft(find.text('Groceries')).dy;
      final coffeeOffset = tester.getTopLeft(find.text('Coffee')).dy;
      expect(groceriesOffset, lessThan(coffeeOffset));

      // Tapping close on the sort chip resets sort to Log Time (Desc)
      await tester.tap(find.descendant(
        of: find.byKey(const Key('active_sort_chip')),
        matching: find.byIcon(Icons.close),
      ));
      await tester.pumpAndSettle();

      // Sort chip is now gone
      expect(find.byKey(const Key('active_sort_chip')), findsNothing);
    });
  });

  group('Unified Tick Icon Tests', () {
    testWidgets('Due repetitive logs display Icons.check tick icon for logging', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final dueRep = RepetitiveLog(
        id: 'rep-due-test',
        templateId: 'tpl-expenses',
        name: 'Daily Standup',
        frequency: 'daily',
        startDate: now.subtract(const Duration(days: 1)),
        completedCount: 0,
        totalCount: 10,
        nextDueDate: now,
        numeric1: 10.0,
        tag1: 'Repetitive',
        isActive: true,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      );

      final fakeLogsBloc = FakeLogsBloc(state: const LogsState(status: LogsStatus.success));
      final fakeRepBloc = FakeRepetitiveLogsBloc(
        state: RepetitiveLogsState(
          status: RepetitiveLogsStatus.success,
          repetitiveLogs: [dueRep],
        ),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
            BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
            BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepBloc),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(
              body: LogsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the reload/log button with Icons.check
      final checkIcon = find.byIcon(Icons.check);
      expect(checkIcon, findsWidgets);
    });

    testWidgets('Tapping tick on due planned log logs with DateTime.now() not past scheduled time', (tester) async {
      final scheduledPastTime = DateTime(2026, 11, 15, 9, 30);
      final duePlannedLog = Log(
        id: 'due-planned-1',
        templateId: 'tpl-expenses',
        name: 'Morning Coffee',
        numeric1: 4.5,
        logTime: scheduledPastTime,
        metadataJson: jsonEncode({'isPlanned': true, 'plannedFor': scheduledPastTime.toIso8601String()}),
        createdAt: DateTime(2026, 11, 15, 9, 0),
        updatedAt: DateTime(2026, 11, 15, 9, 0),
      );

      final fakeLogsBloc = FakeLogsBloc(state: LogsState(logs: [duePlannedLog]));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
            BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
            BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(
              body: LogsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final confirmBtn = find.byKey(const Key('confirm_due_log_due-planned-1'));
      expect(confirmBtn, findsOneWidget);

      final beforeTap = DateTime.now();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();
      final afterTap = DateTime.now();

      final updateEvent = fakeLogsBloc.allEvents.whereType<UpdateLogRequested>().first;
      expect(updateEvent.logTime.isAfter(beforeTap.subtract(const Duration(seconds: 1))), isTrue);
      expect(updateEvent.logTime.isBefore(afterTap.add(const Duration(seconds: 1))), isTrue);
      expect(updateEvent.logTime != scheduledPastTime, isTrue);
    });
  });

  group('LogCard Category Icon Navigation Tests', () {
    testWidgets('Tapping category icon on LogCard navigates to TemplateDetailScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeLogsBloc = FakeLogsBloc(state: LogsState(logs: [testLog]));
      final fakeTemplatesBloc = FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
            BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
            BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: LogCard.fromLog(
                log: testLog,
                template: testTemplate,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the category icon button
      final catBtn = find.byKey(const Key('log_category_icon_button'));
      expect(catBtn, findsOneWidget);

      await tester.tap(catBtn);
      await tester.pumpAndSettle();

      // Should have navigated to TemplateDetailScreen
      expect(find.byType(TemplateDetailScreen), findsOneWidget);
      expect(find.text('Expenses'), findsWidgets);
    });

    testWidgets('Custom onCategoryTap callback is invoked when provided', (tester) async {
      bool customCallbackCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogCard.fromLog(
              log: testLog,
              template: testTemplate,
              onCategoryTap: () {
                customCallbackCalled = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final catBtn = find.byKey(const Key('log_category_icon_button'));
      await tester.tap(catBtn);
      await tester.pumpAndSettle();

      expect(customCallbackCalled, isTrue);
      expect(find.byType(TemplateDetailScreen), findsNothing);
    });
  });

  group('Tag Reordering and System Tag Pinning Tests', () {
    testWidgets('System tags are not shown on edit, concise icon-only buttons exist, and modal is removed', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final logWithTags = Log(
        id: 'log-tagged',
        templateId: 'tpl-expenses',
        name: 'Conference Flight',
        numeric1: 350.0,
        tag1: 'Repetitive',
        tag2: 'Travel',
        tag3: 'Work',
        logTime: DateTime(2026, 11, 10, 10, 0),
        createdAt: DateTime(2026, 11, 10, 10, 0),
        updatedAt: DateTime(2026, 11, 10, 10, 0),
      );

      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
              BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
            ],
            child: Scaffold(
              body: QuickLogBottomSheet(
                template: testTemplate,
                existingLog: logWithTags,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // System tag chip 'Repetitive' must NOT be shown in edit view
      expect(find.widgetWithText(FilterChip, 'Repetitive'), findsNothing);

      // Concise icon-only buttons exist: search and add
      expect(find.byKey(const Key('tag_search_toggle_button')), findsOneWidget);
      expect(find.byKey(const Key('add_tag_icon_button')), findsOneWidget);

      // Reorder modal button is removed
      expect(find.byKey(const Key('reorder_tags_button')), findsNothing);

      // User tags 'Travel' and 'Work' are visible
      expect(find.text('Travel'), findsOneWidget);
      expect(find.text('Work'), findsOneWidget);

      // Save changes
      final confirmBtn = find.text('Save Changes');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      final updateEvent = fakeLogsBloc.allEvents.whereType<UpdateLogRequested>().first;
      expect(updateEvent.tag1, 'Repetitive');
      expect(updateEvent.tag2, 'Travel');
      expect(updateEvent.tag3, 'Work');
    });

    testWidgets('User can rearrange selected tags directly via drag and drop on page', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final logWithTags = Log(
        id: 'log-tagged-2',
        templateId: 'tpl-expenses',
        name: 'Lunch',
        numeric1: 25.0,
        tag1: 'Travel',
        tag2: 'Work',
        logTime: DateTime(2026, 11, 10, 10, 0),
        createdAt: DateTime(2026, 11, 10, 10, 0),
        updatedAt: DateTime(2026, 11, 10, 10, 0),
      );

      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
              BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
            ],
            child: Scaffold(
              body: QuickLogBottomSheet(
                template: testTemplate,
                existingLog: logWithTags,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final travelChipFinder = find.byKey(const Key('selected_tag_Travel'));
      final workChipFinder = find.byKey(const Key('selected_tag_Work'));

      expect(travelChipFinder, findsOneWidget);
      expect(workChipFinder, findsOneWidget);

      // Long press drag Travel onto Work
      final firstLocation = tester.getCenter(travelChipFinder);

      final gesture = await tester.startGesture(firstLocation);
      await tester.pump(const Duration(milliseconds: 650)); // Trigger delayed drag start
      for (int step = 0; step < 5; step++) {
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      // Save changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      final updateEvent = fakeLogsBloc.allEvents.whereType<UpdateLogRequested>().first;
      expect(updateEvent.tag1, 'Work');
      expect(updateEvent.tag2, 'Travel');
    });
  });

  group('Numeric Tab and Numpad Interaction Tests', () {
    testWidgets('Selecting another numeric tab does not open numpad when closed, opens when tapping value, stays open on switch', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: FakeLogsBloc()),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
              BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
            ],
            child: Scaffold(
              body: QuickLogBottomSheet(
                template: testTemplate,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Numpad is initially closed
      expect(find.byKey(const Key('quick_log_numpad')), findsNothing);

      // Tap on 'Tax' ChoiceChip
      await tester.tap(find.text('Tax'));
      await tester.pumpAndSettle();

      // Numpad must STILL be closed!
      expect(find.byKey(const Key('quick_log_numpad')), findsNothing);

      // Tap on numeric value display area
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Numpad is now OPEN!
      expect(find.byKey(const Key('quick_log_numpad')), findsOneWidget);

      // Now tap on 'Amount' ChoiceChip while numpad is open
      await tester.tap(find.text('Amount'));
      await tester.pumpAndSettle();

      // Numpad must REMAIN open!
      expect(find.byKey(const Key('quick_log_numpad')), findsOneWidget);
    });
  });

  group('Back Button Prevention on Root Tabs Tests', () {
    testWidgets('TemplatesScreen and standard LogsScreen do not render top-left back button', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: FakeLogsBloc()),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
              BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
            ],
            child: const Scaffold(
              body: TemplatesScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No back button in TemplatesScreen
      expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: FakeLogsBloc()),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc(state: TemplatesState(templates: [testTemplate]))),
              BlocProvider<TagsBloc>.value(value: FakeTagsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
            ],
            child: const Scaffold(
              body: LogsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No back button in standard LogsScreen
      expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);
    });
  });

  group('CardExpansionPageRoute Duration Tests', () {
    test('Transition duration is 350ms forward and 300ms reverse', () {
      final route = CardExpansionPageRoute(child: const SizedBox());
      expect(route.transitionDuration, const Duration(milliseconds: 350));
      expect(route.reverseTransitionDuration, const Duration(milliseconds: 300));
    });
  });
}
