import 'package:sqflite/sqflite.dart';

import '../db/database.dart';
import '../models/quran_record.dart';

class QuranRepository {
  final AppDatabase _db;
  QuranRepository(this._db);

  Future<QuranRecord?> forDate(String date) async {
    final db = await _db.database;
    final rows = await db
        .query('quran_records', where: 'date = ?', whereArgs: [date], limit: 1);
    if (rows.isEmpty) return null;
    return QuranRecord.fromMap(rows.first);
  }

  Future<List<QuranRecord>> forDateRange(String start, String end) async {
    final db = await _db.database;
    final rows = await db.query('quran_records',
        where: 'date >= ? AND date <= ?', whereArgs: [start, end]);
    return rows.map(QuranRecord.fromMap).toList();
  }

  Future<void> upsert(QuranRecord record) async {
    final db = await _db.database;
    await db.insert('quran_records', record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clear(String date) async {
    final db = await _db.database;
    await db.delete('quran_records', where: 'date = ?', whereArgs: [date]);
  }

  Future<List<Map<String, Object?>>> exportRows() async {
    final db = await _db.database;
    return db.query('quran_records');
  }
}
