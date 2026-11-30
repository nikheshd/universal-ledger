import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:drift/drift.dart';
import '../../database/database.dart';
import '../../services/logging/app_logger.dart';
import 'goals_event.dart';
import 'goals_state.dart';

/// Manages reactive state and operations for category goals and target versions.
class GoalsBloc extends Bloc<GoalsEvent, GoalsState> {
  final AppDatabase database;

  GoalsBloc({required this.database}) : super(const GoalsState()) {
    on<LoadGoalsRequested>(_onLoadGoals);
    on<CreateGoalRequested>(_onCreateGoal);
    on<UpdateGoalTargetRequested>(_onUpdateGoalTarget);
    on<EditGoalMetadataRequested>(_onEditGoalMetadata);
    on<EditGoalVersionRequested>(_onEditGoalVersion);
    on<ToggleGoalPauseRequested>(_onToggleGoalPause);
    on<ArchiveGoalRequested>(_onArchiveGoal);
    on<DeleteGoalRequested>(_onDeleteGoal);
    on<DeleteGoalVersionRequested>(_onDeleteGoalVersion);
  }

  /// Helper to fetch all goals, active target versions, and historical versions.
  Future<({
    List<Goal> goals,
    Map<String, GoalVersion> activeVersions,
    Map<String, List<GoalVersion>> versionsByGoalId,
  })> _fetchGoalsData({String? templateId}) async {
    final goals = templateId != null
        ? await database.getGoalsForTemplate(templateId)
        : await database.getAllGoals();

    final activeVersions = <String, GoalVersion>{};
    final versionsByGoalId = <String, List<GoalVersion>>{};

    for (final goal in goals) {
      final versions = await database.getVersionsForGoal(goal.id);
      versionsByGoalId[goal.id] = versions;
      for (final v in versions) {
        if (v.effectiveTo == null) {
          activeVersions[goal.id] = v;
          break;
        }
      }
    }

    return (
      goals: goals,
      activeVersions: activeVersions,
      versionsByGoalId: versionsByGoalId,
    );
  }

  Future<void> _onLoadGoals(
    LoadGoalsRequested event,
    Emitter<GoalsState> emit,
  ) async {
    emit(state.copyWith(status: GoalsStatus.loading));
    try {
      final data = await _fetchGoalsData(templateId: event.templateId);
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onCreateGoal(
    CreateGoalRequested event,
    Emitter<GoalsState> emit,
  ) async {
    try {
      await database.createGoalWithInitialVersion(
        goalCompanion: event.goalCompanion,
        versionCompanion: event.versionCompanion,
      );
      final data = await _fetchGoalsData();
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onUpdateGoalTarget(
    UpdateGoalTargetRequested event,
    Emitter<GoalsState> emit,
  ) async {
    try {
      await database.updateGoalTargetVersion(
        goalId: event.goalId,
        effectiveFrom: event.effectiveFrom,
        targetValue: event.targetValue,
        minTarget: event.minTarget,
        maxTarget: event.maxTarget,
        startValue: event.startValue,
        targetDate: event.targetDate,
        metricsTargetsJson: event.metricsTargetsJson,
        targetCondition: event.targetCondition,
      );
      final data = await _fetchGoalsData();
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onEditGoalMetadata(
    EditGoalMetadataRequested event,
    Emitter<GoalsState> emit,
  ) async {
    try {
      await database.updateGoalMetadata(event.goalCompanion);
      final data = await _fetchGoalsData();
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onEditGoalVersion(
    EditGoalVersionRequested event,
    Emitter<GoalsState> emit,
  ) async {
    try {
      await database.editGoalVersionInPlace(
        versionId: event.versionId,
        targetValue: event.targetValue,
        minTarget: event.minTarget,
        maxTarget: event.maxTarget,
        startValue: event.startValue,
        targetDate: event.targetDate,
        effectiveFrom: event.effectiveFrom,
        effectiveTo: event.effectiveTo,
        metricsTargetsJson: event.metricsTargetsJson,
        targetCondition: event.targetCondition,
      );
      final data = await _fetchGoalsData();
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onToggleGoalPause(
    ToggleGoalPauseRequested event,
    Emitter<GoalsState> emit,
  ) async {
    try {
      final goal = await database.getGoalById(event.goalId);
      if (goal == null) return;

      final isCurrentlyActive = goal.status == 'active';
      final newStatus = isCurrentlyActive ? 'paused' : 'active';
      final now = DateTime.now();

      await database.transaction(() async {
        // 1. Update goal status
        await database.updateGoalMetadata(
          GoalsCompanion(
            id: Value(goal.id),
            status: Value(newStatus),
            updatedAt: Value(now),
          ),
        );

        if (isCurrentlyActive) {
          // Pausing: close active version at end of prior moment
          final active = await database.getActiveVersionForGoal(goal.id);
          if (active != null) {
            final closeTime = now.subtract(const Duration(seconds: 1));
            await database.editGoalVersionInPlace(
              versionId: active.id,
              effectiveTo: closeTime,
            );
          }
        } else {
          // Resuming: re-open a new active version starting today using previous targets
          final versions = await database.getVersionsForGoal(goal.id);
          final lastVersion = versions.isNotEmpty ? versions.first : null;
          await database.createGoalVersion(
            GoalVersionsCompanion.insert(
              goalId: goal.id,
              effectiveFrom: now,
              effectiveTo: const Value(null),
              targetValue: Value(lastVersion?.targetValue),
              minTarget: Value(lastVersion?.minTarget),
              maxTarget: Value(lastVersion?.maxTarget),
              startValue: Value(lastVersion?.startValue),
              targetDate: Value(lastVersion?.targetDate),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
      });

      final data = await _fetchGoalsData();
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onArchiveGoal(
    ArchiveGoalRequested event,
    Emitter<GoalsState> emit,
  ) async {
    try {
      await database.updateGoalMetadata(
        GoalsCompanion(
          id: Value(event.goalId),
          status: const Value('archived'),
          updatedAt: Value(DateTime.now()),
        ),
      );
      final data = await _fetchGoalsData();
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onDeleteGoal(
    DeleteGoalRequested event,
    Emitter<GoalsState> emit,
  ) async {
    try {
      await database.deleteGoal(event.goalId);
      final data = await _fetchGoalsData();
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onDeleteGoalVersion(
    DeleteGoalVersionRequested event,
    Emitter<GoalsState> emit,
  ) async {
    try {
      await database.deleteGoalVersion(event.versionId);
      final data = await _fetchGoalsData();
      emit(state.copyWith(
        status: GoalsStatus.success,
        goals: data.goals,
        activeVersions: data.activeVersions,
        versionsByGoalId: data.versionsByGoalId,
      ));
    } catch (e, st) {
      AppLogger.error('GoalsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        status: GoalsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }
}
