import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../analytics/streaks.dart';
import '../core/date_key.dart';
import 'providers.dart';

final streakClockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now());
});

final streakDateProvider = Provider<DateTime>((ref) {
  final now = ref.watch(streakClockProvider).value ?? DateTime.now();
  final timezone = ref.watch(settingsProvider.select((s) => s.timezone));
  final date = tz.TZDateTime.from(now, tz.getLocation(timezone));
  return DateTime(date.year, date.month, date.day);
});

final tahajjudStreakProvider = FutureProvider.autoDispose<WorshipStreak>((
  ref,
) async {
  ref.watch(dataRevisionProvider);
  final today = DateKey.of(ref.watch(streakDateProvider));
  final db = await ref.watch(appDatabaseProvider).database;
  final rows = await db.query(
    'tahajjud_records',
    where: 'completed = ?',
    whereArgs: [1],
  );
  return WorshipStreak.calculate('tahajjud', 'Tahajjud', {
    for (final row in rows) row['date'] as String,
  }, today);
});

final streaksProvider = FutureProvider<List<WorshipStreak>>((ref) async {
  ref.watch(dataRevisionProvider);
  final today = DateKey.of(ref.watch(streakDateProvider));
  final db = await ref.watch(appDatabaseProvider).database;
  return calculateStreaks(
    await db.query('prayer_records'),
    await db.query('quran_records'),
    today,
  );
});

final streakReminderSchedulerProvider = Provider<void>((ref) {
  String? previous;
  ref.listen(streaksProvider, (_, next) {
    final items = next.value;
    if (items == null) return;
    final settings = ref.read(settingsProvider);
    final date = DateKey.of(
      tz.TZDateTime.now(tz.getLocation(settings.timezone)),
    );
    final signature =
        '$date/${settings.toJson()}/${items.map((s) => '${s.id}:${s.current}:${s.completedToday}').join(',')}';
    if (signature == previous) return;
    previous = signature;
    unawaited(
      rescheduleNotifications(ref).catchError((Object error) {
        previous =
            null; // Retry on the next clock tick without blocking saving.
      }),
    );
  });
  final notifications = ref.read(notificationServiceProvider);
  ref.onDispose(() {
    unawaited(notifications.cancelAll().catchError((Object _) {}));
  });
});
