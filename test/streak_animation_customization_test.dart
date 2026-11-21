import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/home/overview_card.dart';
import 'package:universal_ledger/screens/settings/appearance_settings_screen.dart';
import 'package:universal_ledger/services/preferences/preferences_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/heatmap_calculator.dart';
import 'package:universal_ledger/widgets/streak_fire_widget.dart';

class _FakePreferencesBloc extends Fake implements PreferencesBloc {
  PreferencesEvent? lastAddedEvent;
  final _controller = StreamController<PreferencesState>.broadcast();
  @override
  PreferencesState state;

  _FakePreferencesBloc([PreferencesState? initialState])
      : state = initialState ?? const PreferencesState();

  @override
  Stream<PreferencesState> get stream => _controller.stream;

  @override
  void add(PreferencesEvent event) {
    lastAddedEvent = event;
    if (event is UpdateAnimateStreakFireRequested) {
      state = state.copyWith(animateStreakFire: event.animateStreakFire);
    } else if (event is UpdateStreakMediumThresholdRequested) {
      state = state.copyWith(streakMediumThreshold: event.threshold);
    } else if (event is UpdateStreakHighThresholdRequested) {
      state = state.copyWith(streakHighThreshold: event.threshold);
    } else if (event is UpdateStreakLowAnimationRequested) {
      state = state.copyWith(streakLowAnimation: event.animationName);
    } else if (event is UpdateStreakMediumAnimationRequested) {
      state = state.copyWith(streakMediumAnimation: event.animationName);
    } else if (event is UpdateStreakHighAnimationRequested) {
      state = state.copyWith(streakHighAnimation: event.animationName);
    }
    _controller.add(state);
  }

  @override
  Future<void> close() async {
    await _controller.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Streak Animation & Heat Customization Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('PreferencesService persists and retrieves streak thresholds and animations', () async {
      expect(await PreferencesService.getStreakMediumThreshold(), 3);
      expect(await PreferencesService.getStreakHighThreshold(), 7);
      expect(await PreferencesService.getStreakLowAnimation(), 'Calm Flame');
      expect(await PreferencesService.getStreakMediumAnimation(), 'Fire');
      expect(await PreferencesService.getStreakHighAnimation(), 'Soguk Seri Atesi');

      await PreferencesService.setStreakMediumThreshold(5);
      await PreferencesService.setStreakHighThreshold(14);
      await PreferencesService.setStreakLowAnimation('Fire');
      await PreferencesService.setStreakMediumAnimation('Calm Flame');
      await PreferencesService.setStreakHighAnimation('Fire');

      expect(await PreferencesService.getStreakMediumThreshold(), 5);
      expect(await PreferencesService.getStreakHighThreshold(), 14);
      expect(await PreferencesService.getStreakLowAnimation(), 'Fire');
      expect(await PreferencesService.getStreakMediumAnimation(), 'Calm Flame');
      expect(await PreferencesService.getStreakHighAnimation(), 'Fire');

      expect(PreferencesService.getStreakAnimationAssetPath('Calm Flame'), 'assets/animations/Calm Flame.json');
      expect(PreferencesService.getStreakAnimationAssetPath('Fire'), 'assets/animations/Fire.json');
      expect(PreferencesService.getStreakAnimationAssetPath('Soguk Seri Atesi'), 'assets/animations/Soguk Seri Atesi.json');
    });

    test('PreferencesBloc updates streak threshold and animation states on requests', () async {
      final bloc = PreferencesBloc();
      bloc.add(const UpdateStreakMediumThresholdRequested(4));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state.streakMediumThreshold, 4);

      bloc.add(const UpdateStreakHighThresholdRequested(10));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state.streakHighThreshold, 10);

      bloc.add(const UpdateStreakLowAnimationRequested('Fire'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state.streakLowAnimation, 'Fire');

      bloc.add(const UpdateStreakMediumAnimationRequested('Soguk Seri Atesi'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state.streakMediumAnimation, 'Soguk Seri Atesi');

      bloc.add(const UpdateStreakHighAnimationRequested('Calm Flame'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state.streakHighAnimation, 'Calm Flame');
    });

    testWidgets('StreakFireWidget renders static zero for non-positive streak', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StreakFireWidget(streak: 0),
          ),
        ),
      );

      expect(find.byKey(const Key('streak_fire_zero')), findsOneWidget);
    });

    testWidgets('StreakFireWidget renders static fallback with flame emoji in tests', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StreakFireWidget(streak: 1),
                StreakFireWidget(streak: 3),
                StreakFireWidget(streak: 8),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('streak_fire_static')), findsNWidgets(3));
      expect(find.text('🔥'), findsNWidgets(3));
    });

    testWidgets('AppearanceSettingsScreen renders compact single-row Streak thresholds with validation', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeBloc = _FakePreferencesBloc();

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

      // Verify Streak card exists
      expect(find.byKey(const Key('streak_customization_card')), findsOneWidget);
      expect(find.text('Streak Fire Animation'), findsOneWidget);

      // Verify compact single-row threshold inputs and labels (without 'd')
      // Medium's max is 1 lower than High's min (3-6 when high is 7)
      expect(find.text('Medium (3–6)'), findsOneWidget);
      expect(find.text('High (7+)'), findsOneWidget);
      expect(find.byKey(const Key('streak_medium_threshold_input')), findsOneWidget);
      expect(find.byKey(const Key('streak_high_threshold_input')), findsOneWidget);

      // Test validation: enter medium value greater than high (e.g. 8 >= 7)
      await tester.enterText(find.byKey(const Key('streak_medium_threshold_input')), '8');
      await tester.pumpAndSettle();
      expect(find.text('Must be < High (7)'), findsOneWidget);
      expect(fakeBloc.lastAddedEvent, isNull);

      // Enter valid medium threshold (e.g. 5 < 7)
      await tester.enterText(find.byKey(const Key('streak_medium_threshold_input')), '5');
      await tester.pumpAndSettle();
      expect(find.text('Must be < High (7)'), findsNothing);
      expect(fakeBloc.lastAddedEvent, isA<UpdateStreakMediumThresholdRequested>());
      expect((fakeBloc.lastAddedEvent as UpdateStreakMediumThresholdRequested).threshold, 5);

      // Test validation: enter high value less than medium (e.g. 4 <= 5)
      await tester.enterText(find.byKey(const Key('streak_high_threshold_input')), '4');
      await tester.pumpAndSettle();
      expect(find.text('Must be > Medium (5)'), findsOneWidget);

      // Enter valid high threshold (e.g. 10 > 5)
      await tester.enterText(find.byKey(const Key('streak_high_threshold_input')), '10');
      await tester.pumpAndSettle();
      expect(find.text('Must be > Medium (5)'), findsNothing);
      expect(fakeBloc.lastAddedEvent, isA<UpdateStreakHighThresholdRequested>());
      expect((fakeBloc.lastAddedEvent as UpdateStreakHighThresholdRequested).threshold, 10);
    });

    test('HeatmapCalculator calculates daily, weekly, monthly, and yearly streaks accurately', () {
      final now = DateTime(2026, 11, 19, 12, 0); // Thursday

      Log createLog(String id, DateTime dt) => Log(
            id: id,
            templateId: 'tpl-1',
            logTime: dt,
            createdAt: dt,
            updatedAt: dt,
          );

      final logs = [
        // Daily: today (Nov 19) and yesterday (Nov 18) -> streak = 2
        createLog('1', DateTime(2026, 11, 19, 10)),
        createLog('2', DateTime(2026, 11, 18, 14)),
        // Weekly: this week (starts Nov 16), last week (starts Nov 9), and week before (starts Nov 2) -> streak = 3
        createLog('3', DateTime(2026, 11, 10)),
        createLog('4', DateTime(2026, 11, 4)),
        // Monthly: Nov 2026, Oct 2026, Sep 2026, Aug 2026 -> streak = 4
        createLog('5', DateTime(2026, 10, 15)),
        createLog('6', DateTime(2026, 9, 20)),
        createLog('7', DateTime(2026, 8, 5)),
        // Yearly: 2026, 2025 -> streak = 2
        createLog('8', DateTime(2025, 6, 1)),
      ];

      expect(
        HeatmapCalculator.calculateCurrentStreak(logs: logs, referenceDate: now),
        2,
      );
      expect(
        HeatmapCalculator.calculateWeeklyStreak(logs: logs, referenceDate: now),
        3,
      );
      expect(
        HeatmapCalculator.calculateMonthlyStreak(logs: logs, referenceDate: now),
        4,
      );
      expect(
        HeatmapCalculator.calculateYearlyStreak(logs: logs, referenceDate: now),
        2,
      );

      expect(
        HeatmapCalculator.calculateStreakForPeriod(
          period: OverviewPeriod.daily,
          logs: logs,
          referenceDate: now,
        ),
        2,
      );
      expect(
        HeatmapCalculator.calculateStreakForPeriod(
          period: OverviewPeriod.weekly,
          logs: logs,
          referenceDate: now,
        ),
        3,
      );
      expect(
        HeatmapCalculator.calculateStreakForPeriod(
          period: OverviewPeriod.monthly,
          logs: logs,
          referenceDate: now,
        ),
        4,
      );
      expect(
        HeatmapCalculator.calculateStreakForPeriod(
          period: OverviewPeriod.yearly,
          logs: logs,
          referenceDate: now,
        ),
        2,
      );
    });

    testWidgets('HomeOverviewCard changes streak count and bracketed unit based on period', (tester) async {
      final now = DateTime(2026, 11, 19, 12, 0);

      Log createLog(String id, DateTime dt) => Log(
            id: id,
            templateId: 'tpl-1',
            logTime: dt,
            createdAt: dt,
            updatedAt: dt,
          );

      final logs = [
        createLog('1', DateTime(2026, 11, 19, 10)),
        createLog('2', DateTime(2026, 11, 18, 14)),
        createLog('3', DateTime(2026, 11, 10)),
        createLog('4', DateTime(2026, 11, 4)),
      ];

      const tpl = Template(
        id: 'tpl-1',
        name: 'General',
        icon: '📝',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: HomeOverviewCard(
              logs: logs,
              templates: const [tpl],
              templateMap: const {'tpl-1': tpl},
              todayOverride: now,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. By default Daily: label is 'Streak (days)' and count is '2' (without 'd')
      expect(find.text('Streak (days)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('overview_streak_value')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(find.text('2 d'), findsNothing);

      // 2. Switch dropdown to Weekly
      await tester.tap(find.byKey(const Key('overview_period_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly').last);
      await tester.pumpAndSettle();

      expect(find.text('Streak (weeks)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('overview_streak_value')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(find.text('3 d'), findsNothing);

      // 3. Switch dropdown to Monthly
      await tester.tap(find.byKey(const Key('overview_period_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Monthly').last);
      await tester.pumpAndSettle();

      expect(find.text('Streak (months)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('overview_streak_value')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      // 4. Switch dropdown to Yearly
      await tester.tap(find.byKey(const Key('overview_period_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yearly').last);
      await tester.pumpAndSettle();

      expect(find.text('Streak (years)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('overview_streak_value')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('StreakFireWidget static flame sits slightly higher via Transform', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StreakFireWidget(streak: 5, animate: false),
          ),
        ),
      );

      expect(find.byKey(const Key('streak_fire_static')), findsOneWidget);
      final transformFinder = find.descendant(
        of: find.byKey(const Key('streak_fire_static')),
        matching: find.byType(Transform),
      );
      expect(transformFinder, findsOneWidget);
      final Transform transform = tester.widget(transformFinder);
      expect(transform.transform.getTranslation().y, -3.5);
    });
  });
}
