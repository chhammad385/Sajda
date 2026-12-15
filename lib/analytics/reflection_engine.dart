import '../core/constants.dart';
import 'stats_calculator.dart';

enum InsightTone { neutral, encouraging, suggestion }

class ReflectionInsight {
  final String text;
  final InsightTone tone;
  const ReflectionInsight(this.text, this.tone);
}

/// Generates factual, gentle reflections using transparent local rules only -
/// no external AI, no guilt-based language, no judgement, no rankings.
class ReflectionEngine {
  static List<ReflectionInsight> generate({
    required PrayerStats prayer,
    required QuranStats quran,
    required TahajjudStats tahajjud,
    required String periodLabel, // e.g. "this month"
  }) {
    final out = <ReflectionInsight>[];

    if (prayer.observedDays == 0) {
      out.add(const ReflectionInsight(
        'No days have occurred in this period yet. Your reflections will appear here as you record your worship.',
        InsightTone.neutral,
      ));
      return out;
    }

    // Lowest recorded completion among prayers that have a known status.
    PrayerName? lowest;
    double lowestRate = 2; // > 1
    for (final p in PrayerName.values) {
      final b = prayer.perPrayer[p]!;
      if (b.recorded == 0) continue;
      final rate = b.prayed / b.recorded;
      if (rate < lowestRate) {
        lowestRate = rate;
        lowest = p;
      }
    }
    if (lowest != null && lowestRate < 1.0) {
      out.add(ReflectionInsight(
        '${lowest.label} has the lowest recorded completion rate $periodLabel '
        '(${(lowestRate * 100).round()}% of its recorded entries).',
        InsightTone.neutral,
      ));
    }

    // Congregation highlight.
    if (prayer.jamaat > 0) {
      out.add(ReflectionInsight(
        'You recorded ${prayer.jamaat} prayer${prayer.jamaat == 1 ? '' : 's'} '
        'in congregation $periodLabel.',
        InsightTone.encouraging,
      ));
    }

    // Quran consistency.
    if (quran.daysRecorded > 0) {
      final pages = quran.totalPages > 0 ? ' (${quran.totalPages} pages)' : '';
      out.add(ReflectionInsight(
        'You recorded Quran recitation on ${quran.daysRecorded} '
        'day${quran.daysRecorded == 1 ? '' : 's'} $periodLabel$pages.',
        InsightTone.encouraging,
      ));
    } else {
      out.add(ReflectionInsight(
        'Would you like to set a gentle goal of reciting Quran on a few days next week?',
        InsightTone.suggestion,
      ));
    }

    // Tahajjud.
    if (tahajjud.daysCompleted > 0) {
      out.add(ReflectionInsight(
        'You recorded Tahajjud on ${tahajjud.daysCompleted} '
        'night${tahajjud.daysCompleted == 1 ? '' : 's'} $periodLabel.',
        InsightTone.encouraging,
      ));
    }

    // Unrecorded nudge (factual, non-judgemental).
    if (prayer.unrecorded > 0) {
      final approxDays = (prayer.unrecorded / 5).ceil();
      out.add(ReflectionInsight(
        'Around $approxDays day${approxDays == 1 ? '' : 's'} have prayers with no '
        'status entered. Completing your history helps you understand your routine - '
        'it is not counted as missed.',
        InsightTone.suggestion,
      ));
    }

    return out;
  }
}
