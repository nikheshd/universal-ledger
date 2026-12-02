import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Filter options for the notification history screen.
enum NotificationHistoryFilter {
  all,
  unread,
  read,
}

/// Metadata for a registered notification category/channel in Vidha.
class NotificationTypeConfig extends Equatable {
  final String channelId;
  final String channelName;
  final String description;
  final String payload;
  final bool defaultEnabled;

  const NotificationTypeConfig({
    required this.channelId,
    required this.channelName,
    required this.description,
    required this.payload,
    this.defaultEnabled = true,
  });

  @override
  List<Object?> get props => [
        channelId,
        channelName,
        description,
        payload,
        defaultEnabled,
      ];
}

/// Registry of notification channels currently configured in Vidha.
///
/// Only the End of Day Reminder channel is configured initially; additional
/// channels (such as developer push announcements) can be appended here later.
class NotificationChannels {
  static const String eodReminderId = 'eod_reminder';
  static const int eodNotificationId = 1001;
  static const String eodPayload = 'eod_reminder';
  static const TimeOfDay defaultEodTime = TimeOfDay(hour: 21, minute: 0);

  static const String announcementsId = 'announcements';
  static const String announcementsTopic = 'announcements';
  static const String announcementsPayload = 'announcements';

  static const String dueLogsId = 'due_logs';
  static const int dueLogsNotificationId = 1002;
  static const String dueLogsPayload = 'due_logs';
  static const TimeOfDay defaultDueLogsTime = TimeOfDay(hour: 8, minute: 0);

  static const NotificationTypeConfig eodReminder = NotificationTypeConfig(
    channelId: eodReminderId,
    channelName: 'End of Day Reminder',
    description: 'Daily reminder to log your day.',
    payload: eodPayload,
    defaultEnabled: true,
  );

  static const NotificationTypeConfig announcements = NotificationTypeConfig(
    channelId: announcementsId,
    channelName: 'Updates & Tips',
    description: 'App updates, feature highlights, greetings, and tips.',
    payload: announcementsPayload,
    defaultEnabled: true,
  );

  static const NotificationTypeConfig dueLogs = NotificationTypeConfig(
    channelId: dueLogsId,
    channelName: 'Due Logs',
    description: 'Start-of-day summary when planned or scheduled logs are due.',
    payload: dueLogsPayload,
    defaultEnabled: true,
  );

  static const List<NotificationTypeConfig> all = [
    eodReminder,
    dueLogs,
    announcements,
  ];
}

/// A single notification entry stored in local notification history.
class NotificationHistoryItem extends Equatable {
  final String id;
  final String title;
  final String body;
  final String channelId;
  final DateTime timestamp;
  final bool isRead;
  final String? payload;

  const NotificationHistoryItem({
    required this.id,
    required this.title,
    required this.body,
    required this.channelId,
    required this.timestamp,
    this.isRead = false,
    this.payload,
  });

  NotificationHistoryItem copyWith({
    String? id,
    String? title,
    String? body,
    String? channelId,
    DateTime? timestamp,
    bool? isRead,
    String? payload,
  }) {
    return NotificationHistoryItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      channelId: channelId ?? this.channelId,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      payload: payload ?? this.payload,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'channelId': channelId,
        'timestamp': timestamp.toIso8601String(),
        'isRead': isRead,
        if (payload != null) 'payload': payload,
      };

  factory NotificationHistoryItem.fromJson(Map<String, dynamic> json) {
    return NotificationHistoryItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      channelId: json['channelId'] as String? ?? NotificationChannels.eodReminderId,
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      isRead: json['isRead'] as bool? ?? false,
      payload: json['payload'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        body,
        channelId,
        timestamp,
        isRead,
        payload,
      ];
}
