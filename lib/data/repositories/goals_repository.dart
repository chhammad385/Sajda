import '../db/database.dart';
import '../models/goal.dart';

class GoalsRepository {
  final AppDatabase _db;
  GoalsRepository(this._db);

  Future<List<Goal>> all() async {
    final db = await _db.database;
    final rows = await db.query('goals', orderBy: 'created_at DESC');
    return rows.map(Goal.fromMap).toList();
  }

  Future<List<Goal>> active() async {
    final db = await _db.database;
    final rows = await db.query('goals',
        where: 'active = 1', orderBy: 'created_at DESC');
    return rows.map(Goal.fromMap).toList();
  }

  Future<int> add(Goal goal) async {
    final db = await _db.database;
    return db.insert('goals', goal.toMap()..remove('id'));
  }

  Future<void> update(Goal goal) async {
    final db = await _db.database;
    await db.update('goals', goal.toMap(),
        where: 'id = ?', whereArgs: [goal.id]);
  }

  Future<void> delete(int id) async {
    final db = await _db.database;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, Object?>>> exportRows() async {
    final db = await _db.database;
    return db.query('goals');
  }
}
