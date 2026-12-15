import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/core/date_key.dart';

void main() {
  group('DateKey', () {
    test('formats and parses local civil dates', () {
      final d = DateTime(2026, 3, 9, 23, 45);
      expect(DateKey.of(d), '2026-03-09');
      final parsed = DateKey.parse('2026-03-09');
      expect(parsed.year, 2026);
      expect(parsed.month, 3);
      expect(parsed.day, 9);
    });

    test('daysInMonth handles leap years', () {
      expect(DateKey.daysInMonth(2024, 2), 29); // leap
      expect(DateKey.daysInMonth(2023, 2), 28);
      expect(DateKey.daysInMonth(2000, 2), 29); // divisible by 400
      expect(DateKey.daysInMonth(1900, 2), 28); // divisible by 100, not 400
      expect(DateKey.daysInMonth(2026, 1), 31);
      expect(DateKey.daysInMonth(2026, 4), 30);
    });

    test('monthOf returns all days of the month across a leap February', () {
      final feb = DateKey.monthOf(DateTime(2024, 2, 15));
      expect(feb.length, 29);
      expect(feb.first, '2024-02-01');
      expect(feb.last, '2024-02-29');
    });

    test('weekOf returns Monday..Sunday (7 days)', () {
      // 2026-10-14 is a Wednesday.
      final week = DateKey.weekOf(DateTime(2026, 10, 14));
      expect(week.length, 7);
      expect(week.first, '2026-10-12'); // Monday
      expect(week.last, '2026-10-18'); // Sunday
    });

    test('range crosses month and year boundaries correctly', () {
      final r = DateKey.range(DateTime(2026, 12, 30), DateTime(2027, 1, 2));
      expect(r, ['2026-12-30', '2026-12-31', '2027-01-01', '2027-01-02']);
    });

    test('isFuture excludes dates strictly after the reference day', () {
      final now = DateTime(2026, 10, 13, 10, 0);
      expect(DateKey.isFuture('2026-10-14', now: now), isTrue);
      expect(DateKey.isFuture('2026-10-13', now: now), isFalse); // today
      expect(DateKey.isFuture('2026-10-12', now: now), isFalse);
    });
  });
}
