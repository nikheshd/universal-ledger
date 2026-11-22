import 'package:equatable/equatable.dart';
import '../../database/database.dart';

/// Status of goals data loading and operations.
enum GoalsStatus { initial, loading, success, failure }

/// State representation for goals and active/historical target versions.
class GoalsState extends Equatable {
  final GoalsStatus status;
  final List<Goal> goals;
  final Map<String, GoalVersion> activeVersions;
  final Map<String, List<GoalVersion>> versionsByGoalId;
  final String? errorMessage;

  const GoalsState({
    this.status = GoalsStatus.initial,
    this.goals = const [],
    this.activeVersions = const {},
    this.versionsByGoalId = const {},
    this.errorMessage,
  });

  /// All active goals (not paused or archived).
  List<Goal> get activeGoals => goals.where((g) => g.status == 'active').toList();

  /// Goals filtered for a specific template/category.
  List<Goal> goalsForTemplate(String templateId) =>
      goals.where((g) => g.templateId == templateId).toList();

  /// Active goals filtered for a specific template/category.
  List<Goal> activeGoalsForTemplate(String templateId) =>
      goals.where((g) => g.templateId == templateId && g.status == 'active').toList();

  /// Gets the active target version for a specific goal.
  GoalVersion? getActiveVersion(String goalId) => activeVersions[goalId];

  /// Gets all historical target versions for a specific goal.
  List<GoalVersion> getVersions(String goalId) => versionsByGoalId[goalId] ?? const [];

  GoalsState copyWith({
    GoalsStatus? status,
    List<Goal>? goals,
    Map<String, GoalVersion>? activeVersions,
    Map<String, List<GoalVersion>>? versionsByGoalId,
    String? errorMessage,
  }) {
    return GoalsState(
      status: status ?? this.status,
      goals: goals ?? this.goals,
      activeVersions: activeVersions ?? this.activeVersions,
      versionsByGoalId: versionsByGoalId ?? this.versionsByGoalId,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        goals,
        activeVersions,
        versionsByGoalId,
        errorMessage,
      ];
}
