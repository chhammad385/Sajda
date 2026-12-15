import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

class DeviceIdentity {
  static Future<String>? _cached;
  static Future<String> get id => _cached ??= _load();
  static Future<String> _load() async {
    final preferences = await SharedPreferences.getInstance();
    final existing = preferences.getString('installation_id_v1');
    if (existing != null) return existing;
    final random = Random.secure();
    final id = List.generate(
      24,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await preferences.setString('installation_id_v1', id);
    return id;
  }
}
