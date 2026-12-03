/// Utilities for formatting and parsing durations stored as total minutes.
class DurationUtils {
  DurationUtils._();

  /// Formats [totalMinutes] as `h:mm` (e.g. `90` -> `'1:30'`, `45` -> `'0:45'`).
  static String formatMinutes(double totalMinutes) {
    final isNegative = totalMinutes < 0;
    final rounded = totalMinutes.abs().round();
    final hours = rounded ~/ 60;
    final minutes = rounded % 60;
    final formatted = '$hours:${minutes.toString().padLeft(2, '0')}';
    return isNegative ? '-$formatted' : formatted;
  }

  /// Splits [totalMinutes] into non-negative `(hours, minutes)` components.
  static ({int hours, int minutes}) splitMinutes(double totalMinutes) {
    final rounded = totalMinutes.abs().round();
    return (hours: rounded ~/ 60, minutes: rounded % 60);
  }

  /// Parses a duration string (`1:30`, `1h 30m`, `90m`, `2h`, or plain `90`)
  /// into total minutes, returning `null` if [raw] cannot be parsed.
  static double? parseDuration(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // 1. Colon format: h:mm (or -h:mm)
    final colonMatch = RegExp(r'^(-?)(\d+):(\d{1,2})$').firstMatch(trimmed);
    if (colonMatch != null) {
      final isNeg = colonMatch.group(1) == '-';
      final hours = int.tryParse(colonMatch.group(2) ?? '');
      final mins = int.tryParse(colonMatch.group(3) ?? '');
      if (hours != null && mins != null) {
        final total = (hours * 60 + mins).toDouble();
        return isNeg ? -total : total;
      }
    }

    // 2. Unit format: 1h 30m, 1hr 30min, 2h, 45m
    final unitMatch = RegExp(
      r'^(?:(\d+(?:\.\d+)?)\s*h(?:r|rs|our|ours)?)?\s*(?:(\d+(?:\.\d+)?)\s*m(?:in|ins|inute|inutes)?)?$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (unitMatch != null &&
        (unitMatch.group(1) != null || unitMatch.group(2) != null)) {
      final h = double.tryParse(unitMatch.group(1) ?? '0') ?? 0;
      final m = double.tryParse(unitMatch.group(2) ?? '0') ?? 0;
      return h * 60 + m;
    }

    // 3. Plain number fallback (treated as total minutes)
    return double.tryParse(trimmed);
  }
}
