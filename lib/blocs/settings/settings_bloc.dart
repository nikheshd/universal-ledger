import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../database/database.dart';
import '../../services/backup/local_backup_service.dart';
import '../../services/logging/app_logger.dart';
import '../goals/goals_bloc.dart';
import '../goals/goals_event.dart';
import '../logs/logs_bloc.dart';
import '../logs/logs_event.dart';
import '../preferences/preferences_bloc.dart';
import '../repetitive_logs/repetitive_logs_bloc.dart';
import '../repetitive_logs/repetitive_logs_event.dart';
import '../tags/tags_bloc.dart';
import '../templates/templates_bloc.dart';
import '../templates/templates_event.dart';
import 'settings_event.dart';
import 'settings_state.dart';

export 'settings_event.dart';
export 'settings_state.dart';

/// BLoC managing settings, database statistics, and local backup/restore workflows.
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final AppDatabase database;
  final TemplatesBloc? templatesBloc;
  final LogsBloc? logsBloc;
  final TagsBloc? tagsBloc;
  final RepetitiveLogsBloc? repetitiveLogsBloc;
  final PreferencesBloc? preferencesBloc;
  final GoalsBloc? goalsBloc;

  SettingsBloc({
    required this.database,
    this.templatesBloc,
    this.logsBloc,
    this.tagsBloc,
    this.repetitiveLogsBloc,
    this.preferencesBloc,
    this.goalsBloc,
  }) : super(const SettingsState()) {
    on<LoadSettingsRequested>(_onLoadSettingsRequested);
    on<ExportBackupRequested>(_onExportBackupRequested);
    on<SelectBackupFileForRestoreRequested>(_onSelectBackupFileForRestoreRequested);
    on<ConfirmRestoreBackupRequested>(_onConfirmRestoreBackupRequested);
    on<ClearStagedRestoreRequested>(_onClearStagedRestoreRequested);
    on<ClearAllDataRequested>(_onClearAllDataRequested);
    on<ClearSettingsFeedbackRequested>(_onClearSettingsFeedbackRequested);
  }

  Future<void> _onLoadSettingsRequested(
    LoadSettingsRequested event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isLoadingStats: true));
    try {
      final stats = await LocalBackupService.getDatabaseStats(database);
      emit(state.copyWith(
        stats: stats,
        isLoadingStats: false,
      ));
    } catch (e, st) {
      AppLogger.error('SettingsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        isLoadingStats: false,
        feedbackMessage: 'Failed to load storage statistics: $e',
        isError: true,
      ));
    }
  }

  Future<void> _onExportBackupRequested(
    ExportBackupRequested event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isExporting: true));
    try {
      final result = await LocalBackupService.exportBackup(
        db: database,
        explicitDestinationPath: event.destinationPath,
        savePickerOverride: event.savePickerOverride,
      );

      if (result != null) {
        final updatedStats = await LocalBackupService.getDatabaseStats(database);
        emit(state.copyWith(
          isExporting: false,
          stats: updatedStats,
          lastExportedBackup: result,
          feedbackMessage: 'Backup saved locally',
          isError: false,
        ));
      } else {
        // User canceled file dialog
        emit(state.copyWith(isExporting: false));
      }
    } catch (e, st) {
      AppLogger.error('SettingsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        isExporting: false,
        feedbackMessage: 'Failed to export backup: $e',
        isError: true,
      ));
    }
  }

  Future<void> _onSelectBackupFileForRestoreRequested(
    SelectBackupFileForRestoreRequested event,
    Emitter<SettingsState> emit,
  ) async {
    String? selectedPath = event.filePath;

    if (selectedPath == null) {
      if (event.pickFileOverride != null) {
        selectedPath = await event.pickFileOverride!();
      } else {
        try {
          final res = await FilePicker.pickFile(
            type: FileType.custom,
            allowedExtensions: ['sqlite', 'db'],
          );
          if (res != null && res.path != null) {
            selectedPath = res.path;
          }
        } catch (e, st) {
      AppLogger.error('SettingsBloc', 'Operation failed', e, st);
          emit(state.copyWith(
            feedbackMessage: 'Failed to open file picker: $e',
            isError: true,
          ));
          return;
        }
      }
    }

    if (selectedPath == null) return;

    final metadata = LocalBackupService.inspectBackupFile(selectedPath);
    if (metadata.isValid) {
      emit(state.copyWith(
        stagedBackup: metadata,
        clearFeedback: true,
      ));
    } else {
      emit(state.copyWith(
        feedbackMessage: metadata.errorMessage ?? 'Invalid backup file selected.',
        isError: true,
      ));
    }
  }

  Future<void> _onConfirmRestoreBackupRequested(
    ConfirmRestoreBackupRequested event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isRestoring: true));
    try {
      final result = await LocalBackupService.restoreBackup(
        db: database,
        sourceBackupPath: event.sourceFilePath,
      );

      if (result.isSuccess) {
        final newStats = await LocalBackupService.getDatabaseStats(database);

        // Notify and refresh other Blocs with the newly restored database records
        templatesBloc?.add(LoadTemplatesRequested());
        logsBloc?.add(const LoadLogsRequested());
        tagsBloc?.add(const LoadTagsRequested());
        repetitiveLogsBloc?.add(const LoadRepetitiveLogsRequested());
        preferencesBloc?.add(const LoadPreferencesRequested());
        goalsBloc?.add(const LoadGoalsRequested());

        emit(state.copyWith(
          isRestoring: false,
          clearStagedBackup: true,
          stats: newStats,
          safetyBackupPath: result.safetyBackupPath,
          feedbackMessage: 'Backup restored',
          isError: false,
        ));
      } else {
        emit(state.copyWith(
          isRestoring: false,
          feedbackMessage: result.errorMessage ?? 'Restore failed',
          isError: true,
        ));
      }
    } catch (e, st) {
      AppLogger.error('SettingsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        isRestoring: false,
        feedbackMessage: 'Restore failed: $e',
        isError: true,
      ));
    }
  }

  Future<void> _onClearAllDataRequested(
    ClearAllDataRequested event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isClearing: true));
    try {
      await LocalBackupService.clearAllData(database);

      // Notify and refresh other Blocs with the emptied database
      templatesBloc?.add(LoadTemplatesRequested());
      logsBloc?.add(const LoadLogsRequested());
      tagsBloc?.add(const LoadTagsRequested());
      repetitiveLogsBloc?.add(const LoadRepetitiveLogsRequested());
      preferencesBloc?.add(const LoadPreferencesRequested());
      goalsBloc?.add(const LoadGoalsRequested());

      final updatedStats = await LocalBackupService.getDatabaseStats(database);
      emit(state.copyWith(
        isClearing: false,
        stats: updatedStats,
        feedbackMessage: 'All data cleared',
        isError: false,
      ));
    } catch (e, st) {
      AppLogger.error('SettingsBloc', 'Operation failed', e, st);
      emit(state.copyWith(
        isClearing: false,
        feedbackMessage: 'Failed to clear data: $e',
        isError: true,
      ));
    }
  }

  void _onClearStagedRestoreRequested(
    ClearStagedRestoreRequested event,
    Emitter<SettingsState> emit,
  ) {
    emit(state.copyWith(clearStagedBackup: true));
  }

  void _onClearSettingsFeedbackRequested(
    ClearSettingsFeedbackRequested event,
    Emitter<SettingsState> emit,
  ) {
    emit(state.copyWith(clearFeedback: true));
  }
}
