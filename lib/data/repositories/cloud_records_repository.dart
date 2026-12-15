import 'package:cloud_firestore/cloud_firestore.dart';

import '../db/database.dart';
import '../../services/device_identity.dart';

/// Account-scoped cloud data access. UI never writes directly to Firestore.
class CloudRecordsRepository {
  final String uid;
  final FirebaseFirestore firestore;
  CloudRecordsRepository(this.uid, {FirebaseFirestore? firestore})
    : firestore = firestore ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get records =>
      firestore.collection('users').doc(uid).collection('records');
  Stream<QuerySnapshot<Map<String, dynamic>>> watch() =>
      records.snapshots(includeMetadataChanges: true);
  Future<QuerySnapshot<Map<String, dynamic>>> fetchServer() =>
      records.get(const GetOptions(source: Source.server));
  Future<void> upload(List<Map<String, Object?>> pending) async {
    final deviceId = await DeviceIdentity.id;
    try {
      await _upload(pending, deviceId);
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      // Older deployed rules reject the optional push-origin field. Preserve
      // existing sync until rules are upgraded; ownership rules still apply.
      await _upload(pending, null);
    }
  }

  Future<void> _upload(
    List<Map<String, Object?>> pending,
    String? deviceId,
  ) async {
    final batch = firestore.batch();
    for (final row in pending) {
      batch.set(records.doc(row['doc'] as String), {
        'kind': row['kind'],
        'data': AppDatabase.decodeSyncPayload(
          row['kind'] as String,
          row['payload'] as String,
        ),
        'deleted': row['deleted'] == 1,
        'revision': row['revision'],
        'sourceDeviceId': ?deviceId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
