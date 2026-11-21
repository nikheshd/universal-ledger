import 'package:equatable/equatable.dart';

import '../../models/drive_backup_file.dart';

abstract class CloudBackupEvent extends Equatable {
  const CloudBackupEvent();

  @override
  List<Object?> get props => [];
}

/// Fetches the list of backup files stored in Google Drive's appDataFolder.
class LoadCloudBackupsRequested extends CloudBackupEvent {
  const LoadCloudBackupsRequested();
}

/// Takes a snapshot of the active database and uploads it to Google Drive.
class UploadCloudBackupRequested extends CloudBackupEvent {
  const UploadCloudBackupRequested();
}

/// Downloads and restores the selected cloud backup into the active database.
class RestoreCloudBackupRequested extends CloudBackupEvent {
  final DriveBackupFile backup;

  const RestoreCloudBackupRequested({required this.backup});

  @override
  List<Object?> get props => [backup];
}

/// Deletes a cloud backup snapshot from Google Drive.
class DeleteCloudBackupRequested extends CloudBackupEvent {
  final String fileId;

  const DeleteCloudBackupRequested({required this.fileId});

  @override
  List<Object?> get props => [fileId];
}

/// Checks if auto backup is due (every X days), uploads a snapshot,
/// and prunes older backups beyond the configured retention limit Y.
class CheckAutoBackupRequested extends CloudBackupEvent {
  const CheckAutoBackupRequested();
}

/// After Google login, checks if the local app has no data (0 templates & 0 logs).
/// If clean/empty and cloud backups exist, automatically restores the latest one.
class CheckAutoRestoreAfterLoginRequested extends CloudBackupEvent {
  const CheckAutoRestoreAfterLoginRequested();
}

/// Updates auto backup settings (enabled, frequency in days X, and retention limit Y).
class UpdateAutoBackupSettingsRequested extends CloudBackupEvent {
  final bool? enabled;
  final int? frequencyDays;
  final int? maxBackups;

  const UpdateAutoBackupSettingsRequested({
    this.enabled,
    this.frequencyDays,
    this.maxBackups,
  });

  @override
  List<Object?> get props => [enabled, frequencyDays, maxBackups];
}
