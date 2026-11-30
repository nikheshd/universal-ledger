import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../database/database.dart';
import '../../models/drive_backup_file.dart';
import '../../services/auth/drive_token_service.dart';
import '../../services/backup/auto_backup_scheduler.dart';
import '../../services/backup/google_drive_backup_service.dart';
import '../../services/backup/local_backup_service.dart';
import '../../services/logging/app_logger.dart';
import '../../services/preferences/preferences_service.dart';
import '../auth/auth_bloc.dart';
import '../auth/auth_state.dart';
import '../goals/goals_bloc.dart';
import '../goals/goals_event.dart';
import '../logs/logs_bloc.dart';
import '../logs/logs_event.dart';
import '../preferences/preferences_bloc.dart';
import '../repetitive_logs/repetitive_logs_bloc.dart';
import '../repetitive_logs/repetitive_logs_event.dart';
import '../settings/settings_bloc.dart';
import '../tags/tags_bloc.dart';
import '../templates/templates_bloc.dart';
import '../templates/templates_event.dart';
import 'cloud_backup_event.dart';
import 'cloud_backup_state.dart';

export 'cloud_backup_event.dart';
export 'cloud_backup_state.dart';

class CloudBackupBloc extends Bloc<CloudBackupEvent, CloudBackupState> {
  final GoogleDriveBackupService driveBackupService;
  final AppDatabase database;
  final TemplatesBloc? templatesBloc;
  final LogsBloc? logsBloc;
  final TagsBloc? tagsBloc;
  final RepetitiveLogsBloc? repetitiveLogsBloc;
  final PreferencesBloc? preferencesBloc;
  final SettingsBloc? settingsBloc;
  final AuthBloc? authBloc;
  final GoalsBloc? goalsBloc;
  StreamSubscription<AuthState>? _authSubscription;
  String? _lastAutoRestoredBackupId;

  CloudBackupBloc({
    required this.driveBackupService,
    required this.database,
    this.templatesBloc,
    this.logsBloc,
    this.tagsBloc,
    this.repetitiveLogsBloc,
    this.preferencesBloc,
    this.settingsBloc,
    this.authBloc,
    this.goalsBloc,
  }) : super(const CloudBackupInitial()) {
    on<LoadCloudBackupsRequested>(_onLoadCloudBackupsRequested);
    on<UploadCloudBackupRequested>(_onUploadCloudBackupRequested);
    on<RestoreCloudBackupRequested>(_onRestoreCloudBackupRequested);
    on<DeleteCloudBackupRequested>(_onDeleteCloudBackupRequested);
    on<CheckAutoBackupRequested>(_onCheckAutoBackupRequested);
    on<CheckAutoRestoreAfterLoginRequested>(_onCheckAutoRestoreAfterLoginRequested);
    on<UpdateAutoBackupSettingsRequested>(_onUpdateAutoBackupSettingsRequested);

    if (authBloc != null) {
      if (authBloc!.state is Authenticated) {
        add(const CheckAutoRestoreAfterLoginRequested());
      }
      _authSubscription = authBloc!.stream.listen((authState) {
        if (authState is Authenticated) {
          add(const CheckAutoRestoreAfterLoginRequested());
        }
      });
    }
  }

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    return super.close();
  }

  List<DriveBackupFile> _currentBackups() {
    final s = state;
    if (s is CloudBackupLoaded) return s.backups;
    if (s is CloudBackupError) return s.cachedBackups;
    return [];
  }

  DateTime? _latestBackupTime(List<DriveBackupFile> backups) {
    if (backups.isEmpty) return null;
    return backups.first.createdAt;
  }

  Future<void> _onLoadCloudBackupsRequested(
    LoadCloudBackupsRequested event,
    Emitter<CloudBackupState> emit,
  ) async {
    emit(
      CloudBackupLoading(
        operation: 'Checking Google Drive backups...',
        autoBackupEnabled: state.autoBackupEnabled,
        autoBackupFrequencyDays: state.autoBackupFrequencyDays,
        maxCloudBackups: state.maxCloudBackups,
      ),
    );
    try {
      final backups = await driveBackupService.listBackups(allowInteractive: true);
      final enabled = await PreferencesService.getAutoBackupEnabled();
      final freq = await PreferencesService.getAutoBackupFrequencyDays();
      final maxB = await PreferencesService.getMaxCloudBackups();

      emit(
        CloudBackupLoaded(
          backups: backups,
          lastBackupTime: _latestBackupTime(backups),
          autoBackupEnabled: enabled,
          autoBackupFrequencyDays: freq,
          maxCloudBackups: maxB,
          needsDriveReauth: false,
        ),
      );
    } on DriveReauthRequiredException catch (e) {
      AppLogger.warn('CloudBackupBloc', 'Load backups requires Drive reauth', e);
      emit(
        CloudBackupError(
          message: e.message,
          cachedBackups: _currentBackups(),
          autoBackupEnabled: state.autoBackupEnabled,
          autoBackupFrequencyDays: state.autoBackupFrequencyDays,
          maxCloudBackups: state.maxCloudBackups,
          needsDriveReauth: true,
        ),
      );
    } catch (e, st) {
      AppLogger.error('CloudBackupBloc', 'Failed to query Google Drive backups', e, st);
      emit(
        CloudBackupError(
          message: 'Failed to query Google Drive: $e',
          cachedBackups: _currentBackups(),
          autoBackupEnabled: state.autoBackupEnabled,
          autoBackupFrequencyDays: state.autoBackupFrequencyDays,
          maxCloudBackups: state.maxCloudBackups,
        ),
      );
    }
  }

  Future<void> _onUploadCloudBackupRequested(
    UploadCloudBackupRequested event,
    Emitter<CloudBackupState> emit,
  ) async {
    final previousBackups = _currentBackups();
    emit(
      CloudBackupLoading(
        operation: 'Uploading backup to Google Drive...',
        autoBackupEnabled: state.autoBackupEnabled,
        autoBackupFrequencyDays: state.autoBackupFrequencyDays,
        maxCloudBackups: state.maxCloudBackups,
      ),
    );
    try {
      final newBackup = await driveBackupService.uploadBackup(
        db: database,
        allowInteractive: true,
      );

      // Auto-prune older backups beyond max limit
      final maxBackups = await PreferencesService.getMaxCloudBackups();
      await driveBackupService.pruneBackups(
        maxBackupsToKeep: maxBackups,
        allowInteractive: true,
      );
      await PreferencesService.setLastAutoBackupTime(DateTime.now());

      final updatedBackups = await driveBackupService.listBackups(allowInteractive: true);
      final enabled = await PreferencesService.getAutoBackupEnabled();
      final freq = await PreferencesService.getAutoBackupFrequencyDays();

      emit(
        CloudBackupLoaded(
          backups: updatedBackups,
          lastBackupTime: newBackup.createdAt,
          successMessage: 'Backup uploaded to cloud',
          autoBackupEnabled: enabled,
          autoBackupFrequencyDays: freq,
          maxCloudBackups: maxBackups,
          needsDriveReauth: false,
        ),
      );
    } on DriveReauthRequiredException catch (e) {
      AppLogger.warn('CloudBackupBloc', 'Upload backup requires Drive reauth', e);
      emit(
        CloudBackupError(
          message: e.message,
          cachedBackups: previousBackups,
          autoBackupEnabled: state.autoBackupEnabled,
          autoBackupFrequencyDays: state.autoBackupFrequencyDays,
          maxCloudBackups: state.maxCloudBackups,
          needsDriveReauth: true,
        ),
      );
    } catch (e, st) {
      AppLogger.error('CloudBackupBloc', 'Cloud backup upload failed', e, st);
      emit(
        CloudBackupError(
          message: 'Cloud backup upload failed: $e',
          cachedBackups: previousBackups,
          autoBackupEnabled: state.autoBackupEnabled,
          autoBackupFrequencyDays: state.autoBackupFrequencyDays,
          maxCloudBackups: state.maxCloudBackups,
        ),
      );
    }
  }

  Future<void> _onRestoreCloudBackupRequested(
    RestoreCloudBackupRequested event,
    Emitter<CloudBackupState> emit,
  ) async {
    final currentBackups = _currentBackups();
    emit(
      CloudBackupLoading(
        operation: 'Restoring backup "${event.backup.name}"...',
        autoBackupEnabled: state.autoBackupEnabled,
        autoBackupFrequencyDays: state.autoBackupFrequencyDays,
        maxCloudBackups: state.maxCloudBackups,
      ),
    );
    try {
      final result = await driveBackupService.restoreBackup(
        fileId: event.backup.id,
        db: database,
        allowInteractive: true,
      );

      if (result.isSuccess) {
        // Refresh local blocs so UI is updated across the app immediately
        templatesBloc?.add(LoadTemplatesRequested());
        logsBloc?.add(const LoadLogsRequested());
        tagsBloc?.add(const LoadTagsRequested());
        repetitiveLogsBloc?.add(const LoadRepetitiveLogsRequested());
        preferencesBloc?.add(const LoadPreferencesRequested());
        settingsBloc?.add(const LoadSettingsRequested());
        goalsBloc?.add(const LoadGoalsRequested());

        final enabled = await PreferencesService.getAutoBackupEnabled();
        final freq = await PreferencesService.getAutoBackupFrequencyDays();
        final maxB = await PreferencesService.getMaxCloudBackups();

        emit(
          CloudBackupLoaded(
            backups: currentBackups,
            lastBackupTime: _latestBackupTime(currentBackups),
            successMessage: 'Backup restored',
            restoreResult: result,
            autoBackupEnabled: enabled,
            autoBackupFrequencyDays: freq,
            maxCloudBackups: maxB,
            needsDriveReauth: false,
          ),
        );
      } else {
        emit(
          CloudBackupError(
            message: result.errorMessage ?? 'Restore failed.',
            cachedBackups: currentBackups,
            autoBackupEnabled: state.autoBackupEnabled,
            autoBackupFrequencyDays: state.autoBackupFrequencyDays,
            maxCloudBackups: state.maxCloudBackups,
          ),
        );
      }
    } catch (e) {
      emit(
        CloudBackupError(
          message: 'Failed to restore cloud backup: $e',
          cachedBackups: currentBackups,
          autoBackupEnabled: state.autoBackupEnabled,
          autoBackupFrequencyDays: state.autoBackupFrequencyDays,
          maxCloudBackups: state.maxCloudBackups,
        ),
      );
    }
  }

  Future<void> _onDeleteCloudBackupRequested(
    DeleteCloudBackupRequested event,
    Emitter<CloudBackupState> emit,
  ) async {
    final currentBackups = _currentBackups();
    emit(
      CloudBackupLoading(
        operation: 'Deleting cloud backup...',
        autoBackupEnabled: state.autoBackupEnabled,
        autoBackupFrequencyDays: state.autoBackupFrequencyDays,
        maxCloudBackups: state.maxCloudBackups,
      ),
    );
    try {
      await driveBackupService.deleteBackup(
        fileId: event.fileId,
        allowInteractive: true,
      );
      final updated = currentBackups.where((b) => b.id != event.fileId).toList();
      final enabled = await PreferencesService.getAutoBackupEnabled();
      final freq = await PreferencesService.getAutoBackupFrequencyDays();
      final maxB = await PreferencesService.getMaxCloudBackups();

      emit(
        CloudBackupLoaded(
          backups: updated,
          lastBackupTime: _latestBackupTime(updated),
          successMessage: 'Backup deleted',
          autoBackupEnabled: enabled,
          autoBackupFrequencyDays: freq,
          maxCloudBackups: maxB,
          needsDriveReauth: false,
        ),
      );
    } catch (e) {
      emit(
        CloudBackupError(
          message: 'Failed to delete cloud backup: $e',
          cachedBackups: currentBackups,
          autoBackupEnabled: state.autoBackupEnabled,
          autoBackupFrequencyDays: state.autoBackupFrequencyDays,
          maxCloudBackups: state.maxCloudBackups,
        ),
      );
    }
  }

  Future<void> _onCheckAutoBackupRequested(
    CheckAutoBackupRequested event,
    Emitter<CloudBackupState> emit,
  ) async {
    try {
      final user = driveBackupService.authService.currentUser ??
          await driveBackupService.authService.checkCurrentUser();
      if (user == null) return;

      final enabled = await PreferencesService.getAutoBackupEnabled();
      if (!enabled) return;

      final freq = await PreferencesService.getAutoBackupFrequencyDays();
      final lastTime = await PreferencesService.getLastAutoBackupTime();
      final now = DateTime.now();

      final bool isDue = AutoBackupScheduler.isBackupDue(
        lastBackupTime: lastTime,
        frequencyDays: freq,
        now: now,
      );
      if (!isDue) return;

      // Execute auto backup silently (never triggers interactive sign-in popup)
      final newBackup = await driveBackupService.uploadBackup(
        db: database,
        allowInteractive: false,
      );
      final maxBackups = await PreferencesService.getMaxCloudBackups();
      await driveBackupService.pruneBackups(
        maxBackupsToKeep: maxBackups,
        allowInteractive: false,
      );
      await PreferencesService.setLastAutoBackupTime(now);

      final updatedBackups = await driveBackupService.listBackups(allowInteractive: false);
      emit(
        CloudBackupLoaded(
          backups: updatedBackups,
          lastBackupTime: newBackup.createdAt,
          successMessage: 'Cloud backup synced',
          autoBackupEnabled: enabled,
          autoBackupFrequencyDays: freq,
          maxCloudBackups: maxBackups,
          needsDriveReauth: false,
        ),
      );
    } on DriveReauthRequiredException catch (e) {
      AppLogger.warn('CloudBackupBloc', 'Silent auto backup skipped (re-auth needed)', e);
      final enabled = await PreferencesService.getAutoBackupEnabled();
      final freq = await PreferencesService.getAutoBackupFrequencyDays();
      final maxB = await PreferencesService.getMaxCloudBackups();
      emit(
        CloudBackupLoaded(
          backups: _currentBackups(),
          lastBackupTime: _latestBackupTime(_currentBackups()),
          autoBackupEnabled: enabled,
          autoBackupFrequencyDays: freq,
          maxCloudBackups: maxB,
          needsDriveReauth: true,
        ),
      );
    } catch (e, st) {
      AppLogger.warn('CloudBackupBloc', 'Silent auto backup notice: $e');
      AppLogger.debug('CloudBackupBloc', st.toString().split('\n').take(4).join(' | '));
    }
  }

  Future<void> _onCheckAutoRestoreAfterLoginRequested(
    CheckAutoRestoreAfterLoginRequested event,
    Emitter<CloudBackupState> emit,
  ) async {
    final enabled = await PreferencesService.getAutoBackupEnabled();
    final freq = await PreferencesService.getAutoBackupFrequencyDays();
    final maxB = await PreferencesService.getMaxCloudBackups();

    try {
      // 1. Inspect local database
      final stats = await LocalBackupService.getDatabaseStats(database);
      final bool isLocalEmpty = (stats.logCount == 0 && stats.repetitiveLogCount == 0);

      // 2. Skip querying Google Drive on startup when local data already exists
      //    to avoid unnecessary Cloud Function token refreshes on every app open.
      if (!isLocalEmpty) {
        final cached = _currentBackups();
        final lastBackupTime =
            _latestBackupTime(cached) ?? await PreferencesService.getLastAutoBackupTime();
        emit(
          CloudBackupLoaded(
            backups: cached,
            lastBackupTime: lastBackupTime,
            autoBackupEnabled: enabled,
            autoBackupFrequencyDays: freq,
            maxCloudBackups: maxB,
            needsDriveReauth: false,
          ),
        );
        add(const CheckAutoBackupRequested());
        return;
      }

      // 3. Local database is empty — fetch cloud backups silently and auto-restore if present
      final backups = await driveBackupService.listBackups(allowInteractive: false);

      if (backups.isNotEmpty) {
        final latestBackup = backups.first;
        if (_lastAutoRestoredBackupId != latestBackup.id) {
          _lastAutoRestoredBackupId = latestBackup.id;

          emit(
            CloudBackupLoading(
              operation: 'Restoring latest cloud backup...',
              autoBackupEnabled: enabled,
              autoBackupFrequencyDays: freq,
              maxCloudBackups: maxB,
            ),
          );

          final result = await driveBackupService.restoreBackup(
            fileId: latestBackup.id,
            db: database,
            allowInteractive: false,
          );

          if (result.isSuccess) {
            templatesBloc?.add(LoadTemplatesRequested());
            logsBloc?.add(const LoadLogsRequested());
            tagsBloc?.add(const LoadTagsRequested());
            repetitiveLogsBloc?.add(const LoadRepetitiveLogsRequested());
            goalsBloc?.add(const LoadGoalsRequested());
            preferencesBloc?.add(const LoadPreferencesRequested());
            settingsBloc?.add(const LoadSettingsRequested());

            emit(
              CloudBackupLoaded(
                backups: backups,
                lastBackupTime: latestBackup.createdAt,
                successMessage: 'Restored from cloud backup',
                restoreResult: result,
                autoBackupEnabled: enabled,
                autoBackupFrequencyDays: freq,
                maxCloudBackups: maxB,
                needsDriveReauth: false,
              ),
            );
            return;
          }
        }
      }

      // If local data exists or cloud is empty, simply load backups
      emit(
        CloudBackupLoaded(
          backups: backups,
          lastBackupTime: _latestBackupTime(backups),
          autoBackupEnabled: enabled,
          autoBackupFrequencyDays: freq,
          maxCloudBackups: maxB,
          needsDriveReauth: false,
        ),
      );

      // Check if foreground catch-up auto backup is due
      add(const CheckAutoBackupRequested());
    } on DriveReauthRequiredException catch (e) {
      AppLogger.warn('CloudBackupBloc', 'Startup cloud sync needs Drive re-authorization', e);
      emit(
        CloudBackupLoaded(
          backups: _currentBackups(),
          lastBackupTime: _latestBackupTime(_currentBackups()),
          autoBackupEnabled: enabled,
          autoBackupFrequencyDays: freq,
          maxCloudBackups: maxB,
          needsDriveReauth: true,
        ),
      );
    } catch (e, st) {
      AppLogger.error('CloudBackupBloc', 'Startup cloud sync failed', e, st);
      emit(
        CloudBackupError(
          message: 'Failed to sync with cloud: $e',
          cachedBackups: _currentBackups(),
          autoBackupEnabled: enabled,
          autoBackupFrequencyDays: freq,
          maxCloudBackups: maxB,
        ),
      );
    }
  }

  Future<void> _onUpdateAutoBackupSettingsRequested(
    UpdateAutoBackupSettingsRequested event,
    Emitter<CloudBackupState> emit,
  ) async {
    if (event.enabled != null) {
      await PreferencesService.setAutoBackupEnabled(event.enabled!);
    }
    if (event.frequencyDays != null) {
      await PreferencesService.setAutoBackupFrequencyDays(event.frequencyDays!);
    }
    if (event.maxBackups != null) {
      await PreferencesService.setMaxCloudBackups(event.maxBackups!);
      try {
        await driveBackupService.pruneBackups(
          maxBackupsToKeep: event.maxBackups!,
          allowInteractive: true,
        );
      } catch (_) {}
    }

    await AutoBackupScheduler.syncSchedule(
      isAuthenticated: driveBackupService.authService.currentUser != null,
    );

    final backups = await driveBackupService.listBackups(allowInteractive: true);
    final enabled = await PreferencesService.getAutoBackupEnabled();
    final freq = await PreferencesService.getAutoBackupFrequencyDays();
    final maxB = await PreferencesService.getMaxCloudBackups();

    emit(
      CloudBackupLoaded(
        backups: backups,
        lastBackupTime: _latestBackupTime(backups),
        autoBackupEnabled: enabled,
        autoBackupFrequencyDays: freq,
        maxCloudBackups: maxB,
        needsDriveReauth: false,
      ),
    );
  }
}
