import 'package:timezone/timezone.dart' as tz;

import '../analytics/streaks.dart';

/// The deadline is the end of the local calendar day, not a prayer-time ruling.
tz.TZDateTime? streakReminderTime(WorshipStreak streak, tz.TZDateTime now) {
  if (streak.current == 0) return null;
  final dayOffset = streak.completedToday ? 1 : 0;
  final when = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day + dayOffset,
    23,
    30,
  );
  // Do not repeatedly notify on every refresh after the scheduled time.
  return when.isAfter(now) ? when : null;
}
