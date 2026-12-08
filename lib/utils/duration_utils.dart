import '../database/database.dart';
import 'formula_evaluator.dart';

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

  /// Formats aggregated [totalMinutes] into readable top-2 units
  /// (e.g. `'2 days 10 hrs'`, `'2 hrs 15 mins'`, `'45 mins'`).
  static String formatAggregatedMinutes(double totalMinutes) {
    final isNegative = totalMinutes < 0;
    final rounded = totalMinutes.abs().round();
    if (rounded == 0) return '0 mins';

    final days = rounded ~/ 1440;
    final hours = (rounded % 1440) ~/ 60;
    final minutes = rounded % 60;

    final parts = <String>[];
    if (days > 0) {
      parts.add('$days ${days == 1 ? 'day' : 'days'}');
      if (hours > 0) {
        parts.add('$hours ${hours == 1 ? 'hr' : 'hrs'}');
      }
    } else if (hours > 0) {
      parts.add('$hours ${hours == 1 ? 'hr' : 'hrs'}');
      if (minutes > 0) {
        parts.add('$minutes ${minutes == 1 ? 'min' : 'mins'}');
      }
    } else {
      parts.add('$minutes ${minutes == 1 ? 'min' : 'mins'}');
    }

    final result = parts.join(' ');
    return isNegative ? '-$result' : result;
  }

  /// Returns `true` when [formula] evaluates a Duration numeric field on [template]
  /// (and is not a `COUNT(...)` aggregation).
  static bool isDurationFormula(String formula, Template? template) {
    if (template == null || formula.trim().isEmpty) return false;
    final upper = formula.trim().toUpperCase();
    if (upper.startsWith('COUNT(')) return false;

    final durationMap =
        FormulaEvaluator.parseDurationNumericsFromConfig(template.fieldsConfigJson);
    if (durationMap.isEmpty) return false;

    final labels = [
      template.numeric1Label,
      template.numeric2Label,
      template.numeric3Label,
      template.numeric4Label,
      template.numeric5Label,
      template.numeric6Label,
      template.numeric7Label,
      template.numeric8Label,
      template.numeric9Label,
      template.numeric10Label,
    ];
    final lowerFormula = formula.toLowerCase();
    for (final entry in durationMap.entries) {
      if (entry.value != true) continue;
      final idx = entry.key;
      if (RegExp('\\bnumeric$idx\\b', caseSensitive: false).hasMatch(lowerFormula)) {
        return true;
      }
      final label = labels[idx - 1]?.trim();
      if (label != null && label.isNotEmpty) {
        final lowerLabel = label.toLowerCase();
        final escapedLabel = RegExp.escape(lowerLabel);
        if (lowerFormula.contains('[$lowerLabel]') ||
            RegExp('(?:^|[(,\\s])$escapedLabel(?:\\s*[),]|\\\$)')
                .hasMatch(lowerFormula)) {
          return true;
        }
      }
    }
    return false;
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
