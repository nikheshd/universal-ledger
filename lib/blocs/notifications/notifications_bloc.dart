import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/notification_models.dart';
import '../../services/logging/app_logger.dart';
import '../../services/notifications/notification_history_service.dart';
import '../../services/notifications/notification_service.dart';
import 'notifications_event.dart';
import 'notifications_state.dart';

/// Coordinates local notification scheduling, OS channel sync, and history state.
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  static const String _tag = 'NotificationsBloc';
  final NotificationService notificationService;
  final NotificationHistoryService _historyService;
  StreamSubscription<String?>? _tapSubscription;

  NotificationsBloc({
    required this.notificationService,
    NotificationHistoryService? historyService,
  })  : _historyService = historyService ?? NotificationHistoryService(),
        super(const NotificationsState()) {
    on<LoadNotificationsRequested>(_onLoad);
    on<RefreshOsNotificationStateRequested>(_onRefreshOsState);
    on<RequestNotificationPermissionRequested>(_onRequestPermission);
    on<OpenAppNotificationSettingsRequested>(_onOpenAppSettings);
    on<OpenChannelSettingsRequested>(_onOpenChannelSettings);
    on<ToggleEodReminderRequested>(_onToggleEod);
    on<UpdateEodTimeRequested>(_onUpdateEodTime);
    on<SetNotificationHistoryFilterRequested>(_onSetFilter);
    on<MarkNotificationReadRequested>(_onMarkRead);
    on<MarkAllNotificationsReadRequested>(_onMarkAllRead);
    on<ClearAllNotificationsRequested>(_onClearAll);
    on<NotificationTappedEvent>(_onNotificationTapped);
    on<ConsumeQuickLogNavigationRequested>(_onConsumeQuickLogNavigation);

    _tapSubscription = notificationService.onNotificationTap.listen((payload) {
      add(NotificationTappedEvent(payload));
    });
  }

  Future<void> _onLoad(
    LoadNotificationsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    await notificationService.initialize();

    final eodEnabled = await notificationService.getEodEnabled();
    final eodTime = await notificationService.getEodTime();
    final osGranted = await notificationService.areNotificationsEnabledInOs();
    final channelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.eodReminderId);

    // Ensure daily schedule matches current settings.
    await notificationService.syncEodSchedule(
      enabled: eodEnabled && osGranted && channelEnabled,
      time: eodTime,
    );

    final launchPayload = notificationService.consumeInitialLaunchPayload();
    final launchedFromEod = launchPayload == NotificationChannels.eodPayload;

    final history = await _historyService.recordTodayEodIfDue(
      enabled: eodEnabled && osGranted && channelEnabled,
      scheduledTime: eodTime,
      title: NotificationService.eodTitle,
      body: NotificationService.eodBody,
      markReadImmediately: launchedFromEod,
    );

    AppLogger.info(
      _tag,
      'Loaded notifications (osGranted=$osGranted, channelEnabled=$channelEnabled, inAppEnabled=$eodEnabled, historyCount=${history.length})',
    );

    emit(
      state.copyWith(
        isLoaded: true,
        osPermissionGranted: osGranted,
        eodInAppEnabled: eodEnabled,
        eodOsChannelEnabled: channelEnabled,
        eodTime: eodTime,
        history: history,
        pendingQuickLogNavigation: launchedFromEod,
      ),
    );
  }

  Future<void> _onRefreshOsState(
    RefreshOsNotificationStateRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final osGranted = await notificationService.areNotificationsEnabledInOs();
    final channelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.eodReminderId);

    final effective = state.eodInAppEnabled && osGranted && channelEnabled;
    await notificationService.syncEodSchedule(
      enabled: effective,
      time: state.eodTime,
    );

    final history = await _historyService.recordTodayEodIfDue(
      enabled: effective,
      scheduledTime: state.eodTime,
      title: NotificationService.eodTitle,
      body: NotificationService.eodBody,
    );

    AppLogger.info(
      _tag,
      'Refreshed OS notification state (osGranted=$osGranted, channelEnabled=$channelEnabled)',
    );

    emit(
      state.copyWith(
        osPermissionGranted: osGranted,
        eodOsChannelEnabled: channelEnabled,
        history: history,
      ),
    );
  }

  Future<void> _onRequestPermission(
    RequestNotificationPermissionRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final granted = await notificationService.requestPermission();
    final channelEnabled = await notificationService
        .isChannelEnabledInOs(NotificationChannels.eodReminderId);

    if (granted && state.eodInAppEnabled && channelEnabled) {
      await notificationService.syncEodSchedule(
        enabled: true,
        time: state.eodTime,
      );
    }

    AppLogger.info(
      _tag,
      'Requested notification permission (granted=$granted, channelEnabled=$channelEnabled)',
    );

    emit(
      state.copyWith(
        osPermissionGranted: granted,
        eodOsChannelEnabled: channelEnabled,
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
        AppLogger.warn(_tag, 'OS channel ${NotificationChannels.eodReminderId} is disabled; opening channel settings');
        // Persist in-app intent and direct user to Android channel settings.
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

  @override
  Future<void> close() {
    _tapSubscription?.cancel();
    return super.close();
  }
}
