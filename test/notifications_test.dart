import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/notifications/notifications_bloc.dart';
import 'package:universal_ledger/blocs/notifications/notifications_event.dart';
import 'package:universal_ledger/models/notification_models.dart';
import 'package:universal_ledger/screens/notifications/notification_history_screen.dart';
import 'package:universal_ledger/screens/settings/notification_settings_screen.dart';
import 'package:universal_ledger/services/notifications/due_logs_notification_scheduler.dart';
import 'package:universal_ledger/services/notifications/fcm_service.dart';
import 'package:universal_ledger/services/notifications/notification_history_service.dart';
import 'package:universal_ledger/services/notifications/notification_service.dart';

class FakeNotificationService extends NotificationService {
  bool initialized = false;
  bool osPermissionGranted = true;
  bool osEodChannelEnabled = true;
  bool osAnnouncementsChannelEnabled = true;
  bool osDueLogsChannelEnabled = true;
  bool inAppEodEnabled = true;
  bool inAppAnnouncementsEnabled = true;
  bool inAppDueLogsEnabled = true;
  TimeOfDay eodTime = NotificationChannels.defaultEodTime;
  TimeOfDay dueLogsTime = NotificationChannels.defaultDueLogsTime;
  String? initialPayload;
  int scheduleSyncCount = 0;
  bool? lastSyncedEnabled;
  TimeOfDay? lastSyncedTime;
  String? openedChannelSettingsId;
  bool openedAppSettings = false;

  final StreamController<String?> _controller =
      StreamController<String?>.broadcast();

  @override
  Stream<String?> get onNotificationTap => _controller.stream;

  @override
  String? consumeInitialLaunchPayload() {
    final p = initialPayload;
    initialPayload = null;
    return p;
  }

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<bool> requestPermission() async => osPermissionGranted;

  @override
  Future<bool> areNotificationsEnabledInOs() async => osPermissionGranted;

  @override
  Future<bool> isChannelEnabledInOs(String channelId) async {
    if (channelId == NotificationChannels.announcementsId) {
      return osAnnouncementsChannelEnabled;
    }
    if (channelId == NotificationChannels.dueLogsId) {
      return osDueLogsChannelEnabled;
    }
    return osEodChannelEnabled;
  }

  @override
  Future<void> openChannelSettings(String channelId) async {
    openedChannelSettingsId = channelId;
  }

  @override
  Future<void> openAppNotificationSettings() async {
    openedAppSettings = true;
  }

  @override
  Future<bool> getEodEnabled() async => inAppEodEnabled;

  @override
  Future<void> setEodEnabled(bool enabled) async {
    inAppEodEnabled = enabled;
  }

  @override
  Future<bool> getAnnouncementsEnabled() async => inAppAnnouncementsEnabled;

  @override
  Future<void> setAnnouncementsEnabled(bool enabled) async {
    inAppAnnouncementsEnabled = enabled;
  }

  @override
  Future<bool> getDueLogsEnabled() async => inAppDueLogsEnabled;

  @override
  Future<void> setDueLogsEnabled(bool enabled) async {
    inAppDueLogsEnabled = enabled;
  }

  @override
  Future<TimeOfDay> getDueLogsTime() async => dueLogsTime;

  @override
  Future<void> setDueLogsTime(TimeOfDay time) async {
    dueLogsTime = time;
  }

  @override
  Future<TimeOfDay> getEodTime() async => eodTime;

  @override
  Future<void> setEodTime(TimeOfDay time) async {
    eodTime = time;
  }

  @override
  Future<void> syncEodSchedule({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    scheduleSyncCount++;
    lastSyncedEnabled = enabled;
    lastSyncedTime = time;
  }

  void emitTap(String? payload) {
    _controller.add(payload);
  }

  @override
  void dispose() {
    _controller.close();
  }
}

class FakeFcmService extends FcmService {
  bool initialized = false;
  bool? lastSubscribedAnnouncements;
  String? initialRemotePayload;

  final StreamController<void> _historyController =
      StreamController<void>.broadcast();
  final StreamController<String?> _tapController =
      StreamController<String?>.broadcast();

  FakeFcmService({
    required super.notificationService,
    super.historyService,
  });

  @override
  Stream<void> get onHistoryUpdated => _historyController.stream;

  @override
  Stream<String?> get onRemoteNotificationTap => _tapController.stream;

  @override
  String? consumeInitialRemotePayload() {
    final p = initialRemotePayload;
    initialRemotePayload = null;
    return p;
  }

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> syncAnnouncementsSubscription(bool enabled) async {
    lastSubscribedAnnouncements = enabled;
  }

  void emitRemoteTap(String? payload) {
    _tapController.add(payload);
  }

  @override
  void dispose() {
    _historyController.close();
    _tapController.close();
  }
}

class FakeDueLogsScheduler extends DueLogsNotificationScheduler {
  bool? lastSyncedEnabled;
  TimeOfDay? lastSyncedTime;

  @override
  Future<void> syncSchedule({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    lastSyncedEnabled = enabled;
    lastSyncedTime = time;
  }
}

class InMemoryHistoryService extends NotificationHistoryService {
  List<NotificationHistoryItem> items = [];

  @override
  Future<List<NotificationHistoryItem>> loadHistory() async => List.from(items);

  @override
  Future<List<NotificationHistoryItem>> addItem(
      NotificationHistoryItem item) async {
    items = [item, ...items.where((e) => e.id != item.id)];
    return List.from(items);
  }

  @override
  Future<List<NotificationHistoryItem>> markAsRead(String id) async {
    items = items.map((e) => e.id == id ? e.copyWith(isRead: true) : e).toList();
    return List.from(items);
  }

  @override
  Future<List<NotificationHistoryItem>> markAllAsRead() async {
    items = items.map((e) => e.copyWith(isRead: true)).toList();
    return List.from(items);
  }

  @override
  Future<List<NotificationHistoryItem>> clearAll() async {
    items = [];
    return [];
  }

  @override
  Future<List<NotificationHistoryItem>> recordTodayEodIfDue({
    required bool enabled,
    required TimeOfDay scheduledTime,
    required String title,
    required String body,
    DateTime? now,
    bool markReadImmediately = false,
  }) async {
    return List.from(items);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('NotificationHistoryService', () {
    test('records today EOD reminder only once after scheduled time', () async {
      final service = NotificationHistoryService();
      final beforeTime = DateTime(2026, 11, 30, 20, 30);
      final afterTime = DateTime(2026, 11, 30, 21, 15);

      var items = await service.recordTodayEodIfDue(
        enabled: true,
        scheduledTime: const TimeOfDay(hour: 21, minute: 0),
        title: 'End of Day Reminder',
        body: 'Log your day',
        now: beforeTime,
      );
      expect(items, isEmpty);

      items = await service.recordTodayEodIfDue(
        enabled: true,
        scheduledTime: const TimeOfDay(hour: 21, minute: 0),
        title: 'End of Day Reminder',
        body: 'Log your day',
        now: afterTime,
      );
      expect(items, hasLength(1));
      expect(items.first.isRead, isFalse);

      // Calling again on the same day does not duplicate.
      items = await service.recordTodayEodIfDue(
        enabled: true,
        scheduledTime: const TimeOfDay(hour: 21, minute: 0),
        title: 'End of Day Reminder',
        body: 'Log your day',
        now: afterTime.add(const Duration(minutes: 10)),
      );
      expect(items, hasLength(1));

      // Mark read & clear all.
      items = await service.markAsRead(items.first.id);
      expect(items.first.isRead, isTrue);

      items = await service.clearAll();
      expect(items, isEmpty);
    });
  });

  group('NotificationsBloc', () {
    test('loads default 9:00 PM schedule and syncs OS channel state', () async {
      final fakeService = FakeNotificationService();
      final fakeFcm = FakeFcmService(notificationService: fakeService);
      final bloc = NotificationsBloc(
        notificationService: fakeService,
        fcmService: fakeFcm,
      );

      bloc.add(const LoadNotificationsRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.isLoaded, isTrue);
      expect(bloc.state.eodTime, const TimeOfDay(hour: 21, minute: 0));
      expect(bloc.state.isEodEffectivelyEnabled, isTrue);
      expect(bloc.state.isAnnouncementsEffectivelyEnabled, isTrue);
      expect(fakeService.lastSyncedEnabled, isTrue);
      expect(fakeFcm.lastSubscribedAnnouncements, isTrue);

      await bloc.close();
    });

    test('toggling ON opens Android channel settings when OS channel is disabled', () async {
      final fakeService = FakeNotificationService()
        ..inAppEodEnabled = false
        ..osEodChannelEnabled = false;
      final fakeFcm = FakeFcmService(notificationService: fakeService);
      final bloc = NotificationsBloc(
        notificationService: fakeService,
        fcmService: fakeFcm,
      );

      bloc.add(const LoadNotificationsRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      bloc.add(const ToggleEodReminderRequested(true));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        fakeService.openedChannelSettingsId,
        NotificationChannels.eodReminderId,
      );
      expect(bloc.state.isEodEffectivelyEnabled, isFalse);

      // Simulate user enabling channel in Android Settings and returning to app.
      fakeService.osEodChannelEnabled = true;
      bloc.add(const RefreshOsNotificationStateRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.isEodEffectivelyEnabled, isTrue);
      expect(fakeService.lastSyncedEnabled, isTrue);

      await bloc.close();
    });

    test('toggling Updates & Tips syncs FCM topic subscription and OS channel', () async {
      final fakeService = FakeNotificationService()
        ..inAppAnnouncementsEnabled = false
        ..osAnnouncementsChannelEnabled = false;
      final fakeFcm = FakeFcmService(notificationService: fakeService);
      final bloc = NotificationsBloc(
        notificationService: fakeService,
        fcmService: fakeFcm,
      );

      bloc.add(const LoadNotificationsRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(fakeFcm.lastSubscribedAnnouncements, isFalse);

      bloc.add(const ToggleAnnouncementsRequested(true));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        fakeService.openedChannelSettingsId,
        NotificationChannels.announcementsId,
      );

      fakeService.osAnnouncementsChannelEnabled = true;
      bloc.add(const RefreshOsNotificationStateRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.isAnnouncementsEffectivelyEnabled, isTrue);
      expect(fakeFcm.lastSubscribedAnnouncements, isTrue);

      bloc.add(const ToggleAnnouncementsRequested(false));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.isAnnouncementsEffectivelyEnabled, isFalse);
      expect(fakeFcm.lastSubscribedAnnouncements, isFalse);

      await bloc.close();
    });

    test('toggling Due Logs syncs WorkManager schedule and opens Logs tab on tap', () async {
      final fakeService = FakeNotificationService()
        ..inAppDueLogsEnabled = false
        ..osDueLogsChannelEnabled = false;
      final fakeFcm = FakeFcmService(notificationService: fakeService);
      final fakeDueLogs = FakeDueLogsScheduler();
      final bloc = NotificationsBloc(
        notificationService: fakeService,
        fcmService: fakeFcm,
        dueLogsScheduler: fakeDueLogs,
      );

      bloc.add(const LoadNotificationsRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(fakeDueLogs.lastSyncedEnabled, isFalse);

      bloc.add(const ToggleDueLogsRequested(true));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        fakeService.openedChannelSettingsId,
        NotificationChannels.dueLogsId,
      );

      fakeService.osDueLogsChannelEnabled = true;
      bloc.add(const RefreshOsNotificationStateRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.isDueLogsEffectivelyEnabled, isTrue);
      expect(fakeDueLogs.lastSyncedEnabled, isTrue);

      fakeService.emitTap(NotificationChannels.dueLogsPayload);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.pendingLogsNavigation, isTrue);

      bloc.add(const ConsumeLogsNavigationRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.pendingLogsNavigation, isFalse);

      await bloc.close();
    });

    test('notification tap sets pendingQuickLogNavigation and remote tap sets pendingHistoryNavigation', () async {
      final fakeService = FakeNotificationService();
      final fakeFcm = FakeFcmService(notificationService: fakeService);
      final bloc = NotificationsBloc(
        notificationService: fakeService,
        fcmService: fakeFcm,
      );

      bloc.add(const LoadNotificationsRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      fakeService.emitTap(NotificationChannels.eodPayload);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.pendingQuickLogNavigation, isTrue);

      bloc.add(const ConsumeQuickLogNavigationRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.pendingQuickLogNavigation, isFalse);

      fakeFcm.emitRemoteTap(NotificationChannels.announcementsPayload);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.pendingHistoryNavigation, isTrue);

      bloc.add(const ConsumeHistoryNavigationRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.pendingHistoryNavigation, isFalse);

      await bloc.close();
    });
  });

  group('Notification Screens', () {
    testWidgets('NotificationHistoryScreen filters, navigates to settings, and clears all',
        (tester) async {
      final fakeService = FakeNotificationService();
      final historyService = InMemoryHistoryService()
        ..items = [
          NotificationHistoryItem(
            id: '1',
            title: 'Unread Reminder',
            body: 'Log today',
            channelId: NotificationChannels.eodReminderId,
            timestamp: DateTime(2026, 11, 30, 21, 0),
            isRead: false,
          ),
          NotificationHistoryItem(
            id: '2',
            title: 'Read Reminder',
            body: 'Logged yesterday',
            channelId: NotificationChannels.eodReminderId,
            timestamp: DateTime(2026, 11, 29, 21, 0),
            isRead: true,
          ),
        ];

      final fakeFcm = FakeFcmService(
        notificationService: fakeService,
        historyService: historyService,
      );
      final bloc = NotificationsBloc(
        notificationService: fakeService,
        fcmService: fakeFcm,
        historyService: historyService,
      )..add(const LoadNotificationsRequested());

      await tester.pumpWidget(
        BlocProvider<NotificationsBloc>(
          create: (_) => bloc,
          child: const MaterialApp(
            home: NotificationHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Unread Reminder'), findsOneWidget);
      expect(find.text('Read Reminder'), findsOneWidget);

      await tester.tap(find.byKey(const Key('notifications_filter_unread')));
      await tester.pumpAndSettle();
      expect(find.text('Unread Reminder'), findsOneWidget);
      expect(find.text('Read Reminder'), findsNothing);

      await tester.tap(find.byKey(const Key('notifications_filter_read')));
      await tester.pumpAndSettle();
      expect(find.text('Unread Reminder'), findsNothing);
      expect(find.text('Read Reminder'), findsOneWidget);

      // Clear all via confirmation dialog.
      await tester.tap(find.byKey(const Key('notifications_clear_all_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      expect(find.text('No read notifications'), findsOneWidget);

      // Navigate to NotificationSettingsScreen via gear icon.
      await tester.tap(find.byKey(const Key('notifications_settings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationSettingsScreen), findsOneWidget);
      expect(find.byKey(const Key('notif_eod_toggle')), findsOneWidget);
      expect(find.byKey(const Key('notif_eod_time_tile')), findsOneWidget);
      expect(find.byKey(const Key('notif_due_logs_toggle')), findsOneWidget);
      expect(find.byKey(const Key('notif_due_logs_time_tile')), findsOneWidget);
      expect(find.byKey(const Key('notif_announcements_toggle')), findsOneWidget);

      fakeFcm.dispose();
      fakeService.dispose();
    });
  });
}
