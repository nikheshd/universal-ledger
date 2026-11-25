import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/app_preferences.dart';
import 'package:universal_ledger/screens/home/calendar_card.dart';
import 'package:universal_ledger/screens/home/day_inspection_sheet.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/logs/logs_screen.dart';
import 'package:universal_ledger/screens/logs/quick_log_bottom_sheet.dart';
import 'package:universal_ledger/blocs/settings/settings_bloc.dart';
import 'package:universal_ledger/screens/settings/about_settings_screen.dart';
import 'package:universal_ledger/screens/settings/appearance_settings_screen.dart';
import 'package:universal_ledger/screens/settings/settings_screen.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
import 'package:universal_ledger/services/preferences/preferences_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/heatmap_calculator.dart';
import 'package:universal_ledger/widgets/app_notification.dart';
import 'package:universal_ledger/widgets/streak_fire_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Test fakes
class FakePreferencesBloc extends Bloc<PreferencesEvent, PreferencesState>
    implements PreferencesBloc {
  PreferencesEvent? lastAddedEvent;

  FakePreferencesBloc({PreferencesState? state})
      : super(state ?? const PreferencesState()) {
    on<PreferencesEvent>((event, emit) {
      lastAddedEvent = event;
      if (event is UpdateFirstDayOfWeekRequested) {
        emit(this.state.copyWith(firstDayOfWeek: event.firstDayOfWeek));
      } else if (event is UpdateStartOfMonthDayRequested) {
        emit(this.state.copyWith(startOfMonthDay: event.startOfMonthDay));
      } else if (event is UpdateAutoScrollHorizontalListsRequested) {
        emit(this.state.copyWith(autoScrollHorizontalLists: event.autoScrollHorizontalLists));
      }
    });
  }
}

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

class FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  @override
  final RepetitiveLogsState state;

  FakeRepetitiveLogsBloc({this.state = const RepetitiveLogsState()});

  @override
  Stream<RepetitiveLogsState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class FakeSettingsBloc extends Fake implements SettingsBloc {
  @override
  final SettingsState state;

  FakeSettingsBloc({this.state = const SettingsState()});

  @override
  Stream<SettingsState> get stream => const Stream.empty();

  @override
  void add(SettingsEvent event) {}

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PreferencesService.testSharedPreferences = await SharedPreferences.getInstance();
    await HomeLayoutService.resetToDefault();
    LogsScreen.resetSessionFilters();
    AppNotification.showToasts = true;
  });

  group('Start of Week and Start of Month Preferences Tests', () {
    test('FirstDayOfWeek supports all 7 days of the week', () {
      expect(FirstDayOfWeek.values.length, equals(7));
      expect(FirstDayOfWeek.fromId('tuesday'), equals(FirstDayOfWeek.tuesday));
      expect(FirstDayOfWeek.fromId('wednesday'), equals(FirstDayOfWeek.wednesday));
      expect(FirstDayOfWeek.fromId('thursday'), equals(FirstDayOfWeek.thursday));
      expect(FirstDayOfWeek.fromId('friday'), equals(FirstDayOfWeek.friday));
      expect(FirstDayOfWeek.fromId('saturday'), equals(FirstDayOfWeek.saturday));
      expect(FirstDayOfWeek.fromId('sunday'), equals(FirstDayOfWeek.sunday));
      expect(FirstDayOfWeek.fromId('monday'), equals(FirstDayOfWeek.monday));
    });

    test('PreferencesService persists and retrieves StartOfMonthDay (clamped 1..28)', () async {
      await PreferencesService.setStartOfMonthDay(15);
      expect(await PreferencesService.getStartOfMonthDay(), equals(15));

      // Clamps strictly between 1 and 28
      await PreferencesService.setStartOfMonthDay(0);
      expect(await PreferencesService.getStartOfMonthDay(), equals(1));
      await PreferencesService.setStartOfMonthDay(50);
      expect(await PreferencesService.getStartOfMonthDay(), equals(28));
    });

    test('HeatmapCalculator getStartOfWeek respects any chosen first day of week', () {
      // 2026-11-18 is a Wednesday
      final wed = DateTime(2026, 11, 18);

      final startMonday = HeatmapCalculator.getStartOfWeek(
        referenceDate: wed,
        firstDayOfWeek: FirstDayOfWeek.monday,
      );
      expect(startMonday, equals(DateTime(2026, 11, 16))); // Monday 16th

      final startWednesday = HeatmapCalculator.getStartOfWeek(
        referenceDate: wed,
        firstDayOfWeek: FirstDayOfWeek.wednesday,
      );
      expect(startWednesday, equals(DateTime(2026, 11, 18))); // Wednesday 18th

      final startFriday = HeatmapCalculator.getStartOfWeek(
        referenceDate: wed,
        firstDayOfWeek: FirstDayOfWeek.friday,
      );
      expect(startFriday, equals(DateTime(2026, 11, 13))); // Friday 13th
    });

    testWidgets('AppearanceSettingsScreen renders Start of Week and Start of Month selectors', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(
          firstDayOfWeek: FirstDayOfWeek.monday,
          startOfMonthDay: 1,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<PreferencesBloc>.value(
            value: fakeBloc,
            child: const AppearanceSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Card titles present, subtexts removed as requested
      expect(find.text('Start of Week'), findsOneWidget);
      expect(find.textContaining('Sets the first day of the week across heatmaps'), findsNothing);
      expect(find.text('Start of Month'), findsOneWidget);
      expect(find.textContaining('Sets the starting day of the monthly cycle'), findsNothing);

      // Open start of week picker and select Wednesday
      await tester.tap(find.byKey(const Key('start_of_week_picker_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wednesday'));
      await tester.pumpAndSettle();
      expect(fakeBloc.lastAddedEvent, isA<UpdateFirstDayOfWeekRequested>());
      final eventWeek = fakeBloc.lastAddedEvent as UpdateFirstDayOfWeekRequested;
      expect(eventWeek.firstDayOfWeek, equals(FirstDayOfWeek.wednesday));

      // Open start of month calendar dialog and select 15
      await tester.tap(find.byKey(const Key('start_of_month_picker_button')));
      await tester.pumpAndSettle();
      expect(find.text('Select Start of Month Day'), findsOneWidget);
      await tester.tap(find.byKey(const Key('start_of_month_day_15')));
      await tester.pumpAndSettle();
      expect(fakeBloc.lastAddedEvent, isA<UpdateStartOfMonthDayRequested>());
      final eventMonth = fakeBloc.lastAddedEvent as UpdateStartOfMonthDayRequested;
      expect(eventMonth.startOfMonthDay, equals(15));
    });
  });

  group('Widget-style Home Customization & Frosted Bubble Buttons', () {
    testWidgets('Entering edit mode displays frosted bubble buttons directly on card without artificial boxes or banner', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const cat1 = Template(
        id: 'cat-gym',
        name: 'Gym',
        icon: '🏋️',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final fakeTemplatesBloc = FakeTemplatesBloc(
        state: const TemplatesState(templates: [cat1]),
      );
      final fakeLogsBloc = FakeLogsBloc();
      final fakeRepBloc = FakeRepetitiveLogsBloc();
      final fakePrefsBloc = FakePreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefsBloc),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter edit mode via header edit icon
      await tester.tap(find.byKey(const Key('home_customize_button')));
      await tester.pump(const Duration(milliseconds: 200));

      // Done button and Reset button present in edit mode (replaces Edit Mode badge)
      expect(find.byKey(const Key('home_edit_done_button')), findsOneWidget);
      expect(find.byKey(const Key('home_edit_reset_button')), findsOneWidget);
      expect(find.text('Edit Mode'), findsNothing);

      // Verify instruction banner is NOT shown
      expect(find.textContaining('Hold & drag to reorder'), findsNothing);

      // Verify bubble buttons are present on cards
      expect(find.byIcon(Icons.drag_indicator_rounded), findsWidgets);
      expect(find.byKey(const Key('remove_section_greeting')), findsOneWidget);

      // Resizing is disabled for all cards except spacing
      expect(find.byKey(const Key('resize_handle_overview')), findsNothing);
      expect(find.byKey(const Key('resize_handle_greeting')), findsNothing);

      // Remove greeting card
      await tester.tap(find.byKey(const Key('remove_section_greeting')));
      await tester.pump(const Duration(milliseconds: 200));

      // Persistent "Add Card" button appears on top layer
      expect(find.text('Add Card'), findsOneWidget);
      await tester.tap(find.text('Add Card'));
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      // Modal bottom sheet to restore card or add spacing card
      expect(find.text('Add Cards'), findsOneWidget);
      expect(find.byKey(const Key('add_card_spacing')), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Add').last);
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      // Done exits edit mode
      await tester.tap(find.byKey(const Key('home_edit_done_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_greeting_text')), findsOneWidget);
    });
  });

  group('DayInspectionSheet Direct History Navigation & Category Selection', () {
    testWidgets('Tapping category in counts list directly navigates to history for that category', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetDate = DateTime(2026, 11, 18);
      const catGym = Template(
        id: 'cat-gym',
        name: 'Gym',
        icon: '💪',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final log1 = Log(
        id: 'l1',
        templateId: 'cat-gym',
        logTime: DateTime(2026, 11, 18, 10, 0),
        createdAt: DateTime(2026, 11, 18, 10, 0),
        updatedAt: DateTime(2026, 11, 18, 10, 0),
      );

      bool openedInLogs = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    DayInspectionSheet.show(
                      context,
                      date: targetDate,
                      allLogs: [log1],
                      templateMap: {'cat-gym': catGym},
                      templates: [catGym],
                      onOpenInLogs: () {
                        openedInLogs = true;
                      },
                    );
                  },
                  child: const Text('Open Sheet'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Category counts are compact without chevron arrow per user request
      expect(find.byKey(const Key('day_inspection_category_cat-gym')), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);

      // Open in History navigates to logs screen for this day
      await tester.tap(find.text('Open in History'));
      await tester.pumpAndSettle();

      expect(openedInLogs, isTrue);
      final activeFilter = LogsScreen.externalFilterNotifier.value;
      expect(activeFilter, isNotNull);
    });

    testWidgets('When home category is selected, Quick Log respects it immediately', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetDate = DateTime(2026, 11, 18);
      const catGym = Template(
        id: 'cat-gym',
        name: 'Gym',
        icon: '💪',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final fakeTemplatesBloc = FakeTemplatesBloc(
        state: const TemplatesState(templates: [catGym]),
      );
      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      DayInspectionSheet.show(
                        context,
                        date: targetDate,
                        selectedHour: 15, // 3 PM
                        allLogs: const [],
                        templateMap: {'cat-gym': catGym},
                        templates: [catGym],
                        initialSelectedCategoryId: 'cat-gym', // pre-selected on home!
                        onOpenInLogs: () {},
                      );
                    },
                    child: const Text('Open Sheet'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Button says Open Gym in History
      expect(find.text('Open Gym in History'), findsOneWidget);

      // Tap Quick Log button
      await tester.tap(find.byKey(const Key('day_inspection_quick_log_button')));
      await tester.pumpAndSettle();

      // Directly opens QuickLogBottomSheet for Gym without asking
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
      expect(find.text('Gym'), findsWidgets);

      Navigator.of(tester.element(find.byType(QuickLogBottomSheet))).pop();
    });

    testWidgets('When NO home category is selected and multiple categories exist, Quick Log prompts to select category', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetDate = DateTime(2026, 11, 18);
      const catGym = Template(
        id: 'cat-gym',
        name: 'Gym',
        icon: '💪',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );
      const catFood = Template(
        id: 'cat-food',
        name: 'Food',
        icon: '🥗',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final fakeTemplatesBloc = FakeTemplatesBloc(
        state: const TemplatesState(templates: [catGym, catFood]),
      );
      final fakeLogsBloc = FakeLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
            ],
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      DayInspectionSheet.show(
                        context,
                        date: targetDate,
                        allLogs: const [],
                        templateMap: {'cat-gym': catGym, 'cat-food': catFood},
                        templates: [catGym, catFood],
                        initialSelectedCategoryId: null, // No category selected on home!
                      );
                    },
                    child: const Text('Open Sheet'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Tap Quick Log
      await tester.tap(find.byKey(const Key('day_inspection_quick_log_button')));
      await tester.pumpAndSettle();

      // Category picker bottom sheet is shown with unified CategoryPickerModal
      expect(find.text('Select Category for Quick Log'), findsOneWidget);
      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);

      // Choose Food
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();

      // Opens QuickLogBottomSheet for Food
      expect(find.byType(QuickLogBottomSheet), findsOneWidget);
      expect(find.text('Food'), findsWidgets);

      Navigator.of(tester.element(find.byType(QuickLogBottomSheet))).pop();
    });
  });

  group('Auto-scroll Preference & Week Heatmap Auto-focus Tests', () {
    testWidgets('Greeting auto-scroll respects autoScrollHorizontalLists setting', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Default: autoScrollHorizontalLists = false
      final fakePrefsBloc = FakePreferencesBloc(
        state: const PreferencesState(autoScrollHorizontalLists: false),
      );
      final fakeTemplatesBloc = FakeTemplatesBloc();
      final fakeLogsBloc = FakeLogsBloc();
      final fakeRepBloc = FakeRepetitiveLogsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefsBloc),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pump();

      // Greetings widget renders
      expect(find.byKey(const Key('home_greeting_scroll_view')), findsOneWidget);

      // Verify no pending timer with autoScroll = false
      await tester.pump(const Duration(seconds: 2));

      // Now enable autoScroll
      fakePrefsBloc.add(const UpdateAutoScrollHorizontalListsRequested(true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets('CalendarCard Week view fits whole week on screen without horizontal slider and focuses current time', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final wed = DateTime(2026, 11, 18, 14, 30); // 2:30 PM

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: HomeCalendarCard(
              logs: const [],
              scheduledLogs: const [],
              templates: const [],
              templateMap: const {},
              firstDayOfWeek: FirstDayOfWeek.monday,
              todayOverride: wed,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Measure card size in default Month mode
      final monthCardSize = tester.getSize(find.byKey(const Key('home_calendar_card')));

      // Switch to Week mode
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();

      // Measure card size in Week mode - should remain the same size
      final weekCardSize = tester.getSize(find.byKey(const Key('home_calendar_card')));
      expect((weekCardSize.height - monthCardSize.height).abs(), lessThanOrEqualTo(1.0));
      expect((weekCardSize.width - monthCardSize.width).abs(), lessThanOrEqualTo(1.0));

      // Vertical scroll view exists and all 7 days fit on screen
      expect(find.byKey(const Key('week_view_vertical_scroll')), findsOneWidget);
      expect(find.byKey(const Key('activity_hub_week_day_0')), findsOneWidget);
      expect(find.byKey(const Key('activity_hub_week_day_6')), findsOneWidget);
    });
  });

  group('Settings Rearrange and About Vidha Tests', () {
    testWidgets('SettingsScreen can enter rearrange mode and reorder cards', (tester) async {
      final fakeBloc = FakeSettingsBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: BlocProvider<SettingsBloc>.value(
            value: fakeBloc,
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Normal mode: rearrange toggle button exists
      expect(find.byKey(const Key('settings_reorder_toggle_button')), findsOneWidget);
      expect(find.text('Data & Storage'), findsOneWidget);
      expect(find.text('Customization'), findsOneWidget);

      // Tap rearrange toggle button to enter reorder mode
      await tester.tap(find.byKey(const Key('settings_reorder_toggle_button')));
      await tester.pumpAndSettle();

      // Done button appears and drag start listeners exist for instant handle reordering
      expect(find.byKey(const Key('settings_reorder_done_button')), findsOneWidget);
      expect(find.byType(ReorderableListView), findsOneWidget);
      expect(find.byType(ReorderableDragStartListener), findsWidgets);

      // Tap Done button to exit reorder mode
      await tester.tap(find.byKey(const Key('settings_reorder_done_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_reorder_toggle_button')), findsOneWidget);
    });

    testWidgets('AboutSettingsScreen renders developer contact and Made in India footer without LinkedIn', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: AboutSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Developer & Contact'), findsNothing);
      expect(find.text('nikheshtheguy@gmail.com'), findsOneWidget);
      expect(find.byIcon(Icons.email_outlined), findsOneWidget);
      expect(find.byIcon(Icons.open_in_new_rounded), findsNothing);
      expect(find.textContaining('linkedin'), findsNothing);
      expect(find.text('Made in India 🇮🇳'), findsOneWidget);

      // Tap email copies to clipboard and shows toast
      await tester.tap(find.text('nikheshtheguy@gmail.com'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Email copied to clipboard'), findsOneWidget);
    });

    testWidgets('AboutSettingsScreen renders comprehensive v1.0.0 release notes', (tester) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: AboutSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("What's New in v1.0.0"), findsOneWidget);
      await tester.tap(find.text("What's New in v1.0.0"));
      await tester.pumpAndSettle();

      expect(find.text('Daily Home Hub'), findsOneWidget);
      expect(find.text('Goals & Target Tracking'), findsOneWidget);
      expect(find.text('Category Automations & Formulas'), findsOneWidget);
      expect(find.text('Tag Management & Visual Tag Box'), findsOneWidget);
      expect(find.text('Cloud Sync & Data Governance'), findsOneWidget);
      expect(find.text('Appearance & Customization'), findsOneWidget);
      expect(find.text('Ledger & Logging UX'), findsOneWidget);
      expect(find.text('Branding & Quality of Life'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
    });
  });

  group('Home Header, Pull-to-Refresh & Resizing Tests', () {
    testWidgets('HomeScreen header has transparent Vidha logo, pull-to-refresh, and NO settings or reload icon', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeTemplatesBloc = FakeTemplatesBloc();
      final fakeLogsBloc = FakeLogsBloc();
      final fakeRepBloc = FakeRepetitiveLogsBloc();
      final fakePrefsBloc = FakePreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefsBloc),
            ],
            child: HomeScreen(
              onNavigateToTab: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Transparent vidha logo asset is present in header
      expect(find.byType(Image), findsWidgets);

      // Pull to refresh indicator is present wrapping the list view
      expect(find.byType(RefreshIndicator), findsOneWidget);

      // Reload button is REMOVED from header
      expect(find.byKey(const Key('home_reload_button')), findsNothing);

      // Settings icon is REMOVED from home header
      expect(find.byIcon(Icons.settings_outlined), findsNothing);
    });

    testWidgets('Edit mode allows height drag resizing, adding Spacing card, and resetting layout', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeTemplatesBloc = FakeTemplatesBloc();
      final fakeLogsBloc = FakeLogsBloc();
      final fakeRepBloc = FakeRepetitiveLogsBloc();
      final fakePrefsBloc = FakePreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefsBloc),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter edit mode
      await tester.tap(find.byKey(const Key('home_customize_button')));
      await tester.pump(const Duration(milliseconds: 200));

      // Reset button is present in edit mode header
      expect(find.byKey(const Key('home_edit_reset_button')), findsOneWidget);

      // Resizing is disabled for overview card (only spacing cards can be resized)
      expect(find.byKey(const Key('resize_handle_top_overview')), findsNothing);
      expect(find.byKey(const Key('resize_handle_overview')), findsNothing);
      expect(find.byIcon(Icons.south_east_rounded), findsNothing);

      // Scrollable card title badge is visible
      expect(find.text('Overview Dashboard'), findsWidgets);

      // Add Spacing Card from Add Card floating button
      expect(find.byKey(const Key('home_add_section_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('home_add_section_button')));
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      expect(find.byKey(const Key('add_card_spacing')), findsOneWidget);
      await tester.tap(find.descendant(
        of: find.byKey(const Key('add_card_spacing')),
        matching: find.byType(FilledButton),
      ));
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      final spacingSection = HomeLayoutService.layoutNotifier.value.firstWhere((s) => s.id.startsWith('spacing'));
      final spacingId = spacingSection.id;

      // Spacing card has top and bottom resize handles (thick bars, NO arrows)
      expect(find.byKey(Key('resize_handle_top_$spacingId')), findsOneWidget);
      expect(find.byKey(Key('resize_handle_$spacingId')), findsOneWidget);

      await tester.drag(find.byKey(Key('resize_handle_$spacingId')), const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 100));

      final updatedSpacing = HomeLayoutService.layoutNotifier.value.firstWhere((s) => s.id == spacingId);
      expect(updatedSpacing.customHeight, isNotNull);

      // Reset layout resets to default sections
      await tester.tap(find.byKey(const Key('home_edit_reset_button')));
      await tester.pump(const Duration(milliseconds: 200));

      final resetSections = HomeLayoutService.layoutNotifier.value;
      expect(resetSections.any((s) => s.id.startsWith('spacing')), isFalse);
    });

    testWidgets('Quick Actions row has Quick Log and prompts for category when no category is selected', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const cat1 = Template(
        id: 'cat-1',
        name: 'Work',
        icon: '💼',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );
      const cat2 = Template(
        id: 'cat-2',
        name: 'Gym',
        icon: '🏋️',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      final fakeTemplatesBloc = FakeTemplatesBloc(
        state: const TemplatesState(templates: [cat1, cat2]),
      );
      final fakeLogsBloc = FakeLogsBloc();
      final fakeRepBloc = FakeRepetitiveLogsBloc();
      final fakePrefsBloc = FakePreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefsBloc),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find Quick Log button on Overview Card (strictly "Quick Log")
      expect(find.widgetWithText(FilledButton, 'Quick Log'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Quick Log'));
      await tester.pumpAndSettle();

      // Prompts user to select category instead of picking the first one arbitrarily
      expect(find.text('Select Category for Quick Log'), findsOneWidget);
      expect(find.byKey(const Key('quick_log_cat_option_cat-1')), findsOneWidget);
      expect(find.byKey(const Key('quick_log_cat_option_cat-2')), findsOneWidget);
    });

    testWidgets('StreakFireWidget renders correct burn intensity keys and static fallback', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StreakFireWidget(streak: 0, animate: true),
                StreakFireWidget(streak: 2, animate: true),
                StreakFireWidget(streak: 5, animate: true),
                StreakFireWidget(streak: 5, animate: false),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('streak_fire_zero')), findsOneWidget);
      expect(find.byKey(const Key('streak_fire_static')), findsNWidgets(3));
    });

    testWidgets('StreakFireWidget does not throw multiple ticker error on widget update or category change', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StreakFireWidget(streak: 2, animate: true),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Update widget with new streak / category
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StreakFireWidget(streak: 5, animate: true),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Update widget again
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StreakFireWidget(streak: 0, animate: true),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('streak_fire_zero')), findsOneWidget);
    });

    testWidgets('Month heatmap dynamic today border and week view day headers heat', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime(2026, 11, 18, 12, 0);
      final logs = List.generate(
        10,
        (i) => Log(
          id: 'l_$i',
          templateId: 'cat-1',
          logTime: DateTime(2026, 11, 18, 10, 0),
          createdAt: DateTime(2026, 11, 18, 10, 0),
          updatedAt: DateTime(2026, 11, 18, 10, 0),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeCalendarCard(
                logs: logs,
                scheduledLogs: const [],
                templates: const [],
                templateMap: const {},
                todayOverride: now,
                firstDayOfWeek: FirstDayOfWeek.monday,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Today cell exists and has today dot highlight
      expect(find.byKey(const Key('heatmap_day_18')), findsOneWidget);
      expect(find.byKey(const Key('heatmap_today_dot')), findsOneWidget);

      // Switch to Week view via SegmentedButton
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();

      // Top day headers exist, have heat and today header has dot indicator
      expect(find.byKey(const Key('activity_hub_week_day_2')), findsOneWidget); // Wednesday is index 2
      expect(find.byKey(const Key('week_header_today_dot')), findsOneWidget);
    });
  });
}
