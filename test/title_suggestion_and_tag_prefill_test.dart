import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;
  @override
  Stream<LogsState> get stream => const Stream.empty();

  FakeLogsBloc([this.state = const LogsState()]);

  @override
  void add(LogsEvent event) {}
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state;
  @override
  Stream<TagsState> get stream => const Stream.empty();

  FakeTagsBloc([this.state = const TagsState()]);

  @override
  void add(TagsEvent event) {}
}

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  @override
  Stream<TemplatesState> get stream => const Stream.empty();

  FakeTemplatesBloc([this.state = const TemplatesState()]);
}

Log makeTestLog({
  required String id,
  required String templateId,
  required String name,
  String? tag1,
  String? tag2,
  required DateTime logTime,
}) {
  return Log(
    id: id,
    templateId: templateId,
    name: name,
    tag1: tag1,
    tag2: tag2,
    logTime: logTime,
    createdAt: logTime,
    updatedAt: logTime,
  );
}

void main() {
  final testTemplate = Template(
    id: 't-finance',
    name: 'Finance',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '💰',
    colorSeed: 0xFF4CAF50,
    numeric1Label: 'Amount',
    unit1Label: '₹',
    displayFormat: '[Amount] [₹]',
    isPinnedToDashboard: false,
  );

  Widget createTestWidget({
    required Template template,
    required List<Log> logs,
    Log? existingLog,
  }) {
    final logsBloc = FakeLogsBloc(LogsState(logs: logs));
    final tagsBloc = FakeTagsBloc(const TagsState());
    final templatesBloc = FakeTemplatesBloc(TemplatesState(templates: [template]));

    return MaterialApp(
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
              onPressed: () => QuickLogBottomSheet.show(
                context,
                template: template,
                existingLog: existingLog,
              ),
              child: const Text('Open Sheet'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('Typing title performs exact matching title search and shows unique titles (max 5)', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final previousLogs = <Log>[
      // 3 duplicate titles for "Coffee" with different dates and tags; most recent has tag "Espresso"
      makeTestLog(
        id: 'l1',
        templateId: 't-finance',
        name: 'Coffee',
        tag1: 'Espresso',
        tag2: 'Morning',
        logTime: DateTime(2026, 11, 15, 10, 0),
      ),
      makeTestLog(
        id: 'l2',
        templateId: 't-finance',
        name: 'Coffee',
        tag1: 'Latte',
        logTime: DateTime(2026, 11, 14, 10, 0),
      ),
      makeTestLog(
        id: 'l3',
        templateId: 't-finance',
        name: 'Coffee',
        tag1: 'OldTag',
        logTime: DateTime(2026, 11, 10, 10, 0),
      ),
      // Other coffee-related titles
      makeTestLog(
        id: 'l4',
        templateId: 't-finance',
        name: 'Cold Coffee',
        tag1: 'Cold',
        logTime: DateTime(2026, 11, 13, 14, 0),
      ),
      makeTestLog(
        id: 'l5',
        templateId: 't-finance',
        name: 'Coffee Beans',
        tag1: 'Grocery',
        logTime: DateTime(2026, 11, 12, 11, 0),
      ),
      makeTestLog(
        id: 'l6',
        templateId: 't-finance',
        name: 'Coffee with Friends',
        tag1: 'Social',
        logTime: DateTime(2026, 11, 11, 18, 0),
      ),
      makeTestLog(
        id: 'l7',
        templateId: 't-finance',
        name: 'Iced Coffee',
        tag1: 'Cafe',
        logTime: DateTime(2026, 11, 9, 15, 0),
      ),
      makeTestLog(
        id: 'l8',
        templateId: 't-finance',
        name: 'Black Coffee',
        tag1: 'Diet',
        logTime: DateTime(2026, 11, 8, 9, 0),
      ),
      // Non-matching log
      makeTestLog(
        id: 'l9',
        templateId: 't-finance',
        name: 'Gym Membership',
        tag1: 'Fitness',
        logTime: DateTime(2026, 11, 15, 8, 0),
      ),
    ];

    await tester.pumpWidget(createTestWidget(template: testTemplate, logs: previousLogs));
    await tester.pumpAndSettle();

    // Open bottom sheet
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    // Before typing anything, suggestions list should not be present
    expect(find.byKey(const Key('title_suggestions_list')), findsNothing);

    // Enter "Cof" into title input
    final titleField = find.byType(TextField).first;
    await tester.enterText(titleField, 'Cof');
    await tester.pumpAndSettle();

    // Suggestions list should now be visible
    expect(find.byKey(const Key('title_suggestions_list')), findsOneWidget);

    // Verify "Coffee" is only shown ONCE despite 3 logs having that title
    expect(find.byKey(const Key('title_suggestion_Coffee')), findsOneWidget);

    // Count how many suggestions are rendered: exactly 5 (the maximum limit)
    // Candidates matching 'cof': Coffee, Cold Coffee, Coffee Beans, Coffee with Friends, Iced Coffee, Black Coffee (6 unique)
    // Maximum 5 should be displayed
    final suggestionItems = find.byKey(const Key('title_suggestions_list'));
    expect(suggestionItems, findsOneWidget);
    expect(find.byKey(const Key('title_suggestion_Cold Coffee')), findsOneWidget);
    expect(find.byKey(const Key('title_suggestion_Coffee Beans')), findsOneWidget);
    expect(find.byKey(const Key('title_suggestion_Coffee with Friends')), findsOneWidget);
    expect(find.byKey(const Key('title_suggestion_Iced Coffee')), findsOneWidget);
    // 6th item (Black Coffee) should not be shown due to max 5 limit
    expect(find.byKey(const Key('title_suggestion_Black Coffee')), findsNothing);

    // Non-matching should not be shown
    expect(find.text('Gym Membership'), findsNothing);

    // Verify tapping "Coffee" pre-fills title and the tags from the MOST RECENT log ('Espresso', 'Morning')
    await tester.tap(find.byKey(const Key('title_suggestion_Coffee')));
    await tester.pumpAndSettle();

    // Title should be "Coffee"
    expect(find.text('Coffee'), findsWidgets);

    // Suggestions list should be dismissed
    expect(find.byKey(const Key('title_suggestions_list')), findsNothing);

    // Tags should be pre-filled with the recent log's tags: 'Espresso' and 'Morning' (not 'Latte' or 'OldTag')
    expect(find.text('Espresso'), findsOneWidget);
    expect(find.text('Morning'), findsOneWidget);
    expect(find.text('Latte'), findsNothing);
    expect(find.text('OldTag'), findsNothing);
  });

  testWidgets('Suggestions do NOT appear when editing an existing log', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final previousLogs = <Log>[
      makeTestLog(
        id: 'l1',
        templateId: 't-finance',
        name: 'Dinner',
        tag1: 'Food',
        logTime: DateTime(2026, 11, 15, 20, 0),
      ),
    ];

    final existingLog = makeTestLog(
      id: 'existing-1',
      templateId: 't-finance',
      name: 'Lunch',
      tag1: 'Food',
      logTime: DateTime(2026, 11, 15, 12, 0),
    );

    await tester.pumpWidget(createTestWidget(
      template: testTemplate,
      logs: previousLogs,
      existingLog: existingLog,
    ));
    await tester.pumpAndSettle();

    // Open bottom sheet in edit mode
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    // Type "Din" into title field
    final titleField = find.byType(TextField).first;
    await tester.enterText(titleField, 'Din');
    await tester.pumpAndSettle();

    // Suggestions should NOT appear when editing an existing log
    expect(find.byKey(const Key('title_suggestions_list')), findsNothing);
    expect(find.byKey(const Key('title_suggestion_Dinner')), findsNothing);
  });

  testWidgets('Suggestion record has copy button which applies copy log flow', (tester) async {
    final previousLogs = [
      Log(
        id: 'l1',
        templateId: 't-finance',
        name: 'Dinner',
        tag1: 'Food',
        numeric1: 450.0,
        string1: 'Family dinner',
        logTime: DateTime(2026, 11, 15, 20, 0),
        createdAt: DateTime(2026, 11, 15, 20, 0),
        updatedAt: DateTime(2026, 11, 15, 20, 0),
      ),
    ];

    await tester.pumpWidget(createTestWidget(
      template: testTemplate,
      logs: previousLogs,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    final titleField = find.byType(TextField).first;
    await tester.tap(titleField);
    await tester.enterText(titleField, 'Din');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('title_suggestion_Dinner')), findsOneWidget);
    expect(find.byKey(const Key('copy_suggestion_Dinner')), findsOneWidget);

    // Tap the copy button on the suggestion
    await tester.tap(find.byKey(const Key('copy_suggestion_Dinner')));
    await tester.pumpAndSettle();

    // Verify fields were copied
    expect(find.text('450'), findsOneWidget);
    expect(find.text('Family dinner'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
  });
}
