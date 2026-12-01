import 'dart:async';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../models/notification_models.dart';
import '../logging/app_logger.dart';
import 'notification_history_service.dart';
import 'notification_service.dart';

/// Top-level background FCM handler invoked when a remote message arrives while
/// the app is in the background or terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (!kIsWeb &&
        !Platform.isWindows &&
        !Platform.isLinux &&
        Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }

    final item = FcmService.toHistoryItem(message, isRead: false);
    if (item != null) {
      await NotificationHistoryService().addItem(item);
    }
  } catch (e, st) {
    AppLogger.error('FcmBackground', 'Background FCM handler failed', e, st);
  }
}

/// Manages Firebase Cloud Messaging (FCM) topic subscriptions, foreground display,
/// and notification history synchronization.
class FcmService {
  static const String _tag = 'FcmService';

  final NotificationService notificationService;
  final NotificationHistoryService _historyService;

  final StreamController<void> _historyUpdatedController =
      StreamController<void>.broadcast();
  final StreamController<String?> _remoteTapController =
      StreamController<String?>.broadcast();

  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSub;
  bool _initialized = false;
  String? _initialRemotePayload;

  FcmService({
    required this.notificationService,
    NotificationHistoryService? historyService,
  }) : _historyService = historyService ?? NotificationHistoryService();

  bool get _isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);

  /// Fires whenever an incoming or tapped FCM message updates local history.
  Stream<void> get onHistoryUpdated => _historyUpdatedController.stream;

  /// Fires when the user taps an FCM notification while the app is running in background.
  Stream<String?> get onRemoteNotificationTap => _remoteTapController.stream;

  /// Consumes and clears any FCM payload that cold-started the app.
  String? consumeInitialRemotePayload() {
    final payload = _initialRemotePayload;
    _initialRemotePayload = null;
    return payload;
  }

  /// Converts a [RemoteMessage] into a [NotificationHistoryItem], or returns null
  /// if the message has neither notification nor title/body data.
  static NotificationHistoryItem? toHistoryItem(
    RemoteMessage message, {
    required bool isRead,
  }) {
    final title = message.notification?.title ??
        message.data['title'] as String? ??
        '';
    final body = message.notification?.body ??
        message.data['body'] as String? ??
        '';
    if (title.isEmpty && body.isEmpty) return null;

    final channelId = message.data['channel_id'] as String? ??
        NotificationChannels.announcementsId;
    final payload = message.data['action'] as String? ??
        message.data['payload'] as String? ??
        NotificationChannels.announcementsPayload;
    final id = message.messageId ??
        'fcm_${(message.sentTime ?? DateTime.now()).millisecondsSinceEpoch}';

    return NotificationHistoryItem(
      id: id,
      title: title.isNotEmpty ? title : NotificationChannels.announcements.channelName,
      body: body,
      channelId: channelId,
      timestamp: message.sentTime ?? DateTime.now(),
      isRead: isRead,
      payload: payload,
    );
  }

  /// Initializes FCM listeners and checks if the app was cold-started from a remote tap.
  Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;
    _initialized = true;

    try {
      if (Firebase.apps.isEmpty) {
        AppLogger.warn(_tag, 'Firebase not initialized; skipping FCM setup');
        return;
      }

      final messaging = FirebaseMessaging.instance;

      _onMessageSub = FirebaseMessaging.onMessage.listen((message) async {
        AppLogger.info(_tag, 'Received foreground FCM message');
        final item = toHistoryItem(message, isRead: false);
        if (item != null) {
          await _historyService.addItem(item);
          _historyUpdatedController.add(null);
          await notificationService.showRemoteNotification(
            id: item.id.hashCode & 0x7fffffff,
            title: item.title,
            body: item.body,
            channelId: item.channelId,
            payload: item.payload,
          );
        }
      });

      _onMessageOpenedSub =
          FirebaseMessaging.onMessageOpenedApp.listen((message) async {
        AppLogger.info(_tag, 'Opened app from background FCM notification');
        final item = toHistoryItem(message, isRead: true);
        if (item != null) {
          await _historyService.addItem(item);
          await _historyService.markAsRead(item.id);
          _historyUpdatedController.add(null);
          _remoteTapController.add(item.payload);
        }
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        AppLogger.info(_tag, 'App cold-started from FCM notification');
        final item = toHistoryItem(initialMessage, isRead: true);
        if (item != null) {
          await _historyService.addItem(item);
          await _historyService.markAsRead(item.id);
          _initialRemotePayload = item.payload;
        }
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to initialize FCM service', e, st);
    }
  }

  /// Subscribes to or unsubscribes from the developer announcements FCM topic.
  Future<void> syncAnnouncementsSubscription(bool enabled) async {
    if (!_isSupportedPlatform) return;
    try {
      if (Firebase.apps.isEmpty) return;
      final messaging = FirebaseMessaging.instance;
      if (enabled) {
        await messaging.subscribeToTopic(NotificationChannels.announcementsTopic);
        AppLogger.info(_tag, 'Subscribed to FCM topic ${NotificationChannels.announcementsTopic}');
      } else {
        await messaging.unsubscribeFromTopic(NotificationChannels.announcementsTopic);
        AppLogger.info(_tag, 'Unsubscribed from FCM topic ${NotificationChannels.announcementsTopic}');
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to sync FCM topic subscription', e, st);
    }
  }

  void dispose() {
    _onMessageSub?.cancel();
    _onMessageOpenedSub?.cancel();
    _historyUpdatedController.close();
    _remoteTapController.close();
  }
}
