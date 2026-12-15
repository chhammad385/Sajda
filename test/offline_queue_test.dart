import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sajda/data/db/database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    folder = await Directory.systemTemp.createTemp('sajda-sync-test-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => folder.path,
        );
  });
  tearDown(() async {
    await folder.delete(recursive: true);
  });

  test('legacy data is claimed once; outbox survives restart and preserves newer edits', () async {
    final legacy = await databaseFactoryFfi.openDatabase(
      '${folder.path}/sajda.db',
    );
    await legacy.execute(
      'CREATE TABLE prayer_records (id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT, prayer TEXT, status TEXT, method TEXT, timeliness TEXT, note TEXT, updated_at INTEGER, UNIQUE(date, prayer))',
    );
    await legacy.execute(
      'CREATE TABLE quran_records (date TEXT PRIMARY KEY, completed INTEGER, pages INTEGER, minutes INTEGER, note TEXT, updated_at INTEGER)',
    );
    await legacy.execute(
      'CREATE TABLE tahajjud_records (date TEXT PRIMARY KEY, completed INTEGER, minutes INTEGER, note TEXT, updated_at INTEGER)',
    );
    await legacy.execute(
      'CREATE TABLE goals (id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT, target INTEGER, period TEXT, active INTEGER, created_at INTEGER)',
    );
    await legacy.insert('quran_records', {
      'date': '2026-12-08',
      'completed': 1,
      'pages': 5,
      'updated_at': 1,
    });
    await legacy.setVersion(1);
    await legacy.close();
    var owner = await AppDatabase.forUser('first');
    var db = await owner.database;
    expect((await db.query('quran_records')).single['pages'], 5);
    final oldRevision = (await db.query('sync_outbox')).single['revision'];
    await db.update('quran_records', {'pages': 8});
    await db.delete(
      'sync_outbox',
      where: 'revision = ?',
      whereArgs: [oldRevision],
    );
    expect(
      AppDatabase.decodeSyncPayload(
        'quran_records',
        (await db.query('sync_outbox')).single['payload'] as String,
      )['pages'],
      8,
    );
    await owner.close();
    owner = await AppDatabase.forUser('first');
    db = await owner.database;
    expect((await db.query('sync_outbox')).length, 1);
    await db.delete('quran_records');
    expect((await db.query('sync_outbox')).single['deleted'], 1);
    final other = await AppDatabase.forUser('second');
    expect(await (await other.database).query('quran_records'), isEmpty);
    expect(await (await other.database).query('sync_outbox'), isEmpty);
    await other.close();
    await owner.close();
  });

  test(
    'remote applies do not echo back; rollback does not enqueue failed edits',
    () async {
      final owner = await AppDatabase.forUser('first');
      final db = await owner.database;
      await db.transaction((txn) async {
        await txn.update('sync_control', {'applying': 1});
        await txn.insert('quran_records', {
          'date': '2026-12-08',
          'completed': 1,
          'updated_at': 1,
        });
        await txn.update('sync_control', {'applying': 0});
      });
      expect(await db.query('sync_outbox'), isEmpty);
      try {
        await db.transaction((txn) async {
          await txn.update('quran_records', {'pages': 42});
          throw StateError('rollback');
        });
      } catch (_) {}
      expect(await db.query('sync_outbox'), isEmpty);
      await owner.close();
    },
  );
}
