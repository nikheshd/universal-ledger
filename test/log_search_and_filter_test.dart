import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class MockLogsBloc extends MockBloc<LogsEvent, LogsState> implements LogsBloc {}
class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState> implements TemplatesBloc {}

void main() {
  late MockLogsBloc mockLogsBloc;
  late MockTemplatesBloc mockTemplatesBloc;

  final templateA = Template(
    id: 't-food',
    name: 'Food & Dining',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🍔',
    colorSeed: 0xFFFF9800,
    numeric1Label: 'Cost',
    unit1Label: 'usd',
    isPinnedToDashboard: false,
  );

  final templateB = Template(
    id: 't-gym',
    name: 'Gym Workout',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '🏋️',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
    isPinnedToDashboard: false,
  );

  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));
  final pastWeek = now.subtract(const Duration(days: 3));

  final log1 = Log(
    id: 'log-1',
    templateId: 't-food',
    name: 'Burger Joint',
    tag1: 'Lunch',
    numeric1: 15.0,
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  final log2 = Log(
    id: 'log-2',
    templateId: 't-food',
    name: 'Pizza Dinner',
    tag1: 'Dinner',
    numeric1: 25.0,
    logTime: yesterday,
    createdAt: yesterday,
    updatedAt: yesterday,
  );

  final log3 = Log(
    id: 'log-3',
    templateId: 't-food',
    name: null, // Untagged, untitled log
    numeric1: 5.0,
    logTime: pastWeek,
    createdAt: pastWeek,
    updatedAt: pastWeek,
  );

  final log4 = Log(
    id: 'log-4',
    templateId: 't-gym',
    name: 'Bench Press',
    tag1: 'Chest',
    numeric1: 80.0,
    logTime: now,
    createdAt: now,
    updatedAt: now,
  );

  setUp(() {
    LogsScreen.resetSessionFilters();
    mockLogsBloc = MockLogsBloc();
    mockTemplatesBloc = MockTemplatesBloc();

    final templatesState = TemplatesState(templates: [templateA, templateB]);
    final logsState = LogsState(
      logs: [log1, log2, log3, log4],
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
  });

  Widget buildTestLogsScreen() {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
          BlocProvider<LogsBloc>.value(value: mockLogsBloc),
        ],
        child: const LogsScreen(),
      ),
    );
  }

  group('LogsScreen Search & Filter Tests', () {
    testWidgets('Header displays title, search icon, filter badge, and tab displays count', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      expect(find.text('Logs'), findsWidgets);
      expect(
        find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('4')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);

      // Verify all 4 logs are rendered initially
      expect(find.text('Burger Joint'), findsOneWidget);
      expect(find.text('Pizza Dinner'), findsOneWidget);
      expect(find.text('Food & Dining'), findsOneWidget); // log3 uses category name as fallback title
      expect(find.text('Bench Press'), findsOneWidget);
    });

    testWidgets('Searching by title filters logs dynamically and is case-insensitive', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      // Tap search icon to reveal text field
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      // Search for "burger"
      await tester.enterText(searchField, 'burger');
      await tester.pumpAndSettle();

      expect(find.text('Burger Joint'), findsOneWidget);
      expect(find.text('Pizza Dinner'), findsNothing);
      expect(find.text('Bench Press'), findsNothing);

      // Clear and close search via close search button
      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();

      expect(find.text('Burger Joint'), findsOneWidget);
      expect(find.text('Pizza Dinner'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);
    });

    testWidgets('Search strictly matches log title and does not match values or tags', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();

      // Search for "Dinner" (matches log2 name "Pizza Dinner")
      await tester.enterText(find.byType(TextField), 'dinner');
      await tester.pumpAndSettle();
      expect(find.text('Pizza Dinner'), findsOneWidget);

      // Search for "Chest" (only exists in tag1 of log4, not title) -> should NOT match
      await tester.enterText(find.byType(TextField), 'chest');
      await tester.pumpAndSettle();
      expect(find.text('No matching logs'), findsOneWidget);
    });

    testWidgets('Tapping filter opens LogFilterBottomSheet with categories, tags, and date range', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      // Tap filter icon
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();

      // Verify Filter modal is open
      expect(find.text('Filter Logs'), findsOneWidget);
      expect(find.text('Categories (All)'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Food & Dining'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Gym Workout'), findsOneWidget);
      expect(find.text('Apply Filters'), findsOneWidget);

      // Select 'Food & Dining' category filter chip
      await tester.tap(find.widgetWithText(FilterChip, 'Food & Dining'));
      await tester.pumpAndSettle();

      // Apply
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // Modal closed, active filter chip shown at top
      expect(
        find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('3')),
        findsOneWidget,
      );
      expect(find.text('Food & Dining Logs'), findsOneWidget);
      expect(find.text('Bench Press'), findsNothing);
      expect(find.text('Burger Joint'), findsOneWidget);
      expect(find.text('Pizza Dinner'), findsOneWidget);

      // Tap 'Clear all' in the active filters row
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();

      // Reverts to all entries
      expect(
        find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('4')),
        findsOneWidget,
      );
      expect(find.text('Bench Press'), findsOneWidget);
    });

    testWidgets('Filtering by "No Tag" shows untagged logs and hides tagged logs', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();

      // Select a category first so Tags section is shown, then select 'No Tag' chip
      await tester.tap(find.widgetWithText(FilterChip, 'Food & Dining').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'No Tag'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // Only log3 is untagged
      expect(
        find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('1')),
        findsOneWidget,
      );
      expect(find.text('Burger Joint'), findsNothing);
      expect(find.text('Pizza Dinner'), findsNothing);
      expect(find.text('Bench Press'), findsNothing);
      expect(find.text('Food & Dining'), findsWidgets); // log3 + active category filter chip
    });

    testWidgets('Date filter "Today" shows only logs recorded today', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();

      // Tap 'Today' preset chip
      await tester.tap(find.widgetWithText(FilterChip, 'Today'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // log1 (Burger Joint) and log4 (Bench Press) are today; log2 (yesterday) & log3 (past week) are filtered out
      expect(
        find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('2')),
        findsOneWidget,
      );
      expect(find.text('Burger Joint'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);
      expect(find.text('Pizza Dinner'), findsNothing);
    });

    testWidgets('Search strictly filters within the already filtered subset', (tester) async {
      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      // Apply filter: Food & Dining category only
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Food & Dining'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('3')),
        findsOneWidget,
      );

      // Now search for "Burger"
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Burger');
      await tester.pumpAndSettle();

      // Only Burger Joint matches both Food & Dining filter and title search
      expect(find.text('Burger Joint'), findsOneWidget);
      expect(find.text('Pizza Dinner'), findsNothing);
      expect(find.text('Bench Press'), findsNothing);

      // Search for "Bench" (which exists in Gym Workout, but Gym Workout is excluded by filter)
      await tester.enterText(find.byType(TextField), 'Bench');
      await tester.pumpAndSettle();

      expect(find.text('No matching logs'), findsOneWidget);
      expect(find.text('Bench Press'), findsNothing);
    });

    testWidgets('Active filters render separately in independent rows, omitting unselected dimensions', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestLogsScreen());
      await tester.pumpAndSettle();

      // Open filter sheet and apply ONLY Category filter
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Food & Dining'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // 'Category:' row should exist, but 'Tags:' row should NOT exist
      expect(find.text('Category:'), findsOneWidget);
      expect(find.text('Tags:'), findsNothing);

      // Now add Tag filter
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'No Tag'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // Both 'Category:' and 'Tags:' rows should now be visible
      expect(find.text('Category:'), findsOneWidget);
      expect(find.text('Tags:'), findsOneWidget);
    });
  });
}
