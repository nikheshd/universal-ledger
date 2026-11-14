import 'package:equatable/equatable.dart';
import '../../database/database.dart';
import '../../utils/repetition_calculator.dart';

enum RepetitiveLogsStatus { initial, loading, success, failure }

class RepetitiveLogsState extends Equatable {
  final RepetitiveLogsStatus status;
  final List<RepetitiveLog> repetitiveLogs;
  final String? errorMessage;

  const RepetitiveLogsState({
    this.status = RepetitiveLogsStatus.initial,
    this.repetitiveLogs = const [],
    this.errorMessage,
  });

  /// All active repetitive schedules.
  List<RepetitiveLog> get activeRepetitiveLogs =>
      repetitiveLogs.where((r) => r.isActive).toList();

  /// Schedulers due today or overdue.
  List<RepetitiveLog> get dueRepetitiveLogs =>
      activeRepetitiveLogs.where((r) => RepetitionCalculator.isDue(r.nextDueDate)).toList();

  /// Future upcoming schedules that are not yet due today.
  List<RepetitiveLog> get upcomingRepetitiveLogs =>
      activeRepetitiveLogs.where((r) => !RepetitionCalculator.isDue(r.nextDueDate)).toList();

  RepetitiveLogsState copyWith({
    RepetitiveLogsStatus? status,
    List<RepetitiveLog>? repetitiveLogs,
    String? errorMessage,
  }) {
    return RepetitiveLogsState(
      status: status ?? this.status,
      repetitiveLogs: repetitiveLogs ?? this.repetitiveLogs,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, repetitiveLogs, errorMessage];
}

