import 'package:equatable/equatable.dart';
import 'package:universal_ledger/database/database.dart';

enum LogsStatus { initial, loading, success, failure }

class LogsState extends Equatable {
  final LogsStatus status;
  final List<Log> logs;
  final List<ScheduledLog> scheduledLogs;
  final String? error;

  const LogsState({
    this.status = LogsStatus.initial,
    this.logs = const [],
    this.scheduledLogs = const [],
    this.error,
  });

  LogsState copyWith({
    LogsStatus? status,
    List<Log>? logs,
    List<ScheduledLog>? scheduledLogs,
    String? error,
  }) {
    return LogsState(
      status: status ?? this.status,
      logs: logs ?? this.logs,
      scheduledLogs: scheduledLogs ?? this.scheduledLogs,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [status, logs, scheduledLogs, error];
}
