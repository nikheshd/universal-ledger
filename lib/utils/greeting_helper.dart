import 'dart:math';

/// Generates contextual, dynamic greetings for Vidha's Home Hub.
///
/// Returns standalone `"[Greeting]!"` messages tailored to the time of day,
/// day of the week, and annual calendar holidays.
class GreetingHelper {
  static const List<String> morningGreetings = [
    'Good morning!',
    'Rise and shine!',
    'Ready for a great day!',
    'Start strong!',
  ];

  static const List<String> afternoonGreetings = [
    'Good afternoon!',
    'Hope your day is going well!',
    'Keep the momentum going!',
  ];

  static const List<String> eveningGreetings = [
    'Good evening!',
    'Winding down!',
    'Review today\'s achievements!',
  ];

  static const List<String> nightGreetings = [
    'Good night!',
    'Burning the midnight oil?',
    'Rest up and recharge!',
  ];

  /// Returns a contextual greeting for [time]. If [seed] is provided, picks deterministically.
  static String getGreeting({DateTime? time, int? seed}) {
    final now = time ?? DateTime.now();
    final hour = now.hour;
    final month = now.month;
    final day = now.day;
    final weekday = now.weekday;

    // 1. Annual Calendar Milestones
    if (month == 1 && day == 1) {
      return 'Happy New Year! 🎉';
    }
    if (month == 12 && day == 31) {
      return 'Farewell to another great year! 🎆';
    }

    // 2. Day-of-week Milestone Overrides
    if (weekday == DateTime.friday && hour >= 17) {
      return 'Happy Friday!';
    }
    if (weekday == DateTime.sunday && hour < 12) {
      return 'Happy Sunday!';
    }

    // 3. Time of Day Detection
    final List<String> pool;
    if (hour >= 5 && hour < 12) {
      pool = morningGreetings;
    } else if (hour >= 12 && hour < 17) {
      pool = afternoonGreetings;
    } else if (hour >= 17 && hour < 22) {
      pool = eveningGreetings;
    } else {
      pool = nightGreetings;
    }

    final index = seed != null ? (seed.abs() % pool.length) : Random().nextInt(pool.length);
    return pool[index];
  }

  /// Formats the date header below the greeting (e.g. "Wednesday, November 18").
  static String formatDateHeader(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final weekdayName = weekdays[date.weekday - 1];
    final monthName = months[date.month - 1];
    return '$weekdayName, $monthName ${date.day}';
  }
}
