import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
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

void main() {
  late FakeLogsBloc fakeLogsBloc;

  final testTemplate = Template(
    id: 't-test',
    name: 'Finances',
    templateType: 'standard',
    allowsSelfGrouping: false,
    icon: '💰',
    colorSeed: 0xFF4CAF50,
    numeric1Label: 'Expense',
    unit1Label: 'rs',
    displayFormat: '[Expense] [rs]',
    isPinnedToDashboard: false,
  );

  setUp(() {
    fakeLogsBloc = FakeLogsBloc();
  });

  testWidgets('Typing decimal point shows "2." on display, and logs as whole number 2.0', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: BlocProvider<LogsBloc>.value(
            value: fakeLogsBloc,
            child: QuickLogBottomSheet(template: testTemplate),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap numeric display to open numpad
    await tester.tap(find.byKey(const Key('numeric_value_display')));
    await tester.pumpAndSettle();

    // Tap '2' on calculator
    await tester.tap(find.widgetWithText(InkWell, '2').first);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsWidgets);

    // Tap '.' on calculator
    await tester.tap(find.widgetWithText(InkWell, '.').first);
    await tester.pumpAndSettle();

    // Display must preserve and show "2."
    expect(find.text('2.'), findsOneWidget);

    // Tap Confirm
    final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm');
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    // Verify SaveLogRequested was added with numeric1 = 2.0
    expect(fakeLogsBloc.lastAddedEvent, isA<SaveLogRequested>());
    final event = fakeLogsBloc.lastAddedEvent as SaveLogRequested;
    expect(event.numeric1, 2.0);
  });

  testWidgets('Typing "2.5" shows "2.5" on display, and logs as 2.5', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: BlocProvider<LogsBloc>.value(
            value: fakeLogsBloc,
            child: QuickLogBottomSheet(template: testTemplate),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap numeric display to open numpad
    await tester.tap(find.byKey(const Key('numeric_value_display')));
    await tester.pumpAndSettle();

    // Tap '2', '.', '5'
    await tester.tap(find.widgetWithText(InkWell, '2').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, '.').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, '5').first);
    await tester.pumpAndSettle();

    // Display must show "2.5"
    expect(find.text('2.5'), findsOneWidget);

    // Tap Confirm
    final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm');
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    expect(fakeLogsBloc.lastAddedEvent, isA<SaveLogRequested>());
    final event = fakeLogsBloc.lastAddedEvent as SaveLogRequested;
    expect(event.numeric1, 2.5);
  });

  testWidgets('Tapping outside input field or on calculator key dismisses keyboard focus', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: BlocProvider<LogsBloc>.value(
            value: fakeLogsBloc,
            child: QuickLogBottomSheet(template: testTemplate),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final logNameFinder = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == 'Log Name (e.g. Dining, Lunch)',
    );

    // Focus log name field
    await tester.tap(logNameFinder);
    await tester.pumpAndSettle();

    expect(FocusScope.of(tester.element(logNameFinder)).hasFocus, isTrue);

    // Tap outside / on numeric display to open numpad
    await tester.tap(find.byKey(const Key('numeric_value_display')));
    await tester.pumpAndSettle();

    // Tap on keypad key '5'
    await tester.tap(find.widgetWithText(InkWell, '5').first);
    await tester.pumpAndSettle();

    // Focus on log name should be dismissed
    final primaryFocus = FocusManager.instance.primaryFocus;
    expect(primaryFocus?.context?.widget is! EditableText, isTrue);
  });
}

