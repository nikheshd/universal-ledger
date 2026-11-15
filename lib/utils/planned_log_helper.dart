import 'dart:convert';
import '../database/database.dart';

/// Helper class for managing planned / future logs and their lifecycle states.
class PlannedLogHelper {
  /// Returns true if the log has metadata marking it as a planned / unconfirmed entry.
  static bool isPlanned(Log log) {
    if (log.metadataJson != null && log.metadataJson!.isNotEmpty) {
      try {
        final decoded = jsonDecode(log.metadataJson!);
        if (decoded is Map && decoded['isPlanned'] == true) {
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  /// Injects or updates the 'isPlanned' boolean flag inside [existingJson].
  static String setPlanned(String? existingJson, bool isPlanned) {
    Map<String, dynamic> map = {};
    if (existingJson != null && existingJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }
    if (isPlanned) {
      map['isPlanned'] = true;
    } else {
      map.remove('isPlanned');
      map['isPlanned'] = false;
    }
    return jsonEncode(map);
  }

  /// Checks if a log is scheduled for a future date (after today).
  static bool isUpcoming(Log log, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final todayEnd = DateTime(current.year, current.month, current.day, 23, 59, 59, 999);
    return log.logTime.isAfter(todayEnd);
  }

  /// Checks if a log was planned for the future and is now due (today or overdue),
  /// but has not yet been confirmed/logged.
  static bool isDue(Log log, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final todayEnd = DateTime(current.year, current.month, current.day, 23, 59, 59, 999);
    return isPlanned(log) && !log.logTime.isAfter(todayEnd);
  }
}
