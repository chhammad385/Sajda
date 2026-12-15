import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../data/db/database.dart';
import '../data/repositories/cloud_records_repository.dart';

/// SQLite is the immediate source of truth. Its triggers record every mutation
/// in the same transaction as the edit, including imports, clears and resets.
class DataSyncService {
  final AppDatabase database;
  final String uid;
  final VoidCallback onRemoteChange;
  final status = ValueNotifier<String>('Changes saved on this device');
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  Timer? _timer;
  bool _stopped = false;
  bool _sending = false;
  Future<void> _incoming = Future.value();
  late final CloudRecordsRepository _cloud = CloudRecordsRepository(uid);
  DataSyncService(this.database, this.uid, this.onRemoteChange);

  void start() {
    _subscription = _cloud.watch().listen(
      (snapshot) {
        if (_stopped) return;
        _incoming = _incoming.then((_) => _receive(snapshot)).catchError((
          Object error,
        ) {
          if (!_stopped) {
            status.value = 'Could not download changes. Retrying…';
          }
        });
      },
      onError: (Object error) {
        if (!_stopped) {
          status.value = 'Sync unavailable. Your changes are saved locally.';
        }
      },
    );
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => flush());
    unawaited(flush());
  }

  Future<void> flush() async {
    if (_stopped || _sending) return;
    _sending = true;
    try {
      final db = await database.database;
      final pending = await db.query('sync_outbox', limit: 100);
      if (_stopped) return;
      if (pending.isEmpty) return;
      status.value = 'Syncing ${pending.length} changes…';
      // Offline writes remain in both the SDK queue and our durable outbox.
      // Revision-conditional removal protects edits made while upload is pending.
      final waiting = Timer(const Duration(seconds: 8), () {
        if (!_stopped) status.value = 'Saved locally. Waiting for internet…';
      });
      try {
        await _cloud.upload(pending);
      } finally {
        waiting.cancel();
      }
      if (_stopped) return;
      await db.transaction((txn) async {
        for (final row in pending) {
          await txn.delete(
            'sync_outbox',
            where: 'doc = ? AND revision = ?',
            whereArgs: [row['doc'], row['revision']],
          );
        }
      });
      status.value = 'Synced with Firebase';
      if (!_stopped) {
        await _receive(await _cloud.fetchServer());
      }
    } on TimeoutException {
      if (!_stopped) status.value = 'Saved locally. Waiting for internet…';
    } catch (_) {
      if (!_stopped) {
        status.value = 'Sync unavailable. Your changes are saved locally.';
      }
    } finally {
      _sending = false;
    }
  }

  Future<void> _receive(QuerySnapshot<Map<String, dynamic>> snapshot) async {
    if (_stopped) return;
    final db = await database.database;
    var changed = false;
    await db.transaction((txn) async {
      await txn.update('sync_control', {'applying': 1}, where: 'id = 1');
      for (final change in snapshot.docChanges) {
        if (_stopped) break;
        final doc = change.doc;
        if (doc.metadata.hasPendingWrites ||
            change.type == DocumentChangeType.removed) {
          continue;
        }
        if ((await txn.query(
          'sync_outbox',
          where: 'doc = ?',
          whereArgs: [doc.id],
        )).isNotEmpty) {
          continue;
        }
        final value = doc.data();
        if (value == null) continue;
        final table = value['kind'];
        final columns = AppDatabase.syncColumns[table];
        if (columns == null || value['data'] is! Map) continue;
        final data = Map<String, Object?>.from(value['data'] as Map);
        data.removeWhere((key, _) => !columns.contains(key));
        final String where;
        final List<Object?> args;
        if (table == 'prayer_records') {
          where = 'date = ? AND prayer = ?';
          args = [data['date'], data['prayer']];
        } else if (table == 'goals') {
          where = 'created_at = ? AND type = ?';
          args = [data['created_at'], data['type']];
        } else {
          where = 'date = ?';
          args = [data['date']];
        }
        if (value['deleted'] == true) {
          await txn.delete(table as String, where: where, whereArgs: args);
        } else {
          final existing = await txn.query(
            table as String,
            where: where,
            whereArgs: args,
            limit: 1,
          );
          if (existing.isEmpty) {
            await txn.insert(
              table,
              data,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          } else {
            await txn.update(table, data, where: where, whereArgs: args);
          }
        }
        changed = true;
      }
      await txn.update('sync_control', {'applying': 0}, where: 'id = 1');
    });
    if (!_stopped && changed) onRemoteChange();
    if (!_stopped &&
        !snapshot.metadata.isFromCache &&
        (await db.query('sync_outbox', limit: 1)).isEmpty) {
      status.value = 'Synced with Firebase';
    }
  }

  void stop() {
    _stopped = true;
    _timer?.cancel();
    unawaited(_subscription?.cancel());
    // An in-flight SQLite transaction may still be finishing. Retain its handle;
    // each account has its own file and no callback can touch another account.
  }
}
