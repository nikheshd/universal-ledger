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
  final TimeOfDay eodTime;
  final List<NotificationHistoryItem> history;
  final NotificationHistoryFilter activeFilter;
  final bool pendingQuickLogNavigation;
  final bool pendingHistoryNavigation;

  const NotificationsState({
    this.isLoaded = false,
    this.osPermissionGranted = true,
    this.eodInAppEnabled = true,
    this.eodOsChannelEnabled = true,
    this.announcementsInAppEnabled = true,
    this.announcementsOsChannelEnabled = true,
    this.eodTime = NotificationChannels.defaultEodTime,
    this.history = const [],
    this.activeFilter = NotificationHistoryFilter.all,
    this.pendingQuickLogNavigation = false,
    this.pendingHistoryNavigation = false,
  });

  /// Effective toggle value: true only if both in-app and OS channel are enabled.
  bool get isEodEffectivelyEnabled =>
      eodInAppEnabled && eodOsChannelEnabled && osPermissionGranted;

  /// Effective toggle value for Updates & Tips (remote announcements).
  bool get isAnnouncementsEffectivelyEnabled =>
      announcementsInAppEnabled &&
      announcementsOsChannelEnabled &&
      osPermissionGranted;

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
    TimeOfDay? eodTime,
    List<NotificationHistoryItem>? history,
    NotificationHistoryFilter? activeFilter,
    bool? pendingQuickLogNavigation,
    bool? pendingHistoryNavigation,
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
      eodTime: eodTime ?? this.eodTime,
      history: history ?? this.history,
      activeFilter: activeFilter ?? this.activeFilter,
      pendingQuickLogNavigation:
          pendingQuickLogNavigation ?? this.pendingQuickLogNavigation,
      pendingHistoryNavigation:
          pendingHistoryNavigation ?? this.pendingHistoryNavigation,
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
        eodTime.hour,
        eodTime.minute,
        history,
        activeFilter,
        pendingQuickLogNavigation,
        pendingHistoryNavigation,
      ];
}
