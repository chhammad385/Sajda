import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../analytics/streaks.dart';
import '../../core/date_key.dart';
import '../../core/geometric_pattern.dart';
import '../../core/theme.dart';
import '../../data/settings/app_settings.dart';
import '../../state/providers.dart';
import '../../state/streaks.dart';

const _milestones = [3, 7, 30, 50, 100, 180, 365];
const _pending = Color(0xFFE58A36);
const _lost = Color(0xFFB94A48);

class StreakScreen extends ConsumerStatefulWidget {
  const StreakScreen({super.key, this.onSeeHistory});

  final VoidCallback? onSeeHistory;

  @override
  ConsumerState<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends ConsumerState<StreakScreen> {
  final _reminders = GlobalKey();
  bool _saving = false;

  Future<void> _update(
    AppSettings Function(AppSettings) change, {
    bool request = false,
  }) async {
    setState(() => _saving = true);
    try {
      if (request &&
          !await ref.read(notificationServiceProvider).requestPermissions()) {
        if (mounted) _message('Allow notifications in Android settings.');
        return;
      }
      if (!mounted) return;
      await ref
          .read(settingsProvider.notifier)
          .update(change(ref.read(settingsProvider)));
    } catch (_) {
      if (mounted) _message('Could not update reminders. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final date = ref.watch(streakDateProvider);
    final settings = ref.watch(settingsProvider);
    final tahajjud = ref.watch(tahajjudStreakProvider).value;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Streaks', style: AppText.title),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Go to reminder settings',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {
              final target = _reminders.currentContext;
              if (target != null) {
                Scrollable.ensureVisible(
                  target,
                  duration: const Duration(milliseconds: 350),
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ref
            .watch(streaksProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(streaksProvider),
                  child: const Text('Retry loading streaks'),
                ),
              ),
              data: (items) {
                final prayers = items.take(5).toList();
                final quran = items.firstWhere((item) => item.id == 'quran');
                final all = items.last;
                final best = [
                  ...items,
                  ?tahajjud,
                ].fold(0, (best, item) => item.best > best ? item.best : best);
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Hero(streak: all, prayers: prayers),
                          const SizedBox(height: 12),
                          _TodayProgress(prayers: prayers),
                          const SizedBox(height: 10),
                          _Calendars(date: date, streak: all),
                          const SizedBox(height: 24),
                          _Section(
                            'YOUR ROUTINE',
                            'Daily Prayers',
                            trailing: TextButton(
                              onPressed: widget.onSeeHistory ??
                                  () => context.go('/?tab=calendar'),
                              child: const Text('See history'),
                            ),
                          ),
                          for (final streak in [...prayers, ?tahajjud]) ...[
                            const SizedBox(height: 8),
                            _PrayerCard(
                              streak: streak,
                              onTap: () => _openDetails(streak, date),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _Recitation(streak: quran),
                          const SizedBox(height: 24),
                          _Section(
                            'YOUR JOURNEY',
                            'Milestones',
                            trailing: Text(
                              '${_milestones.where((days) => best >= days).length} unlocked',
                              style: AppText.caption,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _Milestones(best: best),
                          const SizedBox(height: 24),
                          KeyedSubtree(
                            key: _reminders,
                            child: const _Section(
                              'STAY CONSISTENT',
                              'Streak Reminders',
                            ),
                          ),
                          const SizedBox(height: 10),
                          _Panel(
                            child: Column(
                              children: [
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  secondary: const Icon(
                                    Icons.notifications_none_rounded,
                                  ),
                                  title: const Text(
                                    'Daily Streak Reminder',
                                    style: AppText.label,
                                  ),
                                  subtitle: const Text(
                                    'Never lose your progress',
                                    style: AppText.caption,
                                  ),
                                  value: settings.streakRemindersEnabled,
                                  onChanged: _saving
                                      ? null
                                      : (value) => _update(
                                          (s) => s.copyWith(
                                            streakRemindersEnabled: value,
                                          ),
                                          request: value,
                                        ),
                                ),
                                const Divider(),
                                const ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(Icons.schedule),
                                  title: Text(
                                    'Reminder Time',
                                    style: AppText.label,
                                  ),
                                  subtitle: Text(
                                    '30 mins before midnight deadline',
                                    style: AppText.caption,
                                  ),
                                  trailing: Text(
                                    '11:30 PM',
                                    style: AppText.label,
                                  ),
                                ),
                                const _PermissionStatus(),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _ReminderSwitch(
                                      label: 'Sound',
                                      value:
                                          settings.soundMode !=
                                          NotificationSoundMode.silent,
                                      onChanged: _saving
                                          ? null
                                          : (value) => _update(
                                              (s) => s.copyWith(
                                                soundMode: !value
                                                    ? NotificationSoundMode
                                                          .silent
                                                    : s.reminderSoundUri == null
                                                    ? NotificationSoundMode
                                                          .defaultSound
                                                    : NotificationSoundMode
                                                          .custom,
                                              ),
                                            ),
                                    ),
                                    _ReminderSwitch(
                                      label: 'Vibration',
                                      value: settings.reminderVibration,
                                      onChanged: _saving
                                          ? null
                                          : (value) => _update(
                                              (s) => s.copyWith(
                                                reminderVibration: value,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Small steps, held with intention.',
                            textAlign: TextAlign.center,
                            style: AppText.caption.copyWith(
                              color: context.onSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      ),
    );
  }

  void _openDetails(WorshipStreak streak, DateTime date) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(streak.label, style: AppText.title),
              const SizedBox(height: 12),
              Text(
                '${streak.current} days · Personal best: ${streak.best} days',
              ),
              const SizedBox(height: 16),
              _Calendars(date: date, streak: streak),
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.border, this.padding = 14});
  final Widget child;
  final Color? border;
  final double padding;

  @override
  Widget build(BuildContext context) => Material(
    color: context.scheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: BorderSide(color: border ?? context.hairline),
    ),
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.eyebrow, this.title, {this.trailing});
  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              style: AppText.eyebrow.copyWith(
                color: context.onSoft,
                fontSize: 9,
              ),
            ),
            const SizedBox(height: 5),
            Text(title, style: AppText.heading),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.streak, required this.prayers});
  final WorshipStreak streak;
  final List<WorshipStreak> prayers;

  @override
  Widget build(BuildContext context) {
    final remaining = prayers
        .where((prayer) => !prayer.completedToday)
        .toList();
    final status = streak.completedToday
        ? 'Completed today'
        : streak.current > 0
        ? 'Streak at Risk · Ends at 12:00 AM'
        : 'Ready to start';
    final message = remaining.isEmpty
        ? 'You completed all five prayers today!'
        : remaining.length == 1
        ? 'Complete ${remaining.single.label} to lock in today!'
        : 'Complete your remaining prayers to lock in today!';
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.emeraldDark, AppColors.emerald],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -25,
              right: -15,
              width: 180,
              height: 150,
              child: CustomPaint(
                painter: IslamicPatternPainter(
                  color: Colors.white,
                  tile: 32,
                  opacity: .09,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const _IconTile(
                          Icons.inventory_2_outlined,
                          AppColors.goldSoft,
                          AppColors.emeraldDark,
                          size: 35,
                        ),
                        const SizedBox(width: 9),
                        const Expanded(
                          child: Text(
                            'All Five Prayers',
                            style: AppText.heading,
                          ),
                        ),
                        _Badge(
                          'Today',
                          Colors.white.withValues(alpha: .12),
                          Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${streak.current}',
                            style: AppText.displayNum,
                          ),
                          TextSpan(
                            text: streak.current == 1 ? '  Day' : '  Days',
                            style: AppText.heading,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Badge(
                      '✧  Personal Best: ${streak.best} days',
                      AppColors.goldSoft,
                      AppColors.emeraldDark,
                    ),
                    const SizedBox(height: 6),
                    _Badge(
                      status,
                      streak.current > 0 && !streak.completedToday
                          ? const Color(0xFF795710)
                          : AppColors.emeraldLight,
                      Colors.white,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      style: AppText.body.copyWith(
                        color: AppColors.darkInk,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.background, this.foreground);
  final String text;
  final Color background, foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Text(
        text,
        style: AppText.caption.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _IconTile extends StatelessWidget {
  const _IconTile(this.icon, this.bg, this.fg, {this.size = 42});
  final IconData icon;
  final Color bg, fg;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: fg, size: size * .48),
  );
}

class _TodayProgress extends StatelessWidget {
  const _TodayProgress({required this.prayers});
  final List<WorshipStreak> prayers;

  @override
  Widget build(BuildContext context) => _Panel(
    child: Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text("Today's Progress", style: AppText.heading),
            ),
            _Badge(
              '${prayers.where((p) => p.completedToday).length}/5 Completed',
              AppColors.emeraldLight.withValues(alpha: .12),
              context.isDark ? AppColors.sage : AppColors.emerald,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Stack(
          children: [
            Positioned(
              top: 16,
              left: 20,
              right: 20,
              child: Divider(height: 1, color: context.hairline),
            ),
            Row(
              children: [
                for (final p in prayers)
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          width: 33,
                          height: 33,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.completedToday
                                ? AppColors.emeraldLight
                                : context.scheme.surface,
                            border: Border.all(
                              color: p.completedToday
                                  ? AppColors.emeraldLight
                                  : _pending,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            p.completedToday
                                ? Icons.check
                                : Icons.fiber_manual_record,
                            size: p.completedToday ? 14 : 9,
                            color: p.completedToday ? Colors.white : _pending,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          p.label,
                          style: AppText.caption.copyWith(
                            color: context.onSoft,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}

class _Calendars extends StatelessWidget {
  const _Calendars({required this.date, required this.streak});
  final DateTime date;
  final WorshipStreak streak;

  DateTime _day(int offset) =>
      DateTime(date.year, date.month, date.day + offset);
  bool _done(DateTime day) => streak.completedDates.contains(DateKey.of(day));

  @override
  Widget build(BuildContext context) {
    final week = List.generate(7, (index) => _day(index + 1 - date.weekday));
    final elapsed = week.where((day) => !day.isAfter(date)).toList();
    final percent = (100 * elapsed.where(_done).length / elapsed.length)
        .round();
    final month = List.generate(
      DateTime(date.year, date.month + 1, 0).day,
      (index) => DateTime(date.year, date.month, index + 1),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Panel(
            padding: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Weekly Streak', style: AppText.label),
                    ),
                    Text(
                      '$percent%',
                      style: AppText.caption.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${DateFormat.MMMd().format(week.first)}–${week.last.day}',
                  style: AppText.caption.copyWith(
                    color: context.onSoft,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final day in week)
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              DateFormat.E().format(day)[0],
                              style: AppText.caption.copyWith(fontSize: 8),
                            ),
                            const SizedBox(height: 4),
                            _DayMark(day: day, today: date, done: _done(day)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Panel(
            padding: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat.MMMM().format(date),
                        style: AppText.label,
                      ),
                    ),
                    Text(
                      '${streak.best} day best',
                      style: AppText.caption.copyWith(fontSize: 9),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Consistency',
                  style: AppText.caption.copyWith(
                    color: context.onSoft,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 9),
                GridView.count(
                  crossAxisCount: 11,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 3,
                  mainAxisSpacing: 3,
                  children: [
                    for (final day in month)
                      Tooltip(
                        message:
                            '${DateFormat.MMMd().format(day)} · ${_done(day)
                                ? 'Completed'
                                : day.isAfter(date)
                                ? 'Upcoming'
                                : 'Incomplete'}',
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: _done(day)
                                ? AppColors.emeraldLight
                                : AppColors.emeraldLight.withValues(
                                    alpha: day.isAfter(date) ? .10 : .24,
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayMark extends StatelessWidget {
  const _DayMark({required this.day, required this.today, required this.done});
  final DateTime day, today;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final pending = day == today && !done;
    final future = day.isAfter(today);
    return Container(
      width: 15,
      height: 15,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: pending ? Border.all(color: _pending) : null,
        color: done
            ? AppColors.emeraldLight
            : future || pending
            ? context.altSurface
            : AppColors.notPrayed,
      ),
      child: done
          ? const Icon(Icons.check, size: 9, color: Colors.white)
          : future || pending
          ? null
          : const Icon(Icons.remove, size: 8, color: Colors.white),
    );
  }
}

class _PrayerCard extends StatelessWidget {
  const _PrayerCard({required this.streak, required this.onTap});
  final WorshipStreak streak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final milestone =
        streak.completedToday && _milestones.contains(streak.current);
    final lost = streak.current == 0 && streak.best > 0;
    final newHabit = streak.best == 0;
    final (icon, accent, status, message) = switch ((
      milestone,
      streak.completedToday,
      lost,
      newHabit,
    )) {
      (true, _, _, _) => (
        Icons.emoji_events_outlined,
        AppColors.goldSoft,
        'Milestone reached',
        '${streak.current}-day milestone achieved!',
      ),
      (_, true, _, _) => (
        Icons.check,
        AppColors.emeraldLight,
        'Completed today',
        'Keep growing!',
      ),
      (_, _, true, _) => (
        Icons.heart_broken_outlined,
        _lost,
        'Streak lost',
        'Start again today',
      ),
      (_, _, _, true) => (
        Icons.spa_outlined,
        AppColors.unrecorded,
        'Not started',
        'Start today',
      ),
      _ => (
        Icons.local_fire_department_outlined,
        _pending,
        'Pending today',
        'Keep it going today',
      ),
    };
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: _Panel(
          border: milestone
              ? AppColors.gold
              : lost
              ? _lost.withValues(alpha: .4)
              : null,
          child: Row(
            children: [
              _IconTile(
                icon,
                accent,
                milestone || newHabit ? AppColors.ink : Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(streak.label, style: AppText.heading),
                    const SizedBox(height: 3),
                    Text(status, style: AppText.label.copyWith(fontSize: 11)),
                    const SizedBox(height: 3),
                    Text(
                      message,
                      style: AppText.caption.copyWith(
                        color: context.onSoft,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${streak.current}',
                          style: AppText.title.copyWith(fontSize: 21),
                        ),
                        TextSpan(
                          text: streak.current == 1 ? ' day' : ' days',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    newHabit ? 'New habit' : 'Best ${streak.best}d',
                    style: AppText.caption.copyWith(
                      color: context.onSoft,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, size: 18, color: context.onSoft),
            ],
          ),
        ),
      ),
    );
  }
}

class _Recitation extends StatelessWidget {
  const _Recitation({required this.streak});
  final WorshipStreak streak;

  @override
  Widget build(BuildContext context) => _Panel(
    border: AppColors.gold.withValues(alpha: .55),
    padding: 17,
    child: Row(
      children: [
        const _IconTile(
          Icons.menu_book_outlined,
          AppColors.goldSoft,
          AppColors.emeraldDark,
          size: 46,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DAILY RECITATION',
                style: AppText.eyebrow.copyWith(
                  color: context.onSoft,
                  fontSize: 9,
                ),
              ),
              const SizedBox(height: 5),
              const Text('Quran Recitation', style: AppText.heading),
              const SizedBox(height: 5),
              Text(
                streak.completedToday
                    ? '✓  Completed today · Beautiful work'
                    : 'Recitation pending today',
                style: AppText.caption.copyWith(color: context.onSoft),
              ),
            ],
          ),
        ),
        Column(
          children: [
            Text(
              '${streak.current}',
              style: AppText.displayNum.copyWith(
                fontSize: 33,
                color: context.isDark ? AppColors.goldSoft : AppColors.emerald,
              ),
            ),
            Text(streak.current == 1 ? 'day' : 'days', style: AppText.caption),
            Text(
              'Best: ${streak.best}',
              style: AppText.caption.copyWith(color: context.onSoft),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Milestones extends StatelessWidget {
  const _Milestones({required this.best});
  final int best;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final days in _milestones)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _Panel(
              padding: 10,
              border: best >= days ? AppColors.gold : null,
              child: SizedBox(
                width: 53,
                child: Column(
                  children: [
                    _IconTile(
                      best >= days
                          ? Icons.emoji_events_outlined
                          : Icons.lock_outline,
                      best >= days ? AppColors.goldSoft : context.altSurface,
                      best >= days ? AppColors.emeraldDark : context.onSoft,
                      size: 34,
                    ),
                    const SizedBox(height: 6),
                    Text('$days', style: AppText.label),
                    Text(
                      'Days',
                      style: AppText.caption.copyWith(
                        color: context.onSoft,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _PermissionStatus extends ConsumerWidget {
  const _PermissionStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) => FutureBuilder<bool>(
    future: ref.read(notificationServiceProvider).notificationsEnabled(),
    builder: (context, snapshot) {
      final allowed = snapshot.data;
      if (allowed == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: _Badge(
            allowed
                ? '✓  Notification permission allowed'
                : 'Notification permission required',
            AppColors.emeraldLight.withValues(alpha: .1),
            context.isDark ? AppColors.sage : AppColors.emerald,
          ),
        ),
      );
    },
  );
}

class _ReminderSwitch extends StatelessWidget {
  const _ReminderSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.altSurface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppText.caption),
          Semantics(
            label: label,
            child: Switch(value: value, onChanged: onChanged),
          ),
        ],
      ),
    ),
  );
}
