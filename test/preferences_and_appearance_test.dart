import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/models/app_preferences.dart';
import 'package:universal_ledger/screens/settings/appearance_settings_screen.dart';
import 'package:universal_ledger/services/preferences/preferences_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/app_haptics.dart';
import 'package:universal_ledger/widgets/app_notification.dart';

class FakePreferencesBloc extends Fake implements PreferencesBloc {
  PreferencesEvent? lastAddedEvent;
  @override
  final PreferencesState state;

  FakePreferencesBloc({this.state = const PreferencesState()});

  @override
  Stream<PreferencesState> get stream => const Stream.empty();

  @override
  void add(PreferencesEvent event) {
    lastAddedEvent = event;
  }

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PreferencesService.testSharedPreferences = await SharedPreferences.getInstance();
  });

  tearDown(() {
    PreferencesService.testSharedPreferences = null;
    AppNotification.showToasts = true;
  });

  group('AppPreferences Formatting Unit Tests', () {
    final testDate = DateTime(2026, 11, 17, 21, 45); // 9:45 PM

    test('AppDateFormat formats dates correctly', () {
      expect(AppDateFormat.iso.format(testDate), equals('2026-11-17'));
      expect(AppDateFormat.dmy.format(testDate), equals('17/11/2026'));
      expect(AppDateFormat.mdy.format(testDate), equals('11/17/2026'));
    });

    test('AppTimeFormat formats 12h and 24h correctly', () {
      expect(AppTimeFormat.h12.format(testDate), equals('9:45 PM'));
      expect(AppTimeFormat.h24.format(testDate), equals('21:45'));

      final midnight = DateTime(2026, 11, 17, 0, 5);
      expect(AppTimeFormat.h12.format(midnight), equals('12:05 AM'));
      expect(AppTimeFormat.h24.format(midnight), equals('00:05'));

      final noon = DateTime(2026, 11, 17, 12, 0);
      expect(AppTimeFormat.h12.format(noon), equals('12:00 PM'));
      expect(AppTimeFormat.h24.format(noon), equals('12:00'));
    });

    test('AccentPreset fromId fallback works reliably', () {
      expect(AccentPreset.fromId('emerald'), equals(AccentPreset.emerald));
      expect(AccentPreset.fromId('ocean'), equals(AccentPreset.ocean));
      expect(AccentPreset.fromId('slate_titanium'), equals(AccentPreset.monochrome));
      expect(AccentPreset.fromId('unknown'), equals(AccentPreset.monochrome));
      expect(AccentPreset.fromId(null), equals(AccentPreset.monochrome));
    });
  });

  group('PreferencesService Persistence Tests', () {
    test('persists and retrieves ThemeMode', () async {
      await PreferencesService.setThemeMode(ThemeMode.light);
      expect(await PreferencesService.getThemeMode(), equals(ThemeMode.light));

      await PreferencesService.setThemeMode(ThemeMode.system);
      expect(await PreferencesService.getThemeMode(), equals(ThemeMode.system));
    });

    test('persists and retrieves Material You toggle', () async {
      await PreferencesService.setUseMaterialYou(false);
      expect(await PreferencesService.getUseMaterialYou(), isFalse);

      await PreferencesService.setUseMaterialYou(true);
      expect(await PreferencesService.getUseMaterialYou(), isTrue);
    });

    test('persists and retrieves AccentPreset', () async {
      await PreferencesService.setAccentPreset(AccentPreset.ocean);
      expect(await PreferencesService.getAccentPreset(), equals(AccentPreset.ocean));
    });

    test('persists and retrieves FirstDayOfWeek', () async {
      await PreferencesService.setFirstDayOfWeek(FirstDayOfWeek.sunday);
      expect(await PreferencesService.getFirstDayOfWeek(), equals(FirstDayOfWeek.sunday));
    });

    test('persists and retrieves DateFormat and TimeFormat', () async {
      await PreferencesService.setDateFormat(AppDateFormat.dmy);
      expect(await PreferencesService.getDateFormat(), equals(AppDateFormat.dmy));

      await PreferencesService.setTimeFormat(AppTimeFormat.h24);
      expect(await PreferencesService.getTimeFormat(), equals(AppTimeFormat.h24));
    });

    test('persists and retrieves showToastMessages and animateStreakFire', () async {
      expect(await PreferencesService.getShowToastMessages(), isTrue);
      expect(await PreferencesService.getAnimateStreakFire(), isTrue);

      await PreferencesService.setShowToastMessages(false);
      expect(await PreferencesService.getShowToastMessages(), isFalse);

      await PreferencesService.setAnimateStreakFire(false);
      expect(await PreferencesService.getAnimateStreakFire(), isFalse);
    });
  });

  group('PreferencesBloc Bloc Tests', () {
    blocTest<PreferencesBloc, PreferencesState>(
      'loads initial preferences when LoadPreferencesRequested is added',
      build: () => PreferencesBloc(),
      act: (bloc) => bloc.add(const LoadPreferencesRequested()),
      expect: () => [
        isA<PreferencesState>()
            .having((s) => s.isLoaded, 'isLoaded', isTrue)
            .having((s) => s.themeMode, 'themeMode', equals(ThemeMode.dark))
            .having((s) => s.useMaterialYou, 'useMaterialYou', isTrue)
            .having((s) => s.accentPreset, 'accentPreset', equals(AccentPreset.monochrome)),
      ],
    );

    blocTest<PreferencesBloc, PreferencesState>(
      'updates themeMode on UpdateThemeModeRequested',
      build: () => PreferencesBloc(),
      act: (bloc) => bloc.add(const UpdateThemeModeRequested(ThemeMode.light)),
      expect: () => [
        isA<PreferencesState>().having((s) => s.themeMode, 'themeMode', equals(ThemeMode.light)),
      ],
    );

    blocTest<PreferencesBloc, PreferencesState>(
      'updates accent preset on UpdateAccentPresetRequested',
      build: () => PreferencesBloc(),
      act: (bloc) => bloc.add(const UpdateAccentPresetRequested(AccentPreset.emerald)),
      expect: () => [
        isA<PreferencesState>().having((s) => s.accentPreset, 'accentPreset', equals(AccentPreset.emerald)),
      ],
    );

    blocTest<PreferencesBloc, PreferencesState>(
      'updates date and time formats on requests',
      build: () => PreferencesBloc(),
      act: (bloc) {
        bloc.add(const UpdateDateFormatRequested(AppDateFormat.mdy));
        bloc.add(const UpdateTimeFormatRequested(AppTimeFormat.h24));
      },
      expect: () => [
        isA<PreferencesState>().having((s) => s.dateFormat, 'dateFormat', equals(AppDateFormat.mdy)),
        isA<PreferencesState>()
            .having((s) => s.dateFormat, 'dateFormat', equals(AppDateFormat.mdy))
            .having((s) => s.timeFormat, 'timeFormat', equals(AppTimeFormat.h24)),
      ],
    );

    blocTest<PreferencesBloc, PreferencesState>(
      'updates showToastMessages and animateStreakFire on requests',
      build: () => PreferencesBloc(),
      act: (bloc) {
        bloc.add(const UpdateShowToastMessagesRequested(false));
        bloc.add(const UpdateAnimateStreakFireRequested(false));
      },
      expect: () => [
        isA<PreferencesState>().having((s) => s.showToastMessages, 'showToastMessages', isFalse),
        isA<PreferencesState>()
            .having((s) => s.showToastMessages, 'showToastMessages', isFalse)
            .having((s) => s.animateStreakFire, 'animateStreakFire', isFalse),
      ],
      verify: (_) {
        expect(AppNotification.showToasts, isFalse);
      },
    );
  });

  group('AppTheme Theming Tests', () {
    test('buildTheme returns valid light and dark themes', () {
      final darkTheme = AppTheme.buildTheme(
        brightness: Brightness.dark,
        seedColor: AccentPreset.emerald.primarySeed,
      );
      expect(darkTheme.brightness, equals(Brightness.dark));
      expect(darkTheme.useMaterial3, isTrue);

      final lightTheme = AppTheme.buildTheme(
        brightness: Brightness.light,
        seedColor: AccentPreset.ocean.primarySeed,
      );
      expect(lightTheme.brightness, equals(Brightness.light));
      expect(lightTheme.useMaterial3, isTrue);
    });

    test('buildTheme uses explicit dynamicColorScheme when provided', () {
      final dynamicScheme = ColorScheme.fromSeed(
        seedColor: Colors.deepOrange,
        brightness: Brightness.dark,
      );

      final theme = AppTheme.buildTheme(
        brightness: Brightness.dark,
        dynamicColorScheme: dynamicScheme,
      );

      expect(theme.colorScheme.primary, equals(dynamicScheme.primary));
    });
  });

  group('AppearanceSettingsScreen Widget Tests', () {
    testWidgets('renders all customization sections and live preview', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(
          themeMode: ThemeMode.dark,
          useMaterialYou: true,
          accentPreset: AccentPreset.amethyst,
          firstDayOfWeek: FirstDayOfWeek.monday,
          dateFormat: AppDateFormat.iso,
          timeFormat: AppTimeFormat.h12,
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

      expect(find.text('Customization'), findsOneWidget);
      expect(find.text('Theme Mode'), findsOneWidget);
      expect(find.text('Color Palette'), findsOneWidget);
      expect(find.text('Dynamic Color (Material You)'), findsOneWidget);
      expect(find.text('Start of Day'), findsOneWidget);
      expect(find.text('End of Day'), findsOneWidget);
      expect(find.text('Start of Week'), findsOneWidget);
      expect(find.text('Start of Month'), findsOneWidget);
      expect(find.text('Horizontal Auto-scroll'), findsOneWidget);
      expect(find.text('Toast Messages'), findsOneWidget);
      expect(find.text('Streak Fire Animation'), findsOneWidget);
      expect(find.text('Regional & Formats'), findsNothing);
      expect(find.text('Live Format Preview'), findsNothing);
    });

    testWidgets('selecting Theme Mode segment dispatches UpdateThemeModeRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc();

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

      // Tap Light mode segment
      await tester.tap(find.text('Light'));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<UpdateThemeModeRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateThemeModeRequested;
      expect(event.themeMode, equals(ThemeMode.light));
    });

    testWidgets('toggling Material You switch dispatches UpdateUseMaterialYouRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(useMaterialYou: true),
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

      await tester.tap(find.byKey(const Key('material_you_switch_tile')));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<UpdateUseMaterialYouRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateUseMaterialYouRequested;
      expect(event.useMaterialYou, isFalse);
    });

    testWidgets('tapping an accent preset chip dispatches UpdateAccentPresetRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(useMaterialYou: false, accentPreset: AccentPreset.amethyst),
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

      // Tap Emerald Jade preset
      await tester.tap(find.byKey(const Key('preset_chip_emerald')));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<UpdateAccentPresetRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateAccentPresetRequested;
      expect(event.preset, equals(AccentPreset.emerald));
    });

    testWidgets('selecting Start of Week opens picker and dispatches UpdateFirstDayOfWeekRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(firstDayOfWeek: FirstDayOfWeek.monday),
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

      // Open Start of Week picker
      await tester.tap(find.byKey(const Key('start_of_week_picker_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sunday'));
      await tester.pumpAndSettle();

      expect(fakeBloc.lastAddedEvent, isA<UpdateFirstDayOfWeekRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateFirstDayOfWeekRequested;
      expect(event.firstDayOfWeek, equals(FirstDayOfWeek.sunday));
    });

    testWidgets('selecting Start of Month opens calendar popup and dispatches UpdateStartOfMonthDayRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(startOfMonthDay: 1),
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

      // Open Start of Month calendar dialog
      await tester.tap(find.byKey(const Key('start_of_month_picker_button')));
      await tester.pumpAndSettle();

      expect(find.text('Select Start of Month Day'), findsOneWidget);
      expect(find.byKey(const Key('start_of_month_day_15')), findsOneWidget);

      await tester.tap(find.byKey(const Key('start_of_month_day_15')));
      await tester.pumpAndSettle();

      expect(fakeBloc.lastAddedEvent, isA<UpdateStartOfMonthDayRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateStartOfMonthDayRequested;
      expect(event.startOfMonthDay, equals(15));
    });

    testWidgets('toggling horizontal auto scroll switch dispatches UpdateAutoScrollHorizontalListsRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(autoScrollHorizontalLists: false),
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

      await tester.tap(find.byKey(const Key('horizontal_auto_scroll_switch_tile')));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<UpdateAutoScrollHorizontalListsRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateAutoScrollHorizontalListsRequested;
      expect(event.autoScrollHorizontalLists, isTrue);
    });

    testWidgets('toggling Toast Messages switch tile dispatches UpdateShowToastMessagesRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(showToastMessages: true),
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

      await tester.tap(find.byKey(const Key('toast_messages_switch_tile')));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<UpdateShowToastMessagesRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateShowToastMessagesRequested;
      expect(event.showToastMessages, isFalse);
    });

    testWidgets('toggling Streak Fire Animation switch tile dispatches UpdateAnimateStreakFireRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(animateStreakFire: true),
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

      await tester.tap(find.byKey(const Key('streak_fire_animation_switch_tile')));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<UpdateAnimateStreakFireRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateAnimateStreakFireRequested;
      expect(event.animateStreakFire, isFalse);
    });

    testWidgets('AppNotification respects showToasts flag', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: AppNotification.messengerKey,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  AppNotification.show(context, 'Test Notification');
                },
                child: const Text('Show Toast'),
              ),
            ),
          ),
        ),
      );

      // When showToasts is true, toast appears
      AppNotification.showToasts = true;
      await tester.tap(find.text('Show Toast'));
      await tester.pump();
      expect(find.text('Test Notification'), findsOneWidget);

      // Dismiss
      AppNotification.dismiss();
      await tester.pump();
      expect(find.text('Test Notification'), findsNothing);

      // When showToasts is false, toast is suppressed
      AppNotification.showToasts = false;
      await tester.tap(find.text('Show Toast'));
      await tester.pump();
      expect(find.text('Test Notification'), findsNothing);

      // Restore default
      AppNotification.showToasts = true;
    });

    testWidgets('toggling Haptic Feedback switch tile dispatches UpdateHapticFeedbackEnabledRequested and updates AppHaptics.enabled', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        AppHaptics.enabled = true;
      });

      AppHaptics.enabled = true;
      final fakeBloc = FakePreferencesBloc(
        state: const PreferencesState(hapticFeedbackEnabled: true),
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

      await tester.tap(find.byKey(const Key('haptic_feedback_switch_tile')));
      await tester.pump();

      expect(fakeBloc.lastAddedEvent, isA<UpdateHapticFeedbackEnabledRequested>());
      final event = fakeBloc.lastAddedEvent as UpdateHapticFeedbackEnabledRequested;
      expect(event.hapticFeedbackEnabled, isFalse);
      expect(AppHaptics.enabled, isFalse);
    });
  });
}
