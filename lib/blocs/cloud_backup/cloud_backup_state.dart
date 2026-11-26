import 'package:equatable/equatable.dart';

import '../../models/drive_backup_file.dart';
import '../../services/backup/local_backup_service.dart';

abstract class CloudBackupState extends Equatable {
  final bool? rawAutoBackupEnabled;
  final int? rawAutoBackupFrequencyDays;
  final int? rawMaxCloudBackups;
  final bool needsDriveReauth;

  const CloudBackupState({
    this.rawAutoBackupEnabled,
    this.rawAutoBackupFrequencyDays,
    this.rawMaxCloudBackups,
    this.needsDriveReauth = false,
  });

  bool get autoBackupEnabled => rawAutoBackupEnabled ?? true;
  int get autoBackupFrequencyDays => rawAutoBackupFrequencyDays ?? 7;
  int get maxCloudBackups => rawMaxCloudBackups ?? 5;

  @override
  List<Object?> get props => [
        autoBackupEnabled,
        autoBackupFrequencyDays,
        maxCloudBackups,
        needsDriveReauth,
      ];
}

/// Initial state before any cloud backup query.
class CloudBackupInitial extends CloudBackupState {
  const CloudBackupInitial();
}

/// An async cloud operation is currently underway.
class CloudBackupLoading extends CloudBackupState {
  final String operation;

  const CloudBackupLoading({
    required this.operation,
    bool? autoBackupEnabled,
    int? autoBackupFrequencyDays,
    int? maxCloudBackups,
    super.needsDriveReauth,
  }) : super(
          rawAutoBackupEnabled: autoBackupEnabled,
          rawAutoBackupFrequencyDays: autoBackupFrequencyDays,
          rawMaxCloudBackups: maxCloudBackups,
        );

  @override
  List<Object?> get props => [
        operation,
        autoBackupEnabled,
        autoBackupFrequencyDays,
        maxCloudBackups,
        needsDriveReauth,
      ];
}

/// Cloud backups loaded or modified successfully.
class CloudBackupLoaded extends CloudBackupState {
  final List<DriveBackupFile> backups;
  final DateTime? lastBackupTime;
  final String? successMessage;
  final RestoreResult? restoreResult;

  const CloudBackupLoaded({
    required this.backups,
    this.lastBackupTime,
    this.successMessage,
    this.restoreResult,
    bool? autoBackupEnabled,
    int? autoBackupFrequencyDays,
    int? maxCloudBackups,
    super.needsDriveReauth,
  }) : super(
          rawAutoBackupEnabled: autoBackupEnabled,
          rawAutoBackupFrequencyDays: autoBackupFrequencyDays,
          rawMaxCloudBackups: maxCloudBackups,
        );

  @override
  List<Object?> get props => [
        backups,
        lastBackupTime,
        successMessage,
        restoreResult,
        autoBackupEnabled,
        autoBackupFrequencyDays,
        maxCloudBackups,
        needsDriveReauth,
      ];
}

/// A cloud operation failed.
class CloudBackupError extends CloudBackupState {
  final String message;
  final List<DriveBackupFile> cachedBackups;

  const CloudBackupError({
    required this.message,
    this.cachedBackups = const [],
    bool? autoBackupEnabled,
    int? autoBackupFrequencyDays,
    int? maxCloudBackups,
    super.needsDriveReauth,
  }) : super(
          rawAutoBackupEnabled: autoBackupEnabled,
          rawAutoBackupFrequencyDays: autoBackupFrequencyDays,
          rawMaxCloudBackups: maxCloudBackups,
        );

  @override
  List<Object?> get props => [
        message,
        cachedBackups,
        autoBackupEnabled,
        autoBackupFrequencyDays,
        maxCloudBackups,
        needsDriveReauth,
      ];
}
