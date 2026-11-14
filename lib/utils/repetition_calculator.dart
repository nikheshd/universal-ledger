import 'package:flutter/material.dart';

/// Frequency options for repetitive logs.
enum RepetitionFrequency {
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly');

  final String label;
  const RepetitionFrequency(this.label);

  static RepetitionFrequency fromString(String val) {
    return RepetitionFrequency.values.firstWhere(
      (f) => f.name.toLowerCase() == val.trim().toLowerCase() || f.label.toLowerCase() == val.trim().toLowerCase(),
      orElse: () => RepetitionFrequency.monthly,
    );
  }
}

/// Helper class providing date and repetition calculations for repetitive logs.
class RepetitionCalculator {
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
  /// and schedule specifications ([dayOfWeek], [dayOfMonth], [monthOfYear], [time]).
  static DateTime calculateNextDueDate({
    required DateTime currentDate,
    required RepetitionFrequency frequency,
    int? dayOfWeek, // 1 (Mon) - 7 (Sun)
    int? dayOfMonth, // 1 - 31 (or 1-28 for monthly)
    int? monthOfYear, // 1 - 12 (Jan - Dec for yearly)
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

      case RepetitionFrequency.weekly:
        const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        final dayStr = (dayOfWeek != null && dayOfWeek >= 1 && dayOfWeek <= 7)
            ? days[dayOfWeek - 1]
            : 'week';
        return 'Weekly on $dayStr';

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
}

