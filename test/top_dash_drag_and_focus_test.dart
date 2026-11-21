import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_event.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_event.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/screens/tags/tag_manager_modal.dart';
import 'package:universal_ledger/screens/templates/create_template_screen.dart';
import 'package:universal_ledger/widgets/edit_tag_modal.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class _FakeTemplatesBloc extends Fake implements TemplatesBloc {
  final TemplatesState _state = const TemplatesState();
  @override
  TemplatesState get state => _state;
  @override
  Stream<TemplatesState> get stream => Stream.value(_state);
  @override
  void add(TemplatesEvent event) {}
}

class _FakeLogsBloc extends Fake implements LogsBloc {
  final LogsState _state = const LogsState();
  @override
  LogsState get state => _state;
  @override
  Stream<LogsState> get stream => Stream.value(_state);
}

class _FakeTagsBloc extends Fake implements TagsBloc {
  final TagsState _state = const TagsState();
  @override
  TagsState get state => _state;
  @override
  Stream<TagsState> get stream => Stream.value(_state);
  @override
  void add(TagsEvent event) {}
}

class _FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  final RepetitiveLogsState _state = const RepetitiveLogsState();
  @override
  RepetitiveLogsState get state => _state;
  @override
  Stream<RepetitiveLogsState> get stream => Stream.value(_state);
  @override
  void add(RepetitiveLogsEvent event) {}
}

void main() {
  late _FakeTemplatesBloc fakeTemplatesBloc;
  late _FakeLogsBloc fakeLogsBloc;
  late _FakeTagsBloc fakeTagsBloc;
  late _FakeRepetitiveLogsBloc fakeRepetitiveLogsBloc;

  setUp(() {
    fakeTemplatesBloc = _FakeTemplatesBloc();
    fakeLogsBloc = _FakeLogsBloc();
    fakeTagsBloc = _FakeTagsBloc();
    fakeRepetitiveLogsBloc = _FakeRepetitiveLogsBloc();
  });

  Widget buildApp(Widget child) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
        BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
        BlocProvider<TagsBloc>.value(value: fakeTagsBloc),
        BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepetitiveLogsBloc),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: child),
      ),
    );
  }

  final testTemplate = Template(
    id: 'tpl-multi',
    name: 'Multi Field Test',
    templateType: 'custom',
    allowsSelfGrouping: true,
    isPinnedToDashboard: false,
    icon: '📊',
    colorSeed: 0xFF2196F3,
    numeric1Label: 'Field 1',
    unit1Label: 'u1',
    numeric2Label: 'Field 2',
    unit2Label: 'u2',
    numeric3Label: 'Field 3',
    unit3Label: 'u3',
    numeric4Label: 'Field 4',
    unit4Label: 'u4',
    numeric5Label: 'Field 5',
    unit5Label: 'u5',
    numeric6Label: 'Field 6',
    unit6Label: 'u6',
    numeric7Label: 'Field 7',
    unit7Label: 'u7',
    numeric8Label: 'Field 8',
    unit8Label: 'u8',
  );

  group('Bottom Sheet Discard & Pop Guard Behavior', () {
    testWidgets('QuickLogBottomSheet: dedicated drag handle is removed and close button when clean dismisses sheet directly', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => QuickLogBottomSheet.show(ctx, template: testTemplate),
              child: const Text('Open Sheet'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Dedicated drag handle is removed
      expect(find.byKey(const Key('quick_log_top_drag_handle')), findsNothing);

      // Tap close button on clean sheet -> dismisses without confirmation
      await tester.tap(find.byKey(const Key('close_sheet_button')));
      await tester.pumpAndSettle();

      expect(find.byType(QuickLogBottomSheet), findsNothing);
      expect(find.text('Discard log?'), findsNothing);
    });

    testWidgets('QuickLogBottomSheet: close button when dirty prompts discard confirmation', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => QuickLogBottomSheet.show(ctx, template: testTemplate),
              child: const Text('Open Sheet'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Make dirty by typing in log name
      await tester.enterText(find.byType(TextField).first, 'My New Log');
      await tester.pumpAndSettle();

      // Tap close button
      await tester.tap(find.byKey(const Key('close_sheet_button')));
      await tester.pumpAndSettle();

      // Discard confirmation dialog shown
      expect(find.text('Discard log?'), findsOneWidget);

      // Tap Discard
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      // Sheet dismissed
      expect(find.byType(QuickLogBottomSheet), findsNothing);
    });

    testWidgets('TagManagerModal: drag handle removed; close button when clean dismisses immediately', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => TagManagerModal.show(ctx, templateId: 'tpl-1', templateName: 'Test'),
              child: const Text('Open Tags'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Tags'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tag_manager_top_drag_handle')), findsNothing);

      // Tap close icon button
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.byType(TagManagerModal), findsNothing);
      expect(find.text('Discard input?'), findsNothing);
    });

    testWidgets('TagManagerModal: close button when dirty prompts discard confirmation', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => TagManagerModal.show(ctx, templateId: 'tpl-1', templateName: 'Test'),
              child: const Text('Open Tags'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Tags'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add New Tag'));
      await tester.pumpAndSettle();

      // Type un-added tag text
      await tester.enterText(find.byType(TextField).last, 'Work');
      await tester.pumpAndSettle();

      // Tap close icon button
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();

      expect(find.text('Discard input?'), findsOneWidget);

      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      // Now close TagManagerModal
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.byType(TagManagerModal), findsNothing);
    });

    testWidgets('EditTagModal: drag handle removed; cancel button when dirty prompts discard confirmation', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const tag = Tag(id: 'tag-1', templateId: 'tpl-1', name: 'Original', icon: '🏷️');

      await tester.pumpWidget(
        buildApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => EditTagModal.show(ctx, templateId: 'tpl-1', tag: tag),
              child: const Text('Edit Tag'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Edit Tag'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('edit_tag_top_drag_handle')), findsNothing);

      // Modify tag name
      await tester.enterText(find.byType(TextField).first, 'Modified');
      await tester.pumpAndSettle();

      // Tap Cancel button
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Discard changes?'), findsOneWidget);

      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(find.byType(EditTagModal), findsNothing);
    });
  });

  group('Log Flow Numeric Tab Focus and Navigation', () {
    testWidgets('Clicking tick on numpad transitions to next editable numeric with numpad open', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => QuickLogBottomSheet.show(ctx, template: testTemplate),
              child: const Text('Open Sheet'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Field 1 is initially selected
      expect(find.text('Field 1'), findsOneWidget);

      // Open numpad
      await tester.tap(find.byKey(const Key('numeric_value_display')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);

      // Tap tick button
      await tester.tap(find.byKey(const Key('numpad_tick_button')));
      await tester.pumpAndSettle();

      // Transitions to Field 2 with numpad still open
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);

      // Tap tick button again
      await tester.tap(find.byKey(const Key('numpad_tick_button')));
      await tester.pumpAndSettle();

      // Transitions to Field 3 with numpad still open
      expect(find.byKey(const Key('numpad_tick_button')), findsOneWidget);
    });
  });

  group('Category Create/Edit UI & Schema', () {
    testWidgets('CreateTemplateScreen hero card has clean padding and no category tags section', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp(const CreateTemplateScreen()));
      await tester.pumpAndSettle();

      // Category Name and description are present
      expect(find.text('Category Name (e.g. Weight)'), findsOneWidget);
      expect(find.text('+ Add description'), findsOneWidget);

      // Category Tags section is NOT present
      expect(find.text('Category Tags'), findsNothing);
      expect(find.byKey(const Key('add_tags_button')), findsNothing);

      // Configured Fields section is present
      expect(find.text('Configured Fields'), findsOneWidget);
    });
  });
}
