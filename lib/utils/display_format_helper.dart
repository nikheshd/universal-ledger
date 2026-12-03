import '../database/database.dart';
import 'duration_utils.dart';
import 'formula_evaluator.dart';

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
    final numValues = [
      log.numeric1,
      log.numeric2,
      log.numeric3,
      log.numeric4,
      log.numeric5,
      log.numeric6,
      log.numeric7,
      log.numeric8,
      log.numeric9,
      log.numeric10,
    ];
    final numLabels = [
      template?.numeric1Label,
      template?.numeric2Label,
      template?.numeric3Label,
      template?.numeric4Label,
      template?.numeric5Label,
      template?.numeric6Label,
      template?.numeric7Label,
      template?.numeric8Label,
      template?.numeric9Label,
      template?.numeric10Label,
    ];
    final unitLabels = [
      template?.unit1Label,
      template?.unit2Label,
      template?.unit3Label,
      template?.unit4Label,
      template?.unit5Label,
      template?.unit6Label,
      template?.unit7Label,
      template?.unit8Label,
      template?.unit9Label,
      template?.unit10Label,
    ];

    final durationFields = FormulaEvaluator.parseDurationNumericsFromConfig(
      template?.fieldsConfigJson,
    );

    String formatSlot(int oneBasedIndex, double value) {
      if (durationFields[oneBasedIndex] == true) {
        return DurationUtils.formatMinutes(value);
      }
      return formatNumber(value);
    }

    if (format != null && format.trim().isNotEmpty) {
      final evaluated = evaluateFormat(
        format: format,
        numericValues: [
          for (int i = 0; i < numValues.length; i++)
            numValues[i] != null ? formatSlot(i + 1, numValues[i]!) : '',
        ],
        numericLabels: numLabels,
        unitLabels: unitLabels,
      );
      if (evaluated.trim().isNotEmpty) return evaluated.trim();
    }

    // Default fallback when no displayFormat is defined
    final parts = <String>[];
    for (int i = 0; i < numValues.length; i++) {
      final v = numValues[i];
      if (v != null) {
        final isDuration = durationFields[i + 1] == true;
        final unit = isDuration ? '' : (unitLabels[i]?.trim() ?? '');
        parts.add('${formatSlot(i + 1, v)}${unit.isNotEmpty ? ' $unit' : ''}');
      }
    }

    if (parts.isNotEmpty) {
      return parts.join(' • ');
    }

    return '';
  }

  /// Evaluates a format pattern with provided numeric values, field labels, and unit labels.
  static String evaluateFormat({
    required String format,
    required List<String> numericValues,
    required List<String?> numericLabels,
    required List<String?> unitLabels,
  }) {
    String result = format;
    final totalSlots = numericLabels.length > unitLabels.length ? numericLabels.length : unitLabels.length;

    // Pass 1: Replace explicit [Unit: label] or positional [Unit 1] tokens first
    for (int i = 0; i < totalSlots; i++) {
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
    for (int i = 0; i < totalSlots; i++) {
      final numStr = i < numericValues.length ? numericValues[i] : '';
      final numLabel = (i < numericLabels.length && numericLabels[i] != null) ? numericLabels[i]!.trim() : '';
      final unitLabel = (i < unitLabels.length && unitLabels[i] != null) ? unitLabels[i]!.trim() : '';

      if (numLabel.isNotEmpty) {
        // If numeric label and unit label share the same text, use replaceFirst
        final bool sameAsUnit = unitLabel.isNotEmpty && numLabel.toLowerCase() == unitLabel.toLowerCase();
        if (sameAsUnit) {
          result = result.replaceFirst(
            RegExp('\\[${RegExp.escape(numLabel)}\\]', caseSensitive: true),
            numStr,
          );
        } else {
          result = result.replaceAll(
            RegExp('\\[${RegExp.escape(numLabel)}\\]', caseSensitive: false),
            numStr,
          );
        }
      }

      // Replace generic positional tokens: [Num 1], [num1], [num 1], [Numeric 1], etc.
      result = result
          .replaceAll(RegExp('\\[num\\s*${i + 1}\\]', caseSensitive: false), numStr)
          .replaceAll(RegExp('\\[numeric\\s*${i + 1}\\]', caseSensitive: false), numStr);
    }

    // Pass 3: Replace remaining unit tokens
    for (int i = 0; i < totalSlots; i++) {
      final numLabel = (i < numericLabels.length && numericLabels[i] != null) ? numericLabels[i]!.trim() : '';
      final unitLabel = (i < unitLabels.length && unitLabels[i] != null) ? unitLabels[i]!.trim() : '';

      if (unitLabel.isNotEmpty) {
        final bool sameAsNum = numLabel.isNotEmpty && numLabel.toLowerCase() == unitLabel.toLowerCase();
        if (sameAsNum) {
          result = result.replaceFirst(
            RegExp('\\[${RegExp.escape(unitLabel)}\\]', caseSensitive: true),
            unitLabel,
          );
        } else {
          result = result.replaceAll(
            RegExp('\\[${RegExp.escape(unitLabel)}\\]', caseSensitive: false),
            unitLabel,
          );
        }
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
    final sampleValues = ['80', '12', '4', '1', '10'];

    if (format.trim().isEmpty) {
      final parts = <String>[];
      for (int i = 0; i < activeCount && i < numericLabels.length; i++) {
        final unit = i < unitLabels.length && unitLabels[i].trim().isNotEmpty ? ' ${unitLabels[i].trim()}' : '';
        final sVal = i < sampleValues.length ? sampleValues[i] : '0';
        parts.add('$sVal$unit');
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
    for (int i = 0; i < activeCount && i < numericLabels.length; i++) {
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

  /// Parses a raw format string (e.g. `"[Weight] [kg] • [Reps] [reps]"`) into
  /// a list of typed [FormatChipModel] instances for read-only chip display in category views.
  static List<FormatChipModel> parseFormatChips({
    required String format,
    List<String?>? numericLabels,
    List<String?>? unitLabels,
  }) {
    final chips = <FormatChipModel>[];
    final tokenRegex = RegExp(r'\[([^\]]+)\]');
    int lastEnd = 0;

    for (final match in tokenRegex.allMatches(format)) {
      if (match.start > lastEnd) {
        final sep = format.substring(lastEnd, match.start);
        if (sep.trim().isNotEmpty) {
          chips.add(FormatChipModel(type: FormatChipType.text, label: sep.trim()));
        }
      }

      final inside = match.group(1)!.trim();

      // Pass 1: Try exact case match first (e.g. 'Reps' vs 'reps')
      int matchedNum = -1;
      int matchedUnit = -1;

      if (numericLabels != null) {
        for (int i = 0; i < numericLabels.length; i++) {
          final lbl = numericLabels[i]?.trim();
          if (lbl != null && lbl.isNotEmpty && lbl == inside) {
            matchedNum = i;
            break;
          }
        }
      }

      if (unitLabels != null) {
        for (int i = 0; i < unitLabels.length; i++) {
          final u = unitLabels[i]?.trim();
          if (u != null && u.isNotEmpty && u == inside) {
            matchedUnit = i;
            break;
          }
        }
      }

      // Pass 2: If neither had exact match, try case-insensitive and positional matching
      if (matchedNum == -1 && matchedUnit == -1) {
        if (numericLabels != null) {
          for (int i = 0; i < numericLabels.length; i++) {
            final lbl = numericLabels[i]?.trim();
            if (lbl != null && lbl.isNotEmpty && lbl.toLowerCase() == inside.toLowerCase()) {
              matchedNum = i;
              break;
            }
            if (inside.toLowerCase() == 'num ${i + 1}' || inside.toLowerCase() == 'numeric ${i + 1}') {
              matchedNum = i;
              break;
            }
          }
        }

        if (matchedNum == -1 && unitLabels != null) {
          for (int i = 0; i < unitLabels.length; i++) {
            final u = unitLabels[i]?.trim();
            if (u != null && u.isNotEmpty && u.toLowerCase() == inside.toLowerCase()) {
              matchedUnit = i;
              break;
            }
            if (inside.toLowerCase() == 'unit ${i + 1}') {
              matchedUnit = i;
              break;
            }
          }
        }
      }

      // If previous chip was numeric, prefer matching its unit if it matches inside
      if (chips.isNotEmpty && chips.last.type == FormatChipType.numeric && chips.last.fieldIndex != null) {
        final prevIdx = chips.last.fieldIndex!;
        if (unitLabels != null && prevIdx < unitLabels.length) {
          final u = unitLabels[prevIdx]?.trim();
          if (u != null && u.isNotEmpty && (u == inside || u.toLowerCase() == inside.toLowerCase())) {
            matchedUnit = prevIdx;
          }
        }
      }

      if (matchedNum != -1 && matchedUnit != -1) {
        final alreadyHasNum = chips.any((c) => c.type == FormatChipType.numeric && c.fieldIndex == matchedNum);
        if (alreadyHasNum) {
          matchedNum = -1;
        }
      }

      if (matchedNum != -1) {
        chips.add(FormatChipModel(
          type: FormatChipType.numeric,
          label: inside,
          fieldIndex: matchedNum,
        ));
      } else if (matchedUnit != -1) {
        chips.add(FormatChipModel(
          type: FormatChipType.unit,
          label: inside,
          fieldIndex: matchedUnit,
        ));
      } else {
        chips.add(FormatChipModel(
          type: FormatChipType.numeric,
          label: inside,
        ));
      }

      lastEnd = match.end;
    }

    if (lastEnd < format.length) {
      final trailing = format.substring(lastEnd);
      if (trailing.trim().isNotEmpty) {
        chips.add(FormatChipModel(type: FormatChipType.text, label: trailing.trim()));
      }
    }

    return chips;
  }
}

/// The semantic type of token in a display format pattern.
enum FormatChipType {
  /// A numeric variable field token (e.g. `[Weight]`, `[Reps]`).
  numeric,

  /// A unit label token (e.g. `[kg]`, `[reps]`).
  unit,

  /// Static text / separator token (e.g. `' • '`, `' - '`, `'/'`, custom words).
  text,
}

/// A parsed token represented as a display chip.
class FormatChipModel {
  /// Semantic token type.
  final FormatChipType type;

  /// Label or text to display.
  final String label;

  /// Optional numeric/unit field index (0 to 3).
  final int? fieldIndex;

  const FormatChipModel({
    required this.type,
    required this.label,
    this.fieldIndex,
  });
}
