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
import 'package:universal_ledger/screens/main_navigation_screen.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/screens/templates/templates_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState>
    implements TemplatesBloc {}

class MockLogsBloc extends MockBloc<LogsEvent, LogsState>
    implements LogsBloc {}

void main() {
  late MockTemplatesBloc mockTemplatesBloc;
  late MockLogsBloc mockLogsBloc;

  final sampleTemplate = Template(
    id: 'tpl-1',
    name: 'Weight',
    description: 'Track body weight',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '⚖️',
    colorSeed: 0xFF4CAF50,
    isPinnedToDashboard: false,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
    numeric2Label: null,
    unit2Label: null,
    numeric3Label: null,
    unit3Label: null,
    numeric4Label: null,
    unit4Label: null,
    string1Label: null,
    string2Label: null,
    fieldsConfigJson: null,
    displayFormat: '[Weight][kg]',
  );

  setUp(() {
    mockTemplatesBloc = MockTemplatesBloc();
    mockLogsBloc = MockLogsBloc();

    whenListen(
      mockTemplatesBloc,
      Stream.fromIterable([
        TemplatesState(templates: [sampleTemplate]),
      ]),
      initialState: TemplatesState(templates: [sampleTemplate]),
    );

    whenListen(
      mockLogsBloc,
      Stream.fromIterable([const LogsState()]),
      initialState: const LogsState(),
    );
  });

  group('UX and Architecture Tests', () {
    testWidgets('1. Category Name TextField has autofocus true when creating new template', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: const CreateTemplateScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final categoryNameField = tester.widget<TextField>(
        find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == 'Category Name (e.g. Weight)'),
      );
      expect(categoryNameField.autofocus, isTrue);
    });

    testWidgets('Category Name TextField has autofocus false when editing existing template', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: CreateTemplateScreen(existingTemplate: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final categoryNameField = tester.widget<TextField>(
        find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == 'Category Name (e.g. Weight)'),
      );
      expect(categoryNameField.autofocus, isFalse);
    });

    testWidgets('2. Bottom Navigation Bar in MainNavigationScreen is icon-only', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: const MainNavigationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.labelBehavior, NavigationDestinationLabelBehavior.alwaysHide);
      expect(find.text('Home'), findsNothing);
      expect(find.text('Templates'), findsNothing);
      expect(find.text('Logs'), findsNothing);
      expect(find.text('Settings'), findsNothing);
    });

    testWidgets('3. TemplatesScreen header has Categories title, rearrange button, + button in title row, and no FAB', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: const TemplatesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check title header row
      expect(find.text('Categories'), findsOneWidget);
      expect(find.byKey(const Key('add_category_button')), findsOneWidget);
      expect(find.byKey(const Key('reorder_categories_button')), findsOneWidget);

      // Verify FAB is removed
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('4. Edit Template top right shows 3-dot overflow menu with Logs, Clone, Delete', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: CreateTemplateScreen(existingTemplate: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Standalone delete button should NOT be in the app bar
      expect(find.byIcon(Icons.more_vert), findsOneWidget);

      // Tap 3-dot overflow menu
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      // Verify the 3 menu options
      expect(find.text('Logs'), findsOneWidget);
      expect(find.text('Clone'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('5. Category Name uniqueness validation prevents duplicate category creation', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: const CreateTemplateScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter an already existing template name (case-insensitive "weight")
      final nameFinder = find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == 'Category Name (e.g. Weight)');
      await tester.enterText(nameFinder, 'weight');
      await tester.pumpAndSettle();

      // Tap Save Category
      final saveBtn = find.widgetWithText(ElevatedButton, 'Save Category');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Uniqueness error should be shown in SnackBar
      expect(find.text('A category named "weight" already exists.'), findsOneWidget);
    });

    testWidgets('Category Name uniqueness validation allows editing the same template without error', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: CreateTemplateScreen(existingTemplate: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Save Changes with same name 'Weight'
      final saveBtn = find.widgetWithText(ElevatedButton, 'Save Changes');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pump();

      // Should NOT show duplicate error
      expect(find.text('A category named "Weight" already exists.'), findsNothing);
    });

    testWidgets('Save button docks at bottom when keyboard is closed and hides when keyboard is open', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: CreateTemplateScreen(existingTemplate: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Keyboard is closed (viewInsets.bottom == 0): Save Changes button is visible
      expect(find.widgetWithText(ElevatedButton, 'Save Changes'), findsOneWidget);

      // Simulate soft keyboard opening with 300px height
      tester.view.viewInsets = const FakeViewPadding(bottom: 300.0);
      await tester.pumpAndSettle();

      // Save button should be hidden while typing/using keyboard so it does not block text inputs
      expect(find.widgetWithText(ElevatedButton, 'Save Changes'), findsNothing);

      // Simulate keyboard closing
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      // Save button reappears docked at bottom
      expect(find.widgetWithText(ElevatedButton, 'Save Changes'), findsOneWidget);
    });

    testWidgets('Icon picker custom emoji input does not overflow when keyboard is open', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: CreateTemplateScreen(existingTemplate: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Icon Picker modal bottom sheet by tapping icon button (shows sampleTemplate.icon '🏋️')
      final iconFinder = find.text(sampleTemplate.icon ?? '🏋️');
      expect(iconFinder, findsWidgets);
      await tester.tap(iconFinder.first);
      await tester.pumpAndSettle();

      // Verify modal is open with "Select Category Icon" title
      expect(find.text('Select Category Icon'), findsOneWidget);

      // Find the custom emoji text field
      final emojiInputFinder = find.widgetWithText(TextField, 'Type or paste a single emoji...');
      expect(emojiInputFinder, findsOneWidget);

      // Simulate keyboard opening (viewInsets.bottom = 300) and focus the emoji input
      tester.view.viewInsets = const FakeViewPadding(bottom: 300.0);
      await tester.tap(emojiInputFinder);
      await tester.pumpAndSettle();

      // There should be ZERO RenderFlex overflow error
      expect(tester.takeException(), isNull);

      // Save Icon button should be removed (saving is done via Save Category or instant selection)
      expect(find.widgetWithText(ElevatedButton, 'Save Icon'), findsNothing);

      // Enter a custom emoji and confirm via checkmark suffix icon
      await tester.enterText(emojiInputFinder, '🦄');
      await tester.pumpAndSettle();
      final confirmBtn = find.byIcon(Icons.check);
      expect(confirmBtn, findsOneWidget);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Modal is closed, and new icon '🦄' is now displayed on the screen
      expect(find.text('Select Category Icon'), findsNothing);
      expect(find.text('🦄'), findsWidgets);
    });

    testWidgets('Tapping preset emoji in icon picker immediately selects it and closes modal', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<TemplatesBloc>.value(
            value: mockTemplatesBloc,
            child: CreateTemplateScreen(existingTemplate: sampleTemplate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Icon Picker
      final iconFinder = find.text(sampleTemplate.icon ?? '🏋️');
      await tester.tap(iconFinder.first);
      await tester.pumpAndSettle();

      expect(find.text('Select Category Icon'), findsOneWidget);

      // Tap preset emoji '🥗'
      await tester.tap(find.text('🥗'));
      await tester.pumpAndSettle();

      // Modal is automatically closed and icon is updated to '🥗'
      expect(find.text('Select Category Icon'), findsNothing);
      expect(find.text('🥗'), findsWidgets);
    });
  });
}
