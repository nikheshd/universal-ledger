import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../models/notification_models.dart';

/// Base event for [NotificationsBloc].
abstract class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => [];
}

/// Loads saved notification preferences, OS channel states, and history.
class LoadNotificationsRequested extends NotificationsEvent {
  const LoadNotificationsRequested();
}

/// Re-queries Android OS notification permission and channel states (e.g. on app resume).
class RefreshOsNotificationStateRequested extends NotificationsEvent {
  const RefreshOsNotificationStateRequested();
}

/// Requests OS notification permission (Android 13+ / iOS).
class RequestNotificationPermissionRequested extends NotificationsEvent {
  const RequestNotificationPermissionRequested();
}

/// Opens the OS-level notification settings for Vidha.
class OpenAppNotificationSettingsRequested extends NotificationsEvent {
  const OpenAppNotificationSettingsRequested();
}

/// Opens the OS-level notification channel settings for [channelId].
class OpenChannelSettingsRequested extends NotificationsEvent {
  final String channelId;

  const OpenChannelSettingsRequested(this.channelId);

  @override
  List<Object?> get props => [channelId];
}

/// Toggles the End of Day reminder in-app setting and updates the OS schedule.
class ToggleEodReminderRequested extends NotificationsEvent {
  final bool enabled;

  const ToggleEodReminderRequested(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

/// Toggles Updates & Tips (remote announcements) and syncs the FCM topic subscription.
class ToggleAnnouncementsRequested extends NotificationsEvent {
  final bool enabled;

  const ToggleAnnouncementsRequested(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

/// Toggles Due Logs start-of-day notifications and syncs the WorkManager check.
class ToggleDueLogsRequested extends NotificationsEvent {
  final bool enabled;

  const ToggleDueLogsRequested(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

/// Updates the Start of Day check time for Due Logs notifications.
class UpdateDueLogsTimeRequested extends NotificationsEvent {
  final TimeOfDay time;

  const UpdateDueLogsTimeRequested(this.time);

  @override
  List<Object?> get props => [time.hour, time.minute];
}

/// Updates the scheduled time for the End of Day reminder.
class UpdateEodTimeRequested extends NotificationsEvent {
  final TimeOfDay time;

  const UpdateEodTimeRequested(this.time);

  @override
  List<Object?> get props => [time.hour, time.minute];
}

/// Changes the active filter on the notification history screen.
class SetNotificationHistoryFilterRequested extends NotificationsEvent {
  final NotificationHistoryFilter filter;

  const SetNotificationHistoryFilterRequested(this.filter);

  @override
  List<Object?> get props => [filter];
}

/// Marks a single notification [id] as read.
class MarkNotificationReadRequested extends NotificationsEvent {
  final String id;

  const MarkNotificationReadRequested(this.id);

  @override
  List<Object?> get props => [id];
}

/// Marks all notifications in history as read.
class MarkAllNotificationsReadRequested extends NotificationsEvent {
  const MarkAllNotificationsReadRequested();
}

/// Clears all notification history entries.
class ClearAllNotificationsRequested extends NotificationsEvent {
  const ClearAllNotificationsRequested();
}

/// Handles a notification tap payload from the OS tray.
class NotificationTappedEvent extends NotificationsEvent {
  final String? payload;

  const NotificationTappedEvent(this.payload);

  @override
  List<Object?> get props => [payload];
}

/// Clears the pending Quick Log navigation flag once the UI has handled it.
class ConsumeQuickLogNavigationRequested extends NotificationsEvent {
  const ConsumeQuickLogNavigationRequested();
}

/// Clears the pending Notification History navigation flag once the UI has handled it.
class ConsumeHistoryNavigationRequested extends NotificationsEvent {
  const ConsumeHistoryNavigationRequested();
}

/// Clears the pending Logs tab navigation flag once the UI has handled it.
class ConsumeLogsNavigationRequested extends NotificationsEvent {
  const ConsumeLogsNavigationRequested();
}

/// Reloads notification history from storage (e.g. after an incoming FCM message).
class ReloadNotificationHistoryRequested extends NotificationsEvent {
  const ReloadNotificationHistoryRequested();
}
