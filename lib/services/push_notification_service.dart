import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/push_devices_repository.dart';
import 'device_identity.dart';
import 'notification_service.dart';
import 'push_message_policy.dart';

@pragma('vm:entry-point')
Future<void> sajdaPushBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Notification payloads are displayed by Android. Never create duplicates.
  // Firestore's live listener reconciles the actual records on resume.
}

/// Coordinates permissions, account/device registration, refresh and tap events.
/// Push messages contain no prayer notes or other private record contents.
class PushNotificationService {
  static final instance = PushNotificationService._();
  PushNotificationService._();
  final status = ValueNotifier<String>('Cloud alerts are off');
  final enabled = ValueNotifier<bool>(false);
  final _devices = PushDevicesRepository();
  StreamSubscription<String>? _refresh;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  String? _uid;
  bool _initialized = false;
  Future<void> _queue = Future.value();

  Future<void> _serial(Future<void> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> start(String uid) => _serial(() async {
    _uid = uid;
    if (!_initialized) {
      _initialized = true;
      // The server uses Admin SDK token-based sendEachForMulticast. Keep the
      // supported token API until both sides migrate together to FID delivery.
      // ignore: deprecated_member_use
      _refresh = FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        unawaited(
          _serial(() async {
            if (_uid != null && enabled.value) {
              await _devices
                  .register(_uid!, await DeviceIdentity.id, token)
                  .timeout(const Duration(seconds: 15));
            }
          }).catchError((Object _) {
            status.value = 'Cloud alert registration needs retry';
          }),
        );
      });
      _foreground = FirebaseMessaging.onMessage.listen((message) {
        if (!acceptsPush(
          currentUid: _uid,
          enabled: enabled.value,
          data: message.data,
        )) {
          return;
        }
        unawaited(
          NotificationService()
              .showCloudUpdate(
                title: message.notification?.title,
                body: message.notification?.body,
              )
              .catchError((Object _) {
                status.value = 'Could not display cloud alert';
              }),
        );
      });
      _opened = FirebaseMessaging.onMessageOpenedApp.listen(_open);
    }
    final prefs = await SharedPreferences.getInstance();
    enabled.value = prefs.getBool('cloud_alerts_$uid') ?? true;
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _open(initial);
    if (enabled.value) {
      try {
        await _register();
      } catch (_) {
        status.value = 'Cloud alerts need retry. Check your connection.';
      }
    } else {
      status.value = 'Cloud alerts are off';
    }
  });

  void _open(RemoteMessage message) {
    if (acceptsPush(
      currentUid: _uid,
      enabled: enabled.value,
      data: message.data,
    )) {
      notificationTapStream.add(NotificationService.reviewPayload);
    }
  }

  Future<void> _register() async {
    var permission = await FirebaseMessaging.instance
        .getNotificationSettings();
    if (permission.authorizationStatus != AuthorizationStatus.authorized &&
        permission.authorizationStatus != AuthorizationStatus.provisional) {
      permission = await FirebaseMessaging.instance.requestPermission();
      if (permission.authorizationStatus != AuthorizationStatus.authorized &&
          permission.authorizationStatus != AuthorizationStatus.provisional) {
        throw StateError('Allow notifications in Android settings.');
      }
    }
    await FirebaseMessaging.instance.setAutoInitEnabled(true);
    // ignore: deprecated_member_use
    final token = await FirebaseMessaging.instance.getToken().timeout(
      const Duration(seconds: 15),
    );
    if (token == null || _uid == null) {
      throw StateError('Unable to register device.');
    }
    await _devices
        .register(_uid!, await DeviceIdentity.id, token)
        .timeout(const Duration(seconds: 15));
    status.value = 'Ready to receive Sajda messages';
  }

  Future<void> setEnabled(bool value) => _serial(() async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in first.');
    if (value) {
      await FirebaseMessaging.instance.requestPermission();
      await _register();
    } else {
      await FirebaseMessaging.instance.setAutoInitEnabled(false);
      await _devices
          .remove(uid, await DeviceIdentity.id)
          .timeout(const Duration(seconds: 15));
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
      status.value = 'Cloud alerts are off';
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('cloud_alerts_$uid', value);
    enabled.value = value;
  });

  /// Invalidate the token before logout; failure is surfaced rather than silently
  /// leaving an active subscription for a signed-out account.
  Future<void> beforeSignOut() => _serial(() async {
    if (_uid == null) return;
    if (enabled.value) {
      await FirebaseMessaging.instance.setAutoInitEnabled(false);
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken().timeout(
        const Duration(seconds: 15),
      );
      // A stale server token is harmless after deletion and is pruned by FCM.
      unawaited(
        _devices
            .remove(_uid!, await DeviceIdentity.id)
            .catchError((Object _) {}),
      );
    }
    _uid = null;
    enabled.value = false;
    status.value = 'Cloud alerts are off';
  });

  Future<void> dispose() async {
    await _refresh?.cancel();
    await _foreground?.cancel();
    await _opened?.cancel();
    _initialized = false;
  }

  void detach(String uid) {
    if (_uid == uid) {
      _uid = null;
      enabled.value = false;
    }
  }
}
