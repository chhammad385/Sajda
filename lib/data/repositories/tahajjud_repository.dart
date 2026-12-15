import 'package:sqflite/sqflite.dart';

import '../db/database.dart';
import '../models/tahajjud_record.dart';

class TahajjudRepository {
  final AppDatabase _db;
  TahajjudRepository(this._db);

  Future<TahajjudRecord?> forDate(String date) async {
    final db = await _db.database;
    final rows = await db.query('tahajjud_records',
        where: 'date = ?', whereArgs: [date], limit: 1);
    if (rows.isEmpty) return null;
    return TahajjudRecord.fromMap(rows.first);
  }

  Future<List<TahajjudRecord>> forDateRange(String start, String end) async {
    final db = await _db.database;
    final rows = await db.query('tahajjud_records',
        where: 'date >= ? AND date <= ?', whereArgs: [start, end]);
    return rows.map(TahajjudRecord.fromMap).toList();
  }

  Future<void> upsert(TahajjudRecord record) async {
    final db = await _db.database;
    await db.insert('tahajjud_records', record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clear(String date) async {
    final db = await _db.database;
    await db.delete('tahajjud_records', where: 'date = ?', whereArgs: [date]);
  }

  Future<List<Map<String, Object?>>> exportRows() async {
    final db = await _db.database;
    return db.query('tahajjud_records');
  }
}
