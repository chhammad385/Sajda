import '../core/constants.dart';
import '../core/date_key.dart';

class WorshipStreak {
  final String id;
  final String label;
  final int current;
  final int best;
  final bool completedToday;
  final Set<String> completedDates;
  const WorshipStreak(
    this.id,
    this.label,
    this.current,
    this.best,
    this.completedToday, [
    this.completedDates = const {},
  ]);

  static WorshipStreak calculate(
    String id,
    String label,
    Set<String> dates,
    String today,
  ) {
    final valid = dates.where((d) => d.compareTo(today) <= 0).toList()..sort();
    var best = 0;
    var run = 0;
    String? previous;
    for (final date in valid) {
      run = previous != null && _previous(date) == previous ? run + 1 : 1;
      if (run > best) best = run;
      previous = date;
    }
    final done = dates.contains(today);
    var cursor = done ? today : _previous(today);
    var current = 0;
    while (dates.contains(cursor)) {
      current++;
      cursor = _previous(cursor);
    }
    return WorshipStreak(
      id,
      label,
      current,
      best,
      done,
      Set.unmodifiable(valid),
    );
  }

  static String _previous(String key) {
    final d = DateTime.parse(key);
    return DateKey.of(DateTime(d.year, d.month, d.day - 1));
  }
}

List<WorshipStreak> calculateStreaks(
  List<Map<String, Object?>> prayers,
  List<Map<String, Object?>> quran,
  String today,
) {
  final completed = <String, Set<String>>{
    for (final p in PrayerName.values) p.key: {},
  };
  final daily = <String, Set<String>>{};
  for (final row in prayers) {
    if (row['status'] != PrayerStatus.prayed.key) continue;
    final date = row['date'] as String;
    final prayer = row['prayer'] as String;
    completed[prayer]?.add(date);
    (daily[date] ??= {}).add(prayer);
  }
  return [
    for (final p in PrayerName.values)
      WorshipStreak.calculate(p.key, p.label, completed[p.key]!, today),
    WorshipStreak.calculate('quran', 'Quran recitation', {
      for (final row in quran)
        if (row['completed'] == 1) row['date'] as String,
    }, today),
    WorshipStreak.calculate('all', 'All five prayers', {
      for (final day in daily.entries)
        if (PrayerName.values.every((p) => day.value.contains(p.key))) day.key,
    }, today),
  ];
}
