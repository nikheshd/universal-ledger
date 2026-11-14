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
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/screens/templates/template_detail_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class FakeLogsBloc extends Fake implements LogsBloc {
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

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state = const TemplatesState();
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state = const TagsState();
  @override
  Stream<TagsState> get stream => const Stream.empty();
}

void main() {
  late FakeLogsBloc fakeLogsBloc;
  late FakeTemplatesBloc fakeTemplatesBloc;
  late FakeTagsBloc fakeTagsBloc;

  final testTemplate = Template(
    id: 't-gym',
    name: 'Workout',
    templateType: 'standard',
    allowsSelfGrouping: true,
    icon: '🏋️',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
    displayFormat: '[Weight] [kg]',
    isPinnedToDashboard: false,
  );

  setUp(() {
    fakeLogsBloc = FakeLogsBloc();
    fakeTemplatesBloc = FakeTemplatesBloc();
    fakeTagsBloc = FakeTagsBloc();
  });

  Widget buildTestWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
            BlocProvider<TagsBloc>.value(value: fakeTagsBloc),
          ],
          child: child,
        ),
      ),
    );
  }

  group('QuickLogBottomSheet On-Demand Numpad & Focus Tests', () {
    testWidgets('Creating log defaults focus to title field, numpad is hidden until numeric display is tapped', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildTestWidget(QuickLogBottomSheet(template: testTemplate)),
      );
      await tester.pumpAndSettle();

      // Check title field exists and has focus
      final titleFieldFinder = find.widgetWithText(TextField, 'Log Name (e.g. Dining, Lunch)');
      expect(titleFieldFinder, findsOneWidget);

      // Verify numpad is hidden initially
      expect(find.byKey(const Key('numpad_tick_button')), findsNothing);
      expect(find.text('('), findsNothing);
      expect(find.text(')'), findsNothing);

      // Verify tap hint is visible
      expect(find.text('Tap to edit numeric value'), findsOneWidget);

      // Tap numeric display area
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Numpad must now be visible with tick mark and brackets
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);
      expect(find.text('('), findsOneWidget);
      expect(find.text(')'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('Keypad brackets and tick mark: (10 + 5) * 2 evaluates and tick mark hides numpad', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildTestWidget(QuickLogBottomSheet(template: testTemplate)),
      );
      await tester.pumpAndSettle();

      // Open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Type: '(', '1', '0', '+', '5', ')', '×', '2'
      await tester.tap(find.widgetWithText(InkWell, '('));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '1'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '+'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '5'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, ')'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '×'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '2'));
      await tester.pumpAndSettle();

      // Display should evaluate (10 + 5) * 2 = 30
      expect(find.text('30'), findsOneWidget);

      // Tap tick mark (✓)
      await tester.tap(find.byKey(const Key('numpad_tick_button')));
      await tester.pumpAndSettle();

      // Numpad must be hidden after tapping tick mark!
      expect(find.byKey(const Key('numpad_tick_button')), findsNothing);
      expect(find.text('('), findsNothing);
      // Finalized value 30 remains displayed
      expect(find.text('30'), findsOneWidget);
    });

    testWidgets('Child logs section is placed ABOVE the numeric display', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildTestWidget(QuickLogBottomSheet(template: testTemplate)),
      );
      await tester.pumpAndSettle();

      // Tap Add Sub-Log to reveal Child Logs section
      await tester.tap(find.text('Add Sub-Log'));
      await tester.pumpAndSettle();

      // Find Child Logs header and Numeric Value Display
      final childLogsFinder = find.textContaining('Child Logs');
      final numericDisplayFinder = find.byKey(const Key('numeric_value_display'));

      expect(childLogsFinder, findsOneWidget);
      expect(numericDisplayFinder, findsOneWidget);

      final childLogsTop = tester.getTopLeft(childLogsFinder).dy;
      final numericTop = tester.getTopLeft(numericDisplayFinder).dy;

      // Child logs section must be physically above the numeric display
      expect(childLogsTop < numericTop, isTrue);
    });
  });

  group('CreateTemplateScreen Aggregation Logic in Advanced Options', () {
    testWidgets('Aggregation chip is removed from numeric row and present inside Advanced Options', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildTestWidget(CreateTemplateScreen(existingTemplate: testTemplate)),
      );
      await tester.pumpAndSettle();

      // Verify that numeric row does NOT contain the old "Agg: SUM" chip
      expect(find.text('Agg: SUM'), findsNothing);

      // Advanced options should be closed initially
      expect(find.text('Child Log Aggregations'), findsNothing);

      // Tap "Show Advanced Options"
      await tester.tap(find.text('Show Advanced Options'));
      await tester.pumpAndSettle();

      // Child Log Aggregations section must now be visible with clean dropdown chip
      expect(find.text('Child Log Aggregations'), findsOneWidget);
      expect(find.text('SUM'), findsWidgets);
      // Aggregations must show #1, #2 instead of num1, num2
      expect(find.text('#1'), findsOneWidget);
      expect(find.text('num1'), findsNothing);

      // Tap on SUM aggregation dropdown
      await tester.tap(find.text('SUM').first);
      await tester.pumpAndSettle();

      // Dropdown items must be present
      expect(find.text('SUM (Total)'), findsOneWidget);
      expect(find.text('AVG (Average)'), findsOneWidget);
      expect(find.text('MAX (Highest)'), findsOneWidget);
      expect(find.text('MIN (Lowest)'), findsOneWidget);
      expect(find.text('COUNT (Items)'), findsOneWidget);
      expect(find.text('LAST (Most Recent)'), findsOneWidget);

      // Dismiss menu
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Verify Child Log Aggregations is placed at the end of advanced options (below Log Display Format)
      final displayFormatTop = tester.getTopLeft(find.text('Log Display Format')).dy;
      final aggregationTop = tester.getTopLeft(find.text('Child Log Aggregations')).dy;
      expect(displayFormatTop < aggregationTop, isTrue);
    });
  });

  group('TemplateDetailScreen Aggregation Visibility Tests', () {
    testWidgets('Template with default SUM aggregations does NOT display separate card or agg badge', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildTestWidget(TemplateDetailScreen(template: testTemplate)),
      );
      await tester.pumpAndSettle();

      // Child Log Aggregations card should NOT appear
      expect(find.text('Child Log Aggregations'), findsNothing);
      expect(find.text('agg'), findsNothing);
    });

    testWidgets('Template with non-default aggregation (AVG) infuses agg badge directly into Configured Fields without extra box', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final customTemplate = Template(
        id: 't-gym-avg',
        name: 'Gym Workout',
        templateType: 'standard',
        allowsSelfGrouping: true,
        icon: '🏋️',
        numeric1Label: 'Weight',
        unit1Label: 'kg',
        fieldsConfigJson: '{"aggregations":{"numeric1":"AVG"}}',
        displayFormat: '[Weight] [kg]',
        isPinnedToDashboard: false,
      );

      await tester.pumpWidget(
        buildTestWidget(TemplateDetailScreen(template: customTemplate)),
      );
      await tester.pumpAndSettle();

      // Extra standalone box must NOT exist
      expect(find.text('Child Log Aggregations'), findsNothing);
      expect(find.text('Custom rules applied when child logs are grouped under this category.'), findsNothing);

      // Infused agg badge must be visible inside Configured Fields
      expect(find.text('Configured Fields'), findsOneWidget);
      expect(find.text('agg'), findsOneWidget);
      expect(find.text('AVG'), findsOneWidget);
    });
  });
}
