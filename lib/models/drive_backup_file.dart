import 'package:equatable/equatable.dart';

/// Represents a backup snapshot file stored in Google Drive's hidden `appDataFolder`.
class DriveBackupFile extends Equatable {
  final String id;
  final String name;
  final int sizeBytes;
  final DateTime createdAt;
  final int? logCount;
  final int? categoryCount;
  final String? description;

  const DriveBackupFile({
    required this.id,
    required this.name,
    required this.sizeBytes,
    required this.createdAt,
    this.logCount,
    this.categoryCount,
    this.description,
  });

  /// Formats byte size into human-readable string (e.g. "368.5 KB" or "2.4 MB").
  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Formats createdAt timestamp into a friendly human-readable format.
  String get formattedDate {
    final now = DateTime.now();
    final local = createdAt.toLocal();
    final isToday = local.year == now.year && local.month == now.month && local.day == now.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = local.year == yesterday.year && local.month == yesterday.month && local.day == yesterday.day;

    final hour = local.hour > 12 ? local.hour - 12 : (local.hour == 0 ? 12 : local.hour);
    final ampm = local.hour >= 12 ? 'PM' : 'AM';
    final minute = local.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$minute $ampm';

    if (isToday) {
      return 'Today at $timeStr';
    } else if (isYesterday) {
      return 'Yesterday at $timeStr';
    } else {
      final y = local.year;
      final m = local.month.toString().padLeft(2, '0');
      final d = local.day.toString().padLeft(2, '0');
      return '$y-$m-$d $timeStr';
    }
  }

  /// Summary badge text for entities in this cloud backup.
  String get entitySummary {
    final parts = <String>[];
    if (categoryCount != null) {
      parts.add('$categoryCount ${categoryCount == 1 ? "category" : "categories"}');
    }
    if (logCount != null) {
      parts.add('$logCount ${logCount == 1 ? "log" : "logs"}');
    }
    return parts.isEmpty ? 'Snapshot' : parts.join(' • ');
  }

  @override
  List<Object?> get props => [
        id,
        name,
        sizeBytes,
        createdAt,
        logCount,
        categoryCount,
        description,
      ];
}
