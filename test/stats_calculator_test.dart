import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/analytics/stats_calculator.dart';
import 'package:sajda/core/constants.dart';
import 'package:sajda/data/models/prayer_record.dart';
import 'package:sajda/data/models/quran_record.dart';
import 'package:sajda/data/models/tahajjud_record.dart';

PrayerRecord pr(String date, PrayerName p, PrayerStatus s,
        {PrayerMethod? method, Timeliness? t}) =>
    PrayerRecord(
      date: date,
      prayer: p,
      status: s,
      method: method,
      timeliness: t,
      updatedAt: DateTime(2026, 1, 1),
    );

void main() {
  final now = DateTime(2026, 10, 13, 12, 0); // reference "today"

  group('PrayerStats', () {
    test('unrecorded prayers are counted separately, never as missed', () {
      final dates = ['2026-10-13']; // single observed day
      final records = [
        pr('2026-10-13', PrayerName.fajr, PrayerStatus.prayed),
        pr('2026-10-13', PrayerName.dhuhr, PrayerStatus.prayed),
        pr('2026-10-13', PrayerName.asr, PrayerStatus.notPrayed),
        // maghrib + isha left unrecorded
      ];
      final s = StatsCalculator.prayerStats(dates, records, now: now);
      expect(s.observedDays, 1);
      expect(s.totalPossible, 5);
      expect(s.prayed, 2);
      expect(s.notPrayed, 1);
      expect(s.unrecorded, 2);
      // notPrayed must not absorb the unrecorded ones.
      expect(s.prayed + s.notPrayed + s.unrecorded, s.totalPossible);
    });

    test('recorded completion percentage excludes unrecorded from denominator',
        () {
      final dates = ['2026-10-13'];
      final records = [
        pr('2026-10-13', PrayerName.fajr, PrayerStatus.prayed),
        pr('2026-10-13', PrayerName.dhuhr, PrayerStatus.prayed),
        pr('2026-10-13', PrayerName.asr, PrayerStatus.notPrayed),
      ];
      final s = StatsCalculator.prayerStats(dates, records, now: now);
      // 2 / (2 + 1) = 66.67%
      expect(s.recordedCompletionPercent, closeTo(66.666, 0.01));
      expect(s.knownStatusCount, 3);
    });

    test('empty known status yields 0% (no divide by zero)', () {
      final s = StatsCalculator.prayerStats(['2026-10-13'], [], now: now);
      expect(s.recordedCompletionPercent, 0);
      expect(s.unrecorded, 5);
    });

    test('future dates are excluded from totals', () {
      final dates = ['2026-10-12', '2026-10-13', '2026-10-14']; // last is future
      final records = [
        pr('2026-10-12', PrayerName.fajr, PrayerStatus.prayed),
        // A record on a future date must be ignored entirely.
        pr('2026-10-14', PrayerName.fajr, PrayerStatus.prayed),
      ];
      final s = StatsCalculator.prayerStats(dates, records, now: now);
      expect(s.observedDays, 2); // 12th and 13th only
      expect(s.totalPossible, 10);
      expect(s.prayed, 1); // the 14th's record excluded
    });

    test('congregation and individual are counted separately and with totals',
        () {
      final dates = ['2026-10-13'];
      final records = [
        pr('2026-10-13', PrayerName.fajr, PrayerStatus.prayed,
            method: PrayerMethod.jamaat),
        pr('2026-10-13', PrayerName.dhuhr, PrayerStatus.prayed,
            method: PrayerMethod.individual),
        pr('2026-10-13', PrayerName.asr, PrayerStatus.prayed,
            method: PrayerMethod.jamaat),
      ];
      final s = StatsCalculator.prayerStats(dates, records, now: now);
      expect(s.jamaat, 2);
      expect(s.individual, 1);
      expect(s.prayed, 3);
      expect(s.perPrayer[PrayerName.fajr]!.jamaat, 1);
      expect(s.perPrayer[PrayerName.dhuhr]!.individual, 1);
    });

    test('timeliness is only counted when explicitly provided', () {
      final dates = ['2026-10-13'];
      final records = [
        pr('2026-10-13', PrayerName.fajr, PrayerStatus.prayed,
            t: Timeliness.onTime),
        pr('2026-10-13', PrayerName.dhuhr, PrayerStatus.prayed,
            t: Timeliness.late),
        pr('2026-10-13', PrayerName.asr, PrayerStatus.prayed), // no timeliness
      ];
      final s = StatsCalculator.prayerStats(dates, records, now: now);
      expect(s.onTime, 1);
      expect(s.late, 1);
    });

    test('per-prayer unrecorded reflects observed days minus recorded', () {
      final dates = ['2026-10-12', '2026-10-13'];
      final records = [
        pr('2026-10-12', PrayerName.fajr, PrayerStatus.prayed),
      ];
      final s = StatsCalculator.prayerStats(dates, records, now: now);
      final fajr = s.perPrayer[PrayerName.fajr]!;
      expect(fajr.recorded, 1);
      expect(fajr.unrecorded, 1); // 2 observed days - 1 recorded
      final isha = s.perPrayer[PrayerName.isha]!;
      expect(isha.unrecorded, 2);
    });
  });

  group('Quran & Tahajjud stats', () {
    test('quran counts completed days, pages and minutes', () {
      final dates = ['2026-10-12', '2026-10-13'];
      final records = [
        QuranRecord(
            date: '2026-10-12',
            completed: true,
            pages: 5,
            minutes: 20,
            updatedAt: DateTime(2026)),
        QuranRecord(
            date: '2026-10-13',
            completed: false,
            updatedAt: DateTime(2026)),
      ];
      final s = StatsCalculator.quranStats(dates, records, now: now);
      expect(s.daysRecorded, 1);
      expect(s.daysMarkedIncomplete, 1);
      expect(s.totalPages, 5);
      expect(s.totalMinutes, 20);
    });

    test('tahajjud is counted independently of the five prayers', () {
      final dates = ['2026-10-13'];
      final records = [
        TahajjudRecord(
            date: '2026-10-13',
            completed: true,
            minutes: 15,
            updatedAt: DateTime(2026)),
      ];
      final s = StatsCalculator.tahajjudStats(dates, records, now: now);
      expect(s.daysCompleted, 1);
      expect(s.totalMinutes, 15);
    });
  });
}
