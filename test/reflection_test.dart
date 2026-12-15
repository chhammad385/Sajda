import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/analytics/reflection_engine.dart';
import 'package:sajda/analytics/stats_calculator.dart';
import 'package:sajda/core/constants.dart';

PrayerStats buildStats({
  required int observedDays,
  required Map<PrayerName, List<int>> perPrayerPrayedNotPrayed,
  int jamaat = 0,
}) {
  final per = {for (final p in PrayerName.values) p: PrayerBreakdown()};
  int prayed = 0, notPrayed = 0;
  perPrayerPrayedNotPrayed.forEach((p, v) {
    per[p]!.prayed = v[0];
    per[p]!.notPrayed = v[1];
    per[p]!.unrecorded = observedDays - v[0] - v[1];
    prayed += v[0];
    notPrayed += v[1];
  });
  for (final p in PrayerName.values) {
    per[p] ??= PrayerBreakdown();
  }
  final totalPossible = observedDays * 5;
  return PrayerStats(
    observedDays: observedDays,
    totalPossible: totalPossible,
    prayed: prayed,
    notPrayed: notPrayed,
    unrecorded: totalPossible - prayed - notPrayed,
    jamaat: jamaat,
    individual: 0,
    onTime: 0,
    late: 0,
    perPrayer: per,
  );
}

void main() {
  group('ReflectionEngine', () {
    test('returns a neutral placeholder when no days have occurred', () {
      final insights = ReflectionEngine.generate(
        prayer: PrayerStats.empty(),
        quran: QuranStats.empty(),
        tahajjud: TahajjudStats.empty(),
        periodLabel: 'this month',
      );
      expect(insights, hasLength(1));
      expect(insights.first.tone, InsightTone.neutral);
    });

    test('identifies the lowest-completion prayer factually', () {
      final stats = buildStats(
        observedDays: 10,
        perPrayerPrayedNotPrayed: {
          PrayerName.fajr: [3, 5], // low completion
          PrayerName.dhuhr: [9, 0],
        },
      );
      final insights = ReflectionEngine.generate(
        prayer: stats,
        quran: QuranStats.empty(),
        tahajjud: TahajjudStats.empty(),
        periodLabel: 'this month',
      );
      expect(
        insights.any((i) => i.text.contains('Fajr') && i.text.contains('lowest')),
        isTrue,
      );
    });

    test('suggests a Quran goal gently when none recorded', () {
      final insights = ReflectionEngine.generate(
        prayer: buildStats(
            observedDays: 5,
            perPrayerPrayedNotPrayed: {PrayerName.fajr: [5, 0]}),
        quran: QuranStats.empty(),
        tahajjud: TahajjudStats.empty(),
        periodLabel: 'this month',
      );
      expect(insights.any((i) => i.tone == InsightTone.suggestion), isTrue);
    });

    test('uses no guilt words and surfaces unrecorded as non-missed', () {
      final insights = ReflectionEngine.generate(
        prayer: buildStats(
            observedDays: 10,
            perPrayerPrayedNotPrayed: {PrayerName.fajr: [1, 0]}),
        quran: const QuranStats(
            daysRecorded: 3, daysMarkedIncomplete: 0, totalPages: 10, totalMinutes: 0),
        tahajjud: TahajjudStats.empty(),
        periodLabel: 'this month',
      );
      final all = insights.map((i) => i.text.toLowerCase()).join(' ');
      expect(all.contains('sin'), isFalse);
      expect(all.contains('fail'), isFalse);
      // There are unrecorded prayers; message must frame them as "not missed".
      expect(insights.any((i) => i.text.contains('not counted as missed')),
          isTrue);
    });
  });
}
