import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/notification_models.dart';
import '../logging/app_logger.dart';

/// Persists and manages local notification history using [SharedPreferences].
class NotificationHistoryService {
  static const String _tag = 'NotificationHistoryService';
  static const String _historyKey = 'vidha_notification_history_v1';
  static const String _lastEodRecordedDateKey = 'vidha_last_eod_recorded_date_v1';
  static const int _maxHistoryItems = 200;

  /// Loads all stored notification history items, newest first.
  Future<List<NotificationHistoryItem>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map(NotificationHistoryItem.fromJson)
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return items;
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to decode notification history', e, st);
      return [];
    }
  }

  Future<void> _saveHistory(List<NotificationHistoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = items.take(_maxHistoryItems).toList();
    final encoded = jsonEncode(trimmed.map((e) => e.toJson()).toList());
    await prefs.setString(_historyKey, encoded);
  }

  /// Inserts a new notification item at the top if an item with the same [id] does not exist.
  Future<List<NotificationHistoryItem>> addItem(NotificationHistoryItem item) async {
    final items = await loadHistory();
    if (items.any((existing) => existing.id == item.id)) {
      return items;
    }
    final updated = [item, ...items]
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    await _saveHistory(updated);
    return updated;
  }

  /// Marks a single notification [id] as read.
  Future<List<NotificationHistoryItem>> markAsRead(String id) async {
    final items = await loadHistory();
    final updated = items
        .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
        .toList();
    await _saveHistory(updated);
    return updated;
  }

  /// Marks all notifications as read.
  Future<List<NotificationHistoryItem>> markAllAsRead() async {
    final items = await loadHistory();
    final updated = items.map((item) => item.copyWith(isRead: true)).toList();
    await _saveHistory(updated);
    return updated;
  }

  /// Clears all notification history items.
  Future<List<NotificationHistoryItem>> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
    AppLogger.info(_tag, 'Cleared notification history');
    return [];
  }

  /// Records today's End of Day reminder into history if its scheduled time has passed
  /// while the app was closed and it hasn't been recorded for today yet.
  Future<List<NotificationHistoryItem>> recordTodayEodIfDue({
    required bool enabled,
    required TimeOfDay scheduledTime,
    required String title,
    required String body,
    DateTime? now,
    bool markReadImmediately = false,
  }) async {
    final items = await loadHistory();
    if (!enabled) return items;

    final current = now ?? DateTime.now();
    final todayScheduled = DateTime(
      current.year,
      current.month,
      current.day,
      scheduledTime.hour,
      scheduledTime.minute,
    );

    if (current.isBefore(todayScheduled)) {
      return items;
    }

    final dateKey =
        '${current.year}-${current.month.toString().padLeft(2, '0')}-${current.day.toString().padLeft(2, '0')}';
    final prefs = await SharedPreferences.getInstance();
    final lastRecorded = prefs.getString(_lastEodRecordedDateKey);
    final itemId = 'eod_$dateKey';

    if (lastRecorded == dateKey && items.any((i) => i.id == itemId)) {
      return items;
    }

    await prefs.setString(_lastEodRecordedDateKey, dateKey);
    return addItem(
      NotificationHistoryItem(
        id: itemId,
        title: title,
        body: body,
        channelId: NotificationChannels.eodReminderId,
        timestamp: todayScheduled,
        isRead: markReadImmediately,
        payload: NotificationChannels.eodPayload,
      ),
    );
  }
}
