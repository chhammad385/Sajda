import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/constants.dart';
import '../../core/date_key.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/day_records.dart';
import '../../services/prayer_time_service.dart';
import '../../state/providers.dart';
import '../widgets/prayer_tile.dart';
import '../widgets/tracker_sheets.dart';
import '../widgets/ui.dart';
import 'streak_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _ticker;
  Duration _remaining = Duration.zero;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _tick() {
    final settings = ref.read(settingsProvider);
    if (!settings.hasLocation) return;
    final current = ref.read(currentPrayerProvider);
    if (current == null) return;
    final loc = _loc(settings.timezone);
    final now = tz.TZDateTime.now(loc);
    // Countdown + progress describe the CURRENT prayer's window.
    final total = current.end.difference(current.start).inSeconds;
    final elapsed = now.difference(current.start).inSeconds;
    if (mounted) {
      setState(() {
        _remaining = current.end.difference(now);
        _progress = total <= 0 ? 0 : (elapsed / total).clamp(0.0, 1.0);
      });
    }
  }

  tz.Location _loc(String id) {
    try {
      return tz.getLocation(id);
    } catch (_) {
      return tz.getLocation('UTC');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final todayKey = DateKey.of(tz.TZDateTime.now(_loc(settings.timezone)));
    final dayAsync = ref.watch(dayRecordsProvider(todayKey));
    final next = ref.watch(nextPrayerProvider);
    final current = ref.watch(currentPrayerProvider);
    final times = ref.watch(prayerTimesProvider(todayKey));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.emerald,
          onRefresh: () async => ref.invalidate(dayRecordsProvider(todayKey)),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            children: [
              _Header(
                location: settings.hasLocation
                    ? settings.locationLabel
                    : 'No location set',
                onSettings: () => context.go('/?tab=settings'),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (!settings.hasLocation)
                _NoLocationCard(onTap: () => context.push('/settings/location'))
              else
                _PrayerHero(
                  current: current,
                  next: next,
                  remaining: _remaining,
                  progress: _progress,
                  location: settings.locationLabel,
                ),
              const SizedBox(height: AppSpacing.lg),
              dayAsync.when(
                loading: () => const _SkeletonCard(height: 230),
                error: (e, _) =>
                    SectionCard(title: "Today's prayers", child: Text('$e')),
                data: (day) =>
                    _PrayerSchedule(day: day, todayKey: todayKey, times: times),
              ),
              const SizedBox(height: AppSpacing.lg),
              dayAsync.maybeWhen(
                data: (day) => _WorshipRow(day: day, todayKey: todayKey),
                orElse: () => const _SkeletonCard(height: 120),
              ),
              const SizedBox(height: AppSpacing.md),
              _ReportShortcut(onTap: () => context.go('/?tab=reports')),
              const SizedBox(height: AppSpacing.md),
              const StreakCard(),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  final String location;
  final VoidCallback onSettings;
  const _Header({required this.location, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const SajdaMark(size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sajda',
                    style: AppText.title.copyWith(fontSize: 22, height: 1),
                  ),
                  Text(
                    'Daily worship tracker',
                    style: AppText.caption.copyWith(color: context.onSoft),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onSettings,
              icon: const Icon(Icons.tune_rounded),
              color: context.onSoft,
              tooltip: 'Settings',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Assalamu alaikum', style: AppText.display.copyWith(fontSize: 28)),
        const SizedBox(height: 2),
        Row(
          children: [
            Text(
              Fmt.fullDate(DateTime.now()),
              style: AppText.body.copyWith(color: context.onSoft),
            ),
            Text('  ·  ', style: TextStyle(color: context.onSoft)),
            Icon(Icons.location_on_outlined, size: 14, color: AppColors.gold),
            const SizedBox(width: 2),
            Flexible(
              child: Text(
                location,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: context.onSoft),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PrayerHero extends StatelessWidget {
  final CurrentPrayerInfo? current;
  final NextPrayerInfo? next;
  final Duration remaining;
  final double progress;
  final String location;
  const _PrayerHero({
    required this.current,
    required this.next,
    required this.remaining,
    required this.progress,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    final c = current;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.emerald, AppColors.emeraldDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero),
        boxShadow: [
          BoxShadow(
            color: AppColors.emeraldDark.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: c == null
          ? const SizedBox(
              height: 96,
              child: Center(
                child: Text(
                  'Calculating prayer times…',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'CURRENT PRAYER',
                      style: AppText.eyebrow.copyWith(
                        color: AppColors.goldSoft,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.location_on,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 3),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Text(
                        location,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                // Current prayer name + its time window.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        c.prayer.label,
                        style: AppText.display.copyWith(
                          color: Colors.white,
                          fontSize: 38,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        '${Fmt.time(c.start.toLocal())} – ${Fmt.time(c.end.toLocal())}',
                        style: AppText.label.copyWith(
                          color: AppColors.goldSoft,
                          fontFeatures: AppText.num.fontFeatures,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Ends at ${Fmt.time(c.end.toLocal())}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                    fontFeatures: AppText.num.fontFeatures,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // Progress through the current prayer window.
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.goldSoft,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.smd),
                Row(
                  children: [
                    const Icon(
                      Icons.hourglass_bottom_rounded,
                      color: Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Ends in ${Fmt.countdown(remaining)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppText.num.fontFeatures,
                      ),
                    ),
                  ],
                ),
                if (next != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  const SizedBox(height: AppSpacing.smd),
                  Row(
                    children: [
                      Icon(
                        Icons.east_rounded,
                        size: 15,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Next',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        next!.prayer.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Fmt.time(next!.time.toLocal()),
                        style: AppText.label.copyWith(
                          color: AppColors.goldSoft,
                          fontFeatures: AppText.num.fontFeatures,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _PrayerSchedule extends ConsumerWidget {
  final DayRecords day;
  final String todayKey;
  final DailyPrayerTimes? times;
  const _PrayerSchedule({
    required this.day,
    required this.todayKey,
    required this.times,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          eyebrow: 'Today',
          title: 'Daily prayers',
          action: _ProgressChip(
            prayed: day.prayedCount,
            recorded: day.recordedPrayerCount,
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                for (var i = 0; i < PrayerName.values.length; i++) ...[
                  PrayerTile(
                    prayer: PrayerName.values[i],
                    record: day.prayer(PrayerName.values[i]),
                    timeLabel: times == null
                        ? null
                        : Fmt.time(
                            times!.startOf(PrayerName.values[i]).toLocal(),
                          ),
                    onTap: () => showPrayerEditor(
                      context,
                      ref,
                      dateKey: todayKey,
                      prayer: PrayerName.values[i],
                      existing: day.prayer(PrayerName.values[i]),
                    ),
                  ),
                  if (i < PrayerName.values.length - 1)
                    Divider(height: 1, color: context.hairline),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Small summary chip: prayed / recorded with a mini segmented bar.
class _ProgressChip extends StatelessWidget {
  final int prayed;
  final int recorded;
  const _ProgressChip({required this.prayed, required this.recorded});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < 5; i++)
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < prayed
                  ? AppColors.prayed
                  : (i < recorded ? AppColors.notPrayed : Colors.transparent),
              border: i >= recorded
                  ? Border.all(color: AppColors.unrecorded, width: 1.2)
                  : null,
            ),
          ),
        const SizedBox(width: 6),
        Text(
          '$prayed/5',
          style: AppText.label.copyWith(
            color: AppColors.prayed,
            fontFeatures: AppText.num.fontFeatures,
          ),
        ),
      ],
    );
  }
}

class _WorshipRow extends ConsumerWidget {
  final DayRecords day;
  final String todayKey;
  const _WorshipRow({required this.day, required this.todayKey});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = day.quran;
    final t = day.tahajjud;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _WorshipTile(
              title: 'Quran',
              subtitle: q == null
                  ? 'Tap to record'
                  : (q.completed
                        ? [
                            'Completed',
                            if (q.pages != null) '${q.pages}p',
                            if (q.minutes != null) '${q.minutes}m',
                          ].join(' · ')
                        : 'Not completed'),
              icon: Icons.menu_book_rounded,
              state: q == null
                  ? _TileState.unrecorded
                  : (q.completed ? _TileState.done : _TileState.not),
              onTap: () =>
                  showQuranEditor(context, ref, dateKey: todayKey, existing: q),
            ),
          ),
          const SizedBox(width: AppSpacing.smd),
          Expanded(
            child: _WorshipTile(
              title: 'Tahajjud',
              subtitle: t == null
                  ? 'Tap to record'
                  : (t.completed
                        ? [
                            'Completed',
                            if (t.minutes != null) '${t.minutes}m',
                          ].join(' · ')
                        : 'Not completed'),
              icon: Icons.nightlight_round,
              state: t == null
                  ? _TileState.unrecorded
                  : (t.completed ? _TileState.done : _TileState.not),
              onTap: () => showTahajjudEditor(
                context,
                ref,
                dateKey: todayKey,
                existing: t,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _TileState { done, not, unrecorded }

class _WorshipTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final _TileState state;
  final VoidCallback onTap;
  const _WorshipTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.state,
    required this.onTap,
  });

  Color get _accent => switch (state) {
    _TileState.done => AppColors.prayed,
    _TileState.not => AppColors.notPrayed,
    _TileState.unrecorded => AppColors.unrecorded,
  };

  IconData get _statusIcon => switch (state) {
    _TileState.done => Icons.check_circle,
    _TileState.not => Icons.remove_circle_outline,
    _TileState.unrecorded => Icons.add_circle_outline,
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(icon, size: 20, color: _accent),
                  ),
                  const Spacer(),
                  Icon(_statusIcon, size: 18, color: _accent),
                ],
              ),
              const SizedBox(height: AppSpacing.smd),
              Text(title, style: AppText.heading),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: context.onSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportShortcut extends StatelessWidget {
  final VoidCallback onTap;
  const _ReportShortcut({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("This month's report", style: AppText.bodyStrong),
                    Text(
                      'Prayer, Quran & Tahajjud summary',
                      style: AppText.caption.copyWith(color: context.onSoft),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: context.onSoft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoLocationCard extends StatelessWidget {
  final VoidCallback onTap;
  const _NoLocationCard({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.emerald, AppColors.emeraldDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.explore_outlined, color: AppColors.goldSoft),
          const SizedBox(height: AppSpacing.smd),
          Text(
            'Set your location',
            style: AppText.title.copyWith(color: Colors.white, fontSize: 22),
          ),
          const SizedBox(height: 6),
          Text(
            'Prayer times are calculated locally from your location. Grant access or enter it manually to see today\'s timetable.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.emeraldDark,
            ),
            onPressed: onTap,
            icon: const Icon(Icons.location_on_rounded),
            label: const Text('Set location'),
          ),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  final double height;
  const _SkeletonCard({required this.height});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: context.altSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
