import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../db/database.dart';
import '../settings/app_settings.dart';
import '../settings/settings_service.dart';

class ImportResult {
  final int prayers;
  final int quran;
  final int tahajjud;
  final int goals;
  const ImportResult(this.prayers, this.quran, this.tahajjud, this.goals);
}

/// Exports all local worship data + settings to JSON and restores it. Nothing
/// leaves the device — export produces a file the user controls.
class BackupRepository {
  final AppDatabase _db;
  final SettingsService _settings;
  BackupRepository(this._db, this._settings);

  static const int schema = 1;

  Future<Map<String, Object?>> buildExport() async {
    final db = await _db.database;
    return {
      'app': 'sajda',
      'schema': schema,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': _settings.load().toMap(),
      'prayer_records': await db.query('prayer_records'),
      'quran_records': await db.query('quran_records'),
      'tahajjud_records': await db.query('tahajjud_records'),
      'goals': await db.query('goals'),
    };
  }

  Future<String> buildExportString() async =>
      const JsonEncoder.withIndent('  ').convert(await buildExport());

  /// Writes the export to a timestamped file in the app documents directory and
  /// returns its path.
  Future<String> exportToFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(dir.path, 'sajda_backup_$stamp.json'));
    await file.writeAsString(await buildExportString());
    return file.path;
  }

  /// Replaces all data with the contents of [json]. The caller MUST confirm
  /// with the user first, because this is destructive.
  Future<ImportResult> importReplacing(String json) async {
    final data = jsonDecode(json) as Map<String, Object?>;
    if (data['app'] != 'sajda') {
      throw const FormatException('Not a Sajda backup file.');
    }
    final db = await _db.database;

    int countOf(String key) =>
        (data[key] as List?)?.length ?? 0;

    await db.transaction((txn) async {
      await txn.delete('prayer_records');
      await txn.delete('quran_records');
      await txn.delete('tahajjud_records');
      await txn.delete('goals');

      await _restore(txn, 'prayer_records', data['prayer_records']);
      await _restore(txn, 'quran_records', data['quran_records']);
      await _restore(txn, 'tahajjud_records', data['tahajjud_records']);
      await _restore(txn, 'goals', data['goals']);
    });

    final settingsMap = data['settings'];
    if (settingsMap is Map) {
      await _settings
          .save(AppSettings.fromMap(Map<String, Object?>.from(settingsMap)));
    }

    return ImportResult(
      countOf('prayer_records'),
      countOf('quran_records'),
      countOf('tahajjud_records'),
      countOf('goals'),
    );
  }

  Future<void> _restore(
      Transaction txn, String table, Object? rows) async {
    if (rows is! List) return;
    for (final row in rows) {
      if (row is Map) {
        final map = Map<String, Object?>.from(row);
        map.remove('id'); // let autoincrement assign fresh ids
        await txn.insert(table, map,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
  }
}
