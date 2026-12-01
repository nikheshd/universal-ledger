import 'package:flutter/material.dart';

/// Frequency options for repetitive logs.
enum RepetitionFrequency {
  daily('Daily'),
  alternateDays('Alternate Days'),
  weekly('Weekly'),
  selectedDays('Selected Days of Week'),
  monthly('Monthly'),
  yearly('Yearly');

  final String label;
  const RepetitionFrequency(this.label);

  static RepetitionFrequency fromString(String val) {
    final clean = val.trim().toLowerCase().replaceAll('_', '').replaceAll(' ', '');
    return RepetitionFrequency.values.firstWhere(
      (f) {
        final fCleanName = f.name.toLowerCase().replaceAll('_', '');
        final fCleanLabel = f.label.toLowerCase().replaceAll('_', '').replaceAll(' ', '');
        return fCleanName == clean || fCleanLabel == clean;
      },
      orElse: () => RepetitionFrequency.monthly,
    );
  }
}

/// Helper class providing date and repetition calculations for repetitive logs.
class RepetitionCalculator {
  /// Parses comma-separated day numbers (1=Mon ... 7=Sun) from [str] (e.g. "1,3,5").
  static List<int> parseDaysOfWeek(String? str) {
    if (str == null || str.trim().isEmpty) return const [];
    final days = <int>[];
    for (final part in str.split(',')) {
      final p = int.tryParse(part.trim());
      if (p != null && p >= 1 && p <= 7 && !days.contains(p)) {
        days.add(p);
      }
    }
    days.sort();
    return days;
  }

  /// Formats a list of weekday numbers (1-7) into comma-separated string (e.g. "1,3,5").
  static String formatDaysOfWeek(List<int> days) {
    final sorted = List<int>.from(days)..sort();
    return sorted.join(',');
  }

  /// Formats weekday numbers into human-readable labels (e.g. "Mon, Wed, Fri").
  static String formatDaysOfWeekLabels(List<int> days) {
    if (days.isEmpty) return 'Selected Days';
    const dayAbbrs = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final sorted = List<int>.from(days)..sort();
    if (sorted.length == 7) return 'Every Day';
    if (sorted.length == 5 && sorted[0] == 1 && sorted[4] == 5) return 'Weekdays';
    if (sorted.length == 2 && sorted[0] == 6 && sorted[1] == 7) return 'Weekends';
    return sorted.map((d) => dayAbbrs[d - 1]).join(', ');
  }

  /// Returns the number of days in the specified [month] of [year].
  static int daysInMonth(int year, int month) {
    if (month == 12) {
      return 31;
    }
    return DateTime(year, month + 1, 0).day;
  }

  /// Clamps [day] to the valid day range of [year] and [month].
  static int clampDay(int year, int month, int day) {
    final maxDays = daysInMonth(year, month);
    return day > maxDays ? maxDays : (day < 1 ? 1 : day);
  }

  /// Calculates the next due date following [currentDate] based on [frequency]
  /// and schedule specifications ([dayOfWeek], [dayOfMonth], [monthOfYear], [daysOfWeek], [time]).
  static DateTime calculateNextDueDate({
    required DateTime currentDate,
    required RepetitionFrequency frequency,
    int? dayOfWeek, // 1 (Mon) - 7 (Sun)
    int? dayOfMonth, // 1 - 31 (or 1-28 for monthly)
    int? monthOfYear, // 1 - 12 (Jan - Dec for yearly)
    List<int>? daysOfWeek,
    TimeOfDay? time,
  }) {
    final hour = time?.hour ?? currentDate.hour;
    final minute = time?.minute ?? currentDate.minute;

    switch (frequency) {
      case RepetitionFrequency.daily:
        return DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day + 1,
          hour,
          minute,
        );

      case RepetitionFrequency.alternateDays:
        return DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day + 2,
          hour,
          minute,
        );

      case RepetitionFrequency.weekly:
        final targetDay = dayOfWeek ?? currentDate.weekday;
        var diff = targetDay - currentDate.weekday;
        if (diff <= 0) {
          diff += 7;
        }
        return DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day + diff,
          hour,
          minute,
        );

      case RepetitionFrequency.selectedDays:
        final sortedDays = (daysOfWeek != null && daysOfWeek.isNotEmpty)
            ? (List<int>.from(daysOfWeek)..sort())
            : [currentDate.weekday];
        int? nextW;
        for (final d in sortedDays) {
          if (d > currentDate.weekday) {
            nextW = d;
            break;
          }
        }
        final int diff;
        if (nextW != null) {
          diff = nextW - currentDate.weekday;
        } else {
          diff = (7 - currentDate.weekday) + sortedDays.first;
        }
        return DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day + diff,
          hour,
          minute,
        );

      case RepetitionFrequency.monthly:
        final targetDay = dayOfMonth ?? currentDate.day;
        int nextYear = currentDate.year;
        int nextMonth = currentDate.month + 1;
        if (nextMonth > 12) {
          nextMonth = 1;
          nextYear += 1;
        }
        final validDay = clampDay(nextYear, nextMonth, targetDay);
        return DateTime(
          nextYear,
          nextMonth,
          validDay,
          hour,
          minute,
        );

      case RepetitionFrequency.yearly:
        final targetMonth = monthOfYear ?? currentDate.month;
        final targetDay = dayOfMonth ?? currentDate.day;
        final validDayThisYear = clampDay(currentDate.year, targetMonth, targetDay);
        final thisYearDue = DateTime(currentDate.year, targetMonth, validDayThisYear, hour, minute);
        if (thisYearDue.isAfter(currentDate)) {
          return thisYearDue;
        } else {
          final nextYear = currentDate.year + 1;
          final validDayNextYear = clampDay(nextYear, targetMonth, targetDay);
          return DateTime(
            nextYear,
            targetMonth,
            validDayNextYear,
            hour,
            minute,
          );
        }
    }
  }

  /// Calculates the end (till) date given a [startDate], [frequency], and repetition [count].
  ///
  /// Since the first installment occurs on [startDate], [count] repetitions means
  /// (count - 1) additional cycles.
  static DateTime calculateEndDate({
    required DateTime startDate,
    required RepetitionFrequency frequency,
    required int count,
    int? dayOfWeek,
    int? dayOfMonth,
    int? monthOfYear,
    List<int>? daysOfWeek,
    TimeOfDay? time,
  }) {
    if (count <= 1) {
      return startDate;
    }

    var current = startDate;
    for (int i = 1; i < count; i++) {
      current = calculateNextDueDate(
        currentDate: current,
        frequency: frequency,
        dayOfWeek: dayOfWeek,
        dayOfMonth: dayOfMonth,
        monthOfYear: monthOfYear,
        daysOfWeek: daysOfWeek,
        time: time,
      );
    }
    return current;
  }

  /// Calculates the total count of repetitions between [startDate] and [endDate] inclusive.
  static int calculateCount({
    required DateTime startDate,
    required RepetitionFrequency frequency,
    required DateTime endDate,
    int? dayOfWeek,
    int? dayOfMonth,
    int? monthOfYear,
    List<int>? daysOfWeek,
    TimeOfDay? time,
  }) {
    if (endDate.isBefore(startDate)) {
      return 1;
    }

    int count = 1;
    var current = startDate;

    while (true) {
      final next = calculateNextDueDate(
        currentDate: current,
        frequency: frequency,
        dayOfWeek: dayOfWeek,
        dayOfMonth: dayOfMonth,
        monthOfYear: monthOfYear,
        daysOfWeek: daysOfWeek,
        time: time,
      );

      // Compare at day granularity or timestamp
      final nextDateOnly = DateTime(next.year, next.month, next.day);
      final endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);

      if (nextDateOnly.isAfter(endDateOnly)) {
        break;
      }

      count++;
      current = next;

      // Guard against infinite loops
      if (count > 5000) break;
    }

    return count;
  }

  /// Determines whether a repetitive log is due on or before [now].
  static bool isDue(DateTime nextDueDate, [DateTime? now]) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day, 23, 59, 59, 999);
    return !nextDueDate.isAfter(today);
  }

  /// Generates a human-friendly schedule description (e.g. "Monthly on the 15th").
  static String formatScheduleDescription({
    required RepetitionFrequency frequency,
    int? dayOfWeek,
    int? dayOfMonth,
    int? monthOfYear,
    List<int>? daysOfWeek,
    TimeOfDay? time,
    String? scheduledTimeStr,
  }) {
    switch (frequency) {
      case RepetitionFrequency.daily:
        if (time != null) {
          final h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
          final m = time.minute.toString().padLeft(2, '0');
          final ampm = time.period == DayPeriod.am ? 'AM' : 'PM';
          return 'Daily at $h:$m $ampm';
        } else if (scheduledTimeStr != null && scheduledTimeStr.isNotEmpty) {
          return 'Daily at $scheduledTimeStr';
        }
        return 'Repeats Daily';

      case RepetitionFrequency.alternateDays:
        if (time != null) {
          final h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
          final m = time.minute.toString().padLeft(2, '0');
          final ampm = time.period == DayPeriod.am ? 'AM' : 'PM';
          return 'Alternate days at $h:$m $ampm';
        } else if (scheduledTimeStr != null && scheduledTimeStr.isNotEmpty) {
          return 'Alternate days at $scheduledTimeStr';
        }
        return 'Repeats on alternate days';

      case RepetitionFrequency.weekly:
        const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        final dayStr = (dayOfWeek != null && dayOfWeek >= 1 && dayOfWeek <= 7)
            ? days[dayOfWeek - 1]
            : 'week';
        return 'Weekly on $dayStr';

      case RepetitionFrequency.selectedDays:
        final daysStr = (daysOfWeek != null && daysOfWeek.isNotEmpty)
            ? formatDaysOfWeekLabels(daysOfWeek)
            : 'Selected days';
        if (time != null) {
          final h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
          final m = time.minute.toString().padLeft(2, '0');
          final ampm = time.period == DayPeriod.am ? 'AM' : 'PM';
          return '$daysStr at $h:$m $ampm';
        } else if (scheduledTimeStr != null && scheduledTimeStr.isNotEmpty) {
          return '$daysStr at $scheduledTimeStr';
        }
        return 'On $daysStr';

      case RepetitionFrequency.monthly:
        final d = dayOfMonth ?? 1;
        String suffix = 'th';
        if (d % 10 == 1 && d % 100 != 11) {
          suffix = 'st';
        } else if (d % 10 == 2 && d % 100 != 12) {
          suffix = 'nd';
        } else if (d % 10 == 3 && d % 100 != 13) {
          suffix = 'rd';
        }
        return 'Monthly on the $d$suffix';

      case RepetitionFrequency.yearly:
        const months = [
          'January', 'February', 'March', 'April', 'May', 'June',
          'July', 'August', 'September', 'October', 'November', 'December'
        ];
        if (monthOfYear != null && monthOfYear >= 1 && monthOfYear <= 12) {
          final mStr = months[monthOfYear - 1];
          final d = dayOfMonth ?? 1;
          return 'Yearly on $mStr $d';
        }
        return 'Repeats Yearly';
    }
  }

  /// Computes the first installment due date when creating a repetitive schedule.
  ///
  /// - For [RepetitionFrequency.monthly]: If [dayOfMonth] is today, the first installment
  ///   is today. If [dayOfMonth] has already passed this month, the first installment is next month.
  ///   If it hasn't occurred yet this month, it is later this month.
  /// - For [RepetitionFrequency.daily]: If the [scheduledTime] has already passed today, the
  ///   first installment is tomorrow. If it is later today or exactly now, it is today.
  /// - For [RepetitionFrequency.alternateDays]: If [scheduledTime] passed today, starts in 2 days.
  /// - For [RepetitionFrequency.weekly]: If [dayOfWeek] is today and time has passed, next week.
  ///   Otherwise the upcoming day of week.
  /// - For [RepetitionFrequency.selectedDays]: If today is in [daysOfWeek] and time hasn't passed, today.
  ///   Otherwise upcoming selected weekday.
  /// - For [RepetitionFrequency.yearly]: If this year's date has passed, next year's date.
  static DateTime computeFirstDueDate({
    required DateTime now,
    required RepetitionFrequency frequency,
    int? dayOfWeek,
    int? dayOfMonth,
    int? monthOfYear,
    List<int>? daysOfWeek,
    TimeOfDay? scheduledTime,
  }) {
    switch (frequency) {
      case RepetitionFrequency.daily:
        final time = scheduledTime ?? TimeOfDay(hour: now.hour, minute: now.minute);
        final scheduledToday = DateTime(now.year, now.month, now.day, time.hour, time.minute);
        if (scheduledToday.isBefore(now) &&
            (scheduledToday.hour != now.hour || scheduledToday.minute != now.minute)) {
          return DateTime(now.year, now.month, now.day + 1, time.hour, time.minute);
        }
        return scheduledToday;

      case RepetitionFrequency.alternateDays:
        final time = scheduledTime ?? TimeOfDay(hour: now.hour, minute: now.minute);
        final scheduledToday = DateTime(now.year, now.month, now.day, time.hour, time.minute);
        if (scheduledToday.isBefore(now) &&
            (scheduledToday.hour != now.hour || scheduledToday.minute != now.minute)) {
          return DateTime(now.year, now.month, now.day + 2, time.hour, time.minute);
        }
        return scheduledToday;

      case RepetitionFrequency.weekly:
        final targetDay = dayOfWeek ?? now.weekday;
        final time = scheduledTime ?? TimeOfDay(hour: now.hour, minute: now.minute);
        if (targetDay == now.weekday) {
          final scheduledToday = DateTime(now.year, now.month, now.day, time.hour, time.minute);
          if (scheduledToday.isBefore(now) &&
              (scheduledToday.hour != now.hour || scheduledToday.minute != now.minute)) {
            return DateTime(now.year, now.month, now.day + 7, time.hour, time.minute);
          }
          return scheduledToday;
        }
        var diff = targetDay - now.weekday;
        if (diff < 0) {
          diff += 7;
        }
        return DateTime(now.year, now.month, now.day + diff, time.hour, time.minute);

      case RepetitionFrequency.selectedDays:
        final sortedDays = (daysOfWeek != null && daysOfWeek.isNotEmpty)
            ? (List<int>.from(daysOfWeek)..sort())
            : [now.weekday];
        final time = scheduledTime ?? TimeOfDay(hour: now.hour, minute: now.minute);
        if (sortedDays.contains(now.weekday)) {
          final scheduledToday = DateTime(now.year, now.month, now.day, time.hour, time.minute);
          if (scheduledToday.isBefore(now) &&
              (scheduledToday.hour != now.hour || scheduledToday.minute != now.minute)) {
            int? nextW;
            for (final d in sortedDays) {
              if (d > now.weekday) {
                nextW = d;
                break;
              }
            }
            final int diff;
            if (nextW != null) {
              diff = nextW - now.weekday;
            } else {
              diff = (7 - now.weekday) + sortedDays.first;
            }
            return DateTime(now.year, now.month, now.day + diff, time.hour, time.minute);
          }
          return scheduledToday;
        } else {
          int? nextW;
          for (final d in sortedDays) {
            if (d > now.weekday) {
              nextW = d;
              break;
            }
          }
          final int diff;
          if (nextW != null) {
            diff = nextW - now.weekday;
          } else {
            diff = (7 - now.weekday) + sortedDays.first;
          }
          return DateTime(now.year, now.month, now.day + diff, time.hour, time.minute);
        }

      case RepetitionFrequency.monthly:
        final targetDay = dayOfMonth ?? now.day;
        if (now.day == targetDay) {
          return DateTime(now.year, now.month, targetDay, now.hour, now.minute);
        } else if (targetDay > now.day) {
          final validDay = clampDay(now.year, now.month, targetDay);
          return DateTime(now.year, now.month, validDay, now.hour, now.minute);
        } else {
          int nextYear = now.year;
          int nextMonth = now.month + 1;
          if (nextMonth > 12) {
            nextMonth = 1;
            nextYear += 1;
          }
          final validDay = clampDay(nextYear, nextMonth, targetDay);
          return DateTime(nextYear, nextMonth, validDay, now.hour, now.minute);
        }

      case RepetitionFrequency.yearly:
        final targetMonth = monthOfYear ?? now.month;
        final targetDay = dayOfMonth ?? now.day;
        if (now.month == targetMonth && now.day == targetDay) {
          return DateTime(now.year, targetMonth, targetDay, now.hour, now.minute);
        }
        final validDayThisYear = clampDay(now.year, targetMonth, targetDay);
        final thisYearDate = DateTime(now.year, targetMonth, validDayThisYear, now.hour, now.minute);
        if (thisYearDate.isAfter(now)) {
          return thisYearDate;
        } else {
          final nextYear = now.year + 1;
          final validDayNextYear = clampDay(nextYear, targetMonth, targetDay);
          return DateTime(nextYear, targetMonth, validDayNextYear, now.hour, now.minute);
        }
    }
  }

  /// Determines whether the first installment should be logged into the historical logs feed right now.
  ///
  /// - For [RepetitionFrequency.monthly]: If today is the scheduled day (e.g. today is 2nd),
  ///   the log is logged today regardless of the time.
  /// - For other frequencies: Logged right now if and only if the scheduled date and time
  ///   are currently occurring (not a future time today, and not another date).
  static bool shouldLogFirstInstallmentNow({
    required DateTime firstDueDate,
    required RepetitionFrequency frequency,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    switch (frequency) {
      case RepetitionFrequency.monthly:
        return firstDueDate.year == current.year &&
            firstDueDate.month == current.month &&
            firstDueDate.day == current.day;

      case RepetitionFrequency.daily:
      case RepetitionFrequency.alternateDays:
      case RepetitionFrequency.weekly:
      case RepetitionFrequency.selectedDays:
      case RepetitionFrequency.yearly:
        return firstDueDate.year == current.year &&
            firstDueDate.month == current.month &&
            firstDueDate.day == current.day &&
            firstDueDate.hour == current.hour &&
            firstDueDate.minute == current.minute;
    }
  }

  /// Generates all due dates starting from [firstDueDate] up to [totalCount] or [endDate].
  ///
  /// At least one of [totalCount] or [endDate] should be provided; defaults to a
  /// safety cap of [maxOccurrences] (365) if both are null.
  static List<DateTime> generateAllDueDates({
    required DateTime firstDueDate,
    required RepetitionFrequency frequency,
    int? dayOfWeek,
    int? dayOfMonth,
    int? monthOfYear,
    List<int>? daysOfWeek,
    TimeOfDay? scheduledTime,
    int? totalCount,
    DateTime? endDate,
    int maxOccurrences = 365,
  }) {
    final dates = <DateTime>[];
    final normalizedEnd = endDate != null
        ? DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59, 999)
        : null;
    final limit = totalCount ?? maxOccurrences;
    DateTime cursor = firstDueDate;

    while (dates.length < limit) {
      if (normalizedEnd != null && cursor.isAfter(normalizedEnd)) break;
      dates.add(cursor);
      cursor = calculateNextDueDate(
        currentDate: cursor,
        frequency: frequency,
        dayOfWeek: dayOfWeek,
        dayOfMonth: dayOfMonth,
        monthOfYear: monthOfYear,
        daysOfWeek: daysOfWeek,
        time: scheduledTime,
      );
    }
    return dates;
  }
}

