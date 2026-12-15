import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'services/auth_service.dart';
import 'services/push_notification_service.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'app.dart';
import 'data/settings/settings_service.dart';
import 'services/notification_service.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await AuthService.initialize();
  } catch (_) {}
  FirebaseMessaging.onBackgroundMessage(sajdaPushBackgroundHandler);

  // Timezone database (required for offline, zone-correct scheduling).
  tzdata.initializeTimeZones();
  String deviceTz = 'Asia/Karachi';
  try {
    deviceTz = (await FlutterTimezone.getLocalTimezone()).identifier;
    tz.setLocalLocation(tz.getLocation(deviceTz));
  } catch (_) {
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
    } catch (_) {}
  }

  final settingsService = await SettingsService.create();
  // Align the stored timezone with the device zone unless the user picked a
  // manual location (which keeps its own zone).
  var settings = settingsService.load();
  if (!settings.isManualLocation && settings.timezone != deviceTz) {
    settings = settings.copyWith(timezone: deviceTz);
    await settingsService.save(settings);
  }

  final notifications = NotificationService();
  await notifications.init();
  final launchPayload = await notifications.launchPayload();

  runApp(
    ProviderScope(
      overrides: [settingsServiceProvider.overrideWithValue(settingsService)],
      child: SajdaApp(initialPayload: launchPayload),
    ),
  );
}
