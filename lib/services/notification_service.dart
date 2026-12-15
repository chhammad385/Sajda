import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/constants.dart';
import '../core/date_key.dart';
import '../analytics/streaks.dart';
import '../data/settings/app_settings.dart';
import 'prayer_time_service.dart';
import 'streak_reminder_plan.dart';

/// Broadcasts notification payloads when the user taps a notification, so the
/// router can open the relevant screen.
final StreamController<String> notificationTapStream =
    StreamController<String>.broadcast();

/// Background/terminated tap handler. Must be a top-level entry point.
@pragma('vm:entry-point')
void _onBackgroundTap(NotificationResponse response) {
  final payload = response.payload;
  if (payload != null) notificationTapStream.add(payload);
}

class NotificationService {
  static Future<void> _scheduleQueue = Future.value();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// How many days ahead to schedule explicit per-prayer reminders. Rescheduled
  /// whenever settings/date/location change; future days are also covered so a
  /// single day never leaves the horizon empty.
  static const int horizonDays = 7;

  static const String reviewPayload = 'open:home';
  static String prayerPayload(String dateKey) => 'open:day:$dateKey';

  bool _initialized = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (r) {
        final p = r.payload;
        if (p != null) notificationTapStream.add(p);
      },
      onDidReceiveBackgroundNotificationResponse: _onBackgroundTap,
    );
    _initialized = true;
    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        'sajda_cloud_updates',
        'Cloud updates',
        description: 'Changes to your Sajda records on another device.',
        importance: Importance.high,
      ),
    );
  }

  Future<void> showCloudUpdate({String? title, String? body}) async {
    await init();
    await _plugin.show(
      id: 20000,
      title: title ?? 'Sajda updated',
      body: body ?? 'Open Sajda to see the latest updates.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'sajda_cloud_updates',
          'Cloud updates',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.private,
        ),
      ),
      payload: reviewPayload,
    );
  }

  /// If the app was launched by tapping a notification, returns its payload.
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      return details!.notificationResponse?.payload;
    }
    return null;
  }

  /// Requests the Android 13+ notifications permission and the exact-alarm
  /// permission. Returns whether notifications are permitted.
  Future<bool> requestPermissions() async {
    final android = _android;
    if (android == null) return true;
    final granted = await android.requestNotificationsPermission();
    // Exact alarms are best-effort; if denied we fall back to inexact.
    await android.requestExactAlarmsPermission();
    return granted ?? true;
  }

  Future<bool> canScheduleExact() async {
    final android = _android;
    if (android == null) return true;
    return (await android.canScheduleExactNotifications()) ?? false;
  }

  Future<bool> notificationsEnabled() async =>
      await _android?.areNotificationsEnabled() ?? true;

  static String _alertKey(AppSettings s) {
    final uri = s.soundMode == NotificationSoundMode.custom
        ? s.reminderSoundUri ?? ''
        : '';
    final hash = uri.codeUnits.fold<int>(
      0,
      (h, c) => ((h * 31) + c) & 0x7fffffff,
    );
    return 'v2_${s.soundMode.key}_${s.reminderVibration ? 'vibrate' : 'still'}_$hash';
  }

  static AndroidNotificationSound? _sound(AppSettings s) =>
      s.soundMode == NotificationSoundMode.custom && s.reminderSoundUri != null
      ? UriAndroidNotificationSound(s.reminderSoundUri!)
      : null;

  // ---- Channels ----
  // Channel sound is fixed at creation on Android, so each sound mode gets its
  // own channel id. Switching modes simply targets a different channel.

  String _reminderChannelId(AppSettings preferences) =>
      'prayer_reminder_${_alertKey(preferences)}';
  String _reviewChannelId(AppSettings preferences) =>
      'daily_review_${_alertKey(preferences)}';

  Future<void> _ensureChannels(AppSettings preferences) async {
    final android = _android;
    if (android == null) return;
    final silent = preferences.soundMode == NotificationSoundMode.silent;
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        _reminderChannelId(preferences),
        'Prayer reminders',
        description: 'Reminders before each prayer time.',
        importance: Importance.high,
        playSound: !silent,
        enableVibration: preferences.reminderVibration,
        sound: _sound(preferences),
      ),
    );
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        _reviewChannelId(preferences),
        'Daily review',
        description: "Evening reminder to review the day's worship records.",
        importance: Importance.defaultImportance,
        playSound: !silent,
        enableVibration: preferences.reminderVibration,
        sound: _sound(preferences),
      ),
    );
  }

  AndroidNotificationDetails _reminderDetails(AppSettings preferences) =>
      AndroidNotificationDetails(
        _reminderChannelId(preferences),
        'Prayer reminders',
        channelDescription: 'Reminders before each prayer time.',
        importance: Importance.high,
        priority: Priority.high,
        playSound: preferences.soundMode != NotificationSoundMode.silent,
        enableVibration: preferences.reminderVibration,
        sound: _sound(preferences),
      );

  AndroidNotificationDetails _reviewDetails(AppSettings preferences) =>
      AndroidNotificationDetails(
        _reviewChannelId(preferences),
        'Daily review',
        channelDescription: 'Evening reminder to review worship records.',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: preferences.soundMode != NotificationSoundMode.silent,
        enableVibration: preferences.reminderVibration,
        sound: _sound(preferences),
      );

  // ---- Scheduling ----

  /// Cancels everything and reschedules reminders from scratch. This is the
  /// single entry point called whenever date, location, calculation settings,
  /// timezone, adjustments, or reminder preferences change - guaranteeing no
  /// duplicate or stale notifications.
  ///
  /// [recordedToday] is the set of prayers already recorded for the current
  /// local date, so we don't nag about prayers the user already logged.
  Future<void> reschedule({
    required AppSettings settings,
    required PrayerTimeService timeService,
    required Set<PrayerName> recordedToday,
    List<WorshipStreak> streaks = const [],
  }) {
    final task = _scheduleQueue.then(
      (_) => _reschedule(
        settings: settings,
        timeService: timeService,
        recordedToday: recordedToday,
        streaks: streaks,
      ),
    );
    _scheduleQueue = task.catchError((Object _) {});
    return task;
  }

  Future<void> _reschedule({
    required AppSettings settings,
    required PrayerTimeService timeService,
    required Set<PrayerName> recordedToday,
    required List<WorshipStreak> streaks,
  }) async {
    await init();
    await _plugin.cancelAll();
    if (settings.streakRemindersEnabled) {
      await _scheduleStreaks(settings, streaks);
    }

    if (!settings.hasLocation) {
      // Without a location we cannot compute prayer times; only the daily
      // review (a fixed wall-clock time) can be scheduled.
      if (settings.dailyReviewEnabled) await _scheduleDailyReview(settings);
      return;
    }

    await _ensureChannels(settings);
    final exact = await canScheduleExact();
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final loc = _safeLoc(settings.timezone);
    final now = tz.TZDateTime.now(loc);
    final todayKey = DateKey.of(now);

    for (var dayOffset = 0; dayOffset < horizonDays; dayOffset++) {
      final date = now.add(Duration(days: dayOffset));
      final dateKey = DateKey.of(date);
      final times = timeService.forDate(dateKey, settings);
      final isToday = dateKey == todayKey;

      for (var i = 0; i < PrayerName.values.length; i++) {
        final prayer = PrayerName.values[i];
        if (!(settings.reminderEnabled[prayer] ?? false)) continue;
        // Skip reminders for prayers already recorded today.
        if (isToday && recordedToday.contains(prayer)) continue;

        final start = times.startOf(prayer);
        final remindAt = start.subtract(
          Duration(minutes: settings.reminderLeadMinutes),
        );

        if (remindAt.isAfter(now)) {
          await _plugin.zonedSchedule(
            id: _reminderId(dayOffset, i),
            title: '${prayer.label} in ${settings.reminderLeadMinutes} min',
            body: _reminderBody(prayer, start),
            scheduledDate: remindAt,
            notificationDetails: NotificationDetails(
              android: _reminderDetails(settings),
            ),
            androidScheduleMode: mode,
            payload: prayerPayload(dateKey),
          );
        }

        if (settings.extraAtPrayerTime && start.isAfter(now)) {
          await _plugin.zonedSchedule(
            id: _extraId(dayOffset, i),
            title: "It's time for ${prayer.label}",
            body: '${prayer.label} has begun. May Allah accept your prayer.',
            scheduledDate: start,
            notificationDetails: NotificationDetails(
              android: _reminderDetails(settings),
            ),
            androidScheduleMode: mode,
            payload: prayerPayload(dateKey),
          );
        }
      }
    }

    if (settings.dailyReviewEnabled) await _scheduleDailyReview(settings);
  }

  Future<void> _scheduleStreaks(
    AppSettings settings,
    List<WorshipStreak> streaks,
  ) async {
    final loc = _safeLoc(settings.timezone);
    final now = tz.TZDateTime.now(loc);
    final exact = await canScheduleExact();
    for (var i = 0; i < streaks.length; i++) {
      final streak = streaks[i];
      final when = streakReminderTime(streak, now);
      if (when == null) continue;
      await _plugin.zonedSchedule(
        id: 10000 + i,
        title: '${streak.label}: keep your streak going',
        body:
            'Your ${streak.current}-day streak is waiting. If you have completed today, record it before midnight.',
        scheduledDate: when,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'streaks_${_alertKey(settings)}',
            'Streak reminders',
            channelDescription: 'Gentle reminders before daily streaks end.',
            importance: Importance.high,
            priority: Priority.high,
            playSound: settings.soundMode != NotificationSoundMode.silent,
            enableVibration: settings.reminderVibration,
            sound: _sound(settings),
            visibility: NotificationVisibility.private,
          ),
        ),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: prayerPayload(DateKey.of(when)),
      );
    }
  }

  Future<void> _scheduleDailyReview(AppSettings settings) async {
    await _ensureChannels(settings);
    final loc = _safeLoc(settings.timezone);
    final now = tz.TZDateTime.now(loc);
    var when = tz.TZDateTime(
      loc,
      now.year,
      now.month,
      now.day,
      settings.dailyReviewMinuteOfDay ~/ 60,
      settings.dailyReviewMinuteOfDay % 60,
    );
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));

    final exact = await canScheduleExact();
    await _plugin.zonedSchedule(
      id: _dailyReviewId,
      title: "Review today's worship",
      body: settings.soundMode == NotificationSoundMode.voice
          ? 'Time to review your Salah, Quran, and Tahajjud for today.'
          : 'Take a moment to complete or review your Salah, Quran, and Tahajjud records.',
      scheduledDate: when,
      notificationDetails: NotificationDetails(
        android: _reviewDetails(settings),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
      payload: reviewPayload,
    );
  }

  String _reminderBody(PrayerName prayer, tz.TZDateTime start) {
    final hh = start.hour.toString().padLeft(2, '0');
    final mm = start.minute.toString().padLeft(2, '0');
    return '${prayer.label} is calculated for $hh:$mm. '
        'Not recorded yet - may Allah make it easy to prepare.';
  }

  Future<void> cancelAll() {
    final task = _scheduleQueue.then((_) async {
      await init();
      await _plugin.cancelAll();
    });
    _scheduleQueue = task.catchError((Object _) {});
    return task;
  }

  Future<List<PendingNotificationRequest>> pending() async {
    await init();
    return _plugin.pendingNotificationRequests();
  }

  static tz.Location _safeLoc(String id) {
    try {
      return tz.getLocation(id);
    } catch (_) {
      return tz.getLocation('UTC');
    }
  }

  static int _reminderId(int day, int prayer) => 1000 + day * 10 + prayer;
  static int _extraId(int day, int prayer) => 2000 + day * 10 + prayer;
  static const int _dailyReviewId = 9000;
}
