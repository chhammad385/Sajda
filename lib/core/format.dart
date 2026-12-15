import 'package:intl/intl.dart';

/// Shared display formatters.
class Fmt {
  Fmt._();

  static final _time = DateFormat('h:mm a');
  static final _fullDate = DateFormat('EEEE, d MMMM yyyy');
  static final _mediumDate = DateFormat('EEE, d MMM yyyy');
  static final _monthYear = DateFormat('MMMM yyyy');
  static final _weekday = DateFormat('EEE');

  static String time(DateTime dt) => _time.format(dt);
  static String fullDate(DateTime dt) => _fullDate.format(dt);
  static String mediumDate(DateTime dt) => _mediumDate.format(dt);
  static String monthYear(DateTime dt) => _monthYear.format(dt);
  static String weekday(DateTime dt) => _weekday.format(dt);

  /// Formats a duration as a compact countdown, e.g. "2h 05m" or "45m 12s".
  static String countdown(Duration d) {
    if (d.isNegative) return '0m';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    if (m > 0) return '${m}m ${s.toString().padLeft(2, '0')}s';
    return '${s}s';
  }
}
