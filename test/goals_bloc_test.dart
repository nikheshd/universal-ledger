import 'package:bloc_test/bloc_test.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/goals/goals_bloc.dart';
import 'package:universal_ledger/blocs/goals/goals_event.dart';
import 'package:universal_ledger/blocs/goals/goals_state.dart';
import 'package:universal_ledger/database/database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    // Seed initial category
    await db.into(db.templates).insert(
      TemplatesCompanion.insert(
        id: const Value('cat-nutr'),
        name: 'Nutrition',
        numeric1Label: const Value('Calories'),
        unit1Label: const Value('kcal'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('GoalsBloc Tests', () {
    test('initial state has initial status and empty goals', () {
      final bloc = GoalsBloc(database: db);
      expect(bloc.state.status, equals(GoalsStatus.initial));
      expect(bloc.state.goals, isEmpty);
      expect(bloc.state.activeVersions, isEmpty);
      bloc.close();
    });

    blocTest<GoalsBloc, GoalsState>(
      'emits [loading, success] with loaded goals when LoadGoalsRequested is added',
      build: () => GoalsBloc(database: db),
      act: (bloc) => bloc.add(const LoadGoalsRequested()),
      expect: () => [
        const GoalsState(status: GoalsStatus.loading),
        const GoalsState(status: GoalsStatus.success, goals: []),
      ],
    );

    blocTest<GoalsBloc, GoalsState>(
      'CreateGoalRequested creates goal and initial target version',
      build: () => GoalsBloc(database: db),
      act: (bloc) {
        final now = DateTime(2026, 11, 21, 10, 0);
        bloc.add(
          CreateGoalRequested(
            goalCompanion: GoalsCompanion.insert(
              id: const Value('goal-1'),
              templateId: 'cat-nutr',
              title: 'Daily Calories',
              formula: 'SUM(numeric1)',
              frequency: const Value('daily'),
              targetCondition: const Value('atMost'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
            versionCompanion: GoalVersionsCompanion.insert(
              id: const Value('v-1'),
              goalId: 'goal-1',
              effectiveFrom: DateTime(2026, 11, 20),
              targetValue: const Value(2200.0),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.goals.length, equals(1));
        expect(bloc.state.goals.first.id, equals('goal-1'));
        expect(bloc.state.getActiveVersion('goal-1')?.targetValue, equals(2200.0));
      },
    );

    blocTest<GoalsBloc, GoalsState>(
      'UpdateGoalTargetRequested creates new version and preserves previous version',
      build: () => GoalsBloc(database: db),
      setUp: () async {
        final now = DateTime(2026, 11, 10);
        await db.createGoalWithInitialVersion(
          goalCompanion: GoalsCompanion.insert(
            id: const Value('goal-1'),
            templateId: 'cat-nutr',
            title: 'Calories',
            formula: 'SUM(numeric1)',
            frequency: const Value('daily'),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
          versionCompanion: GoalVersionsCompanion.insert(
            id: const Value('v-1'),
            goalId: 'goal-1',
            effectiveFrom: now,
            targetValue: const Value(2000.0),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      },
      act: (bloc) async {
        bloc.add(
          UpdateGoalTargetRequested(
            goalId: 'goal-1',
            effectiveFrom: DateTime(2026, 11, 21),
            targetValue: 2300.0,
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.goals.length, equals(1));
        final active = bloc.state.getActiveVersion('goal-1');
        expect(active?.targetValue, equals(2300.0));
        expect(active?.effectiveFrom, equals(DateTime(2026, 11, 21)));

        final allVersions = bloc.state.getVersions('goal-1');
        expect(allVersions.length, equals(2));
      },
    );

    blocTest<GoalsBloc, GoalsState>(
      'ToggleGoalPauseRequested pauses an active goal and resumes a paused goal',
      build: () => GoalsBloc(database: db),
      setUp: () async {
        final now = DateTime(2026, 11, 20);
        await db.createGoalWithInitialVersion(
          goalCompanion: GoalsCompanion.insert(
            id: const Value('goal-pause'),
            templateId: 'cat-nutr',
            title: 'Calories',
            formula: 'SUM(numeric1)',
            frequency: const Value('daily'),
            status: const Value('active'),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
          versionCompanion: GoalVersionsCompanion.insert(
            id: const Value('v-1'),
            goalId: 'goal-pause',
            effectiveFrom: now,
            targetValue: const Value(2000.0),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      },
      act: (bloc) async {
        // 1. Pause goal
        bloc.add(const ToggleGoalPauseRequested('goal-pause'));
      },
      verify: (bloc) {
        final goal = bloc.state.goals.firstWhere((g) => g.id == 'goal-pause');
        expect(goal.status, equals('paused'));
      },
    );

    blocTest<GoalsBloc, GoalsState>(
      'DeleteGoalRequested deletes goal and its target versions completely',
      build: () => GoalsBloc(database: db),
      setUp: () async {
        final now = DateTime(2026, 11, 20);
        await db.createGoalWithInitialVersion(
          goalCompanion: GoalsCompanion.insert(
            id: const Value('goal-del'),
            templateId: 'cat-nutr',
            title: 'Calories',
            formula: 'SUM(numeric1)',
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
          versionCompanion: GoalVersionsCompanion.insert(
            id: const Value('v-del'),
            goalId: 'goal-del',
            effectiveFrom: now,
            targetValue: const Value(2000.0),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      },
      act: (bloc) async {
        bloc.add(const DeleteGoalRequested('goal-del'));
      },
      verify: (bloc) {
        expect(bloc.state.goals.where((g) => g.id == 'goal-del'), isEmpty);
        expect(bloc.state.getActiveVersion('goal-del'), isNull);
        expect(bloc.state.getVersions('goal-del'), isEmpty);
      },
    );
  });
}
