import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/analytics/streaks.dart';

void main() {
  test('today remains open, missing day resets, best remains', () {
    final dates = {'2026-12-07', '2026-12-08', '2026-12-09'};
    final pending = WorshipStreak.calculate(
      'fajr',
      'Fajr',
      dates,
      '2026-12-10',
    );
    expect(pending.current, 3);
    expect(pending.completedToday, false);
    expect(
      WorshipStreak.calculate('fajr', 'Fajr', dates, '2026-12-11').current,
      0,
    );
    expect(
      WorshipStreak.calculate('fajr', 'Fajr', dates, '2026-12-11').best,
      3,
    );
  });
  test('duplicates, future dates, leap day and corrections', () {
    final dates = {
      '2024-02-28',
      '2024-02-29',
      '2024-03-01',
      '2024-03-03',
    };
    dates.add('2024-03-01');
    expect(
      WorshipStreak.calculate('quran', 'Quran', dates, '2024-03-01').current,
      3,
    );
    dates.remove('2024-02-29');
    expect(
      WorshipStreak.calculate('quran', 'Quran', dates, '2024-03-01').current,
      1,
    );
    dates.add('2024-02-29');
    expect(
      WorshipStreak.calculate('quran', 'Quran', dates, '2024-03-01').best,
      3,
    );
  });
  test(
    'all five means prayed, late prayers count, Quran requires completion',
    () {
      final prayers = [
        for (final name in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
          <String, Object?>{
            'date': '2026-12-10',
            'prayer': name,
            'status': 'prayed',
            'timeliness': 'late',
          },
      ];
      var result = calculateStreaks(prayers, [
        {'date': '2026-12-10', 'completed': 1},
      ], '2026-12-10');
      expect(result.length, 7);
      expect(result.every((s) => s.current == 1), true);
      prayers.last['status'] = 'notPrayed';
      result = calculateStreaks(prayers, [
        {'date': '2026-12-10', 'completed': 0},
      ], '2026-12-10');
      expect(result.last.current, 0);
      expect(result[5].current, 0);
      expect(result.first.current, 1);
    },
  );
}
