import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/date_key.dart';
import '../analytics/streaks.dart';

import 'package:timezone/timezone.dart' as tz;

import '../data/db/database.dart';
import '../data/models/day_records.dart';
import '../data/models/goal.dart';
import '../data/repositories/backup_repository.dart';
import '../data/repositories/goals_repository.dart';
import '../data/repositories/prayer_repository.dart';
import '../data/repositories/quran_repository.dart';
import '../data/repositories/tahajjud_repository.dart';
import '../data/settings/app_settings.dart';
import '../data/settings/settings_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_time_service.dart';

// ---- Infrastructure ----

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => AppDatabase.instance,
);

/// Overridden in main() with a concrete, pre-loaded instance.
final settingsServiceProvider = Provider<SettingsService>(
  (ref) => throw UnimplementedError(),
);

final prayerTimeServiceProvider = Provider<PrayerTimeService>(
  (ref) => PrayerTimeService(),
);
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);
final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

// ---- Repositories ----

final prayerRepositoryProvider = Provider(
  (ref) => PrayerRepository(ref.watch(appDatabaseProvider)),
);
final quranRepositoryProvider = Provider(
  (ref) => QuranRepository(ref.watch(appDatabaseProvider)),
);
final tahajjudRepositoryProvider = Provider(
  (ref) => TahajjudRepository(ref.watch(appDatabaseProvider)),
);
final goalsRepositoryProvider = Provider(
  (ref) => GoalsRepository(ref.watch(appDatabaseProvider)),
);
final backupRepositoryProvider = Provider(
  (ref) => BackupRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(settingsServiceProvider),
  ),
);

// ---- Settings ----

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(settingsServiceProvider).load();

  Future<void> _persist(AppSettings next, {bool reschedule = true}) async {
    state = next;
    await ref.read(settingsServiceProvider).save(next);
    // Recalculation parameters changed -> invalidate cached prayer times.
    ref.read(prayerTimeServiceProvider).invalidate();
    if (reschedule) {
      await rescheduleNotifications(ref);
    }
  }

  Future<void> update(AppSettings next, {bool reschedule = true}) =>
      _persist(next, reschedule: reschedule);

  Future<void> setLocation({
    required double latitude,
    required double longitude,
    required String label,
    required bool manual,
    String? timezone,
  }) async {
    await _persist(
      state.copyWith(
        hasLocation: true,
        latitude: latitude,
        longitude: longitude,
        locationLabel: label,
        isManualLocation: manual,
        timezone: timezone ?? state.timezone,
      ),
    );
  }

  Future<void> markOnboarded() =>
      _persist(state.copyWith(onboarded: true), reschedule: false);

  Future<void> markPermissionRequested() => _persist(
    state.copyWith(notificationPermissionRequested: true),
    reschedule: false,
  );
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

// ---- Selected calendar date ----

class SelectedDateController extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime.now();
  void set(DateTime date) => state = DateTime(date.year, date.month, date.day);
}

final selectedDateProvider = NotifierProvider<SelectedDateController, DateTime>(
  SelectedDateController.new,
);

// ---- Day records (per date key) ----

final dayRecordsProvider = FutureProvider.family<DayRecords, String>((
  ref,
  dateKey,
) async {
  final prayers = await ref.watch(prayerRepositoryProvider).mapForDate(dateKey);
  final quran = await ref.watch(quranRepositoryProvider).forDate(dateKey);
  final tahajjud = await ref.watch(tahajjudRepositoryProvider).forDate(dateKey);
  return DayRecords(
    date: dateKey,
    prayers: prayers,
    quran: quran,
    tahajjud: tahajjud,
  );
});

/// Prayer times for a given date key under the current settings.
final prayerTimesProvider = Provider.family<DailyPrayerTimes?, String>((
  ref,
  dateKey,
) {
  final settings = ref.watch(settingsProvider);
  if (!settings.hasLocation) return null;
  return ref.watch(prayerTimeServiceProvider).forDate(dateKey, settings);
});

/// The next prayer + countdown anchor, recomputed when settings change.
final nextPrayerProvider = Provider<NextPrayerInfo?>((ref) {
  final settings = ref.watch(settingsProvider);
  if (!settings.hasLocation) return null;
  return ref.watch(prayerTimeServiceProvider).nextPrayer(settings);
});

final currentPrayerProvider = Provider<CurrentPrayerInfo?>((ref) {
  final settings = ref.watch(settingsProvider);
  if (!settings.hasLocation) return null;
  return ref.watch(prayerTimeServiceProvider).currentPrayer(settings);
});

// ---- Goals ----

final goalsProvider = FutureProvider<List<Goal>>((ref) async {
  return ref.watch(goalsRepositoryProvider).all();
});

/// A monotonically-increasing token used to force report/goal refreshes after
/// writes without rebuilding the entire tree.
class RefreshToken extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final dataRevisionProvider = NotifierProvider<RefreshToken, int>(
  RefreshToken.new,
);

// ---- Cross-cutting helpers ----

/// Rebuilds all scheduled notifications from the latest settings and today's
/// recorded prayers. Safe to call often; it cancels and reschedules atomically.
Future<void> rescheduleNotifications(Ref ref) async {
  final settings = ref.read(settingsProvider);
  final timeService = ref.read(prayerTimeServiceProvider);
  final notif = ref.read(notificationServiceProvider);
  final todayKey = DateKey.of(
    tz.TZDateTime.now(tz.getLocation(settings.timezone)),
  );
  final db = await ref.read(appDatabaseProvider).database;
  final streaks = calculateStreaks(
    await db.query('prayer_records'),
    await db.query('quran_records'),
    todayKey,
  );
  final recorded =
      (await ref.read(prayerRepositoryProvider).mapForDate(todayKey)).keys
          .toSet();
  if (!ref.mounted) return;
  await notif.reschedule(
    settings: settings,
    timeService: timeService,
    recordedToday: recorded,
    streaks: streaks,
  );
}

/// Invalidates the per-date and derived providers after a write, and reschedules
/// notifications when the write affects today.
void invalidateDay(Ref ref, String dateKey) {
  ref.invalidate(dayRecordsProvider(dateKey));
  ref.read(dataRevisionProvider.notifier).bump();
  if (DateKey.isToday(dateKey)) {
    // Fire-and-forget; reschedule reads fresh data itself.
    rescheduleNotifications(ref);
  }
}
