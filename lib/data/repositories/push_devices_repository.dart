import 'package:cloud_firestore/cloud_firestore.dart';

class PushDevicesRepository {
  final FirebaseFirestore _store;
  PushDevicesRepository({FirebaseFirestore? store})
    : _store = store ?? FirebaseFirestore.instance;
  Future<void> register(String uid, String deviceId, String token) => _store
      .collection('users')
      .doc(uid)
      .collection('devices')
      .doc(deviceId)
      .set({'token': token, 'updatedAt': FieldValue.serverTimestamp()});
  Future<void> remove(String uid, String deviceId) => _store
      .collection('users')
      .doc(uid)
      .collection('devices')
      .doc(deviceId)
      .delete();
}
