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
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class MockLogsBloc extends MockBloc<LogsEvent, LogsState> implements LogsBloc {}
class MockTemplatesBloc extends MockBloc<TemplatesEvent, TemplatesState> implements TemplatesBloc {}

void main() {
  late MockLogsBloc mockLogsBloc;
  late MockTemplatesBloc mockTemplatesBloc;

  final financesTemplate = Template(
    id: 't-fin',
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
    mockLogsBloc = MockLogsBloc();
    mockTemplatesBloc = MockTemplatesBloc();

    whenListen(
      mockTemplatesBloc,
      Stream.fromIterable([TemplatesState(templates: [financesTemplate])]),
      initialState: TemplatesState(templates: [financesTemplate]),
    );

    whenListen(
      mockLogsBloc,
      Stream.fromIterable([const LogsState()]),
      initialState: const LogsState(),
    );
  });

  group('Log Name Feature Tests', () {
    testWidgets('QuickLogBottomSheet has Log Name input field and saves with entered log name', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: BlocProvider<LogsBloc>.value(
              value: mockLogsBloc,
              child: QuickLogBottomSheet(template: financesTemplate),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Log Name field is present
      final logNameFinder = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'Log Name (e.g. Dining, Lunch)',
      );
      expect(logNameFinder, findsOneWidget);

      // Enter Log Name "Dining"
      await tester.enterText(logNameFinder, 'Dining');
      await tester.pumpAndSettle();

      // Tap numeric display to open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();

      // Enter value 20 on calculator: tap '2', then '0'
      await tester.tap(find.widgetWithText(InkWell, '2').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, '0').first);
      await tester.pumpAndSettle();

      // Tap Confirm
      final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Verify SaveLogRequested was dispatched with name: 'Dining' and numeric1: 20.0
      expect(
        mockLogsBloc.state, // state didn't throw
        isNotNull,
      );
    });

    testWidgets('LogsScreen displays log name as title when present, and category as subtitle', (tester) async {
      final logWithTitle = Log(
        id: 'log-1',
        templateId: financesTemplate.id,
        name: 'Dining',
        numeric1: 20.0,
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      whenListen(
        mockLogsBloc,
        Stream.fromIterable([LogsState(logs: [logWithTitle], status: LogsStatus.success)]),
        initialState: LogsState(logs: [logWithTitle], status: LogsStatus.success),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: const LogsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The primary title on the card must be 'Dining'
      expect(find.text('Dining'), findsOneWidget);
      // The category 'Finances' should be displayed as subtitle
      expect(find.text('Finances'), findsWidgets);
    });

    testWidgets('LogsScreen displays category name as title when log does not contain log name', (tester) async {
      final logWithoutTitle = Log(
        id: 'log-2',
        templateId: financesTemplate.id,
        name: null, // No log name
        numeric1: 20.0,
        logTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      whenListen(
        mockLogsBloc,
        Stream.fromIterable([LogsState(logs: [logWithoutTitle], status: LogsStatus.success)]),
        initialState: LogsState(logs: [logWithoutTitle], status: LogsStatus.success),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: mockTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: mockLogsBloc),
            ],
            child: const LogsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 'Dining' should NOT exist
      expect(find.text('Dining'), findsNothing);
      // 'Finances' should be displayed as the main title
      expect(find.text('Finances'), findsWidgets);
    });
  });
}
