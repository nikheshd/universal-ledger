import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState>
    implements TemplatesBloc {}

void main() {
  late MockTemplatesBloc mockTemplatesBloc;

  setUp(() {
    mockTemplatesBloc = MockTemplatesBloc();
    whenListen(
      mockTemplatesBloc,
      Stream.fromIterable([const TemplatesState()]),
      initialState: const TemplatesState(),
    );
  });

  Widget buildTestWidget({Template? existingTemplate}) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: BlocProvider<TemplatesBloc>.value(
        value: mockTemplatesBloc,
        child: CreateTemplateScreen(existingTemplate: existingTemplate),
      ),
    );
  }

  Future<void> openAdvancedOptions(WidgetTester tester) async {
    final showAdvancedFinder = find.text('Show Advanced Options');
    if (showAdvancedFinder.evaluate().isNotEmpty) {
      await tester.ensureVisible(showAdvancedFinder);
      await tester.tap(showAdvancedFinder);
      await tester.pumpAndSettle();
    }
  }

  group('CreateTemplateScreen Display Format Chips Redesign Tests', () {
    testWidgets('Quick separators row and subtitle description are removed',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // Ensure subtitle description is removed
      expect(
        find.text(
            'Drag or tap chips below to construct how logs appear in your ledger timeline.'),
        findsNothing,
      );

      // Ensure quick separator labels are removed
      expect(find.text('Quick Separators:'), findsNothing);
      expect(find.text('×  (multiply)'), findsNothing);
      expect(find.text('•  (bullet)'), findsNothing);
      expect(find.text('@  (at)'), findsNothing);
      expect(find.text('␣  space'), findsNothing);
    });

    testWidgets('Auto chip has no AI icon and is selected by default',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // Find Auto chip
      final autoChipFinder = find.widgetWithText(ChoiceChip, 'Auto');
      expect(autoChipFinder, findsOneWidget);

      final choiceChip = tester.widget<ChoiceChip>(autoChipFinder);
      expect(choiceChip.selected, isTrue);

      // Verify no AI icon (Icons.auto_awesome) is present
      expect(find.byIcon(Icons.auto_awesome), findsNothing);
    });

    testWidgets(
        'Displays real chips in pattern area when fields are added in Auto mode',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Add two numeric fields
      final addFieldFinder = find.text('Add Numeric Field');
      await tester.tap(addFieldFinder);
      await tester.pumpAndSettle();
      await tester.tap(addFieldFinder);
      await tester.pumpAndSettle();

      // Enter field 1: Weight kg
      final num1Input = find.widgetWithText(TextField, 'Numeric 1 Label');
      await tester.enterText(num1Input, 'Weight');
      await tester.pumpAndSettle();

      final unit1Input = find.widgetWithText(TextField, 'Unit').first;
      await tester.enterText(unit1Input, 'kg');
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // In the pattern area, chips should appear as '# Weight' and '⚖ kg' and editable text ' • '
      expect(find.text('Weight'), findsWidgets);
      expect(find.text('kg'), findsWidgets);
      expect(find.widgetWithText(TextField, ' • '), findsOneWidget);

      // Verify live preview card shows formatted preview
      expect(find.text('80kg • 12'), findsOneWidget);
    });

    testWidgets('Able to add text at the beginning of the format pattern',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Add 1 numeric field: Weight kg
      await tester.tap(find.text('Add Numeric Field'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Numeric 1 Label'), 'Weight');
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Unit').first, 'kg');
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // Find the "+ text" button at the beginning
      final addTextAtBeginning = find.byTooltip('Add text at beginning');
      expect(addTextAtBeginning, findsOneWidget);
      await tester.tap(addTextAtBeginning);
      await tester.pumpAndSettle();

      // Enter text at the beginning (e.g. 'Max: ')
      final textFields = find.byType(TextField);
      // The newly focused text field in the pattern area
      final newTextInput = textFields.at(textFields.evaluate().length - 1);
      await tester.enterText(newTextInput, 'Max: ');
      await tester.pumpAndSettle();

      // Verify live preview card reflects text at the beginning
      expect(find.text('Max: 80kg'), findsOneWidget);
    });

    testWidgets('Able to add text in-between chips and edit existing separator',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Add 2 numeric fields
      await tester.tap(find.text('Add Numeric Field'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Numeric Field'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'Numeric 1 Label'), 'Weight');
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Unit').first, 'kg');
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // The existing separator is ' • '. Edit it directly to ' for '
      final sepInput = find.widgetWithText(TextField, ' • ');
      expect(sepInput, findsOneWidget);

      await tester.enterText(sepInput, ' for ');
      await tester.pumpAndSettle();

      // Preview should now show '80kg for 12'
      expect(find.text('80kg for 12'), findsOneWidget);

      // Now tap the compact in-between '+' button between Weight and kg
      final compactAddButtons = find.byTooltip('Insert text or drop chip here');
      expect(compactAddButtons, findsWidgets);

      await tester.tap(compactAddButtons.first);
      await tester.pumpAndSettle();

      // An empty text field appears between Weight and kg. Type ' in '
      final emptyTextInputs = find.widgetWithText(TextField, '');
      await tester.enterText(emptyTextInputs.last, ' in ');
      await tester.pumpAndSettle();

      // Preview now reflects the in-between text
      expect(find.text('80 in kg for 12'), findsOneWidget);
    });

    testWidgets('Tapping delete on a chip removes the whole chip and deselects Auto',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Add 1 numeric field
      await tester.tap(find.text('Add Numeric Field'));
      await tester.pumpAndSettle();

      final num1Input = find.widgetWithText(TextField, 'Numeric 1 Label');
      await tester.enterText(num1Input, 'Weight');
      await tester.pumpAndSettle();

      final unit1Input = find.widgetWithText(TextField, 'Unit').first;
      await tester.enterText(unit1Input, 'kg');
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // Verify Auto is initially selected
      ChoiceChip autoChip =
          tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Auto'));
      expect(autoChip.selected, isTrue);

      // In the pattern container, the unit chip has a close icon
      final closeIcons = find.byIcon(Icons.close);
      // The last close icon is inside the pattern container chips
      await tester.ensureVisible(closeIcons.last);
      await tester.tap(closeIcons.last);
      await tester.pumpAndSettle();

      // Auto should now be unselected
      autoChip =
          tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Auto'));
      expect(autoChip.selected, isFalse);

      // Preview should now reflect that kg was removed (shows 80)
      expect(find.text('80'), findsOneWidget);
    });

    testWidgets('Backspace button removes the last chip from the pattern',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Add 2 numeric fields
      await tester.tap(find.text('Add Numeric Field'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Numeric Field'));
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // Find Backspace button in header
      final backspaceButton = find.byIcon(Icons.backspace_outlined);
      expect(backspaceButton, findsOneWidget);

      // Tap backspace
      await tester.tap(backspaceButton);
      await tester.pumpAndSettle();

      // Auto should now be deselected
      final autoChip =
          tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Auto'));
      expect(autoChip.selected, isFalse);
    });

    testWidgets('Tapping Auto resets the pattern to the auto default layout',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Add 1 field
      await tester.tap(find.text('Add Numeric Field'));
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // Clear pattern
      final clearButton = find.byIcon(Icons.clear);
      expect(clearButton, findsOneWidget);
      await tester.tap(clearButton);
      await tester.pumpAndSettle();

      ChoiceChip autoChip =
          tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Auto'));
      expect(autoChip.selected, isFalse);

      // Tap Auto chip
      await tester.tap(find.widgetWithText(ChoiceChip, 'Auto'));
      await tester.pumpAndSettle();

      autoChip =
          tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Auto'));
      expect(autoChip.selected, isTrue);
    });

    testWidgets('Format Pattern start and end insert buttons are icon-only (+) without "+ text" label',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Add 1 numeric field: Weight kg
      await tester.tap(find.text('Add Numeric Field'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Numeric 1 Label'), 'Weight');
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Unit').first, 'kg');
      await tester.pumpAndSettle();

      await openAdvancedOptions(tester);

      // Verify that no "+ text" label appears in Format Pattern
      expect(find.text('+ text'), findsNothing);
      expect(find.text('+ add text'), findsNothing);

      // Verify that start and end buttons are present as tooltip "+" buttons
      expect(find.byTooltip('Add text at beginning'), findsOneWidget);
      expect(find.byTooltip('Add text at end'), findsOneWidget);
    });
  });
}
