import 'package:bloc_test/bloc_test.dart';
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
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/widgets/edit_tag_modal.dart';

class MockLogsBloc extends MockBloc<LogsEvent, LogsState> implements LogsBloc {}
class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState> implements TemplatesBloc {}
class MockRepetitiveLogsBloc extends MockBloc<RepetitiveLogsEvent, RepetitiveLogsState> implements RepetitiveLogsBloc {}
class MockTagsBloc extends MockBloc<TagsEvent, TagsState> implements TagsBloc {}

void main() {
  late MockLogsBloc mockLogsBloc;
  late MockTemplatesBloc mockTemplatesBloc;
  late MockRepetitiveLogsBloc mockRepBloc;
  late MockTagsBloc mockTagsBloc;

  final testTemplate = Template(
    id: 't-test',
    name: 'General Expenses',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '💳',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Amount',
    unit1Label: '\$',
    isPinnedToDashboard: false,
  );

  final now = DateTime.now();

  // Log 1: Today (within 7 days)
  final logToday = Log(
    id: 'log-today',
    templateId: 't-test',
    name: 'Coffee Today',
    numeric1: 4.50,
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  // Log 2: 3 days ago (within 7 days)
  final log3DaysAgo = Log(
    id: 'log-3d',
    templateId: 't-test',
    name: 'Lunch 3 Days Ago',
    numeric1: 15.0,
    logTime: now.subtract(const Duration(days: 3)),
    createdAt: now.subtract(const Duration(days: 3)),
    updatedAt: now.subtract(const Duration(days: 3)),
  );

  // Log 3: 20 days ago (older than 7 days, likely this month or previous month)
  final log20DaysAgo = Log(
    id: 'log-20d',
    templateId: 't-test',
    name: 'Dinner 20 Days Ago',
    numeric1: 40.0,
    logTime: now.subtract(const Duration(days: 20)),
    createdAt: now.subtract(const Duration(days: 20)),
    updatedAt: now.subtract(const Duration(days: 20)),
  );

  // Log 4: 75 days ago (older than 2 months)
  final log75DaysAgo = Log(
    id: 'log-75d',
    templateId: 't-test',
    name: 'Old Shoes 75 Days Ago',
    numeric1: 90.0,
    logTime: now.subtract(const Duration(days: 75)),
    createdAt: now.subtract(const Duration(days: 75)),
    updatedAt: now.subtract(const Duration(days: 75)),
  );

  setUp(() {
    LogsScreen.resetSessionFilters();
    mockLogsBloc = MockLogsBloc();
    mockTemplatesBloc = MockTemplatesBloc();
    mockRepBloc = MockRepetitiveLogsBloc();
    mockTagsBloc = MockTagsBloc();

    final templatesState = TemplatesState(templates: [testTemplate]);
    final logsState = LogsState(
      logs: [logToday, log3DaysAgo, log20DaysAgo, log75DaysAgo],
      status: LogsStatus.success,
    );

    whenListen(
      mockTemplatesBloc,
      Stream.value(templatesState),
      initialState: templatesState,
    );

    whenListen(
      mockLogsBloc,
      Stream.value(logsState),
      initialState: logsState,
    );

    whenListen(
      mockRepBloc,
      Stream.value(const RepetitiveLogsState()),
      initialState: const RepetitiveLogsState(),
    );

    whenListen(
      mockTagsBloc,
      Stream.value(const TagsState()),
      initialState: const TagsState(),
    );
  });

  Widget buildTestLogsApp() {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
          BlocProvider<LogsBloc>.value(value: mockLogsBloc),
          BlocProvider<RepetitiveLogsBloc>.value(value: mockRepBloc),
          BlocProvider<TagsBloc>.value(value: mockTagsBloc),
        ],
        child: const Scaffold(body: LogsScreen()),
      ),
    );
  }

  group('Logs Progressive Paging Tests', () {
    testWidgets('Logs tab defaults to Last 7 Days and displays View More button for older logs', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestLogsApp());
      await tester.pumpAndSettle();

      // Active filter chip shows Last 7 Days
      expect(find.text('Last 7 Days'), findsOneWidget);

      // Recent logs within 7 days are displayed
      expect(find.text('Coffee Today'), findsOneWidget);
      expect(find.text('Lunch 3 Days Ago'), findsOneWidget);

      // Logs older than 7 days are initially hidden
      expect(find.text('Dinner 20 Days Ago'), findsNothing);
      expect(find.text('Old Shoes 75 Days Ago'), findsNothing);

      // View More (This Month) button is visible at bottom
      expect(find.text('View More (This Month)'), findsOneWidget);

      // Tap View More (This Month)
      await tester.tap(find.text('View More (This Month)'));
      await tester.pumpAndSettle();

      // Chip updates to This Month (or Last 2 Months depending on day of month)
      expect(find.text('Last 7 Days'), findsNothing);

      // Next progressive button is visible
      expect(find.text('View More (Last 2 Months)'), findsOneWidget);

      // Tap View More (Last 2 Months)
      await tester.tap(find.text('View More (Last 2 Months)'));
      await tester.pumpAndSettle();

      // Now 20 days ago log is visible
      expect(find.text('Dinner 20 Days Ago'), findsOneWidget);
      expect(find.text('View More (Last 3 Months)'), findsOneWidget);

      // Tap View More (Last 3 Months) to load 75 days ago log
      await tester.tap(find.text('View More (Last 3 Months)'));
      await tester.pumpAndSettle();

      expect(find.text('Old Shoes 75 Days Ago'), findsOneWidget);

      // Now all logs are loaded, no more View More button
      expect(find.byKey(const Key('logs_view_more_button')), findsNothing);
    });

    testWidgets('Tapping delete on date filter chip clears date restriction and reveals all logs', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestLogsApp());
      await tester.pumpAndSettle();

      expect(find.text('Last 7 Days'), findsOneWidget);
      expect(find.text('Old Shoes 75 Days Ago'), findsNothing);

      // Find delete icon on the Last 7 Days InputChip and tap it
      final closeIconFinder = find.descendant(
        of: find.widgetWithText(InputChip, 'Last 7 Days'),
        matching: find.byIcon(Icons.close),
      );
      expect(closeIconFinder, findsOneWidget);
      await tester.tap(closeIconFinder);
      await tester.pumpAndSettle();

      // Chip is gone and all logs are displayed
      expect(find.text('Last 7 Days'), findsNothing);
      expect(find.text('Old Shoes 75 Days Ago'), findsOneWidget);
      expect(find.text('Dinner 20 Days Ago'), findsOneWidget);
    });
  });

  group('Category and Edit Discard Confirmation Tests', () {
    testWidgets('Create Category pops silently when clean, shows discard dialog when dirty', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool wasPopped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<TagsBloc>.value(value: mockTagsBloc),
            ],
            child: Navigator(
              onDidRemovePage: (_) => wasPopped = true,
              pages: const [
                MaterialPage(child: CreateTemplateScreen()),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Clean screen: tap back icon
      final backButton = find.byIcon(Icons.arrow_back_ios_new);
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Popped silently without any dialog
      expect(wasPopped, isTrue);
      expect(find.text('Discard category?'), findsNothing);

      // Reset
      wasPopped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<TagsBloc>.value(value: mockTagsBloc),
            ],
            child: Navigator(
              onDidRemovePage: (_) => wasPopped = true,
              pages: const [
                MaterialPage(child: CreateTemplateScreen()),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Type category name
      final nameField = find.byType(TextField).first;
      expect(nameField, findsOneWidget);
      await tester.enterText(nameField, 'New Gym Category');
      await tester.pumpAndSettle();

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      // Discard dialog is displayed
      expect(find.text('Discard category?'), findsOneWidget);
      expect(find.text('Keep Editing'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);
      expect(wasPopped, isFalse);

      // Tap Keep Editing
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();
      expect(find.text('Discard category?'), findsNothing);
      expect(wasPopped, isFalse);

      // Tap back again and tap Discard
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(wasPopped, isTrue);
    });

    testWidgets('Edit Category shows discard dialog when modified', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool wasPopped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<TagsBloc>.value(value: mockTagsBloc),
            ],
            child: Navigator(
              onDidRemovePage: (_) => wasPopped = true,
              pages: [
                MaterialPage(child: CreateTemplateScreen(existingTemplate: testTemplate)),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Edit category title
      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Updated General Expenses');
      await tester.pumpAndSettle();

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(wasPopped, isTrue);
    });

    testWidgets('EditTagModal shows discard dialog when tag is modified', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sampleTag = Tag(id: 'tag-1', templateId: 't-test', name: 'Lunch', icon: '🥪');
      bool wasPopped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TagsBloc>.value(value: mockTagsBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: Navigator(
              onDidRemovePage: (_) => wasPopped = true,
              pages: [
                MaterialPage(
                  child: Scaffold(
                    body: EditTagModal(
                      tag: sampleTag,
                      templateId: 't-test',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Modify tag name
      final nameField = find.widgetWithText(TextField, 'Tag Name');
      expect(nameField, findsOneWidget);
      await tester.enterText(nameField, 'Brunch & Dining');
      await tester.pumpAndSettle();

      // Tap Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Dialog is shown
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(find.text('Keep Editing'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);

      // Discard
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(wasPopped, isTrue);
    });

    testWidgets('LogsScreen session filters persist across screen rebuilds but change when coming from category view', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      LogsScreen.resetSessionFilters();

      // 1. Open normal LogsScreen
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: mockRepBloc),
              BlocProvider<TagsBloc>.value(value: mockTagsBloc),
            ],
            child: const Scaffold(body: LogsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify defaults to Last 7 Days
      expect(find.text('Last 7 Days'), findsOneWidget);

      // Expand window by tapping 'View More (This Month)'
      await tester.tap(find.text('View More (This Month)'));
      await tester.pumpAndSettle();
      expect(find.text('This Month'), findsOneWidget);

      // 2. Simulate navigating away to another screen
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Text('Templates Screen Placeholder')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Templates Screen Placeholder'), findsOneWidget);

      // 3. Return to LogsScreen: session filter ('This Month') must be preserved
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: mockRepBloc),
              BlocProvider<TagsBloc>.value(value: mockTagsBloc),
            ],
            child: const Scaffold(body: LogsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('This Month'), findsOneWidget);

      // 4. Open from category view: initialTemplateId overrides category filter
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: mockRepBloc),
              BlocProvider<TagsBloc>.value(value: mockTagsBloc),
            ],
            child: const Scaffold(body: LogsScreen(initialTemplateId: 't-test')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('General Expenses Logs'), findsOneWidget);
    });
  });
}
