import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/tags/tags_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/logs/log_filter_bottom_sheet.dart';
import 'package:universal_ledger/screens/templates/import_logs_modal.dart';
import 'package:universal_ledger/services/category_order_service.dart';
import 'package:universal_ledger/services/import/category_import_prompt_helper.dart';
import 'package:universal_ledger/theme/app_theme.dart';

class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state;
  FakeTemplatesBloc({this.state = const TemplatesState()});
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
  @override
  Future<void> close() async {}
}

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state;
  FakeLogsBloc({this.state = const LogsState()});
  @override
  Stream<LogsState> get stream => const Stream.empty();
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
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const catA = Template(
    id: 'cat-a',
    name: 'Food & Dining',
    icon: '🍔',
    templateType: 'standard',
    allowsSelfGrouping: false,
    isPinnedToDashboard: false,
    numeric1Label: 'Cost',
    unit1Label: '₹',
  );

  const catB = Template(
    id: 'cat-b',
    name: 'Fitness & Gym',
    icon: '💪',
    templateType: 'standard',
    allowsSelfGrouping: false,
    isPinnedToDashboard: false,
    numeric1Label: 'Weight',
    unit1Label: 'kg',
  );

  const catC = Template(
    id: 'cat-c',
    name: 'Books & Reading',
    icon: '📚',
    templateType: 'standard',
    allowsSelfGrouping: false,
    isPinnedToDashboard: false,
    numeric1Label: 'Pages',
    unit1Label: 'pg',
  );

  const tag1 = Tag(
    id: 't1',
    name: 'Dinner',
    icon: '🍽️',
    templateId: 'cat-a',
  );

  const tag2 = Tag(
    id: 't2',
    name: 'Cardio',
    icon: '🏃',
    templateId: 'cat-b',
  );

  group('CategoryImportPromptHelper Multi-Category Prompt Tests', () {
    test('generateMultiCategoryPrompt contains details for all available categories and schema info', () {
      final prompt = CategoryImportPromptHelper.generateMultiCategoryPrompt(
        templates: [catA, catB, catC],
        allTags: [tag1, tag2],
      );

      // Verify header and multi-category role
      expect(prompt, contains('# AI Data Importer for Universal Ledger (All Categories)'));
      expect(prompt, contains('## Available Categories & Schemas'));

      // Category A
      expect(prompt, contains('### Category: 🍔 Food & Dining (#id:cat-a)'));
      expect(prompt, contains('`numeric1`: "Cost" (Unit: ₹)'));
      expect(prompt, contains('- **Category Tags**: Dinner 🍽️'));

      // Category B
      expect(prompt, contains('### Category: 💪 Fitness & Gym (#id:cat-b)'));
      expect(prompt, contains('`numeric1`: "Weight" (Unit: kg)'));
      expect(prompt, contains('- **Category Tags**: Cardio 🏃'));

      // Category C
      expect(prompt, contains('### Category: 📚 Books & Reading (#id:cat-c)'));
      expect(prompt, contains('`numeric1`: "Pages" (Unit: pg)'));

      // Format specification & rules
      expect(prompt, contains('#category:CategoryName #catId:CategoryId'));
      expect(prompt, contains('Assign Category per Line'));
    });
  });

  group('Home Screen Import Buttons Tests', () {
    testWidgets('Overview card has Import button next to Quick Log and opens all-categories import modal', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeTemplates = FakeTemplatesBloc(
        state: const TemplatesState(templates: [catA, catB]),
      );
      final fakeLogs = FakeLogsBloc();
      final fakeTags = FakeTagsBloc(
        state: TagsState(tags: [tag1, tag2]),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplates),
              BlocProvider<LogsBloc>.value(value: fakeLogs),
              BlocProvider<TagsBloc>.value(value: fakeTags),
            ],
            child: const HomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Quick Log and Import buttons exist side-by-side in quick actions
      expect(find.byKey(const Key('home_quick_log_button')), findsOneWidget);
      expect(find.byKey(const Key('home_import_button')), findsOneWidget);

      // Tap Import button
      await tester.tap(find.byKey(const Key('home_import_button')));
      await tester.pumpAndSettle();

      // Should open ImportLogsModal with "All Categories"
      expect(find.byType(ImportLogsModal), findsOneWidget);
      expect(find.text('All Categories'), findsOneWidget);

      // Close import modal
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Select Category A chip
      await tester.tap(find.byKey(const Key('home_category_chip_cat-a')));
      await tester.pumpAndSettle();

      // Quick Log and Import buttons are present
      expect(find.byKey(const Key('home_quick_log_button')), findsOneWidget);
      expect(find.byKey(const Key('home_import_button')), findsOneWidget);

      // Tap Import button with Category A selected
      await tester.tap(find.byKey(const Key('home_import_button')));
      await tester.pumpAndSettle();

      // Should open ImportLogsModal specifically for "Food & Dining"
      expect(find.byType(ImportLogsModal), findsOneWidget);
      expect(
        find.descendant(of: find.byType(ImportLogsModal), matching: find.text('Food & Dining')),
        findsOneWidget,
      );
    });
  });

  group('Category Order Consistency Across Screens Tests', () {
    testWidgets('HomeScreen, LogFilterBottomSheet, and Category lists respect CategoryOrderService custom order', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        CategoryOrderService.setOrderForTest(null);
      });

      // User sets custom order: [Books (catC), Fitness (catB), Food (catA)]
      CategoryOrderService.setOrderForTest(['cat-c', 'cat-b', 'cat-a']);

      final fakeTemplates = FakeTemplatesBloc(
        state: const TemplatesState(templates: [catA, catB, catC]),
      );
      final fakeLogs = FakeLogsBloc();
      final fakeTags = FakeTagsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplates),
              BlocProvider<LogsBloc>.value(value: fakeLogs),
              BlocProvider<TagsBloc>.value(value: fakeTags),
            ],
            child: const HomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check category chips order in HomeScreen filter bar:
      // Index 0: 'All'
      // Index 1: 'Books & Reading' (cat-c)
      // Index 2: 'Fitness & Gym' (cat-b)
      // Index 3: 'Food & Dining' (cat-a)
      final filterChips = tester.widgetList<FilterChip>(find.byType(FilterChip)).toList();
      expect(filterChips.length, equals(4)); // All + 3 categories
      expect((filterChips[1].label as Text).data, equals('Books & Reading'));
      expect((filterChips[2].label as Text).data, equals('Fitness & Gym'));
      expect((filterChips[3].label as Text).data, equals('Food & Dining'));

      // Check order in LogFilterBottomSheet:
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: LogFilterBottomSheet(
              initialCriteria: const LogFilterCriteria(),
              templates: const [catA, catB, catC],
              allTags: const [],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final logFilterChips = tester.widgetList<FilterChip>(find.byType(FilterChip)).toList();
      // Should also be in user-customized order: [Books & Reading, Fitness & Gym, Food & Dining]
      final chipLabels = logFilterChips
          .map((c) => (c.label as Text).data)
          .where((l) => ['Books & Reading', 'Fitness & Gym', 'Food & Dining'].contains(l))
          .toList();
      expect(chipLabels, equals(['Books & Reading', 'Fitness & Gym', 'Food & Dining']));
    });
  });
}
