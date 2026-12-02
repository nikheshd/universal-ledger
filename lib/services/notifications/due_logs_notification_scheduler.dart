import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../database/database.dart';
import '../../models/notification_models.dart';
import '../../utils/planned_log_helper.dart';
import '../backup/auto_backup_scheduler.dart';
import '../logging/app_logger.dart';
import 'notification_history_service.dart';
import 'notification_service.dart';

const String kDueLogsCheckUniqueName = 'vidha_due_logs_check_periodic';
const String kDueLogsCheckTaskName = 'vidhaDueLogsCheckTask';

/// Coordinates WorkManager background checks for planned/scheduled logs that are due today.
class DueLogsNotificationScheduler {
  static const String _tag = 'DueLogsScheduler';
  static const String _lastNotifiedDateKey =
      'vidha_last_due_logs_notified_date_v1';

  bool get _isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Registers or cancels the periodic WorkManager check for due logs.
  Future<void> syncSchedule({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    if (!_isSupportedPlatform) return;
    await AutoBackupScheduler.initialize();

    try {
      if (!enabled) {
        await Workmanager().cancelByUniqueName(kDueLogsCheckUniqueName);
        AppLogger.info(_tag, 'Cancelled due logs WorkManager schedule');
        return;
      }

      await Workmanager().registerPeriodicTask(
        kDueLogsCheckUniqueName,
        kDueLogsCheckTaskName,
        frequency: const Duration(hours: 6),
        initialDelay: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
      AppLogger.info(
        _tag,
        'Registered due logs WorkManager check (target=${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')})',
      );
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed syncing due logs WorkManager schedule', e, st);
    }
  }

  /// Computes how many unconfirmed planned or scheduled logs are due today (or overdue).
  static Future<int> computeDueLogsCount(
    AppDatabase db, {
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    final todayEnd =
        DateTime(current.year, current.month, current.day, 23, 59, 59, 999);

    final candidateLogs = await (db.select(db.logs)
          ..where((l) => l.logTime.isSmallerOrEqualValue(todayEnd)))
        .get();
    final duePlannedCount = candidateLogs
        .where((log) => PlannedLogHelper.isDue(log, now: current))
        .length;

    final dueScheduledCount = (await (db.select(db.scheduledLogs)
              ..where((s) => s.scheduledDate.isSmallerOrEqualValue(todayEnd)))
            .get())
        .length;

    return duePlannedCount + dueScheduledCount;
  }

  /// Background worker entry point invoked by WorkManager.
  static Future<bool> runBackgroundCheck({
    DateTime? now,
    AppDatabase? database,
    NotificationService? notificationService,
    NotificationHistoryService? historyService,
  }) async {
    final notifService = notificationService ?? NotificationService();
    final histService = historyService ?? NotificationHistoryService();
    AppDatabase? ownedDb;

    try {
      await notifService.initialize();

      final enabled = await notifService.getDueLogsEnabled();
      final osGranted = await notifService.areNotificationsEnabledInOs();
      final channelEnabled =
          await notifService.isChannelEnabledInOs(NotificationChannels.dueLogsId);

      if (!enabled || !osGranted || !channelEnabled) {
        return true;
      }

      final current = now ?? DateTime.now();
      final scheduledTime = await notifService.getDueLogsTime();
      final todayStartCheck = DateTime(
        current.year,
        current.month,
        current.day,
        scheduledTime.hour,
        scheduledTime.minute,
      );

      if (current.isBefore(todayStartCheck)) {
        return true;
      }

      final dateKey =
          '${current.year}-${current.month.toString().padLeft(2, '0')}-${current.day.toString().padLeft(2, '0')}';
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_lastNotifiedDateKey) == dateKey) {
        return true;
      }

      final db = database ?? (ownedDb = AppDatabase());
      final dueCount = await computeDueLogsCount(db, now: current);
      if (dueCount <= 0) {
        return true;
      }

      final title = dueCount == 1
          ? '1 log is due today'
          : '$dueCount logs are due today';
      const body = 'Tap to review and confirm them in Vidha.';

      await notifService.showRemoteNotification(
        id: NotificationChannels.dueLogsNotificationId,
        title: title,
        body: body,
        channelId: NotificationChannels.dueLogsId,
        payload: NotificationChannels.dueLogsPayload,
      );

      await histService.addItem(
        NotificationHistoryItem(
          id: 'due_logs_$dateKey',
          title: title,
          body: body,
          channelId: NotificationChannels.dueLogsId,
          timestamp: current,
          isRead: false,
          payload: NotificationChannels.dueLogsPayload,
        ),
      );

      await prefs.setString(_lastNotifiedDateKey, dateKey);
      AppLogger.info(_tag, 'Sent due logs summary notification (count=$dueCount)');
      return true;
    } catch (e, st) {
      AppLogger.error(_tag, 'Background due logs check failed', e, st);
      return false;
    } finally {
      await ownedDb?.close();
    }
  }
}
