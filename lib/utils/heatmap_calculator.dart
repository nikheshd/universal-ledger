import '../database/database.dart';
import '../models/app_preferences.dart';
import '../models/overview_period.dart';
import 'repetition_calculator.dart';

/// Supported display modes for the Activity Calendar.
enum HeatmapViewMode {
  week,
  month,
}

/// Represents a single calendar day cell inside the monthly activity heatmap.
class HeatmapDayCell {
  final int day;
  final DateTime date;
  final int count;
  final int level;
  final bool isToday;

  const HeatmapDayCell({
    required this.day,
    required this.date,
    required this.count,
    required this.level,
    required this.isToday,
  });
}

/// Represents a day in the weekly view with an hourly breakdown (24 hours).
class HeatmapDayHourlyData {
  final DateTime date;
  final bool isToday;
  final int totalCount;
  final int dayLevel;
  final List<int> hourlyCounts; // 24 entries: hours 0..23
  final List<int> hourlyLevels; // 24 entries: levels 0..4

  const HeatmapDayHourlyData({
    required this.date,
    required this.isToday,
    required this.totalCount,
    this.dayLevel = 0,
    required this.hourlyCounts,
    required this.hourlyLevels,
  });
}

/// Utility for computing calendar distributions, heatmap intensity levels,
/// active logging streaks, and category summaries.
class HeatmapCalculator {
  /// Converts a log count into an intensity level (0 to 4).
  ///
  /// When [peak] is provided, scales [count] relative to `max(peak, minPeak)`
  /// in 25% quartiles (`<=25%`, `<=50%`, `<=75%`, `>75%`).
  /// Otherwise falls back to fixed thresholds (`1–2`, `3–5`, `6–9`, `10+`).
  static int getIntensityLevel(int count, {int? peak, int minPeak = 4}) {
    if (count <= 0) return 0;
    if (peak != null) {
      final effectivePeak = peak < minPeak ? minPeak : peak;
      final ratio = count / effectivePeak;
      if (ratio <= 0.25) return 1;
      if (ratio <= 0.50) return 2;
      if (ratio <= 0.75) return 3;
      return 4;
    }
    if (count <= 2) return 1;
    if (count <= 5) return 2;
    if (count <= 9) return 3;
    return 4;
  }

  /// Computes a resilient 90th-percentile peak from non-zero [counts], floored at [minPeak].
  static int _computeScalePeak(Iterable<int> counts, {int minPeak = 4}) {
    final nonZero = counts.where((c) => c > 0).toList()..sort();
    if (nonZero.isEmpty) return minPeak;
    final idx = ((nonZero.length - 1) * 0.9).round().clamp(0, nonZero.length - 1);
    final p90 = nonZero[idx];
    return p90 < minPeak ? minPeak : p90;
  }

  /// Calculates a map of `dayOfMonth -> logCount` for the specified [year] and [month].
  ///
  /// Includes future logs and [scheduledLogs]. If [templateId] is supplied, restricts
  /// calculations solely to entries belonging to that category.
  static Map<int, int> getDailyCounts({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    required int year,
    required int month,
    String? templateId,
  }) {
    final counts = <int, int>{};
    for (final log in logs) {
      if (templateId != null && log.templateId != templateId) continue;
      if (log.logTime.year == year && log.logTime.month == month) {
        final d = log.logTime.day;
        counts[d] = (counts[d] ?? 0) + 1;
      }
    }
    if (scheduledLogs != null) {
      for (final sched in scheduledLogs) {
        if (templateId != null && sched.templateId != templateId) continue;
        if (sched.scheduledDate.year == year && sched.scheduledDate.month == month) {
          final d = sched.scheduledDate.day;
          counts[d] = (counts[d] ?? 0) + 1;
        }
      }
    }
    return counts;
  }

  /// Generates a flattened list of day cells representing the calendar grid
  /// for the specified [year] and [month].
  ///
  /// Empty/padding slots (e.g. before day 1) are represented as `null`.
  static List<HeatmapDayCell?> buildMonthMatrix({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    required int year,
    required int month,
    String? templateId,
    FirstDayOfWeek firstDayOfWeek = FirstDayOfWeek.monday,
    DateTime? todayOverride,
  }) {
    final dailyCounts = getDailyCounts(
      logs: logs,
      scheduledLogs: scheduledLogs,
      year: year,
      month: month,
      templateId: templateId,
    );

    final today = todayOverride ?? DateTime.now();
    final isCurrentYearMonth = today.year == year && today.month == month;
    final totalDaysInMonth = DateTime(year, month + 1, 0).day;

    final firstDayOfMonth = DateTime(year, month, 1);
    // Offset relative to chosen firstDayOfWeek (1=Mon .. 7=Sun)
    final leadingOffset = (firstDayOfMonth.weekday - firstDayOfWeek.isoWeekday + 7) % 7;

    final matrix = <HeatmapDayCell?>[];

    // 1. Add leading padding slots
    for (int i = 0; i < leadingOffset; i++) {
      matrix.add(null);
    }

    final dailyPeak = _computeScalePeak(dailyCounts.values, minPeak: 4);

    // 2. Add day cells for each calendar day
    for (int day = 1; day <= totalDaysInMonth; day++) {
      final date = DateTime(year, month, day);
      final count = dailyCounts[day] ?? 0;
      final level = getIntensityLevel(count, peak: dailyPeak);
      final isToday = isCurrentYearMonth && today.day == day;

      matrix.add(
        HeatmapDayCell(
          day: day,
          date: date,
          count: count,
          level: level,
          isToday: isToday,
        ),
      );
    }

    // 3. Add trailing padding slots to complete the final week row of 7
    while (matrix.length % 7 != 0) {
      matrix.add(null);
    }

    return matrix;
  }

  /// Returns the start of the week containing [referenceDate] according to [firstDayOfWeek].
  static DateTime getStartOfWeek({
    required DateTime referenceDate,
    FirstDayOfWeek firstDayOfWeek = FirstDayOfWeek.monday,
  }) {
    final normalized = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final daysFromStart = (normalized.weekday - firstDayOfWeek.isoWeekday + 7) % 7;
    return DateTime(normalized.year, normalized.month, normalized.day - daysFromStart);
  }

  /// Generates the 7 days of the week containing [referenceDate], with 24-hour log distributions.
  static List<HeatmapDayHourlyData> buildWeekHourlyMatrix({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    required DateTime referenceDate,
    String? templateId,
    FirstDayOfWeek firstDayOfWeek = FirstDayOfWeek.monday,
    DateTime? todayOverride,
  }) {
    final now = todayOverride ?? DateTime.now();
    final weekStart = getStartOfWeek(
      referenceDate: referenceDate,
      firstDayOfWeek: firstDayOfWeek,
    );

    final rawDays = <({DateTime date, bool isToday, int totalCount, List<int> hourlyCounts})>[];

    for (int i = 0; i < 7; i++) {
      final dayDate = weekStart.add(Duration(days: i));
      final isToday = now.year == dayDate.year && now.month == dayDate.month && now.day == dayDate.day;
      final hourlyCounts = List<int>.filled(24, 0);

      for (final log in logs) {
        if (templateId != null && log.templateId != templateId) continue;
        if (log.logTime.year == dayDate.year &&
            log.logTime.month == dayDate.month &&
            log.logTime.day == dayDate.day) {
          final hour = log.logTime.hour.clamp(0, 23);
          hourlyCounts[hour]++;
        }
      }

      if (scheduledLogs != null) {
        for (final sched in scheduledLogs) {
          if (templateId != null && sched.templateId != templateId) continue;
          if (sched.scheduledDate.year == dayDate.year &&
              sched.scheduledDate.month == dayDate.month &&
              sched.scheduledDate.day == dayDate.day) {
            final hour = sched.scheduledDate.hour.clamp(0, 23);
            hourlyCounts[hour]++;
          }
        }
      }

      final totalCount = hourlyCounts.fold<int>(0, (sum, c) => sum + c);
      rawDays.add((
        date: dayDate,
        isToday: isToday,
        totalCount: totalCount,
        hourlyCounts: hourlyCounts,
      ));
    }

    final dailyPeak = _computeScalePeak(rawDays.map((d) => d.totalCount), minPeak: 4);
    final hourlyPeak = _computeScalePeak(
      rawDays.expand((d) => d.hourlyCounts),
      minPeak: 4,
    );

    return rawDays.map((d) {
      return HeatmapDayHourlyData(
        date: d.date,
        isToday: d.isToday,
        totalCount: d.totalCount,
        dayLevel: getIntensityLevel(d.totalCount, peak: dailyPeak),
        hourlyCounts: d.hourlyCounts,
        hourlyLevels: d.hourlyCounts
            .map((c) => getIntensityLevel(c, peak: hourlyPeak))
            .toList(),
      );
    }).toList();
  }

  /// Calculates total logs in the week containing [referenceDate].
  static int calculateTotalLogsInWeek({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    required DateTime referenceDate,
    String? templateId,
    FirstDayOfWeek firstDayOfWeek = FirstDayOfWeek.monday,
  }) {
    final weekStart = getStartOfWeek(
      referenceDate: referenceDate,
      firstDayOfWeek: firstDayOfWeek,
    );
    final weekEnd = weekStart.add(const Duration(days: 7));

    int count = 0;
    for (final log in logs) {
      if (templateId != null && log.templateId != templateId) continue;
      if (!log.logTime.isBefore(weekStart) && log.logTime.isBefore(weekEnd)) {
        count++;
      }
    }
    if (scheduledLogs != null) {
      for (final sched in scheduledLogs) {
        if (templateId != null && sched.templateId != templateId) continue;
        if (!sched.scheduledDate.isBefore(weekStart) && sched.scheduledDate.isBefore(weekEnd)) {
          count++;
        }
      }
    }
    return count;
  }

  /// Calculates the active consecutive day logging streak leading up to [referenceDate].
  ///
  /// If today has logs, counts back consecutively from today. If today has 0 logs,
  /// but yesterday had logs, the streak is maintained and counts back from yesterday.
  static int calculateCurrentStreak({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    String? templateId,
    DateTime? referenceDate,
  }) {
    final ref = referenceDate ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    final loggedDays = <DateTime>{};
    for (final log in logs) {
      if (templateId != null && log.templateId != templateId) continue;
      final d = DateTime(log.logTime.year, log.logTime.month, log.logTime.day);
      loggedDays.add(d);
    }
    if (scheduledLogs != null) {
      for (final sched in scheduledLogs) {
        if (templateId != null && sched.templateId != templateId) continue;
        final d = DateTime(sched.scheduledDate.year, sched.scheduledDate.month, sched.scheduledDate.day);
        loggedDays.add(d);
      }
    }

    if (loggedDays.isEmpty) return 0;

    DateTime cursor;
    if (loggedDays.contains(today)) {
      cursor = today;
    } else if (loggedDays.contains(yesterday)) {
      cursor = yesterday;
    } else {
      return 0; // Streak broken
    }

    int streak = 0;
    while (loggedDays.contains(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    return streak;
  }

  /// Calculates the active consecutive week logging streak leading up to [referenceDate].
  ///
  /// If the current week has logs, counts back consecutively from the current week.
  /// If the current week has 0 logs, but last week had logs, the streak is maintained
  /// and counts back consecutively from last week.
  static int calculateWeeklyStreak({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    String? templateId,
    DateTime? referenceDate,
    FirstDayOfWeek firstDayOfWeek = FirstDayOfWeek.monday,
  }) {
    final ref = referenceDate ?? DateTime.now();
    final currentWeek = getStartOfWeek(
      referenceDate: ref,
      firstDayOfWeek: firstDayOfWeek,
    );
    final lastWeek = DateTime(
      currentWeek.year,
      currentWeek.month,
      currentWeek.day - 7,
    );

    final loggedWeeks = <DateTime>{};
    for (final log in logs) {
      if (templateId != null && log.templateId != templateId) continue;
      final weekStart = getStartOfWeek(
        referenceDate: log.logTime,
        firstDayOfWeek: firstDayOfWeek,
      );
      loggedWeeks.add(weekStart);
    }
    if (scheduledLogs != null) {
      for (final sched in scheduledLogs) {
        if (templateId != null && sched.templateId != templateId) continue;
        final weekStart = getStartOfWeek(
          referenceDate: sched.scheduledDate,
          firstDayOfWeek: firstDayOfWeek,
        );
        loggedWeeks.add(weekStart);
      }
    }

    if (loggedWeeks.isEmpty) return 0;

    DateTime cursor;
    if (loggedWeeks.contains(currentWeek)) {
      cursor = currentWeek;
    } else if (loggedWeeks.contains(lastWeek)) {
      cursor = lastWeek;
    } else {
      return 0; // Streak broken
    }

    int streak = 0;
    while (loggedWeeks.contains(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 7);
    }

    return streak;
  }

  /// Calculates the active consecutive month logging streak leading up to [referenceDate].
  ///
  /// If the current month has logs, counts back consecutively from the current month.
  /// If the current month has 0 logs, but the preceding month had logs, the streak is maintained
  /// and counts back consecutively from the preceding month.
  static int calculateMonthlyStreak({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    String? templateId,
    DateTime? referenceDate,
  }) {
    final ref = referenceDate ?? DateTime.now();
    final currentMonthIdx = ref.year * 12 + (ref.month - 1);
    final prevMonthIdx = currentMonthIdx - 1;

    final loggedMonths = <int>{};
    for (final log in logs) {
      if (templateId != null && log.templateId != templateId) continue;
      loggedMonths.add(log.logTime.year * 12 + (log.logTime.month - 1));
    }
    if (scheduledLogs != null) {
      for (final sched in scheduledLogs) {
        if (templateId != null && sched.templateId != templateId) continue;
        loggedMonths.add(sched.scheduledDate.year * 12 + (sched.scheduledDate.month - 1));
      }
    }

    if (loggedMonths.isEmpty) return 0;

    int cursor;
    if (loggedMonths.contains(currentMonthIdx)) {
      cursor = currentMonthIdx;
    } else if (loggedMonths.contains(prevMonthIdx)) {
      cursor = prevMonthIdx;
    } else {
      return 0; // Streak broken
    }

    int streak = 0;
    while (loggedMonths.contains(cursor)) {
      streak++;
      cursor--;
    }

    return streak;
  }

  /// Calculates the active consecutive year logging streak leading up to [referenceDate].
  ///
  /// If the current year has logs, counts back consecutively from the current year.
  /// If the current year has 0 logs, but the preceding year had logs, the streak is maintained
  /// and counts back consecutively from the preceding year.
  static int calculateYearlyStreak({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    String? templateId,
    DateTime? referenceDate,
  }) {
    final ref = referenceDate ?? DateTime.now();
    final currentYear = ref.year;
    final prevYear = currentYear - 1;

    final loggedYears = <int>{};
    for (final log in logs) {
      if (templateId != null && log.templateId != templateId) continue;
      loggedYears.add(log.logTime.year);
    }
    if (scheduledLogs != null) {
      for (final sched in scheduledLogs) {
        if (templateId != null && sched.templateId != templateId) continue;
        loggedYears.add(sched.scheduledDate.year);
      }
    }

    if (loggedYears.isEmpty) return 0;

    int cursor;
    if (loggedYears.contains(currentYear)) {
      cursor = currentYear;
    } else if (loggedYears.contains(prevYear)) {
      cursor = prevYear;
    } else {
      return 0; // Streak broken
    }

    int streak = 0;
    while (loggedYears.contains(cursor)) {
      streak++;
      cursor--;
    }

    return streak;
  }

  /// Calculates the streak based on the provided [period].
  static int calculateStreakForPeriod({
    required OverviewPeriod period,
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    String? templateId,
    DateTime? referenceDate,
    FirstDayOfWeek firstDayOfWeek = FirstDayOfWeek.monday,
  }) {
    switch (period) {
      case OverviewPeriod.daily:
        return calculateCurrentStreak(
          logs: logs,
          scheduledLogs: scheduledLogs,
          templateId: templateId,
          referenceDate: referenceDate,
        );
      case OverviewPeriod.weekly:
        return calculateWeeklyStreak(
          logs: logs,
          scheduledLogs: scheduledLogs,
          templateId: templateId,
          referenceDate: referenceDate,
          firstDayOfWeek: firstDayOfWeek,
        );
      case OverviewPeriod.monthly:
        return calculateMonthlyStreak(
          logs: logs,
          scheduledLogs: scheduledLogs,
          templateId: templateId,
          referenceDate: referenceDate,
        );
      case OverviewPeriod.yearly:
        return calculateYearlyStreak(
          logs: logs,
          scheduledLogs: scheduledLogs,
          templateId: templateId,
          referenceDate: referenceDate,
        );
    }
  }

  /// Computes the number of distinct days in [year] and [month] that have at least 1 log.
  static int calculateActiveDaysInMonth({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    required int year,
    required int month,
    String? templateId,
  }) {
    final dailyCounts = getDailyCounts(
      logs: logs,
      scheduledLogs: scheduledLogs,
      year: year,
      month: month,
      templateId: templateId,
    );
    return dailyCounts.values.where((c) => c > 0).length;
  }

  /// Computes the total logs recorded in [year] and [month].
  static int calculateTotalLogsInMonth({
    required List<Log> logs,
    List<ScheduledLog>? scheduledLogs,
    required int year,
    required int month,
    String? templateId,
  }) {
    final dailyCounts = getDailyCounts(
      logs: logs,
      scheduledLogs: scheduledLogs,
      year: year,
      month: month,
      templateId: templateId,
    );
    return dailyCounts.values.fold<int>(0, (sum, c) => sum + c);
  }

  /// Computes the sum of primary numeric (`numeric1`) values for a specific [templateId] in [year] and [month].
  static double calculateNumeric1Sum({
    required List<Log> logs,
    required int year,
    required int month,
    required String templateId,
  }) {
    double total = 0.0;
    for (final log in logs) {
      if (log.templateId != templateId) continue;
      if (log.logTime.year == year && log.logTime.month == month) {
        if (log.numeric1 != null) {
          total += log.numeric1!;
        }
      }
    }
    return total;
  }

  /// Returns the most frequently used tags for logs matching [templateId] (or all logs).
  static List<MapEntry<String, int>> getTopTags({
    required List<Log> logs,
    String? templateId,
    int limit = 3,
  }) {
    final counts = <String, int>{};

    for (final log in logs) {
      if (templateId != null && log.templateId != templateId) continue;
      final tags = [
        log.tag1,
        log.tag2,
        log.tag3,
        log.tag4,
        log.tag5,
        log.tag6,
        log.tag7,
        log.tag8,
        log.tag9,
        log.tag10,
      ];

      for (final t in tags) {
        if (t != null && t.trim().isNotEmpty) {
          final clean = t.trim();
          counts[clean] = (counts[clean] ?? 0) + 1;
        }
      }
    }

    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return entries.take(limit).toList();
  }

  /// Generates virtual upcoming installments for active repetitive logs
  /// within [startDate] and [endDate] that are not already present in [existingScheduledLogs].
  static List<ScheduledLog> projectUpcomingRepetitiveInstallments({
    required List<RepetitiveLog> repetitiveLogs,
    required DateTime startDate,
    required DateTime endDate,
    List<ScheduledLog>? existingScheduledLogs,
    String? templateId,
  }) {
    final projected = <ScheduledLog>[];
    final startDay = DateTime(startDate.year, startDate.month, startDate.day);
    final endDay = DateTime(endDate.year, endDate.month, endDate.day);

    for (final rep in repetitiveLogs) {
      if (!rep.isActive) continue;
      if (templateId != null && rep.templateId != templateId) continue;

      int hour = 9;
      int minute = 0;
      if (rep.scheduledTime != null && rep.scheduledTime!.contains(':')) {
        final parts = rep.scheduledTime!.split(':');
        if (parts.length == 2) {
          hour = int.tryParse(parts[0]) ?? 9;
          minute = int.tryParse(parts[1]) ?? 0;
        }
      }

      final nextDue = DateTime(
        rep.nextDueDate.year,
        rep.nextDueDate.month,
        rep.nextDueDate.day,
      );
      if (nextDue.isAfter(endDay)) continue;

      final repEnd = rep.endDate != null
          ? DateTime(rep.endDate!.year, rep.endDate!.month, rep.endDate!.day)
          : null;

      final remaining = rep.totalCount != null ? (rep.totalCount! - rep.completedCount) : 9999;
      if (remaining <= 0) continue;

      int spawned = 0;
      DateTime cursor = nextDue;

      while (!cursor.isAfter(endDay) && spawned < remaining) {
        if (repEnd != null && cursor.isAfter(repEnd)) break;

        if (!cursor.isBefore(startDay)) {
          final alreadyExists = existingScheduledLogs != null &&
              existingScheduledLogs.any((s) =>
                  s.repetitiveLogId == rep.id &&
                  s.scheduledDate.year == cursor.year &&
                  s.scheduledDate.month == cursor.month &&
                  s.scheduledDate.day == cursor.day);

          if (!alreadyExists) {
            projected.add(
              ScheduledLog(
                id: 'rep-proj-${rep.id}-${cursor.year}-${cursor.month}-${cursor.day}',
                templateId: rep.templateId,
                repetitiveLogId: rep.id,
                installmentIndex: rep.completedCount + spawned + 1,
                scheduledDate: DateTime(cursor.year, cursor.month, cursor.day, hour, minute),
                name: rep.name,
                numeric1: rep.numeric1,
                numeric2: rep.numeric2,
                numeric3: rep.numeric3,
                numeric4: rep.numeric4,
                numeric5: rep.numeric5,
                numeric6: rep.numeric6,
                numeric7: rep.numeric7,
                numeric8: rep.numeric8,
                numeric9: rep.numeric9,
                numeric10: rep.numeric10,
                string1: rep.string1,
                string2: rep.string2,
                string3: rep.string3,
                tag1: rep.tag1,
                tag2: rep.tag2,
                tag3: rep.tag3,
                tag4: rep.tag4,
                tag5: rep.tag5,
                tag6: rep.tag6,
                tag7: rep.tag7,
                tag8: rep.tag8,
                tag9: rep.tag9,
                tag10: rep.tag10,
                createdAt: rep.createdAt,
                updatedAt: rep.updatedAt,
              ),
            );
          }
          spawned++;
        }

        final next = RepetitionCalculator.calculateNextDueDate(
          frequency: RepetitionFrequency.fromString(rep.frequency),
          currentDate: cursor,
          dayOfWeek: rep.dayOfWeek,
          dayOfMonth: rep.dayOfMonth,
          monthOfYear: rep.monthOfYear,
          daysOfWeek: RepetitionCalculator.parseDaysOfWeek(rep.string2),
        );
        cursor = DateTime(next.year, next.month, next.day);
      }
    }

    return projected;
  }
}

