import 'package:equatable/equatable.dart';
import '../../database/database.dart';

/// Base class for all GoalsBloc events.
abstract class GoalsEvent extends Equatable {
  const GoalsEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to load goals and their target versions from the database.
class LoadGoalsRequested extends GoalsEvent {
  final String? templateId;
  const LoadGoalsRequested({this.templateId});

  @override
  List<Object?> get props => [templateId];
}

/// Dispatched to create a new goal with its initial active target version.
class CreateGoalRequested extends GoalsEvent {
  final GoalsCompanion goalCompanion;
  final GoalVersionsCompanion versionCompanion;

  const CreateGoalRequested({
    required this.goalCompanion,
    required this.versionCompanion,
  });

  @override
  List<Object?> get props => [goalCompanion, versionCompanion];
}

/// Dispatched when a target changes ("Update Goal"), creating a new version from [effectiveFrom]
/// and closing the previous active version (or updating in place if same day).
class UpdateGoalTargetRequested extends GoalsEvent {
  final String goalId;
  final DateTime effectiveFrom;
  final double? targetValue;
  final double? minTarget;
  final double? maxTarget;
  final double? startValue;
  final DateTime? targetDate;
  final String? metricsTargetsJson;
  final String? targetCondition;

  const UpdateGoalTargetRequested({
    required this.goalId,
    required this.effectiveFrom,
    required this.targetValue,
    this.minTarget,
    this.maxTarget,
    this.startValue,
    this.targetDate,
    this.metricsTargetsJson,
    this.targetCondition,
  });

  @override
  List<Object?> get props => [
        goalId,
        effectiveFrom,
        targetValue,
        minTarget,
        maxTarget,
        startValue,
        targetDate,
        metricsTargetsJson,
        targetCondition,
      ];
}

/// Dispatched to edit non-breaking goal metadata (title, notes, status, tags, overrides).
class EditGoalMetadataRequested extends GoalsEvent {
  final GoalsCompanion goalCompanion;

  const EditGoalMetadataRequested(this.goalCompanion);

  @override
  List<Object?> get props => [goalCompanion];
}

/// Dispatched for an in-place fix of a specific target version without altering version history.
class EditGoalVersionRequested extends GoalsEvent {
  final String versionId;
  final String goalId;
  final double? targetValue;
  final double? minTarget;
  final double? maxTarget;
  final double? startValue;
  final DateTime? targetDate;
  final DateTime? effectiveFrom;
  final DateTime? effectiveTo;
  final String? metricsTargetsJson;
  final String? targetCondition;

  const EditGoalVersionRequested({
    required this.versionId,
    required this.goalId,
    this.targetValue,
    this.minTarget,
    this.maxTarget,
    this.startValue,
    this.targetDate,
    this.effectiveFrom,
    this.effectiveTo,
    this.metricsTargetsJson,
    this.targetCondition,
  });

  @override
  List<Object?> get props => [
        versionId,
        goalId,
        targetValue,
        minTarget,
        maxTarget,
        startValue,
        targetDate,
        effectiveFrom,
        effectiveTo,
        metricsTargetsJson,
        targetCondition,
      ];
}

/// Dispatched to toggle pause/resume on a goal.
class ToggleGoalPauseRequested extends GoalsEvent {
  final String goalId;

  const ToggleGoalPauseRequested(this.goalId);

  @override
  List<Object?> get props => [goalId];
}

/// Dispatched to archive a goal.
class ArchiveGoalRequested extends GoalsEvent {
  final String goalId;

  const ArchiveGoalRequested(this.goalId);

  @override
  List<Object?> get props => [goalId];
}

/// Dispatched to permanently delete a goal and all its target versions.
class DeleteGoalRequested extends GoalsEvent {
  final String goalId;

  const DeleteGoalRequested(this.goalId);

  @override
  List<Object?> get props => [goalId];
}

/// Dispatched to delete a single target version of a goal.
class DeleteGoalVersionRequested extends GoalsEvent {
  final String versionId;
  final String goalId;

  const DeleteGoalVersionRequested({
    required this.versionId,
    required this.goalId,
  });

  @override
  List<Object?> get props => [versionId, goalId];
}
