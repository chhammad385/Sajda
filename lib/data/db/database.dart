import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';

import '../../core/constants.dart';

/// Opens and migrates the local SQLite database. All worship data is stored
/// here on-device and synchronized through the durable per-account outbox.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  String _fileName = AppInfo.dbFileName;

  /// The first account owns the existing database permanently. Other accounts
  /// get separate files; signing out never deletes pending local changes.
  static Future<AppDatabase> forUser(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    const ownerKey = 'legacy_database_owner_v1';
    var owner = prefs.getString(ownerKey);
    if (owner == null) {
      await prefs.setString(ownerKey, uid);
      owner = uid;
    }
    final result = AppDatabase._();
    result._fileName = owner == uid
        ? AppInfo.dbFileName
        : 'sajda_${Uri.encodeComponent(uid)}.db';
    await result.database;
    return result;
  }

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, _fileName);
    return openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: _installSync,
    );
  }

  static const syncColumns = {
    'prayer_records': [
      'date',
      'prayer',
      'status',
      'method',
      'timeliness',
      'note',
      'updated_at',
    ],
    'quran_records': [
      'date',
      'completed',
      'pages',
      'minutes',
      'note',
      'updated_at',
    ],
    'tahajjud_records': ['date', 'completed', 'minutes', 'note', 'updated_at'],
    'goals': ['type', 'target', 'period', 'active', 'created_at'],
  };

  static Map<String, Object?> decodeSyncPayload(String table, String payload) {
    final fields = payload.split('|');
    final columns = syncColumns[table]!;
    return {
      for (var i = 0; i < columns.length; i++)
        columns[i]: _decodeValue(fields[i]),
    };
  }

  static Object? _decodeValue(String encoded) {
    if (encoded.startsWith('null:')) return null;
    final colon = encoded.indexOf(':');
    final hex = encoded.substring(colon + 1);
    final value = utf8.decode([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
    return encoded.startsWith('integer:')
        ? int.parse(value)
        : encoded.startsWith('real:')
        ? double.parse(value)
        : value;
  }

  Future<void> _installSync(Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS sync_control (id INTEGER PRIMARY KEY, applying INTEGER NOT NULL)',
    );
    await db.execute('INSERT OR IGNORE INTO sync_control VALUES (1, 0)');
    await db.execute(
      'CREATE TABLE IF NOT EXISTS sync_outbox (doc TEXT PRIMARY KEY, kind TEXT NOT NULL, payload TEXT NOT NULL, deleted INTEGER NOT NULL, revision TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS sync_meta (key TEXT PRIMARY KEY, value TEXT)',
    );
    for (final entry in syncColumns.entries) {
      final table = entry.key;
      for (final event in ['INSERT', 'UPDATE', 'DELETE']) {
        final row = event == 'DELETE' ? 'OLD' : 'NEW';
        final key = table == 'prayer_records'
            ? "$row.date || '_' || $row.prayer"
            : table == 'goals'
            ? "$row.created_at || '_' || $row.type"
            : '$row.date';
        // Hex-encoded typed fields work on Android SQLite versions without JSON1.
        final payload = entry.value
            .map((c) => "typeof($row.$c) || ':' || hex(CAST($row.$c AS BLOB))")
            .join(" || '|' || ");
        await db.execute(
          '''CREATE TRIGGER IF NOT EXISTS sync_${table}_${event.toLowerCase()}
          AFTER $event ON $table WHEN (SELECT applying FROM sync_control WHERE id = 1) = 0
          BEGIN INSERT OR REPLACE INTO sync_outbox VALUES
          ('$table' || '_' || $key, '$table', $payload, ${event == 'DELETE' ? 1 : 0}, lower(hex(randomblob(16)))); END''',
        );
      }
    }
    // Seed existing records exactly once, atomically. No server request is needed.
    await db.transaction((txn) async {
      if ((await txn.query(
        'sync_meta',
        where: 'key = ?',
        whereArgs: ['seeded'],
      )).isNotEmpty) {
        return;
      }
      for (final table in syncColumns.keys) {
        // An unchanged update invokes the outbox trigger without changing data.
        final column = syncColumns[table]!.first;
        await txn.execute('UPDATE $table SET $column = $column');
      }
      await txn.insert('sync_meta', {'key': 'seeded', 'value': '1'});
    });
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE prayer_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        prayer TEXT NOT NULL,
        status TEXT NOT NULL,
        method TEXT,
        timeliness TEXT,
        note TEXT,
        updated_at INTEGER NOT NULL,
        UNIQUE(date, prayer)
      )
    ''');
    await db.execute('CREATE INDEX idx_prayer_date ON prayer_records(date)');

    await db.execute('''
      CREATE TABLE quran_records (
        date TEXT PRIMARY KEY,
        completed INTEGER NOT NULL,
        pages INTEGER,
        minutes INTEGER,
        note TEXT,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tahajjud_records (
        date TEXT PRIMARY KEY,
        completed INTEGER NOT NULL,
        minutes INTEGER,
        note TEXT,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        target INTEGER NOT NULL,
        period TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  /// Schema migrations. Each version bump should add its own `if (oldVersion <
  /// N)` block so upgrades are additive and never destroy user data.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // No migrations yet (v1 is the initial schema). Future versions add blocks
    // here, e.g.:
    // if (oldVersion < 2) { await db.execute('ALTER TABLE ...'); }
  }

  /// Wipes all user data (used by the "reset" action after explicit
  /// confirmation). Does not delete the database file itself.
  Future<void> wipeAll() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('prayer_records');
      await txn.delete('quran_records');
      await txn.delete('tahajjud_records');
      await txn.delete('goals');
    });
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
