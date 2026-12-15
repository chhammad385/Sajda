import 'package:sqflite/sqflite.dart';

import '../../core/constants.dart';
import '../db/database.dart';
import '../models/prayer_record.dart';

/// CRUD for obligatory prayer records. "Unrecorded" is represented by the
/// absence of a row — clearing a prayer deletes its row rather than storing a
/// third state.
class PrayerRepository {
  final AppDatabase _db;
  PrayerRepository(this._db);

  Future<List<PrayerRecord>> forDate(String date) async {
    final db = await _db.database;
    final rows = await db.query('prayer_records',
        where: 'date = ?', whereArgs: [date]);
    return rows.map(PrayerRecord.fromMap).toList();
  }

  Future<Map<PrayerName, PrayerRecord>> mapForDate(String date) async {
    final list = await forDate(date);
    return {for (final r in list) r.prayer: r};
  }

  /// Returns all records whose date is within [dates] (inclusive set). Used by
  /// reports to load a period in one query.
  Future<List<PrayerRecord>> forDateRange(String startDate, String endDate) async {
    final db = await _db.database;
    final rows = await db.query(
      'prayer_records',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC',
    );
    return rows.map(PrayerRecord.fromMap).toList();
  }

  /// Inserts or updates a prayer record (keyed by date+prayer). Editing a past
  /// date is fully supported and updates the DB immediately.
  Future<void> upsert(PrayerRecord record) async {
    final db = await _db.database;
    await db.insert(
      'prayer_records',
      record.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Removes a prayer record, returning the prayer to the unrecorded state.
  Future<void> clear(String date, PrayerName prayer) async {
    final db = await _db.database;
    await db.delete('prayer_records',
        where: 'date = ? AND prayer = ?', whereArgs: [date, prayer.key]);
  }

  Future<List<String>> datesWithRecords() async {
    final db = await _db.database;
    final rows = await db.rawQuery(
        'SELECT DISTINCT date FROM prayer_records ORDER BY date ASC');
    return rows.map((r) => r['date'] as String).toList();
  }

  Future<List<Map<String, Object?>>> exportRows() async {
    final db = await _db.database;
    return db.query('prayer_records');
  }
}
