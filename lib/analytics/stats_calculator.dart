import '../core/constants.dart';
import '../core/date_key.dart';
import '../data/models/prayer_record.dart';
import '../data/models/quran_record.dart';
import '../data/models/tahajjud_record.dart';

/// Per-prayer breakdown within a period.
class PrayerBreakdown {
  int prayed = 0;
  int notPrayed = 0;
  int unrecorded = 0;
  int jamaat = 0;
  int individual = 0;
  int onTime = 0;
  int late = 0;

  int get recorded => prayed + notPrayed;
}

/// Aggregated obligatory-prayer statistics for a period. Computed only over
/// dates that have already occurred (future dates are excluded entirely).
class PrayerStats {
  final int observedDays; // non-future dates in the period
  final int totalPossible; // observedDays * 5
  final int prayed;
  final int notPrayed;
  final int unrecorded;
  final int jamaat;
  final int individual;
  final int onTime;
  final int late;
  final Map<PrayerName, PrayerBreakdown> perPrayer;

  const PrayerStats({
    required this.observedDays,
    required this.totalPossible,
    required this.prayed,
    required this.notPrayed,
    required this.unrecorded,
    required this.jamaat,
    required this.individual,
    required this.onTime,
    required this.late,
    required this.perPrayer,
  });

  /// Recorded completion percentage:
  ///   prayed / (prayed + notPrayed) * 100
  /// Unrecorded prayers are deliberately excluded from the denominator so the
  /// figure reflects only prayers with a known status.
  double get recordedCompletionPercent {
    final denom = prayed + notPrayed;
    if (denom == 0) return 0;
    return prayed / denom * 100.0;
  }

  int get knownStatusCount => prayed + notPrayed;

  factory PrayerStats.empty() => PrayerStats(
        observedDays: 0,
        totalPossible: 0,
        prayed: 0,
        notPrayed: 0,
        unrecorded: 0,
        jamaat: 0,
        individual: 0,
        onTime: 0,
        late: 0,
        perPrayer: {for (final p in PrayerName.values) p: PrayerBreakdown()},
      );
}

class QuranStats {
  final int daysRecorded; // days with a completed==true entry
  final int daysMarkedIncomplete;
  final int totalPages;
  final int totalMinutes;
  const QuranStats({
    required this.daysRecorded,
    required this.daysMarkedIncomplete,
    required this.totalPages,
    required this.totalMinutes,
  });
  factory QuranStats.empty() => const QuranStats(
      daysRecorded: 0, daysMarkedIncomplete: 0, totalPages: 0, totalMinutes: 0);
}

class TahajjudStats {
  final int daysCompleted;
  final int daysMarkedIncomplete;
  final int totalMinutes;
  const TahajjudStats({
    required this.daysCompleted,
    required this.daysMarkedIncomplete,
    required this.totalMinutes,
  });
  factory TahajjudStats.empty() =>
      const TahajjudStats(daysCompleted: 0, daysMarkedIncomplete: 0, totalMinutes: 0);
}

/// Pure statistics functions. No Flutter or DB dependency — fully unit-testable.
class StatsCalculator {
  /// Computes obligatory-prayer stats over [periodDates], excluding any future
  /// dates. [records] may include records outside the period or for future
  /// dates; they are filtered here.
  static PrayerStats prayerStats(
    List<String> periodDates,
    List<PrayerRecord> records, {
    DateTime? now,
  }) {
    final observed =
        periodDates.where((d) => !DateKey.isFuture(d, now: now)).toSet();
    if (observed.isEmpty) return PrayerStats.empty();

    final perPrayer = {
      for (final p in PrayerName.values) p: PrayerBreakdown(),
    };

    int prayed = 0, notPrayed = 0, jamaat = 0, individual = 0, onTime = 0, late = 0;

    for (final r in records) {
      if (!observed.contains(r.date)) continue;
      final b = perPrayer[r.prayer]!;
      if (r.status == PrayerStatus.prayed) {
        prayed++;
        b.prayed++;
        if (r.method == PrayerMethod.jamaat) {
          jamaat++;
          b.jamaat++;
        } else if (r.method == PrayerMethod.individual) {
          individual++;
          b.individual++;
        }
        if (r.timeliness == Timeliness.onTime) {
          onTime++;
          b.onTime++;
        } else if (r.timeliness == Timeliness.late) {
          late++;
          b.late++;
        }
      } else {
        notPrayed++;
        b.notPrayed++;
      }
    }

    final totalPossible = observed.length * 5;
    final unrecorded = totalPossible - prayed - notPrayed;
    // Fill per-prayer unrecorded counts.
    for (final p in PrayerName.values) {
      final b = perPrayer[p]!;
      b.unrecorded = observed.length - b.recorded;
    }

    return PrayerStats(
      observedDays: observed.length,
      totalPossible: totalPossible,
      prayed: prayed,
      notPrayed: notPrayed,
      unrecorded: unrecorded,
      jamaat: jamaat,
      individual: individual,
      onTime: onTime,
      late: late,
      perPrayer: perPrayer,
    );
  }

  static QuranStats quranStats(
    List<String> periodDates,
    List<QuranRecord> records, {
    DateTime? now,
  }) {
    final observed =
        periodDates.where((d) => !DateKey.isFuture(d, now: now)).toSet();
    int done = 0, incomplete = 0, pages = 0, minutes = 0;
    for (final r in records) {
      if (!observed.contains(r.date)) continue;
      if (r.completed) {
        done++;
        pages += r.pages ?? 0;
        minutes += r.minutes ?? 0;
      } else {
        incomplete++;
      }
    }
    return QuranStats(
        daysRecorded: done,
        daysMarkedIncomplete: incomplete,
        totalPages: pages,
        totalMinutes: minutes);
  }

  static TahajjudStats tahajjudStats(
    List<String> periodDates,
    List<TahajjudRecord> records, {
    DateTime? now,
  }) {
    final observed =
        periodDates.where((d) => !DateKey.isFuture(d, now: now)).toSet();
    int done = 0, incomplete = 0, minutes = 0;
    for (final r in records) {
      if (!observed.contains(r.date)) continue;
      if (r.completed) {
        done++;
        minutes += r.minutes ?? 0;
      } else {
        incomplete++;
      }
    }
    return TahajjudStats(
        daysCompleted: done, daysMarkedIncomplete: incomplete, totalMinutes: minutes);
  }
}
