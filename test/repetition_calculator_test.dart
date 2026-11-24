import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/utils/repetition_calculator.dart';

void main() {
  group('RepetitionCalculator Date Math Tests', () {
    test('Daily advances by 1 day', () {
      final start = DateTime(2026, 11, 14, 10, 0);
      final next = RepetitionCalculator.calculateNextDueDate(
        currentDate: start,
        frequency: RepetitionFrequency.daily,
      );
      expect(next, DateTime(2026, 11, 15, 10, 0));
    });

    test('Weekly advances to the specified day of week', () {
      // 2026-11-14 is a Saturday (weekday 6)
      final start = DateTime(2026, 11, 14, 9, 30);
      // Next Monday (weekday 1)
      final nextMon = RepetitionCalculator.calculateNextDueDate(
        currentDate: start,
        frequency: RepetitionFrequency.weekly,
        dayOfWeek: DateTime.monday,
      );
      expect(nextMon.weekday, DateTime.monday);
      expect(nextMon, DateTime(2026, 11, 16, 9, 30));

      // Next Saturday
      final nextSat = RepetitionCalculator.calculateNextDueDate(
        currentDate: start,
        frequency: RepetitionFrequency.weekly,
        dayOfWeek: DateTime.saturday,
      );
      expect(nextSat, DateTime(2026, 11, 21, 9, 30));
    });

    test('Monthly advances by 1 month and clamps month-end days', () {
      // Jan 31 -> Feb 28 (in non-leap year 2027)
      final jan31 = DateTime(2027, 1, 31, 12, 0);
      final feb = RepetitionCalculator.calculateNextDueDate(
        currentDate: jan31,
        frequency: RepetitionFrequency.monthly,
        dayOfMonth: 31,
      );
      expect(feb.year, 2027);
      expect(feb.month, 2);
      expect(feb.day, 28); // clamped

      // Leap year: Jan 31, 2028 -> Feb 29, 2028
      final jan31Leap = DateTime(2028, 1, 31, 12, 0);
      final febLeap = RepetitionCalculator.calculateNextDueDate(
        currentDate: jan31Leap,
        frequency: RepetitionFrequency.monthly,
        dayOfMonth: 31,
      );
      expect(febLeap.year, 2028);
      expect(febLeap.month, 2);
      expect(febLeap.day, 29); // clamped to 29 in leap year
    });

    test('Yearly advances by 1 year', () {
      final start = DateTime(2026, 11, 14, 15, 0);
      final next = RepetitionCalculator.calculateNextDueDate(
        currentDate: start,
        frequency: RepetitionFrequency.yearly,
      );
      expect(next, DateTime(2027, 11, 14, 15, 0));
    });

    test('calculateEndDate matches count repetitions', () {
      final start = DateTime(2026, 11, 14);

      // Monthly for 12 installments: 1st is Nov 14 2026, 12th is Oct 14 2027
      final end12 = RepetitionCalculator.calculateEndDate(
        startDate: start,
        frequency: RepetitionFrequency.monthly,
        count: 12,
      );
      expect(end12, DateTime(2027, 10, 14));

      // Daily for 5 days: Nov 14, 15, 16, 17, 18
      final endDaily = RepetitionCalculator.calculateEndDate(
        startDate: start,
        frequency: RepetitionFrequency.daily,
        count: 5,
      );
      expect(endDaily, DateTime(2026, 11, 18));
    });

    test('Bidirectional calculateCount matches calculateEndDate', () {
      final start = DateTime(2026, 11, 14);

      for (final freq in RepetitionFrequency.values) {
        for (final count in [1, 3, 6, 12]) {
          final endDate = RepetitionCalculator.calculateEndDate(
            startDate: start,
            frequency: freq,
            count: count,
          );

          final calculatedCount = RepetitionCalculator.calculateCount(
            startDate: start,
            frequency: freq,
            endDate: endDate,
          );

          expect(calculatedCount, equals(count),
              reason: 'Failed bidirectional calculation for $freq with count $count');
        }
      }
    });

    test('isDue correctly detects due vs future dates', () {
      final now = DateTime(2026, 11, 14, 12, 0);

      // Due today
      expect(RepetitionCalculator.isDue(DateTime(2026, 11, 14, 9, 0), now), isTrue);
      expect(RepetitionCalculator.isDue(DateTime(2026, 11, 14, 23, 0), now), isTrue);

      // Overdue (yesterday)
      expect(RepetitionCalculator.isDue(DateTime(2026, 11, 13), now), isTrue);

      // Tomorrow (not due yet)
      expect(RepetitionCalculator.isDue(DateTime(2026, 11, 15, 0, 0), now), isFalse);
    });

    test('formatScheduleDescription produces clear readable summaries', () {
      expect(
        RepetitionCalculator.formatScheduleDescription(
          frequency: RepetitionFrequency.monthly,
          dayOfMonth: 1,
        ),
        'Monthly on the 1st',
      );
      expect(
        RepetitionCalculator.formatScheduleDescription(
          frequency: RepetitionFrequency.monthly,
          dayOfMonth: 15,
        ),
        'Monthly on the 15th',
      );
      expect(
        RepetitionCalculator.formatScheduleDescription(
          frequency: RepetitionFrequency.weekly,
          dayOfWeek: DateTime.friday,
        ),
        'Weekly on Friday',
      );
      expect(
        RepetitionCalculator.formatScheduleDescription(
          frequency: RepetitionFrequency.daily,
          time: const TimeOfDay(hour: 9, minute: 30),
        ),
        'Daily at 9:30 AM',
      );
    });

    group('computeFirstDueDate and shouldLogFirstInstallmentNow Tests', () {
      final now = DateTime(2026, 11, 15, 14, 30); // 15th Nov 2026 at 2:30 PM (Sunday)

      test('Monthly: day passed this month schedules for next month and does not log now', () {
        // Today is 15th, target is 2nd (already passed this month)
        final firstDue = RepetitionCalculator.computeFirstDueDate(
          now: now,
          frequency: RepetitionFrequency.monthly,
          dayOfMonth: 2,
        );
        expect(firstDue.year, 2026);
        expect(firstDue.month, 12); // Dec
        expect(firstDue.day, 2);

        final shouldLogNow = RepetitionCalculator.shouldLogFirstInstallmentNow(
          firstDueDate: firstDue,
          frequency: RepetitionFrequency.monthly,
          now: now,
        );
        expect(shouldLogNow, isFalse);
      });

      test('Monthly: day is today logs now regardless of time', () {
        // Today is 15th, target is 15th
        final firstDue = RepetitionCalculator.computeFirstDueDate(
          now: now,
          frequency: RepetitionFrequency.monthly,
          dayOfMonth: 15,
        );
        expect(firstDue.year, 2026);
        expect(firstDue.month, 11);
        expect(firstDue.day, 15);

        final shouldLogNow = RepetitionCalculator.shouldLogFirstInstallmentNow(
          firstDueDate: firstDue,
          frequency: RepetitionFrequency.monthly,
          now: now,
        );
        expect(shouldLogNow, isTrue);
      });

      test('Monthly: day is upcoming later this month does not log now', () {
        // Today is 15th, target is 25th
        final firstDue = RepetitionCalculator.computeFirstDueDate(
          now: now,
          frequency: RepetitionFrequency.monthly,
          dayOfMonth: 25,
        );
        expect(firstDue.year, 2026);
        expect(firstDue.month, 11);
        expect(firstDue.day, 25);

        final shouldLogNow = RepetitionCalculator.shouldLogFirstInstallmentNow(
          firstDueDate: firstDue,
          frequency: RepetitionFrequency.monthly,
          now: now,
        );
        expect(shouldLogNow, isFalse);
      });

      test('Daily: time already passed today schedules for tomorrow and does not log now', () {
        // Now is 14:30, scheduled time is 10:00 (passed)
        final firstDue = RepetitionCalculator.computeFirstDueDate(
          now: now,
          frequency: RepetitionFrequency.daily,
          scheduledTime: const TimeOfDay(hour: 10, minute: 0),
        );
        expect(firstDue.year, 2026);
        expect(firstDue.month, 11);
        expect(firstDue.day, 16); // Tomorrow
        expect(firstDue.hour, 10);
        expect(firstDue.minute, 0);

        final shouldLogNow = RepetitionCalculator.shouldLogFirstInstallmentNow(
          firstDueDate: firstDue,
          frequency: RepetitionFrequency.daily,
          now: now,
        );
        expect(shouldLogNow, isFalse);
      });

      test('Daily: time is later today schedules for today and does not log now', () {
        // Now is 14:30, scheduled time is 18:00 (later today)
        final firstDue = RepetitionCalculator.computeFirstDueDate(
          now: now,
          frequency: RepetitionFrequency.daily,
          scheduledTime: const TimeOfDay(hour: 18, minute: 0),
        );
        expect(firstDue.year, 2026);
        expect(firstDue.month, 11);
        expect(firstDue.day, 15); // Today
        expect(firstDue.hour, 18);
        expect(firstDue.minute, 0);

        final shouldLogNow = RepetitionCalculator.shouldLogFirstInstallmentNow(
          firstDueDate: firstDue,
          frequency: RepetitionFrequency.daily,
          now: now,
        );
        expect(shouldLogNow, isFalse);
      });

      test('Daily: exact same time and date logs now', () {
        // Now is 14:30, scheduled time is 14:30
        final firstDue = RepetitionCalculator.computeFirstDueDate(
          now: now,
          frequency: RepetitionFrequency.daily,
          scheduledTime: const TimeOfDay(hour: 14, minute: 30),
        );
        expect(firstDue.year, 2026);
        expect(firstDue.month, 11);
        expect(firstDue.day, 15);
        expect(firstDue.hour, 14);
        expect(firstDue.minute, 30);

        final shouldLogNow = RepetitionCalculator.shouldLogFirstInstallmentNow(
          firstDueDate: firstDue,
          frequency: RepetitionFrequency.daily,
          now: now,
        );
        expect(shouldLogNow, isTrue);
      });

      test('Alternate Days advances by 2 days and calculates schedules properly', () {
        final start = DateTime(2026, 11, 15, 10, 0); // Sun
        final next = RepetitionCalculator.calculateNextDueDate(
          currentDate: start,
          frequency: RepetitionFrequency.alternateDays,
        );
        expect(next, DateTime(2026, 11, 17, 10, 0));

        final desc = RepetitionCalculator.formatScheduleDescription(
          frequency: RepetitionFrequency.alternateDays,
          time: const TimeOfDay(hour: 10, minute: 0),
        );
        expect(desc, 'Alternate days at 10:00 AM');

        final end = RepetitionCalculator.calculateEndDate(
          startDate: start,
          frequency: RepetitionFrequency.alternateDays,
          count: 5,
        );
        expect(end, DateTime(2026, 11, 23, 10, 0));
        expect(
          RepetitionCalculator.calculateCount(
            startDate: start,
            endDate: end,
            frequency: RepetitionFrequency.alternateDays,
          ),
          5,
        );
      });

      test('Selected Days of Week advances through days correctly', () {
        // Mon (1), Wed (3), Fri (5)
        final days = [1, 3, 5];
        final start = DateTime(2026, 11, 16, 9, 0); // Mon (1)
        
        final next1 = RepetitionCalculator.calculateNextDueDate(
          currentDate: start,
          frequency: RepetitionFrequency.selectedDays,
          daysOfWeek: days,
        );
        expect(next1, DateTime(2026, 11, 18, 9, 0)); // Wed (3)

        final next2 = RepetitionCalculator.calculateNextDueDate(
          currentDate: next1,
          frequency: RepetitionFrequency.selectedDays,
          daysOfWeek: days,
        );
        expect(next2, DateTime(2026, 11, 20, 9, 0)); // Fri (5)

        final next3 = RepetitionCalculator.calculateNextDueDate(
          currentDate: next2,
          frequency: RepetitionFrequency.selectedDays,
          daysOfWeek: days,
        );
        expect(next3, DateTime(2026, 11, 23, 9, 0)); // Next Mon (1)

        final desc = RepetitionCalculator.formatScheduleDescription(
          frequency: RepetitionFrequency.selectedDays,
          daysOfWeek: days,
        );
        expect(desc, 'On Mon, Wed, Fri');
      });
    });
  });
}

