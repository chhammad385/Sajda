import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../data/models/prayer_record.dart';
import '../data/models/quran_record.dart';
import '../data/models/tahajjud_record.dart';
import 'providers.dart';

/// Write operations for a day's records. Each mutation persists immediately and
/// invalidates derived providers (and reschedules notifications if it affects
/// today).
class DayActions {
  final Ref _ref;
  DayActions(this._ref);

  Future<void> setPrayer(
    String dateKey,
    PrayerName prayer, {
    required PrayerStatus status,
    PrayerMethod? method,
    Timeliness? timeliness,
    String? note,
  }) async {
    final record = PrayerRecord(
      date: dateKey,
      prayer: prayer,
      status: status,
      method: status == PrayerStatus.prayed ? method : null,
      timeliness: status == PrayerStatus.prayed ? timeliness : null,
      note: (note != null && note.trim().isEmpty) ? null : note?.trim(),
      updatedAt: DateTime.now(),
    );
    await _ref.read(prayerRepositoryProvider).upsert(record);
    invalidateDay(_ref, dateKey);
  }

  Future<void> clearPrayer(String dateKey, PrayerName prayer) async {
    await _ref.read(prayerRepositoryProvider).clear(dateKey, prayer);
    invalidateDay(_ref, dateKey);
  }

  Future<void> setQuran(
    String dateKey, {
    required bool completed,
    int? pages,
    int? minutes,
    String? note,
  }) async {
    await _ref.read(quranRepositoryProvider).upsert(QuranRecord(
          date: dateKey,
          completed: completed,
          pages: pages,
          minutes: minutes,
          note: (note != null && note.trim().isEmpty) ? null : note?.trim(),
          updatedAt: DateTime.now(),
        ));
    invalidateDay(_ref, dateKey);
  }

  Future<void> clearQuran(String dateKey) async {
    await _ref.read(quranRepositoryProvider).clear(dateKey);
    invalidateDay(_ref, dateKey);
  }

  Future<void> setTahajjud(
    String dateKey, {
    required bool completed,
    int? minutes,
    String? note,
  }) async {
    await _ref.read(tahajjudRepositoryProvider).upsert(TahajjudRecord(
          date: dateKey,
          completed: completed,
          minutes: minutes,
          note: (note != null && note.trim().isEmpty) ? null : note?.trim(),
          updatedAt: DateTime.now(),
        ));
    invalidateDay(_ref, dateKey);
  }

  Future<void> clearTahajjud(String dateKey) async {
    await _ref.read(tahajjudRepositoryProvider).clear(dateKey);
    invalidateDay(_ref, dateKey);
  }
}

final dayActionsProvider = Provider<DayActions>((ref) => DayActions(ref));
