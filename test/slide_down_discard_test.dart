import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  FakeTemplatesBloc({this.state = const TemplatesState()});
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;
  FakeLogsBloc({this.state = const LogsState()});
  @override
  Stream<LogsState> get stream => const Stream.empty();
}

class FakeTagsBloc extends Fake implements TagsBloc {
  @override
  final TagsState state;
  FakeTagsBloc({this.state = const TagsState()});
  @override
  Stream<TagsState> get stream => const Stream.empty();
}

class FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  @override
  final RepetitiveLogsState state;
  FakeRepetitiveLogsBloc({this.state = const RepetitiveLogsState()});
  @override
  Stream<RepetitiveLogsState> get stream => const Stream.empty();
}

void main() {
  testWidgets('Pulling down quick log bottom sheet does not discard or dismiss', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Test',
      icon: '📝',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    final templatesBloc = FakeTemplatesBloc();
    final logsBloc = FakeLogsBloc();
    final tagsBloc = FakeTagsBloc();
    final repBloc = FakeRepetitiveLogsBloc();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          BlocProvider<LogsBloc>.value(value: logsBloc),
          BlocProvider<TagsBloc>.value(value: tagsBloc),
          BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  QuickLogBottomSheet.show(ctx, template: template);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(QuickLogBottomSheet), findsOneWidget);

    // Enter some input
    final nameField = find.widgetWithText(TextField, 'Log Name (e.g. Dining, Lunch)');
    await tester.enterText(nameField, 'My modified text');
    await tester.pumpAndSettle();

    // Pull down on the bottom sheet
    await tester.drag(find.text('Test'), const Offset(0, 400));
    await tester.pumpAndSettle();

    // Pull down must NOT trigger discard dialog, sheet remains open
    expect(find.text('Discard log?'), findsNothing);
    expect(find.byType(QuickLogBottomSheet), findsOneWidget);

    // Tapping the close button still prompts for discard when modified
    await tester.tap(find.byKey(const Key('close_sheet_button')));
    await tester.pumpAndSettle();
    expect(find.text('Discard log?'), findsOneWidget);
  });

  testWidgets('Pulling down quick log bottom sheet without input does not dismiss', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Test',
      icon: '📝',
      templateType: 'standard',
      allowsSelfGrouping: false,
      isPinnedToDashboard: false,
    );

    final templatesBloc = FakeTemplatesBloc();
    final logsBloc = FakeLogsBloc();
    final tagsBloc = FakeTagsBloc();
    final repBloc = FakeRepetitiveLogsBloc();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>.value(value: templatesBloc),
          BlocProvider<LogsBloc>.value(value: logsBloc),
          BlocProvider<TagsBloc>.value(value: tagsBloc),
          BlocProvider<RepetitiveLogsBloc>.value(value: repBloc),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  QuickLogBottomSheet.show(ctx, template: template);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(QuickLogBottomSheet), findsOneWidget);

    // Drag down on the bottom sheet without modifying input
    await tester.drag(find.text('Test'), const Offset(0, 400));
    await tester.pumpAndSettle();

    // Sheet remains open
    expect(find.text('Discard log?'), findsNothing);
    expect(find.byType(QuickLogBottomSheet), findsOneWidget);
  });
}
