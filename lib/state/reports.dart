import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../analytics/stats_calculator.dart';
import '../core/constants.dart';
import '../core/date_key.dart';
import '../data/models/day_records.dart';
import 'providers.dart';

enum ReportPeriod { week, month }

extension ReportPeriodX on ReportPeriod {
  String get key => name;
  String get label => this == ReportPeriod.week ? 'Week' : 'Month';
}

class ReportQuery {
  final ReportPeriod period;
  final DateTime anchor;
  const ReportQuery(this.period, this.anchor);

  String get id =>
      '${period.key}|${anchor.year}-${anchor.month}-${anchor.day}';

  List<String> dates() => period == ReportPeriod.week
      ? DateKey.weekOf(anchor)
      : DateKey.monthOf(anchor);

  @override
  bool operator ==(Object other) =>
      other is ReportQuery && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class ReportBundle {
  final ReportQuery query;
  final PrayerStats prayer;
  final QuranStats quran;
  final TahajjudStats tahajjud;
  final List<String> dates;
  final Map<String, int> dailyPrayedCount; // date -> prayers marked prayed
  final Map<String, DayCompletion> dayCompletion;

  const ReportBundle({
    required this.query,
    required this.prayer,
    required this.quran,
    required this.tahajjud,
    required this.dates,
    required this.dailyPrayedCount,
    required this.dayCompletion,
  });

  String get periodLabel =>
      query.period == ReportPeriod.week ? 'this week' : 'this month';
}

/// Aggregated stats for an arbitrary set of hand-picked dates.
class CustomDatesStats {
  final List<String> dates; // selected, sorted
  final PrayerStats prayer;
  final QuranStats quran;
  final TahajjudStats tahajjud;
  const CustomDatesStats({
    required this.dates,
    required this.prayer,
    required this.quran,
    required this.tahajjud,
  });
}

/// [datesCsv] is a comma-joined, sorted list of YYYY-MM-DD keys. Computes
/// prayer/Quran/Tahajjud stats over exactly those days (future days are still
/// excluded by the calculators).
final customDatesProvider =
    FutureProvider.family<CustomDatesStats, String>((ref, datesCsv) async {
  ref.watch(dataRevisionProvider);
  final dates = datesCsv.isEmpty ? <String>[] : datesCsv.split(',');
  if (dates.isEmpty) {
    return CustomDatesStats(
      dates: const [],
      prayer: PrayerStats.empty(),
      quran: QuranStats.empty(),
      tahajjud: TahajjudStats.empty(),
    );
  }
  final start = dates.first;
  final end = dates.last;
  final prayerRecords =
      await ref.watch(prayerRepositoryProvider).forDateRange(start, end);
  final quranRecords =
      await ref.watch(quranRepositoryProvider).forDateRange(start, end);
  final tahajjudRecords =
      await ref.watch(tahajjudRepositoryProvider).forDateRange(start, end);
  return CustomDatesStats(
    dates: dates,
    prayer: StatsCalculator.prayerStats(dates, prayerRecords),
    quran: StatsCalculator.quranStats(dates, quranRecords),
    tahajjud: StatsCalculator.tahajjudStats(dates, tahajjudRecords),
  );
});

final reportProvider =
    FutureProvider.family<ReportBundle, ReportQuery>((ref, query) async {
  // Refresh whenever any record changes.
  ref.watch(dataRevisionProvider);

  final dates = query.dates();
  final start = dates.first;
  final end = dates.last;

  final prayerRecords =
      await ref.watch(prayerRepositoryProvider).forDateRange(start, end);
  final quranRecords =
      await ref.watch(quranRepositoryProvider).forDateRange(start, end);
  final tahajjudRecords =
      await ref.watch(tahajjudRepositoryProvider).forDateRange(start, end);

  final prayerStats = StatsCalculator.prayerStats(dates, prayerRecords);
  final quranStats = StatsCalculator.quranStats(dates, quranRecords);
  final tahajjudStats = StatsCalculator.tahajjudStats(dates, tahajjudRecords);

  // Per-day aggregates for heatmap and calendar classification.
  final dailyPrayed = <String, int>{};
  final completion = <String, DayCompletion>{};
  final byDatePrayers = <String, List<dynamic>>{};
  for (final r in prayerRecords) {
    byDatePrayers.putIfAbsent(r.date, () => []).add(r);
    if (r.status == PrayerStatus.prayed) {
      dailyPrayed[r.date] = (dailyPrayed[r.date] ?? 0) + 1;
    }
  }
  final quranByDate = {for (final q in quranRecords) q.date: q};
  final tahajjudByDate = {for (final t in tahajjudRecords) t.date: t};
  for (final d in dates) {
    final prayerCount = (byDatePrayers[d]?.length ?? 0);
    final hasAny = prayerCount > 0 ||
        quranByDate.containsKey(d) ||
        tahajjudByDate.containsKey(d);
    if (!hasAny) {
      completion[d] = DayCompletion.unrecorded;
    } else if (prayerCount == 5) {
      completion[d] = DayCompletion.complete;
    } else {
      completion[d] = DayCompletion.partial;
    }
  }

  return ReportBundle(
    query: query,
    prayer: prayerStats,
    quran: quranStats,
    tahajjud: tahajjudStats,
    dates: dates,
    dailyPrayedCount: dailyPrayed,
    dayCompletion: completion,
  );
});
