import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../models/notification_models.dart';
import '../logging/app_logger.dart';

/// Top-level background tap handler required by [FlutterLocalNotificationsPlugin].
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  // Handled via getNotificationAppLaunchDetails when the app launches.
}

/// Manages local notification initialization, Android channel sync, and daily scheduling.
class NotificationService {
  static const String _tag = 'NotificationService';
  static const String _eodEnabledKey = 'vidha_notif_eod_enabled_v1';
  static const String _eodHourKey = 'vidha_notif_eod_hour_v1';
  static const String _eodMinuteKey = 'vidha_notif_eod_minute_v1';
  static const String _announcementsEnabledKey =
      'vidha_notif_announcements_enabled_v1';
  static const String _dueLogsEnabledKey = 'vidha_notif_due_logs_enabled_v1';
  static const String _dueLogsHourKey = 'vidha_notif_due_logs_hour_v1';
  static const String _dueLogsMinuteKey = 'vidha_notif_due_logs_minute_v1';

  static const String eodTitle = 'End of Day Reminder';
  static const String eodBody = 'Take a moment to log your day in Vidha.';

  static const MethodChannel _platformChannel =
      MethodChannel('com.vidha/notifications');

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<String?> _tapStreamController =
      StreamController<String?>.broadcast();

  bool _initialized = false;
  String? _initialLaunchPayload;

  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Broadcast stream of notification payloads tapped while the app is running.
  Stream<String?> get onNotificationTap => _tapStreamController.stream;

  /// Consumes and clears any payload that cold-started the app from a notification tap.
  String? consumeInitialLaunchPayload() {
    final payload = _initialLaunchPayload;
    _initialLaunchPayload = null;
    return payload;
  }

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  /// Initializes timezone data, plugin bindings, and registers the End of Day channel.
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    tz_data.initializeTimeZones();
    await _configureLocalTimezone();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linuxInit = LinuxInitializationSettings(
      defaultActionName: 'Open notification',
    );
    const windowsInit = WindowsInitializationSettings(
      appName: 'Vidha',
      appUserModelId: 'com.vidha',
      guid: '7a6f3c5c-11b8-4c4e-9f7f-8a5c91f4d301',
    );

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
      linux: linuxInit,
      windows: windowsInit,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _tapStreamController.add(response.payload);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      _initialLaunchPayload = launchDetails?.notificationResponse?.payload;
    }

    if (_isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            NotificationChannels.eodReminderId,
            NotificationChannels.eodReminder.channelName,
            description: NotificationChannels.eodReminder.description,
            importance: Importance.defaultImportance,
          ),
        );
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            NotificationChannels.announcementsId,
            NotificationChannels.announcements.channelName,
            description: NotificationChannels.announcements.description,
            importance: Importance.defaultImportance,
          ),
        );
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            NotificationChannels.dueLogsId,
            NotificationChannels.dueLogs.channelName,
            description: NotificationChannels.dueLogs.description,
            importance: Importance.defaultImportance,
          ),
        );
      }
    }
    AppLogger.info(_tag, 'Initialized (coldStartPayload=${_initialLaunchPayload != null})');
  }

  Future<void> _configureLocalTimezone() async {
    try {
      if (_isAndroid) {
        final tzName =
            await _platformChannel.invokeMethod<String>('getLocalTimezone');
        if (tzName != null && tzName.isNotEmpty) {
          tz.setLocalLocation(tz.getLocation(tzName));
          return;
        }
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to configure local timezone', e, st);
    }
    tz.setLocalLocation(tz.local);
  }

  /// Requests OS notification permission (Android 13+ / iOS). Returns true if granted.
  Future<bool> requestPermission() async {
    if (_isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        return await androidPlugin.requestNotificationsPermission() ?? true;
      }
    }
    return true;
  }

  /// Checks whether app-level notifications are enabled in the OS.
  Future<bool> areNotificationsEnabledInOs() async {
    if (_isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        return await androidPlugin.areNotificationsEnabled() ?? true;
      }
    }
    return true;
  }

  /// Returns whether a specific Android notification channel is currently enabled in OS settings.
  Future<bool> isChannelEnabledInOs(String channelId) async {
    if (!_isAndroid) return true;
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;

    try {
      final channels = await androidPlugin.getNotificationChannels();
      if (channels == null) return true;
      for (final channel in channels) {
        if (channel.id == channelId) {
          return channel.importance != Importance.none;
        }
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to query OS channel importance', e, st);
    }
    return true;
  }

  /// Opens the Android system settings screen for a specific notification channel.
  Future<void> openChannelSettings(String channelId) async {
    if (!_isAndroid) return;
    try {
      AppLogger.info(_tag, 'Opening OS channel settings for $channelId');
      await _platformChannel.invokeMethod('openChannelSettings', {
        'channelId': channelId,
      });
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to open channel settings', e, st);
    }
  }

  /// Opens the Android system notification settings screen for Vidha.
  Future<void> openAppNotificationSettings() async {
    if (!_isAndroid) return;
    try {
      AppLogger.info(_tag, 'Opening OS app notification settings');
      await _platformChannel.invokeMethod('openAppNotificationSettings');
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to open app notification settings', e, st);
    }
  }

  /// Reads the saved in-app toggle for the End of Day reminder.
  Future<bool> getEodEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_eodEnabledKey) ??
        NotificationChannels.eodReminder.defaultEnabled;
  }

  /// Persists the in-app toggle for the End of Day reminder.
  Future<void> setEodEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_eodEnabledKey, enabled);
  }

  /// Reads the saved in-app toggle for Updates & Tips (remote announcements).
  Future<bool> getAnnouncementsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_announcementsEnabledKey) ??
        NotificationChannels.announcements.defaultEnabled;
  }

  /// Persists the in-app toggle for Updates & Tips (remote announcements).
  Future<void> setAnnouncementsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_announcementsEnabledKey, enabled);
  }

  /// Reads the saved in-app toggle for Due Logs start-of-day notifications.
  Future<bool> getDueLogsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_dueLogsEnabledKey) ??
        NotificationChannels.dueLogs.defaultEnabled;
  }

  /// Persists the in-app toggle for Due Logs start-of-day notifications.
  Future<void> setDueLogsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dueLogsEnabledKey, enabled);
  }

  /// Reads the saved Start of Day check time for Due Logs, defaulting to 8:00 AM.
  Future<TimeOfDay> getDueLogsTime() async {
    final prefs = await SharedPreferences.getInstance();
    final hour = prefs.getInt(_dueLogsHourKey);
    final minute = prefs.getInt(_dueLogsMinuteKey);
    if (hour == null || minute == null) {
      return NotificationChannels.defaultDueLogsTime;
    }
    return TimeOfDay(
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
    );
  }

  /// Persists the Start of Day check time for Due Logs.
  Future<void> setDueLogsTime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_dueLogsHourKey, time.hour);
    await prefs.setInt(_dueLogsMinuteKey, time.minute);
  }

  /// Displays a remote push notification immediately (used when FCM arrives in foreground).
  Future<void> showRemoteNotification({
    required int id,
    required String title,
    required String body,
    required String channelId,
    String? payload,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize();
    }

    final String channelName;
    final String channelDescription;
    if (channelId == NotificationChannels.eodReminderId) {
      channelName = NotificationChannels.eodReminder.channelName;
      channelDescription = NotificationChannels.eodReminder.description;
    } else if (channelId == NotificationChannels.dueLogsId) {
      channelName = NotificationChannels.dueLogs.channelName;
      channelDescription = NotificationChannels.dueLogs.description;
    } else {
      channelName = NotificationChannels.announcements.channelName;
      channelDescription = NotificationChannels.announcements.description;
    }

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: payload,
      );
      AppLogger.info(_tag, 'Displayed foreground remote notification on $channelId');
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to display foreground remote notification', e, st);
    }
  }

  /// Reads the saved End of Day reminder time, defaulting to 9:00 PM.
  Future<TimeOfDay> getEodTime() async {
    final prefs = await SharedPreferences.getInstance();
    final hour = prefs.getInt(_eodHourKey);
    final minute = prefs.getInt(_eodMinuteKey);
    if (hour == null || minute == null) {
      return NotificationChannels.defaultEodTime;
    }
    return TimeOfDay(
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
    );
  }

  /// Persists the End of Day reminder time.
  Future<void> setEodTime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_eodHourKey, time.hour);
    await prefs.setInt(_eodMinuteKey, time.minute);
  }

  /// Schedules or cancels the daily End of Day reminder based on [enabled] and [time].
  Future<void> syncEodSchedule({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize();
    }

    if (!enabled) {
      await _plugin.cancel(id: NotificationChannels.eodNotificationId);
      AppLogger.info(_tag, 'Cancelled EOD schedule');
      return;
    }

    // Only schedule on platforms that support zonedSchedule with daily recurrence cleanly.
    if (!_isAndroid && !Platform.isIOS && !Platform.isMacOS) return;

    final scheduled = _nextInstanceOfTime(time);
    await _plugin.zonedSchedule(
      id: NotificationChannels.eodNotificationId,
      title: eodTitle,
      body: eodBody,
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          NotificationChannels.eodReminderId,
          NotificationChannels.eodReminder.channelName,
          channelDescription: NotificationChannels.eodReminder.description,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: NotificationChannels.eodPayload,
    );
    AppLogger.info(
      _tag,
      'Scheduled daily EOD reminder at ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
    );
  }

  tz.TZDateTime _nextInstanceOfTime(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  void dispose() {
    _tapStreamController.close();
  }
}
