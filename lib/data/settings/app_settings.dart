import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// How review/prayer notifications sound. Channel sound on Android is fixed at
/// channel-creation time, so changing this recreates channels (see
/// NotificationService).
enum NotificationSoundMode { defaultSound, silent, voice, custom }

extension NotificationSoundModeX on NotificationSoundMode {
  String get key => name;
  String get label {
    switch (this) {
      case NotificationSoundMode.defaultSound:
        return 'Default notification sound';
      case NotificationSoundMode.silent:
        return 'Silent';
      case NotificationSoundMode.voice:
        return 'Short voice announcement';
      case NotificationSoundMode.custom:
        return 'Selected phone sound';
    }
  }

  static NotificationSoundMode fromKey(String? k) =>
      NotificationSoundMode.values.firstWhere(
        (e) => e.name == k && e != NotificationSoundMode.voice,
        orElse: () => NotificationSoundMode.defaultSound,
      );
}

/// Immutable snapshot of all user preferences. Persisted via SettingsService.
@immutable
class AppSettings {
  // Location
  final bool hasLocation;
  final double latitude;
  final double longitude;
  final String locationLabel;
  final bool isManualLocation;
  final String timezone; // IANA identifier, e.g. "Asia/Karachi"

  // Calculation
  final String calculationMethodKey; // adhan CalculationMethod.name
  final String madhabKey; // 'hanafi' | 'shafi'
  final String highLatitudeRuleKey; // HighLatitudeRule.name
  final Map<PrayerName, int> adjustments; // manual +/- minutes per prayer

  // Reminders
  final Map<PrayerName, bool> reminderEnabled;
  final int reminderLeadMinutes; // default 30
  final bool extraAtPrayerTime; // optional reminder at the prayer time
  final bool dailyReviewEnabled;
  final bool streakRemindersEnabled;
  final int dailyReviewMinuteOfDay; // default 21:00 -> 1260

  // Notification sound
  final NotificationSoundMode soundMode;
  final bool reminderVibration;
  final String? reminderSoundUri;

  // Misc
  final String themeModeKey; // 'system' | 'light' | 'dark'
  final bool notificationPermissionRequested;
  final bool onboarded;

  const AppSettings({
    this.reminderVibration = true,
    this.reminderSoundUri,
    this.streakRemindersEnabled = false,
    required this.hasLocation,
    required this.latitude,
    required this.longitude,
    required this.locationLabel,
    required this.isManualLocation,
    required this.timezone,
    required this.calculationMethodKey,
    required this.madhabKey,
    required this.highLatitudeRuleKey,
    required this.adjustments,
    required this.reminderEnabled,
    required this.reminderLeadMinutes,
    required this.extraAtPrayerTime,
    required this.dailyReviewEnabled,
    required this.dailyReviewMinuteOfDay,
    required this.soundMode,
    required this.themeModeKey,
    required this.notificationPermissionRequested,
    required this.onboarded,
  });

  /// Sensible defaults for a Pakistan-based first run: Karachi method, Hanafi
  /// madhab (common in Pakistan), daily review at 21:00. Location is not set
  /// until the user grants it or enters it manually.
  factory AppSettings.defaults() => AppSettings(
    hasLocation: false,
    latitude: 0,
    longitude: 0,
    locationLabel: 'Not set',
    isManualLocation: false,
    timezone: 'Asia/Karachi',
    calculationMethodKey: 'karachi',
    madhabKey: 'hanafi',
    highLatitudeRuleKey: 'middleOfTheNight',
    adjustments: {for (final p in PrayerName.values) p: 0},
    reminderEnabled: {for (final p in PrayerName.values) p: true},
    reminderLeadMinutes: 30,
    extraAtPrayerTime: false,
    dailyReviewEnabled: true,
    dailyReviewMinuteOfDay: 21 * 60,
    soundMode: NotificationSoundMode.defaultSound,
    themeModeKey: 'system',
    notificationPermissionRequested: false,
    onboarded: false,
  );

  ThemeMode get themeMode {
    switch (themeModeKey) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  TimeOfDay get dailyReviewTime => TimeOfDay(
    hour: dailyReviewMinuteOfDay ~/ 60,
    minute: dailyReviewMinuteOfDay % 60,
  );

  AppSettings copyWith({
    bool? reminderVibration,
    String? reminderSoundUri,
    bool? streakRemindersEnabled,
    bool? hasLocation,
    double? latitude,
    double? longitude,
    String? locationLabel,
    bool? isManualLocation,
    String? timezone,
    String? calculationMethodKey,
    String? madhabKey,
    String? highLatitudeRuleKey,
    Map<PrayerName, int>? adjustments,
    Map<PrayerName, bool>? reminderEnabled,
    int? reminderLeadMinutes,
    bool? extraAtPrayerTime,
    bool? dailyReviewEnabled,
    int? dailyReviewMinuteOfDay,
    NotificationSoundMode? soundMode,
    String? themeModeKey,
    bool? notificationPermissionRequested,
    bool? onboarded,
  }) {
    return AppSettings(
      reminderVibration: reminderVibration ?? this.reminderVibration,
      reminderSoundUri: reminderSoundUri ?? this.reminderSoundUri,
      streakRemindersEnabled:
          streakRemindersEnabled ?? this.streakRemindersEnabled,
      hasLocation: hasLocation ?? this.hasLocation,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationLabel: locationLabel ?? this.locationLabel,
      isManualLocation: isManualLocation ?? this.isManualLocation,
      timezone: timezone ?? this.timezone,
      calculationMethodKey: calculationMethodKey ?? this.calculationMethodKey,
      madhabKey: madhabKey ?? this.madhabKey,
      highLatitudeRuleKey: highLatitudeRuleKey ?? this.highLatitudeRuleKey,
      adjustments: adjustments ?? this.adjustments,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderLeadMinutes: reminderLeadMinutes ?? this.reminderLeadMinutes,
      extraAtPrayerTime: extraAtPrayerTime ?? this.extraAtPrayerTime,
      dailyReviewEnabled: dailyReviewEnabled ?? this.dailyReviewEnabled,
      dailyReviewMinuteOfDay:
          dailyReviewMinuteOfDay ?? this.dailyReviewMinuteOfDay,
      soundMode: soundMode ?? this.soundMode,
      themeModeKey: themeModeKey ?? this.themeModeKey,
      notificationPermissionRequested:
          notificationPermissionRequested ??
          this.notificationPermissionRequested,
      onboarded: onboarded ?? this.onboarded,
    );
  }

  Map<String, Object?> toMap() => {
    'reminderVibration': reminderVibration,
    'reminderSoundUri': reminderSoundUri,
    'streakRemindersEnabled': streakRemindersEnabled,
    'hasLocation': hasLocation,
    'latitude': latitude,
    'longitude': longitude,
    'locationLabel': locationLabel,
    'isManualLocation': isManualLocation,
    'timezone': timezone,
    'calculationMethodKey': calculationMethodKey,
    'madhabKey': madhabKey,
    'highLatitudeRuleKey': highLatitudeRuleKey,
    'adjustments': {for (final e in adjustments.entries) e.key.key: e.value},
    'reminderEnabled': {
      for (final e in reminderEnabled.entries) e.key.key: e.value,
    },
    'reminderLeadMinutes': reminderLeadMinutes,
    'extraAtPrayerTime': extraAtPrayerTime,
    'dailyReviewEnabled': dailyReviewEnabled,
    'dailyReviewMinuteOfDay': dailyReviewMinuteOfDay,
    'soundMode': soundMode.key,
    'themeModeKey': themeModeKey,
  };

  String toJson() => jsonEncode(toMap());

  factory AppSettings.fromMap(Map<String, Object?> m) {
    final d = AppSettings.defaults();
    Map<PrayerName, int> adj = Map.of(d.adjustments);
    final rawAdj = m['adjustments'];
    if (rawAdj is Map) {
      rawAdj.forEach((k, v) {
        final p = PrayerName.values.where((p) => p.key == k);
        if (p.isNotEmpty && v is num) adj[p.first] = v.toInt();
      });
    }
    Map<PrayerName, bool> rem = Map.of(d.reminderEnabled);
    final rawRem = m['reminderEnabled'];
    if (rawRem is Map) {
      rawRem.forEach((k, v) {
        final p = PrayerName.values.where((p) => p.key == k);
        if (p.isNotEmpty && v is bool) rem[p.first] = v;
      });
    }
    return AppSettings(
      streakRemindersEnabled: m['streakRemindersEnabled'] as bool? ?? false,
      reminderVibration: m['reminderVibration'] as bool? ?? true,
      reminderSoundUri: m['reminderSoundUri'] as String?,
      hasLocation: (m['hasLocation'] as bool?) ?? d.hasLocation,
      latitude: (m['latitude'] as num?)?.toDouble() ?? d.latitude,
      longitude: (m['longitude'] as num?)?.toDouble() ?? d.longitude,
      locationLabel: (m['locationLabel'] as String?) ?? d.locationLabel,
      isManualLocation: (m['isManualLocation'] as bool?) ?? d.isManualLocation,
      timezone: (m['timezone'] as String?) ?? d.timezone,
      calculationMethodKey:
          (m['calculationMethodKey'] as String?) ?? d.calculationMethodKey,
      madhabKey: (m['madhabKey'] as String?) ?? d.madhabKey,
      highLatitudeRuleKey:
          (m['highLatitudeRuleKey'] as String?) ?? d.highLatitudeRuleKey,
      adjustments: adj,
      reminderEnabled: rem,
      reminderLeadMinutes:
          (m['reminderLeadMinutes'] as num?)?.toInt() ?? d.reminderLeadMinutes,
      extraAtPrayerTime:
          (m['extraAtPrayerTime'] as bool?) ?? d.extraAtPrayerTime,
      dailyReviewEnabled:
          (m['dailyReviewEnabled'] as bool?) ?? d.dailyReviewEnabled,
      dailyReviewMinuteOfDay:
          (m['dailyReviewMinuteOfDay'] as num?)?.toInt() ??
          d.dailyReviewMinuteOfDay,
      soundMode: NotificationSoundModeX.fromKey(m['soundMode'] as String?),
      themeModeKey: (m['themeModeKey'] as String?) ?? d.themeModeKey,
      notificationPermissionRequested: d.notificationPermissionRequested,
      onboarded: d.onboarded,
    );
  }
}
