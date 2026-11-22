import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/utils/goal_period_calculator.dart';

void main() {
  group('GoalPeriodCalculator Tests', () {
    test('Daily window calculation with standard midnight boundary', () {
      final now = DateTime(2026, 11, 21, 14, 30);
      final window = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.daily,
        targetDate: now,
        referenceNow: now,
        startOfDay: const TimeOfDay(hour: 0, minute: 0),
      );

      expect(window.start, equals(DateTime(2026, 11, 21, 0, 0)));
      expect(window.end, equals(DateTime(2026, 11, 21, 23, 59, 59, 999)));
      expect(window.isCurrent, isTrue);
      expect(window.label, contains('Today'));
    });

    test('Daily window calculation with custom start-of-day (04:00 AM)', () {
      final now = DateTime(2026, 11, 21, 2, 30); // 2:30 AM is still part of Nov 20's day
      final window = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.daily,
        targetDate: now,
        referenceNow: now,
        startOfDay: const TimeOfDay(hour: 4, minute: 0),
      );

      expect(window.start, equals(DateTime(2026, 11, 20, 4, 0)));
      expect(window.end, equals(DateTime(2026, 11, 21, 3, 59, 59, 999)));
      expect(window.isCurrent, isTrue);
    });

    test('Weekly window calculation respects first day of week', () {
      final now = DateTime(2026, 11, 21, 12, 0); // Saturday
      // Monday = 1
      final windowMon = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.weekly,
        targetDate: now,
        referenceNow: now,
        firstDayOfWeek: DateTime.monday,
      );

      expect(windowMon.start.weekday, equals(DateTime.monday));
      expect(windowMon.start, equals(DateTime(2026, 11, 16, 0, 0)));
      expect(windowMon.isCurrent, isTrue);
      expect(windowMon.label, contains('This Week'));

      // Sunday = 7
      final windowSun = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.weekly,
        targetDate: now,
        referenceNow: now,
        firstDayOfWeek: DateTime.sunday,
      );

      expect(windowSun.start.weekday, equals(DateTime.sunday));
      expect(windowSun.start, equals(DateTime(2026, 11, 15, 0, 0)));
    });

    test('Monthly window calculation with custom start-of-month day (15th)', () {
      final now = DateTime(2026, 11, 21, 12, 0);
      final window = GoalPeriodCalculator.computeWindowForDate(
        frequency: GoalFrequency.monthly,
        targetDate: now,
        referenceNow: now,
        startOfMonthDay: 15,
      );

      expect(window.start, equals(DateTime(2026, 11, 15, 0, 0)));
      expect(window.end, equals(DateTime(2026, 12, 14, 23, 59, 59, 999)));
      expect(window.isCurrent, isTrue);
      expect(window.label, contains('Nov 15 – Dec 14'));
    });

    test('computePeriodWindows generates reverse-chronological periods', () {
      final now = DateTime(2026, 11, 21, 12, 0);
      final from = DateTime(2026, 11, 18, 0, 0);

      final windows = GoalPeriodCalculator.computePeriodWindows(
        frequency: GoalFrequency.daily,
        startDate: from,
        endDate: now,
        referenceNow: now,
      );

      expect(windows.length, greaterThanOrEqualTo(4));
      // First item should be current period (Today)
      expect(windows.first.isCurrent, isTrue);
      expect(windows.first.label, contains('Today'));

      // Subsequent items should be past
      expect(windows[1].isPast, isTrue);
      expect(windows[1].label, contains('Yesterday'));
      expect(windows.last.start.isBefore(windows.first.start), isTrue);
    });
  });
}
