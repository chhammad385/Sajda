import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:sajda/analytics/streaks.dart';
import 'package:sajda/services/streak_reminder_plan.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);
  test('pending streak warns today, completion moves reminder to tomorrow', () {
    final loc = tz.getLocation('Asia/Karachi');
    final now = tz.TZDateTime(loc, 2026, 12, 31, 12);
    expect(
      streakReminderTime(const WorshipStreak('fajr', 'Fajr', 7, 7, false), now),
      tz.TZDateTime(loc, 2026, 12, 31, 23, 30),
    );
    expect(
      streakReminderTime(
        const WorshipStreak('all', 'All five', 8, 8, true),
        now,
      ),
      tz.TZDateTime(loc, 2027, 1, 1, 23, 30),
    );
    expect(
      streakReminderTime(
        const WorshipStreak('quran', 'Quran', 0, 7, false),
        now,
      ),
      isNull,
    );
  });
  test(
    'no past or repeating overdue alerts; calendar arithmetic respects DST',
    () {
      final loc = tz.getLocation('America/New_York');
      final now = tz.TZDateTime(loc, 2026, 3, 7, 23, 45);
      expect(
        streakReminderTime(
          const WorshipStreak('quran', 'Quran', 5, 5, false),
          now,
        ),
        isNull,
      );
      expect(
        streakReminderTime(
          const WorshipStreak('quran', 'Quran', 5, 5, true),
          now,
        ),
        tz.TZDateTime(loc, 2026, 3, 8, 23, 30),
      );
    },
  );
}
