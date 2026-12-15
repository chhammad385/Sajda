import '../../core/constants.dart';
import 'prayer_record.dart';
import 'quran_record.dart';
import 'tahajjud_record.dart';

/// All worship records for a single calendar date, bundled for convenient UI
/// consumption. Any of the five prayers not present in [prayers] is unrecorded.
class DayRecords {
  final String date; // YYYY-MM-DD
  final Map<PrayerName, PrayerRecord> prayers;
  final QuranRecord? quran;
  final TahajjudRecord? tahajjud;

  const DayRecords({
    required this.date,
    required this.prayers,
    this.quran,
    this.tahajjud,
  });

  PrayerRecord? prayer(PrayerName p) => prayers[p];

  /// How many of the five obligatory prayers have an explicit status entered.
  int get recordedPrayerCount => prayers.length;

  /// How many of the five were explicitly marked as prayed.
  int get prayedCount =>
      prayers.values.where((r) => r.status == PrayerStatus.prayed).length;

  /// Unrecorded prayers for this day (no status entered).
  int get unrecordedPrayerCount => 5 - recordedPrayerCount;

  /// Day classification used by the calendar for colour coding.
  DayCompletion get completion {
    final hasAny = prayers.isNotEmpty ||
        quran != null ||
        tahajjud != null;
    if (!hasAny) return DayCompletion.unrecorded;
    if (recordedPrayerCount == 5) return DayCompletion.complete;
    return DayCompletion.partial;
  }
}

enum DayCompletion { complete, partial, unrecorded }
