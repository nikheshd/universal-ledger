import 'package:flutter/material.dart';
import '../blocs/preferences/preferences_state.dart';
import '../models/goal_models.dart';
import 'repetition_calculator.dart';

/// Helper utility for computing frequency period time windows and labels for goals.
///
/// Respects global app preferences (start of day, first day of week, start of month)
/// and allows per-goal overrides.
class GoalPeriodCalculator {
  /// Default month names for formatting.
  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _dayNames = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  /// Returns the UTC calendar date for [dt] respecting [startOfDay].
  static DateTime logicalDateFor(
    DateTime dt, {
    TimeOfDay startOfDay = const TimeOfDay(hour: 0, minute: 0),
  }) {
    final dayStart = computeWindowForDate(
      frequency: GoalFrequency.daily,
      targetDate: dt,
      startOfDay: startOfDay,
    ).start;
    return DateTime.utc(dayStart.year, dayStart.month, dayStart.day);
  }

  /// Counts calendar days elapsed in [[windowStart], [windowEnd]] up to [referenceNow].
  static int daysElapsedInWindow({
    required DateTime windowStart,
    required DateTime windowEnd,
    DateTime? referenceNow,
    TimeOfDay startOfDay = const TimeOfDay(hour: 0, minute: 0),
  }) {
    final now = referenceNow ?? DateTime.now();
    final effectiveEnd = now.isBefore(windowEnd) ? now : windowEnd;
    if (effectiveEnd.isBefore(windowStart)) {
      return 1;
    }
    final startLogical = logicalDateFor(windowStart, startOfDay: startOfDay);
    final endLogical = logicalDateFor(effectiveEnd, startOfDay: startOfDay);
    return (endLogical.difference(startLogical).inDays + 1).clamp(1, 10000);
  }

  /// Resolves the effective start-of-day time:
  /// Uses [goalCustomStartOfDay] ('HH:mm') if provided, otherwise [defaultStartOfDay].
  static TimeOfDay resolveStartOfDay({
    String? goalCustomStartOfDay,
    TimeOfDay defaultStartOfDay = const TimeOfDay(hour: 0, minute: 0),
  }) {
    if (goalCustomStartOfDay != null && goalCustomStartOfDay.contains(':')) {
      final parts = goalCustomStartOfDay.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) {
        return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
      }
    }
    return defaultStartOfDay;
  }

  /// Resolves the effective first day of week (1 = Monday, 7 = Sunday).
  static int resolveFirstDayOfWeek({
    int? goalCustomStartOfWeek,
    int defaultFirstDayOfWeek = DateTime.monday,
  }) {
    if (goalCustomStartOfWeek != null && goalCustomStartOfWeek >= 1 && goalCustomStartOfWeek <= 7) {
      return goalCustomStartOfWeek;
    }
    return defaultFirstDayOfWeek;
  }

  /// Resolves the effective start of month day (1..31).
  static int resolveStartOfMonthDay({
    int? goalCustomStartOfMonth,
    int defaultStartOfMonthDay = 1,
  }) {
    if (goalCustomStartOfMonth != null && goalCustomStartOfMonth >= 1 && goalCustomStartOfMonth <= 31) {
      return goalCustomStartOfMonth;
    }
    return defaultStartOfMonthDay;
  }

  /// Resolves the effective start of year month (1..12).
  static int resolveStartOfYearMonth({
    int? goalCustomStartOfYear,
    int defaultStartOfYearMonth = 1,
  }) {
    if (goalCustomStartOfYear != null && goalCustomStartOfYear >= 1 && goalCustomStartOfYear <= 12) {
      return goalCustomStartOfYear;
    }
    return defaultStartOfYearMonth;
  }

  /// Resolves all period boundaries for [goal] using global [prefs] defaults when
  /// the goal does not define custom overrides.
  static ({
    TimeOfDay startOfDay,
    int firstDayOfWeek,
    int startOfMonthDay,
    int startOfYearMonth,
  }) resolveBoundaries(
    dynamic goal, {
    PreferencesState? prefs,
  }) {
    return (
      startOfDay: resolveStartOfDay(
        goalCustomStartOfDay: goal.customStartOfDay as String?,
        defaultStartOfDay: prefs?.startOfDayTime ?? const TimeOfDay(hour: 0, minute: 0),
      ),
      firstDayOfWeek: resolveFirstDayOfWeek(
        goalCustomStartOfWeek: goal.customStartOfWeek as int?,
        defaultFirstDayOfWeek: prefs?.firstDayOfWeek.isoWeekday ?? DateTime.monday,
      ),
      startOfMonthDay: resolveStartOfMonthDay(
        goalCustomStartOfMonth: goal.customStartOfMonth as int?,
        defaultStartOfMonthDay: prefs?.startOfMonthDay ?? 1,
      ),
      startOfYearMonth: resolveStartOfYearMonth(
        goalCustomStartOfYear: goal.customStartOfYear as int?,
        defaultStartOfYearMonth: prefs?.startOfYearMonth ?? 1,
      ),
    );
  }

  /// Resolves the display end timestamp for [period].
  ///
  /// For daily goals, uses [endOfDayTime] (from app settings) relative to [period.start]
  /// so the pace tick and time-left pill reflect the user's active day without altering
  /// log filtering boundaries.
  static DateTime resolveDisplayEndOfDay({
    required dynamic goal,
    required GoalPeriodWindow period,
    TimeOfDay? endOfDayTime,
  }) {
    final freq = GoalFrequency.fromString(goal.frequency as String?);
    if (goal.goalType == 'recurring' && freq == GoalFrequency.daily && endOfDayTime != null) {
      var candidate = DateTime(
        period.start.year,
        period.start.month,
        period.start.day,
        endOfDayTime.hour,
        endOfDayTime.minute,
      );
      if (!candidate.isAfter(period.start) ||
          candidate.difference(period.start).inHours < 6) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }
    return period.end;
  }

  /// Computes normalized period pace `[0.0, 1.0]` for the white current-time marker.
  static double? computePeriodPace({
    required dynamic goal,
    required GoalPeriodWindow period,
    DateTime? nowOverride,
    TimeOfDay? endOfDayTime,
  }) {
    final now = nowOverride ?? DateTime.now();
    final effectiveEnd = resolveDisplayEndOfDay(
      goal: goal,
      period: period,
      endOfDayTime: endOfDayTime,
    );
    final totalMs = effectiveEnd.difference(period.start).inMilliseconds;
    if (totalMs <= 0) return null;
    final elapsedMs = now.difference(period.start).inMilliseconds;
    return (elapsedMs / totalMs).clamp(0.0, 1.0);
  }

  /// Computes the [GoalPeriodWindow] containing [targetDate] based on [frequency] and boundary rules.
  static GoalPeriodWindow computeWindowForDate({
    required GoalFrequency frequency,
    required DateTime targetDate,
    DateTime? referenceNow,
    TimeOfDay startOfDay = const TimeOfDay(hour: 0, minute: 0),
    int firstDayOfWeek = DateTime.monday,
    int startOfMonthDay = 1,
    int startOfYearMonth = 1,
  }) {
    final now = referenceNow ?? DateTime.now();

    DateTime start;
    DateTime end;

    switch (frequency) {
      case GoalFrequency.daily:
        final candidateStart = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          startOfDay.hour,
          startOfDay.minute,
        );
        if (targetDate.isBefore(candidateStart)) {
          start = candidateStart.subtract(const Duration(days: 1));
        } else {
          start = candidateStart;
        }
        end = DateTime(
          start.year,
          start.month,
          start.day + 1,
          startOfDay.hour,
          startOfDay.minute,
        ).subtract(const Duration(milliseconds: 1));
        break;

      case GoalFrequency.weekly:
        // Compute daily start first
        final dayWindow = computeWindowForDate(
          frequency: GoalFrequency.daily,
          targetDate: targetDate,
          referenceNow: now,
          startOfDay: startOfDay,
        );
        var dayDate = dayWindow.start;
        // Walk back to firstDayOfWeek
        var diff = (dayDate.weekday - firstDayOfWeek) % 7;
        if (diff < 0) diff += 7;
        start = DateTime(
          dayDate.year,
          dayDate.month,
          dayDate.day - diff,
          startOfDay.hour,
          startOfDay.minute,
        );
        end = DateTime(
          start.year,
          start.month,
          start.day + 7,
          startOfDay.hour,
          startOfDay.minute,
        ).subtract(const Duration(milliseconds: 1));
        break;

      case GoalFrequency.monthly:
        int startYear = targetDate.year;
        int startMonth = targetDate.month;
        final initialClampedDay = RepetitionCalculator.clampDay(startYear, startMonth, startOfMonthDay);
        final candidateMonthStart = DateTime(
          startYear,
          startMonth,
          initialClampedDay,
          startOfDay.hour,
          startOfDay.minute,
        );

        if (targetDate.isBefore(candidateMonthStart)) {
          startMonth -= 1;
          if (startMonth < 1) {
            startMonth = 12;
            startYear -= 1;
          }
        }

        final clampedDay = RepetitionCalculator.clampDay(startYear, startMonth, startOfMonthDay);
        start = DateTime(
          startYear,
          startMonth,
          clampedDay,
          startOfDay.hour,
          startOfDay.minute,
        );

        int nextMonth = startMonth + 1;
        int nextYear = startYear;
        if (nextMonth > 12) {
          nextMonth = 1;
          nextYear += 1;
        }
        final clampedNextDay = RepetitionCalculator.clampDay(nextYear, nextMonth, startOfMonthDay);
        end = DateTime(
          nextYear,
          nextMonth,
          clampedNextDay,
          startOfDay.hour,
          startOfDay.minute,
        ).subtract(const Duration(milliseconds: 1));
        break;

      case GoalFrequency.yearly:
        int startYear = targetDate.year;
        final candidateYearStart = DateTime(
          startYear,
          startOfYearMonth,
          1,
          startOfDay.hour,
          startOfDay.minute,
        );
        if (targetDate.isBefore(candidateYearStart)) {
          startYear -= 1;
        }
        start = DateTime(
          startYear,
          startOfYearMonth,
          1,
          startOfDay.hour,
          startOfDay.minute,
        );
        end = DateTime(
          startYear + 1,
          startOfYearMonth,
          1,
          startOfDay.hour,
          startOfDay.minute,
        ).subtract(const Duration(milliseconds: 1));
        break;
    }

    final isCurrent = !now.isBefore(start) && !now.isAfter(end);
    final isPast = now.isAfter(end);
    final isFuture = now.isBefore(start);

    final label = _formatWindowLabel(
      frequency: frequency,
      start: start,
      end: end,
      isCurrent: isCurrent,
      now: now,
      startOfMonthDay: startOfMonthDay,
      startOfYearMonth: startOfYearMonth,
    );

    return GoalPeriodWindow(
      start: start,
      end: end,
      label: label,
      isCurrent: isCurrent,
      isPast: isPast,
      isFuture: isFuture,
    );
  }

  /// Formats user-friendly label for a period window.
  static String _formatWindowLabel({
    required GoalFrequency frequency,
    required DateTime start,
    required DateTime end,
    required bool isCurrent,
    required DateTime now,
    required int startOfMonthDay,
    required int startOfYearMonth,
  }) {
    switch (frequency) {
      case GoalFrequency.daily:
        final m = _monthNames[start.month - 1];
        final d = _dayNames[start.weekday - 1];
        if (isCurrent) {
          return 'Today · $d, $m ${start.day}';
        }
        final yesterday = now.subtract(const Duration(days: 1));
        if (start.year == yesterday.year && start.month == yesterday.month && start.day == yesterday.day) {
          return 'Yesterday · $d, $m ${start.day}';
        }
        return '$d, $m ${start.day}';

      case GoalFrequency.weekly:
        final sm = _monthNames[start.month - 1];
        final em = _monthNames[end.month - 1];
        final sd = _dayNames[start.weekday - 1];
        final ed = _dayNames[end.weekday - 1];
        final rangeStr = sm == em
            ? '$sd, $sm ${start.day} – $ed, ${end.day}'
            : '$sd, $sm ${start.day} – $ed, $em ${end.day}';
        if (isCurrent) {
          return 'This Week · $rangeStr';
        }
        return rangeStr;

      case GoalFrequency.monthly:
        final sm = _monthNames[start.month - 1];
        if (startOfMonthDay == 1) {
          if (isCurrent) {
            return 'This Month · $sm ${start.year}';
          }
          return '$sm ${start.year}';
        }
        final em = _monthNames[end.month - 1];
        return '$sm ${start.day} – $em ${end.day}, ${end.year}';

      case GoalFrequency.yearly:
        if (startOfYearMonth == 1) {
          if (isCurrent) {
            return 'This Year · ${start.year}';
          }
          return '${start.year}';
        }
        return 'FY ${start.year}–${start.year + 1}';
    }
  }

  /// Generates a reverse-chronological list of [GoalPeriodWindow]s between [startDate] and [endDate] (inclusive).
  ///
  /// Typically used to generate the Status History tab list from goal creation up to today.
  static List<GoalPeriodWindow> computePeriodWindows({
    required GoalFrequency frequency,
    required DateTime startDate,
    required DateTime endDate,
    DateTime? referenceNow,
    TimeOfDay startOfDay = const TimeOfDay(hour: 0, minute: 0),
    int firstDayOfWeek = DateTime.monday,
    int startOfMonthDay = 1,
    int startOfYearMonth = 1,
    int maxPeriods = 50,
  }) {
    final now = referenceNow ?? DateTime.now();
    final windows = <GoalPeriodWindow>[];

    var currentTarget = endDate;
    final earliestLimit = startDate.subtract(const Duration(days: 1));

    int count = 0;
    while (currentTarget.isAfter(earliestLimit) && count < maxPeriods) {
      final window = computeWindowForDate(
        frequency: frequency,
        targetDate: currentTarget,
        referenceNow: now,
        startOfDay: startOfDay,
        firstDayOfWeek: firstDayOfWeek,
        startOfMonthDay: startOfMonthDay,
        startOfYearMonth: startOfYearMonth,
      );

      // Prevent duplicates
      if (windows.isEmpty || !windows.any((w) => w.start.isAtSameMomentAs(window.start))) {
        windows.add(window);
      }

      // Step backwards to the moment prior to this window start
      currentTarget = window.start.subtract(const Duration(seconds: 1));
      count++;
    }

    return windows;
  }
}
