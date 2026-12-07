import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../database/database.dart';
import '../auth/auth_service.dart';
import '../auth/drive_token_service.dart';
import '../logging/app_logger.dart';
import '../notifications/due_logs_notification_scheduler.dart';
import '../preferences/preferences_service.dart';
import 'google_drive_backup_service.dart';

const String kAutoBackupUniqueName = 'vidha_auto_backup_periodic';
const String kAutoBackupTaskName = 'vidhaAutoBackupTask';

/// Top-level background dispatcher invoked by Android WorkManager even when the app is closed.
@pragma('vm:entry-point')
void autoBackupCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    final loggingEnabled = await PreferencesService.getDebugLoggingEnabled();
    await AppLogger.instance.init(enabled: loggingEnabled);

    if (taskName == kDueLogsCheckTaskName) {
      return DueLogsNotificationScheduler.runBackgroundCheck();
    }

    if (taskName != kAutoBackupTaskName) {
      return true;
    }

    AppLogger.info('AutoBackup', 'Background auto-backup task started');

    AppDatabase? db;
    try {
      if (!Platform.isWindows && !Platform.isLinux && Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      final enabled = await PreferencesService.getAutoBackupEnabled();
      if (!enabled) return true;

      final authService = GoogleAuthService();
      final user = await authService.checkCurrentUser();
      if (user == null) return true;

      final freqDays = await PreferencesService.getAutoBackupFrequencyDays();
      final lastTime = await PreferencesService.getLastAutoBackupTime();
      final now = DateTime.now();

      if (!AutoBackupScheduler.isBackupDue(
        lastBackupTime: lastTime,
        frequencyDays: freqDays,
        now: now,
      )) {
        return true;
      }

      db = AppDatabase();
      final driveService = GoogleDriveBackupService(authService: authService);
      await driveService.uploadBackup(db: db, allowInteractive: false);

      final maxBackups = await PreferencesService.getMaxCloudBackups();
      await driveService.pruneBackups(
        maxBackupsToKeep: maxBackups,
        allowInteractive: false,
      );
      await PreferencesService.setLastAutoBackupTime(now);
      AppLogger.info('AutoBackup', 'Background auto-backup completed successfully');
      return true;
    } on DriveReauthRequiredException catch (e) {
      AppLogger.warn('AutoBackup', 'Background auto backup skipped (re-auth needed)', e);
      // Return true so WorkManager does not spin on a revoked grant.
      return true;
    } catch (e, st) {
      AppLogger.error('AutoBackup', 'Background auto backup failed, will retry', e, st);
      return false;
    } finally {
      await db?.close();
    }
  });
}

/// Manages registration and cancellation of periodic background cloud backups via [Workmanager].
class AutoBackupScheduler {
  static bool get _isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static bool _initialized = false;

  /// Initializes [Workmanager] on supported mobile platforms.
  static Future<void> initialize() async {
    if (!_isSupportedPlatform || _initialized) return;
    try {
      await Workmanager().initialize(autoBackupCallbackDispatcher);
      _initialized = true;
    } catch (e, st) {
      AppLogger.warn('AutoBackup', 'WorkManager initialization notice: $e');
      AppLogger.debug('AutoBackup', 'WorkManager init stack: ${st.toString().split('\n').take(4).join(' | ')}');
    }
  }

  /// Formats a stored frequency value (`< 0` for hours, `> 0` for days) for display.
  static String formatFrequencyLabel(int frequencyValue) {
    if (frequencyValue < 0) {
      final hours = frequencyValue.abs();
      return hours == 1 ? 'Every hour' : 'Every $hours hours';
    }
    return frequencyValue == 1 ? 'Every day' : 'Every $frequencyValue days';
  }

  /// Evaluates whether enough time has elapsed since [lastBackupTime] for [frequencyDays].
  ///
  /// Positive values represent days; negative values (`-3`, `-6`, `-12`) represent hours.
  static bool isBackupDue({
    required DateTime? lastBackupTime,
    required int frequencyDays,
    DateTime? now,
  }) {
    if (lastBackupTime == null) return true;
    final current = now ?? DateTime.now();
    if (frequencyDays < 0) {
      final requiredInterval =
          Duration(hours: frequencyDays.abs()) - const Duration(minutes: 15);
      return current.difference(lastBackupTime) >= requiredInterval;
    }
    // Use exact Duration comparison so 6d 23h doesn't truncate prematurely,
    // while giving a small 1-hour grace window for periodic Doze jitter.
    final requiredInterval = Duration(days: frequencyDays) - const Duration(hours: 1);
    return current.difference(lastBackupTime) >= requiredInterval;
  }

  /// Registers or cancels the periodic background task based on current user & settings.
  static Future<void> syncSchedule({required bool isAuthenticated}) async {
    if (!_isSupportedPlatform) return;
    await initialize();

    try {
      final enabled = await PreferencesService.getAutoBackupEnabled();
      if (!isAuthenticated || !enabled) {
        await Workmanager().cancelByUniqueName(kAutoBackupUniqueName);
        return;
      }

      final freqValue = await PreferencesService.getAutoBackupFrequencyDays();
      final workerPeriod = freqValue < 0
          ? Duration(hours: freqValue.abs().clamp(1, 12))
          : const Duration(hours: 12);

      // Run periodic check at `workerPeriod` (3h/6h/12h); inside the worker,
      // `isBackupDue` enforces the user's configured frequency.
      await Workmanager().registerPeriodicTask(
        kAutoBackupUniqueName,
        kAutoBackupTaskName,
        frequency: workerPeriod,
        initialDelay: const Duration(minutes: 15),
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );
    } catch (e, st) {
      AppLogger.error('AutoBackup', 'Failed syncing auto-backup WorkManager schedule', e, st);
    }
  }

  /// Cancels any scheduled background backups (e.g. on sign-out).
  static Future<void> cancel() async {
    if (!_isSupportedPlatform) return;
    try {
      await Workmanager().cancelByUniqueName(kAutoBackupUniqueName);
      AppLogger.info('AutoBackup', 'Cancelled auto-backup schedule');
    } catch (e, st) {
      AppLogger.error('AutoBackup', 'Failed cancelling auto-backup schedule', e, st);
    }
  }
}
