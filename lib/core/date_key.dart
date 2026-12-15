import 'package:intl/intl.dart';

/// Utilities for the canonical local date key (YYYY-MM-DD) used as the primary
/// grouping key across the database and reports.
///
/// All keys are computed from a [DateTime]'s calendar year/month/day only, so
/// they are inherently local-civil-date based and immune to time-of-day and
/// most DST pitfalls (we never store wall-clock times as keys).
class DateKey {
  DateKey._();

  static final DateFormat _fmt = DateFormat('yyyy-MM-dd');

  /// Formats a [DateTime] as a YYYY-MM-DD key using its calendar fields.
  static String of(DateTime date) => _fmt.format(DateTime(date.year, date.month, date.day));

  /// Today's local date key.
  static String today() => of(DateTime.now());

  /// Parses a YYYY-MM-DD key back into a local midnight [DateTime].
  static DateTime parse(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Whether [key] represents a date strictly after today (used to exclude
  /// future dates from missed-prayer statistics).
  static bool isFuture(String key, {DateTime? now}) {
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    return parse(key).isAfter(now != null
        ? DateTime(now.year, now.month, now.day)
        : todayMidnight);
  }

  static bool isToday(String key) => key == today();

  /// Inclusive list of date keys from [start] to [end] (local dates).
  static List<String> range(DateTime start, DateTime end) {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final out = <String>[];
    var cur = s;
    while (!cur.isAfter(e)) {
      out.add(of(cur));
      cur = cur.add(const Duration(days: 1));
    }
    return out;
  }

  /// The date keys for the ISO week (Mon-Sun) containing [date].
  static List<String> weekOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final monday = d.subtract(Duration(days: d.weekday - DateTime.monday));
    return range(monday, monday.add(const Duration(days: 6)));
  }

  /// The date keys for the calendar month containing [date].
  static List<String> monthOf(DateTime date) {
    final first = DateTime(date.year, date.month, 1);
    final last = DateTime(date.year, date.month + 1, 0); // day 0 of next month
    return range(first, last);
  }

  /// Number of days in the given month (handles leap years correctly via the
  /// day-0-of-next-month trick).
  static int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;
}
