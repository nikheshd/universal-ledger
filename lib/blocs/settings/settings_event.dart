import 'package:equatable/equatable.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

/// Request to refresh storage metrics and database stats.
class LoadSettingsRequested extends SettingsEvent {
  const LoadSettingsRequested();
}

/// Request to export a database backup to local device storage.
class ExportBackupRequested extends SettingsEvent {
  final String? destinationPath;
  final Future<String?> Function({required String defaultFileName})? savePickerOverride;

  const ExportBackupRequested({
    this.destinationPath,
    this.savePickerOverride,
  });

  @override
  List<Object?> get props => [destinationPath];
}

/// Request to pick and inspect a candidate backup file prior to confirmation.
class SelectBackupFileForRestoreRequested extends SettingsEvent {
  final String? filePath;
  final Future<String?> Function()? pickFileOverride;

  const SelectBackupFileForRestoreRequested({
    this.filePath,
    this.pickFileOverride,
  });

  @override
  List<Object?> get props => [filePath];
}

/// Request to confirm and execute restoration of the selected backup file.
class ConfirmRestoreBackupRequested extends SettingsEvent {
  final String sourceFilePath;

  const ConfirmRestoreBackupRequested({required this.sourceFilePath});

  @override
  List<Object?> get props => [sourceFilePath];
}

/// Cancels/dismisses the currently inspected candidate backup.
class ClearStagedRestoreRequested extends SettingsEvent {
  const ClearStagedRestoreRequested();
}

/// Request to wipe all local data records (logs, templates, tags, repetitive schedules).
class ClearAllDataRequested extends SettingsEvent {
  const ClearAllDataRequested();
}

/// Clears transient snackbar feedback message from state.
class ClearSettingsFeedbackRequested extends SettingsEvent {
  const ClearSettingsFeedbackRequested();
}
