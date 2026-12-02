import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/notification_models.dart';
import '../../services/logging/app_logger.dart';
import '../../services/notifications/due_logs_notification_scheduler.dart';
import '../../services/notifications/fcm_service.dart';
import '../../services/notifications/notification_history_service.dart';
import '../../services/notifications/notification_service.dart';
import 'notifications_event.dart';
import 'notifications_state.dart';

/// Coordinates local notification scheduling, WorkManager due-log checks,
/// FCM topic subscriptions, OS channel sync, and history state.
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  static const String _tag = 'NotificationsBloc';
  final NotificationService notificationService;
  final FcmService _fcmService;
  final DueLogsNotificationScheduler _dueLogsScheduler;
  final NotificationHistoryService _historyService;
  StreamSubscription<String?>? _tapSubscription;
  StreamSubscription<String?>? _remoteTapSubscription;
  StreamSubscription<void>? _historyUpdateSubscription;

  NotificationsBloc({
    required this.notificationService,
    FcmService? fcmService,
    DueLogsNotificationScheduler? dueLogsScheduler,
    NotificationHistoryService? historyService,
  })  : _historyService = historyService ?? NotificationHistoryService(),
        _dueLogsScheduler =
            dueLogsScheduler ?? DueLogsNotificationScheduler(),
        _fcmService = fcmService ??
            FcmService(
              notificationService: notificationService,
              historyService: historyService,
            ),
        super(const NotificationsState()) {
    on<LoadNotificationsRequested>(_onLoad);
    on<RefreshOsNotificationStateRequested>(_onRefreshOsState);
    on<RequestNotificationPermissionRequested>(_onRequestPermission);
    on<OpenAppNotificationSettingsRequested>(_onOpenAppSettings);
    on<OpenChannelSettingsRequested>(_onOpenChannelSettings);
    on<ToggleEodReminderRequested>(_onToggleEod);
    on<ToggleAnnouncementsRequested>(_onToggleAnnouncements);
    on<ToggleDueLogsRequested>(_onToggleDueLogs);
    on<UpdateEodTimeRequested>(_onUpdateEodTime);
    on<UpdateDueLogsTimeRequested>(_onUpdateDueLogsTime);
    on<SetNotificationHistoryFilterRequested>(_onSetFilter);
    on<MarkNotificationReadRequested>(_onMarkRead);
    on<MarkAllNotificationsReadRequested>(_onMarkAllRead);
    on<ClearAllNotificationsRequested>(_onClearAll);
    on<NotificationTappedEvent>(_onNotificationTapped);
    on<ConsumeQuickLogNavigationRequested>(_onConsumeQuickLogNavigation);
    on<ConsumeHistoryNavigationRequested>(_onConsumeHistoryNavigation);
    on<ConsumeLogsNavigationRequested>(_onConsumeLogsNavigation);
    on<ReloadNotificationHistoryRequested>(_onReloadHistory);

    _tapSubscription = notificationService.onNotificationTap.listen((payload) {
      add(NotificationTappedEvent(payload));
    });
    _remoteTapSubscription =
        _fcmService.onRemoteNotificationTap.listen((payload) {
      add(NotificationTappedEvent(payload));
    });
    _historyUpdateSubscription = _fcmService.onHistoryUpdated.listen((_) {
      add(const ReloadNotificationHistoryRequested());
    });
  }

  Future<void> _onLoad(
    LoadNotificationsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    await notificationService.initialize();
    await _fcmService.initialize();

    final eodEnabled = await notificationService.getEodEnabled();
    final announcementsEnabled =
        await notificationService.getAnnouncementsEnabled();
    final dueLogsEnabled = await notificationService.getDueLogsEnabled();
    final eodTime = await notificationService.getEodTime();
    final dueLogsTime = await notificationService.getDueLogsTime();
    final osGranted = await notificationService.areNotificationsEnabledInOs();
    final eodChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.eodReminderId);
    final announcementsChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.announcementsId);
    final dueLogsChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.dueLogsId);

    final effectiveEod = eodEnabled && osGranted && eodChannelEnabled;
    final effectiveAnnouncements =
        announcementsEnabled && osGranted && announcementsChannelEnabled;
    final effectiveDueLogs =
        dueLogsEnabled && osGranted && dueLogsChannelEnabled;

    await notificationService.syncEodSchedule(
      enabled: effectiveEod,
      time: eodTime,
    );
    await _fcmService.syncAnnouncementsSubscription(effectiveAnnouncements);
    await _dueLogsScheduler.syncSchedule(
      enabled: effectiveDueLogs,
      time: dueLogsTime,
    );

    final launchPayload = notificationService.consumeInitialLaunchPayload() ??
        _fcmService.consumeInitialRemotePayload();
    final launchedFromEod = launchPayload == NotificationChannels.eodPayload;
    final launchedFromAnnouncements =
        launchPayload == NotificationChannels.announcementsPayload;
    final launchedFromDueLogs =
        launchPayload == NotificationChannels.dueLogsPayload;

    final history = await _historyService.recordTodayEodIfDue(
      enabled: effectiveEod,
      scheduledTime: eodTime,
      title: NotificationService.eodTitle,
      body: NotificationService.eodBody,
      markReadImmediately: launchedFromEod,
    );

    AppLogger.info(
      _tag,
      'Loaded notifications (osGranted=$osGranted, eodChannel=$eodChannelEnabled, dueLogsChannel=$dueLogsChannelEnabled, announcementsChannel=$announcementsChannelEnabled, historyCount=${history.length})',
    );

    emit(
      state.copyWith(
        isLoaded: true,
        osPermissionGranted: osGranted,
        eodInAppEnabled: eodEnabled,
        eodOsChannelEnabled: eodChannelEnabled,
        announcementsInAppEnabled: announcementsEnabled,
        announcementsOsChannelEnabled: announcementsChannelEnabled,
        dueLogsInAppEnabled: dueLogsEnabled,
        dueLogsOsChannelEnabled: dueLogsChannelEnabled,
        eodTime: eodTime,
        dueLogsTime: dueLogsTime,
        history: history,
        pendingQuickLogNavigation: launchedFromEod,
        pendingHistoryNavigation: launchedFromAnnouncements,
        pendingLogsNavigation: launchedFromDueLogs,
      ),
    );
  }

  Future<void> _onRefreshOsState(
    RefreshOsNotificationStateRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final osGranted = await notificationService.areNotificationsEnabledInOs();
    final eodChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.eodReminderId);
    final announcementsChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.announcementsId);
    final dueLogsChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.dueLogsId);

    final effectiveEod = state.eodInAppEnabled && osGranted && eodChannelEnabled;
    final effectiveAnnouncements = state.announcementsInAppEnabled &&
        osGranted &&
        announcementsChannelEnabled;
    final effectiveDueLogs =
        state.dueLogsInAppEnabled && osGranted && dueLogsChannelEnabled;

    await notificationService.syncEodSchedule(
      enabled: effectiveEod,
      time: state.eodTime,
    );
    await _fcmService.syncAnnouncementsSubscription(effectiveAnnouncements);
    await _dueLogsScheduler.syncSchedule(
      enabled: effectiveDueLogs,
      time: state.dueLogsTime,
    );

    final history = await _historyService.recordTodayEodIfDue(
      enabled: effectiveEod,
      scheduledTime: state.eodTime,
      title: NotificationService.eodTitle,
      body: NotificationService.eodBody,
    );

    AppLogger.info(
      _tag,
      'Refreshed OS notification state (osGranted=$osGranted, eodChannel=$eodChannelEnabled, dueLogsChannel=$dueLogsChannelEnabled, announcementsChannel=$announcementsChannelEnabled)',
    );

    emit(
      state.copyWith(
        osPermissionGranted: osGranted,
        eodOsChannelEnabled: eodChannelEnabled,
        announcementsOsChannelEnabled: announcementsChannelEnabled,
        dueLogsOsChannelEnabled: dueLogsChannelEnabled,
        history: history,
      ),
    );
  }

  Future<void> _onRequestPermission(
    RequestNotificationPermissionRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final granted = await notificationService.requestPermission();
    final eodChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.eodReminderId);
    final announcementsChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.announcementsId);
    final dueLogsChannelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.dueLogsId);

    if (granted && state.eodInAppEnabled && eodChannelEnabled) {
      await notificationService.syncEodSchedule(
        enabled: true,
        time: state.eodTime,
      );
    }
    if (granted &&
        state.announcementsInAppEnabled &&
        announcementsChannelEnabled) {
      await _fcmService.syncAnnouncementsSubscription(true);
    }
    if (granted && state.dueLogsInAppEnabled && dueLogsChannelEnabled) {
      await _dueLogsScheduler.syncSchedule(
        enabled: true,
        time: state.dueLogsTime,
      );
    }

    AppLogger.info(
      _tag,
      'Requested notification permission (granted=$granted, eodChannel=$eodChannelEnabled, dueLogsChannel=$dueLogsChannelEnabled, announcementsChannel=$announcementsChannelEnabled)',
    );

    emit(
      state.copyWith(
        osPermissionGranted: granted,
        eodOsChannelEnabled: eodChannelEnabled,
        announcementsOsChannelEnabled: announcementsChannelEnabled,
        dueLogsOsChannelEnabled: dueLogsChannelEnabled,
      ),
    );
  }

  Future<void> _onOpenAppSettings(
    OpenAppNotificationSettingsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    await notificationService.openAppNotificationSettings();
  }

  Future<void> _onOpenChannelSettings(
    OpenChannelSettingsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    await notificationService.openChannelSettings(event.channelId);
  }

  Future<void> _onToggleEod(
    ToggleEodReminderRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (event.enabled) {
      var osGranted = await notificationService.areNotificationsEnabledInOs();
      if (!osGranted) {
        osGranted = await notificationService.requestPermission();
      }
      final channelEnabled = await notificationService
          .isChannelEnabledInOs(NotificationChannels.eodReminderId);

      if (!osGranted) {
        await notificationService.openAppNotificationSettings();
        emit(
          state.copyWith(
            osPermissionGranted: osGranted,
            eodOsChannelEnabled: channelEnabled,
          ),
        );
        return;
      }

      if (!channelEnabled) {
        AppLogger.warn(
          _tag,
          'OS channel ${NotificationChannels.eodReminderId} is disabled; opening channel settings',
        );
        await notificationService.setEodEnabled(true);
        await notificationService
            .openChannelSettings(NotificationChannels.eodReminderId);
        emit(
          state.copyWith(
            eodInAppEnabled: true,
            osPermissionGranted: osGranted,
            eodOsChannelEnabled: false,
          ),
        );
        return;
      }

      await notificationService.setEodEnabled(true);
      await notificationService.syncEodSchedule(
        enabled: true,
        time: state.eodTime,
      );
      emit(
        state.copyWith(
          eodInAppEnabled: true,
          osPermissionGranted: true,
          eodOsChannelEnabled: true,
        ),
      );
    } else {
      await notificationService.setEodEnabled(false);
      await notificationService.syncEodSchedule(
        enabled: false,
        time: state.eodTime,
      );
      emit(state.copyWith(eodInAppEnabled: false));
    }
  }

  Future<void> _onToggleAnnouncements(
    ToggleAnnouncementsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (event.enabled) {
      var osGranted = await notificationService.areNotificationsEnabledInOs();
      if (!osGranted) {
        osGranted = await notificationService.requestPermission();
      }
      final channelEnabled = await notificationService
          .isChannelEnabledInOs(NotificationChannels.announcementsId);

      if (!osGranted) {
        await notificationService.openAppNotificationSettings();
        emit(
          state.copyWith(
            osPermissionGranted: osGranted,
            announcementsOsChannelEnabled: channelEnabled,
          ),
        );
        return;
      }

      if (!channelEnabled) {
        AppLogger.warn(
          _tag,
          'OS channel ${NotificationChannels.announcementsId} is disabled; opening channel settings',
        );
        await notificationService.setAnnouncementsEnabled(true);
        await notificationService
            .openChannelSettings(NotificationChannels.announcementsId);
        emit(
          state.copyWith(
            announcementsInAppEnabled: true,
            osPermissionGranted: osGranted,
            announcementsOsChannelEnabled: false,
          ),
        );
        return;
      }

      await notificationService.setAnnouncementsEnabled(true);
      await _fcmService.syncAnnouncementsSubscription(true);
      emit(
        state.copyWith(
          announcementsInAppEnabled: true,
          osPermissionGranted: true,
          announcementsOsChannelEnabled: true,
        ),
      );
    } else {
      await notificationService.setAnnouncementsEnabled(false);
      await _fcmService.syncAnnouncementsSubscription(false);
      emit(state.copyWith(announcementsInAppEnabled: false));
    }
  }

  Future<void> _onToggleDueLogs(
    ToggleDueLogsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (event.enabled) {
      var osGranted = await notificationService.areNotificationsEnabledInOs();
      if (!osGranted) {
        osGranted = await notificationService.requestPermission();
      }
      final channelEnabled = await notificationService
          .isChannelEnabledInOs(NotificationChannels.dueLogsId);

      if (!osGranted) {
        await notificationService.openAppNotificationSettings();
        emit(
          state.copyWith(
            osPermissionGranted: osGranted,
            dueLogsOsChannelEnabled: channelEnabled,
          ),
        );
        return;
      }

      if (!channelEnabled) {
        AppLogger.warn(
          _tag,
          'OS channel ${NotificationChannels.dueLogsId} is disabled; opening channel settings',
        );
        await notificationService.setDueLogsEnabled(true);
        await notificationService
            .openChannelSettings(NotificationChannels.dueLogsId);
        emit(
          state.copyWith(
            dueLogsInAppEnabled: true,
            osPermissionGranted: osGranted,
            dueLogsOsChannelEnabled: false,
          ),
        );
        return;
      }

      await notificationService.setDueLogsEnabled(true);
      await _dueLogsScheduler.syncSchedule(
        enabled: true,
        time: state.dueLogsTime,
      );
      emit(
        state.copyWith(
          dueLogsInAppEnabled: true,
          osPermissionGranted: true,
          dueLogsOsChannelEnabled: true,
        ),
      );
    } else {
      await notificationService.setDueLogsEnabled(false);
      await _dueLogsScheduler.syncSchedule(
        enabled: false,
        time: state.dueLogsTime,
      );
      emit(state.copyWith(dueLogsInAppEnabled: false));
    }
  }

  Future<void> _onUpdateEodTime(
    UpdateEodTimeRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    await notificationService.setEodTime(event.time);
    await notificationService.syncEodSchedule(
      enabled: state.isEodEffectivelyEnabled,
      time: event.time,
    );
    emit(state.copyWith(eodTime: event.time));
  }

  Future<void> _onUpdateDueLogsTime(
    UpdateDueLogsTimeRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    await notificationService.setDueLogsTime(event.time);
    await _dueLogsScheduler.syncSchedule(
      enabled: state.isDueLogsEffectivelyEnabled,
      time: event.time,
    );
    emit(state.copyWith(dueLogsTime: event.time));
  }

  void _onSetFilter(
    SetNotificationHistoryFilterRequested event,
    Emitter<NotificationsState> emit,
  ) {
    emit(state.copyWith(activeFilter: event.filter));
  }

  Future<void> _onMarkRead(
    MarkNotificationReadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final updated = await _historyService.markAsRead(event.id);
    emit(state.copyWith(history: updated));
  }

  Future<void> _onMarkAllRead(
    MarkAllNotificationsReadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final updated = await _historyService.markAllAsRead();
    emit(state.copyWith(history: updated));
  }

  Future<void> _onClearAll(
    ClearAllNotificationsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final updated = await _historyService.clearAll();
    emit(state.copyWith(history: updated));
  }

  Future<void> _onReloadHistory(
    ReloadNotificationHistoryRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final history = await _historyService.loadHistory();
    emit(state.copyWith(history: history));
  }

  Future<void> _onNotificationTapped(
    NotificationTappedEvent event,
    Emitter<NotificationsState> emit,
  ) async {
    AppLogger.info(_tag, 'Notification tapped (payload=${event.payload})');
    if (event.payload == NotificationChannels.eodPayload) {
      final history = await _historyService.recordTodayEodIfDue(
        enabled: state.isEodEffectivelyEnabled,
        scheduledTime: state.eodTime,
        title: NotificationService.eodTitle,
        body: NotificationService.eodBody,
        markReadImmediately: true,
      );
      emit(
        state.copyWith(
          history: history,
          pendingQuickLogNavigation: true,
        ),
      );
    } else if (event.payload == NotificationChannels.announcementsPayload) {
      final history = await _historyService.loadHistory();
      emit(
        state.copyWith(
          history: history,
          pendingHistoryNavigation: true,
        ),
      );
    } else if (event.payload == NotificationChannels.dueLogsPayload) {
      final history = await _historyService.loadHistory();
      emit(
        state.copyWith(
          history: history,
          pendingLogsNavigation: true,
        ),
      );
    }
  }

  void _onConsumeQuickLogNavigation(
    ConsumeQuickLogNavigationRequested event,
    Emitter<NotificationsState> emit,
  ) {
    if (state.pendingQuickLogNavigation) {
      emit(state.copyWith(pendingQuickLogNavigation: false));
    }
  }

  void _onConsumeHistoryNavigation(
    ConsumeHistoryNavigationRequested event,
    Emitter<NotificationsState> emit,
  ) {
    if (state.pendingHistoryNavigation) {
      emit(state.copyWith(pendingHistoryNavigation: false));
    }
  }

  void _onConsumeLogsNavigation(
    ConsumeLogsNavigationRequested event,
    Emitter<NotificationsState> emit,
  ) {
    if (state.pendingLogsNavigation) {
      emit(state.copyWith(pendingLogsNavigation: false));
    }
  }

  @override
  Future<void> close() {
    _tapSubscription?.cancel();
    _remoteTapSubscription?.cancel();
    _historyUpdateSubscription?.cancel();
    return super.close();
  }
}
