import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/screens/templates/import_logs_modal.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  TemplatesEvent? lastAddedEvent;
  @override
  final TemplatesState state;
  FakeTemplatesBloc({this.state = const TemplatesState()});

  @override
  Stream<TemplatesState> get stream => const Stream.empty();

  @override
  void add(TemplatesEvent event) {
    lastAddedEvent = event;
  }

  @override
  Future<void> close() async {}
}

class FakeLogsBloc extends Fake implements LogsBloc {
  LogsEvent? lastAddedEvent;
  @override
  final LogsState state;
  FakeLogsBloc({this.state = const LogsState()});

  @override
  Stream<LogsState> get stream => const Stream.empty();

  @override
  void add(LogsEvent event) {
    lastAddedEvent = event;
  }

  @override
  Future<void> close() async {}
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state;
  FakeTagsBloc({this.state = const TagsState()});

  @override
  Stream<TagsState> get stream => const Stream.empty();

  @override
  void add(dynamic event) {}

  @override
  Future<void> close() async {}
}

void main() {
  final sampleTemplate = Template(
    id: 't-test',
    name: 'Testing',
    icon: '🧪',
    colorSeed: 0xFF9C27B0,
    numeric1Label: 'Count',
    unit1Label: 'pts',
    templateType: 'standard',
    allowsSelfGrouping: false,
    isPinnedToDashboard: false,
  );

  group('Modern Confirmation Popups Tests', () {
    test('AppTheme darkTheme configures floating rounded snackBarTheme and dialogTheme', () {
      final theme = AppTheme.darkTheme;
      expect(theme.snackBarTheme.behavior, equals(SnackBarBehavior.floating));
      expect(theme.snackBarTheme.shape, isA<RoundedRectangleBorder>());
      expect(theme.dialogTheme.shape, isA<RoundedRectangleBorder>());
    });

    testWidgets('Creating a category displays modern floating confirmation toast', (tester) async {
      tester.view.physicalSize = const Size(800, 2500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final templatesBloc = FakeTemplatesBloc();
      final tagsBloc = FakeTagsBloc();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<TemplatesBloc>.value(value: templatesBloc),
            BlocProvider<TagsBloc>.value(value: tagsBloc),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute(
                      builder: (_) => MultiBlocProvider(
                        providers: [
                          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
                          BlocProvider<TagsBloc>.value(value: tagsBloc),
                        ],
                        child: const CreateTemplateScreen(),
                      ),
                    ),
                  ),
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

      final nameField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'Category Name (e.g. Weight)',
      );
      await tester.enterText(nameField, 'New Gym');
      await tester.pumpAndSettle();

      final saveBtn = find.widgetWithText(ElevatedButton, 'Save Category');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Category "New Gym" created'), findsOneWidget);
    });

    testWidgets('Adding a new log displays modern floating confirmation toast with value and category', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final logsBloc = FakeLogsBloc();
      final tagsBloc = FakeTagsBloc();
      final templatesBloc = FakeTemplatesBloc(
        state: TemplatesState(templates: [sampleTemplate]),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LogsBloc>.value(value: logsBloc),
              BlocProvider<TagsBloc>.value(value: tagsBloc),
              BlocProvider<TemplatesBloc>.value(value: templatesBloc),
            ],
            child: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => QuickLogBottomSheet.show(ctx, template: sampleTemplate),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Tap numeric display to open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Tap numeric 5
      await tester.tap(find.widgetWithText(InkWell, '5').first);
      await tester.pumpAndSettle();

      // Tap Confirm
      final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Logged 5 pts for Testing'), findsOneWidget);
    });
  });

  group('Import Validation Failures Upfront Display Tests', () {
    testWidgets('Validation errors appear upfront at the top in ImportLogsModal and can be dismissed', (tester) async {
      final tagsBloc = FakeTagsBloc();
      final logsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TagsBloc>.value(value: tagsBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
            ],
            child: ImportLogsModal(template: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Paste Data tab
      await tester.tap(find.widgetWithText(Tab, 'Paste Data'), warnIfMissed: false);
      await tester.pumpAndSettle();

      // Before validation, error card is not shown
      expect(find.byKey(const Key('validation_errors_card')), findsNothing);

      // Tap Validate & Preview without entering text
      await tester.tap(find.text('Validate & Preview'));
      await tester.pumpAndSettle();

      // Error card is immediately shown upfront
      expect(find.byKey(const Key('validation_errors_card')), findsOneWidget);
      expect(find.text('Validation Errors'), findsOneWidget);
      expect(find.text('• Please paste your logs data first.'), findsOneWidget);

      // Verify upfront position: validation_errors_card is above Prompt Box
      final errorTop = tester.getTopLeft(find.byKey(const Key('validation_errors_card'))).dy;
      final promptTop = tester.getTopLeft(find.text('Prompt Box')).dy;
      expect(errorTop, lessThan(promptTop));

      // Dismiss button closes the error card
      await tester.tap(find.byTooltip('Dismiss errors'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('validation_errors_card')), findsNothing);
    });

    testWidgets('Validation errors with invalid data show issue count and details upfront', (tester) async {
      final tagsBloc = FakeTagsBloc();
      final logsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TagsBloc>.value(value: tagsBloc),
              BlocProvider<LogsBloc>.value(value: logsBloc),
            ],
            child: ImportLogsModal(template: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter invalid data
      await tester.enterText(find.byType(TextField), 'Not a valid json or compressed format');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Validate & Preview'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('validation_errors_card')), findsOneWidget);
      expect(find.text('Validation Errors'), findsOneWidget);
      expect(find.textContaining('issue needs attention'), findsOneWidget);
    });
  });
}
