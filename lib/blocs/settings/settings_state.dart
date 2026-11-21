import 'package:equatable/equatable.dart';
import '../../services/backup/local_backup_service.dart';

class SettingsState extends Equatable {
  final LocalDatabaseStats? stats;
  final bool isLoadingStats;
  final bool isExporting;
  final bool isRestoring;
  final bool isClearing;
  final LocalBackupMetadata? stagedBackup;
  final LocalBackupMetadata? lastExportedBackup;
  final String? safetyBackupPath;
  final String? feedbackMessage;
  final bool isError;

  const SettingsState({
    this.stats,
    this.isLoadingStats = false,
    this.isExporting = false,
    this.isRestoring = false,
    this.isClearing = false,
    this.stagedBackup,
    this.lastExportedBackup,
    this.safetyBackupPath,
    this.feedbackMessage,
    this.isError = false,
  });

  SettingsState copyWith({
    LocalDatabaseStats? stats,
    bool? isLoadingStats,
    bool? isExporting,
    bool? isRestoring,
    bool? isClearing,
    LocalBackupMetadata? stagedBackup,
    bool clearStagedBackup = false,
    LocalBackupMetadata? lastExportedBackup,
    String? safetyBackupPath,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isError,
  }) {
    return SettingsState(
      stats: stats ?? this.stats,
      isLoadingStats: isLoadingStats ?? this.isLoadingStats,
      isExporting: isExporting ?? this.isExporting,
      isRestoring: isRestoring ?? this.isRestoring,
      isClearing: isClearing ?? this.isClearing,
      stagedBackup: clearStagedBackup ? null : (stagedBackup ?? this.stagedBackup),
      lastExportedBackup: lastExportedBackup ?? this.lastExportedBackup,
      safetyBackupPath: safetyBackupPath ?? this.safetyBackupPath,
      feedbackMessage: clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      isError: isError ?? this.isError,
    );
  }

  @override
  List<Object?> get props => [
        stats,
        isLoadingStats,
        isExporting,
        isRestoring,
        isClearing,
        stagedBackup,
        lastExportedBackup,
        safetyBackupPath,
        feedbackMessage,
        isError,
      ];
}
