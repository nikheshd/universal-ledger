import '../database/database.dart';

/// Utility for interpolating, evaluating, and generating log display format patterns.
///
/// Converts templated format strings (e.g. `"[Weight] [Unit: kg] • [Reps] reps"`)
/// into human-readable formatted summaries for log cards and detail sheets.
class DisplayFormatHelper {
  /// Formats a [value] into a concise, readable string.
  ///
  /// Whole numbers are formatted without decimals (e.g. `12`), while non-integers
  /// retain up to two decimal places without trailing zeroes (e.g. `12.5`).
  static String formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  /// Formats a log's display string given a [log] entity and its optional parent [template].
  ///
  /// If [template] defines a custom `displayFormat`, evaluates the pattern against [log]'s
  /// numeric and unit fields. Otherwise, falls back to joining active numerics with a bullet (`•`),
  /// or returns the log's name or `'Logged'`.
  static String formatLogValue({
    required Log log,
    required Template? template,
  }) {
    final format = template?.displayFormat;
    final numValues = [log.numeric1, log.numeric2, log.numeric3, log.numeric4];
    final numLabels = [
      template?.numeric1Label,
      template?.numeric2Label,
      template?.numeric3Label,
      template?.numeric4Label,
    ];
    final unitLabels = [
      template?.unit1Label,
      template?.unit2Label,
      template?.unit3Label,
      template?.unit4Label,
    ];

    if (format != null && format.trim().isNotEmpty) {
      final evaluated = evaluateFormat(
        format: format,
        numericValues: numValues.map((v) => v != null ? formatNumber(v) : '').toList(),
        numericLabels: numLabels,
        unitLabels: unitLabels,
      );
      if (evaluated.trim().isNotEmpty) return evaluated.trim();
    }

    // Default fallback when no displayFormat is defined
    final parts = <String>[];
    for (int i = 0; i < 4; i++) {
      final v = numValues[i];
      if (v != null) {
        final unit = unitLabels[i]?.trim() ?? '';
        parts.add('${formatNumber(v)}${unit.isNotEmpty ? ' $unit' : ''}');
      }
    }

    if (parts.isNotEmpty) {
      return parts.join(' • ');
    }

    if (log.name != null && log.name!.trim().isNotEmpty) {
      return log.name!.trim();
    }

    return 'Logged';
  }

  /// Evaluates a format pattern with provided numeric values, field labels, and unit labels.
  static String evaluateFormat({
    required String format,
    required List<String> numericValues,
    required List<String?> numericLabels,
    required List<String?> unitLabels,
  }) {
    String result = format;

    // Pass 1: Replace explicit [Unit: label] or positional [Unit 1] tokens first
    for (int i = 0; i < 4; i++) {
      final unitLabel = (i < unitLabels.length && unitLabels[i] != null) ? unitLabels[i]!.trim() : '';
      if (unitLabel.isNotEmpty) {
        result = result.replaceAll(
          RegExp('\\[unit:\\s*${RegExp.escape(unitLabel)}\\]', caseSensitive: false),
          unitLabel,
        );
      }
      result = result.replaceAll(
        RegExp('\\[unit\\s*${i + 1}\\]', caseSensitive: false),
        unitLabel,
      );
    }

    // Pass 2: Replace numeric tokens
    for (int i = 0; i < 4; i++) {
      final numStr = i < numericValues.length ? numericValues[i] : '';
      final numLabel = (i < numericLabels.length && numericLabels[i] != null) ? numericLabels[i]!.trim() : '';
      final unitLabel = (i < unitLabels.length && unitLabels[i] != null) ? unitLabels[i]!.trim() : '';

      if (numLabel.isNotEmpty) {
        // If numeric label and unit label share the same text, use case-sensitive matching
        final bool sameAsUnit = unitLabel.isNotEmpty && numLabel.toLowerCase() == unitLabel.toLowerCase();
        result = result.replaceAll(
          RegExp('\\[${RegExp.escape(numLabel)}\\]', caseSensitive: sameAsUnit),
          numStr,
        );
      }

      // Replace generic positional tokens: [Num 1], [num1], [num 1], [Numeric 1], etc.
      result = result
          .replaceAll(RegExp('\\[num\\s*${i + 1}\\]', caseSensitive: false), numStr)
          .replaceAll(RegExp('\\[numeric\\s*${i + 1}\\]', caseSensitive: false), numStr);
    }

    // Pass 3: Replace remaining unit tokens
    for (int i = 0; i < 4; i++) {
      final numLabel = (i < numericLabels.length && numericLabels[i] != null) ? numericLabels[i]!.trim() : '';
      final unitLabel = (i < unitLabels.length && unitLabels[i] != null) ? unitLabels[i]!.trim() : '';

      if (unitLabel.isNotEmpty) {
        final bool sameAsNum = numLabel.isNotEmpty && numLabel.toLowerCase() == unitLabel.toLowerCase();
        result = result.replaceAll(
          RegExp('\\[${RegExp.escape(unitLabel)}\\]', caseSensitive: sameAsNum),
          unitLabel,
        );
      }
    }

    return result;
  }

  /// Generates a realistic live preview of what the format will evaluate to.
  static String generatePreview({
    required String format,
    required List<String> numericLabels,
    required List<String> unitLabels,
    int activeCount = 0,
  }) {
    final sampleValues = ['80', '12', '4', '1'];

    if (format.trim().isEmpty) {
      final parts = <String>[];
      for (int i = 0; i < activeCount && i < 4; i++) {
        final unit = i < unitLabels.length && unitLabels[i].trim().isNotEmpty ? ' ${unitLabels[i].trim()}' : '';
        parts.add('${sampleValues[i]}$unit');
      }
      return parts.isNotEmpty ? parts.join(' • ') : '—';
    }

    final evaluated = evaluateFormat(
      format: format,
      numericValues: sampleValues,
      numericLabels: numericLabels,
      unitLabels: unitLabels,
    );

    return evaluated.trim().isNotEmpty ? evaluated.trim() : '—';
  }

  /// Automatically generates a recommended default format pattern.
  static String generateDefaultFormat({
    required List<String> numericLabels,
    required List<String> unitLabels,
    required int activeCount,
  }) {
    if (activeCount == 0) return '';
    final parts = <String>[];
    for (int i = 0; i < activeCount && i < 4; i++) {
      final numToken = (i < numericLabels.length && numericLabels[i].trim().isNotEmpty)
          ? '[${numericLabels[i].trim()}]'
          : '[Num ${i + 1}]';
      final unitToken = (i < unitLabels.length && unitLabels[i].trim().isNotEmpty)
          ? '[${unitLabels[i].trim()}]'
          : '';
      parts.add('$numToken$unitToken');
    }
    if (parts.length == 1) return parts.first;
    return parts.join(' • ');
  }
}
