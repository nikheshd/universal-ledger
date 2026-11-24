/// Helper for consistent date grouping headers across log card views.
class DateHeaderHelper {
  static const List<String> _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  /// Formats a [DateTime] into a friendly day header:
  /// - `Today (Nov 23)`
  /// - `Yesterday (Nov 22)`
  /// - `Tomorrow (Nov 24)`
  /// - `Mon, Nov 21` (or `Nov 21, 2025` if prior year)
  static String formatDayHeader(DateTime dt, {DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));
    final date = DateTime(dt.year, dt.month, dt.day);

    final monthName = _months[dt.month - 1];
    final formattedDate = dt.year == now.year
        ? '$monthName ${dt.day}'
        : '$monthName ${dt.day}, ${dt.year}';

    if (date == today) {
      return 'Today ($formattedDate)';
    } else if (date == tomorrow) {
      return 'Tomorrow ($formattedDate)';
    } else if (date == yesterday) {
      return 'Yesterday ($formattedDate)';
    } else {
      final dayName = _days[dt.weekday - 1];
      if (dt.year == now.year) {
        return '$dayName, $monthName ${dt.day}';
      } else {
        return '$monthName ${dt.day}, ${dt.year}';
      }
    }
  }
}
