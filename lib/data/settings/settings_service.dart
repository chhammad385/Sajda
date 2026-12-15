import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

/// Persists [AppSettings] in shared_preferences as a single JSON blob plus a
/// couple of transient flags that should not be exported.
class SettingsService {
  static const _kSettings = 'app_settings_v1';
  static const _kPermRequested = 'notif_perm_requested';
  static const _kOnboarded = 'onboarded';

  final SharedPreferences _prefs;
  SettingsService(this._prefs);

  static Future<SettingsService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsService(prefs);
  }

  AppSettings load() {
    final raw = _prefs.getString(_kSettings);
    AppSettings base;
    if (raw == null) {
      base = AppSettings.defaults();
    } else {
      try {
        base = AppSettings.fromMap(jsonDecode(raw) as Map<String, Object?>);
      } catch (_) {
        base = AppSettings.defaults();
      }
    }
    return base.copyWith(
      notificationPermissionRequested: _prefs.getBool(_kPermRequested) ?? false,
      onboarded: _prefs.getBool(_kOnboarded) ?? false,
    );
  }

  Future<void> save(AppSettings settings) async {
    await _prefs.setString(_kSettings, settings.toJson());
    await _prefs.setBool(
        _kPermRequested, settings.notificationPermissionRequested);
    await _prefs.setBool(_kOnboarded, settings.onboarded);
  }
}
