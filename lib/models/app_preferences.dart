import 'package:flutter/material.dart';

/// Pre-curated Material 3 accent color palettes.
enum AccentPreset {
  amethyst(
    id: 'amethyst',
    name: 'Amethyst Purple',
    color: Color(0xFFB39DDB),
    primarySeed: Color(0xFF7E57C2),
    emoji: '🟣',
  ),
  emerald(
    id: 'emerald',
    name: 'Emerald Jade',
    color: Color(0xFF81C784),
    primarySeed: Color(0xFF4CAF50),
    emoji: '🟢',
  ),
  ocean(
    id: 'ocean',
    name: 'Ocean Cerulean',
    color: Color(0xFF64B5F6),
    primarySeed: Color(0xFF2196F3),
    emoji: '🔵',
  ),
  warmSunset(
    id: 'warm_sunset',
    name: 'Warm Sunset',
    color: Color(0xFFFFB74D),
    primarySeed: Color(0xFFFF9800),
    emoji: '🟠',
  ),
  roseCoral(
    id: 'rose_coral',
    name: 'Rose Coral',
    color: Color(0xFFE57373),
    primarySeed: Color(0xFFE53935),
    emoji: '🔴',
  ),
  cyanTeal(
    id: 'cyan_teal',
    name: 'Cyan Teal',
    color: Color(0xFF80DEEA),
    primarySeed: Color(0xFF00ACC1),
    emoji: '🩵',
  ),
  slateTitanium(
    id: 'slate_titanium',
    name: 'Slate Titanium',
    color: Color(0xFF90A4AE),
    primarySeed: Color(0xFF607D8B),
    emoji: '⚪',
  );

  final String id;
  final String name;
  final Color color;
  final Color primarySeed;
  final String emoji;

  const AccentPreset({
    required this.id,
    required this.name,
    required this.color,
    required this.primarySeed,
    required this.emoji,
  });

  static AccentPreset fromId(String? id) {
    if (id == 'golden_amber') return AccentPreset.cyanTeal;
    return AccentPreset.values.firstWhere(
      (p) => p.id == id,
      orElse: () => AccentPreset.amethyst,
    );
  }
}

/// First day of the week for calendars, heatmaps, and weekly analytics.
enum FirstDayOfWeek {
  monday(id: 'monday', label: 'Monday', isoWeekday: 1),
  tuesday(id: 'tuesday', label: 'Tuesday', isoWeekday: 2),
  wednesday(id: 'wednesday', label: 'Wednesday', isoWeekday: 3),
  thursday(id: 'thursday', label: 'Thursday', isoWeekday: 4),
  friday(id: 'friday', label: 'Friday', isoWeekday: 5),
  saturday(id: 'saturday', label: 'Saturday', isoWeekday: 6),
  sunday(id: 'sunday', label: 'Sunday', isoWeekday: 7);

  final String id;
  final String label;
  final int isoWeekday;

  const FirstDayOfWeek({
    required this.id,
    required this.label,
    required this.isoWeekday,
  });

  static FirstDayOfWeek fromId(String? id) {
    return FirstDayOfWeek.values.firstWhere(
      (f) => f.id == id,
      orElse: () => FirstDayOfWeek.monday,
    );
  }
}

/// Default starting day of the monthly cycle (1st of month).
const int kDefaultStartOfMonthDay = 1;

/// User-selectable date display formats.
enum AppDateFormat {
  iso(id: 'iso', pattern: 'YYYY-MM-DD', example: '2026-11-17'),
  dmy(id: 'dmy', pattern: 'DD/MM/YYYY', example: '17/11/2026'),
  mdy(id: 'mdy', pattern: 'MM/DD/YYYY', example: '11/17/2026');

  final String id;
  final String pattern;
  final String example;

  const AppDateFormat({
    required this.id,
    required this.pattern,
    required this.example,
  });

  static AppDateFormat fromId(String? id) {
    return AppDateFormat.values.firstWhere(
      (d) => d.id == id,
      orElse: () => AppDateFormat.iso,
    );
  }

  /// Formats a [DateTime] according to this pattern.
  String format(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');

    switch (this) {
      case AppDateFormat.iso:
        return '$y-$m-$d';
      case AppDateFormat.dmy:
        return '$d/$m/$y';
      case AppDateFormat.mdy:
        return '$m/$d/$y';
    }
  }
}

/// User-selectable time formats.
enum AppTimeFormat {
  h12(id: '12h', label: '12-Hour (AM/PM)', example: '9:41 PM'),
  h24(id: '24h', label: '24-Hour', example: '21:41');

  final String id;
  final String label;
  final String example;

  const AppTimeFormat({
    required this.id,
    required this.label,
    required this.example,
  });

  static AppTimeFormat fromId(String? id) {
    return AppTimeFormat.values.firstWhere(
      (t) => t.id == id,
      orElse: () => AppTimeFormat.h12,
    );
  }

  /// Formats a [DateTime] according to this time format.
  String format(DateTime dt) {
    if (this == AppTimeFormat.h24) {
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }

    final int hour12 = dt.hour == 0
        ? 12
        : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final String amPm = dt.hour >= 12 ? 'PM' : 'AM';
    final String minute = dt.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $amPm';
  }
}
