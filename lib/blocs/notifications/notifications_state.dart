import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../models/notification_models.dart';

/// Immutable state for [NotificationsBloc].
class NotificationsState extends Equatable {
  final bool isLoaded;
  final bool osPermissionGranted;
  final bool eodInAppEnabled;
  final bool eodOsChannelEnabled;
  final bool announcementsInAppEnabled;
  final bool announcementsOsChannelEnabled;
  final bool dueLogsInAppEnabled;
  final bool dueLogsOsChannelEnabled;
  final TimeOfDay eodTime;
  final TimeOfDay dueLogsTime;
  final List<NotificationHistoryItem> history;
  final NotificationHistoryFilter activeFilter;
  final bool pendingQuickLogNavigation;
  final bool pendingHistoryNavigation;
  final bool pendingLogsNavigation;

  const NotificationsState({
    this.isLoaded = false,
    this.osPermissionGranted = true,
    this.eodInAppEnabled = true,
    this.eodOsChannelEnabled = true,
    this.announcementsInAppEnabled = true,
    this.announcementsOsChannelEnabled = true,
    this.dueLogsInAppEnabled = true,
    this.dueLogsOsChannelEnabled = true,
    this.eodTime = NotificationChannels.defaultEodTime,
    this.dueLogsTime = NotificationChannels.defaultDueLogsTime,
    this.history = const [],
    this.activeFilter = NotificationHistoryFilter.all,
    this.pendingQuickLogNavigation = false,
    this.pendingHistoryNavigation = false,
    this.pendingLogsNavigation = false,
  });

  /// Effective toggle value: true only if both in-app and OS channel are enabled.
  bool get isEodEffectivelyEnabled =>
      eodInAppEnabled && eodOsChannelEnabled && osPermissionGranted;

  /// Effective toggle value for Updates & Tips (remote announcements).
  bool get isAnnouncementsEffectivelyEnabled =>
      announcementsInAppEnabled &&
      announcementsOsChannelEnabled &&
      osPermissionGranted;

  /// Effective toggle value for Due Logs start-of-day notifications.
  bool get isDueLogsEffectivelyEnabled =>
      dueLogsInAppEnabled && dueLogsOsChannelEnabled && osPermissionGranted;

  /// Number of unread notifications in history.
  int get unreadCount => history.where((item) => !item.isRead).length;

  /// History items filtered by [activeFilter].
  List<NotificationHistoryItem> get filteredHistory {
    switch (activeFilter) {
      case NotificationHistoryFilter.all:
        return history;
      case NotificationHistoryFilter.unread:
        return history.where((item) => !item.isRead).toList();
      case NotificationHistoryFilter.read:
        return history.where((item) => item.isRead).toList();
    }
  }

  NotificationsState copyWith({
    bool? isLoaded,
    bool? osPermissionGranted,
    bool? eodInAppEnabled,
    bool? eodOsChannelEnabled,
    bool? announcementsInAppEnabled,
    bool? announcementsOsChannelEnabled,
    bool? dueLogsInAppEnabled,
    bool? dueLogsOsChannelEnabled,
    TimeOfDay? eodTime,
    TimeOfDay? dueLogsTime,
    List<NotificationHistoryItem>? history,
    NotificationHistoryFilter? activeFilter,
    bool? pendingQuickLogNavigation,
    bool? pendingHistoryNavigation,
    bool? pendingLogsNavigation,
  }) {
    return NotificationsState(
      isLoaded: isLoaded ?? this.isLoaded,
      osPermissionGranted: osPermissionGranted ?? this.osPermissionGranted,
      eodInAppEnabled: eodInAppEnabled ?? this.eodInAppEnabled,
      eodOsChannelEnabled: eodOsChannelEnabled ?? this.eodOsChannelEnabled,
      announcementsInAppEnabled:
          announcementsInAppEnabled ?? this.announcementsInAppEnabled,
      announcementsOsChannelEnabled:
          announcementsOsChannelEnabled ?? this.announcementsOsChannelEnabled,
      dueLogsInAppEnabled: dueLogsInAppEnabled ?? this.dueLogsInAppEnabled,
      dueLogsOsChannelEnabled:
          dueLogsOsChannelEnabled ?? this.dueLogsOsChannelEnabled,
      eodTime: eodTime ?? this.eodTime,
      dueLogsTime: dueLogsTime ?? this.dueLogsTime,
      history: history ?? this.history,
      activeFilter: activeFilter ?? this.activeFilter,
      pendingQuickLogNavigation:
          pendingQuickLogNavigation ?? this.pendingQuickLogNavigation,
      pendingHistoryNavigation:
          pendingHistoryNavigation ?? this.pendingHistoryNavigation,
      pendingLogsNavigation:
          pendingLogsNavigation ?? this.pendingLogsNavigation,
    );
  }

  @override
  List<Object?> get props => [
        isLoaded,
        osPermissionGranted,
        eodInAppEnabled,
        eodOsChannelEnabled,
        announcementsInAppEnabled,
        announcementsOsChannelEnabled,
        dueLogsInAppEnabled,
        dueLogsOsChannelEnabled,
        eodTime.hour,
        eodTime.minute,
        dueLogsTime.hour,
        dueLogsTime.minute,
        history,
        activeFilter,
        pendingQuickLogNavigation,
        pendingHistoryNavigation,
        pendingLogsNavigation,
      ];
}
