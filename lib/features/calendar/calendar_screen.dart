import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/date_key.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/day_records.dart';
import '../../data/models/prayer_record.dart';
import '../../state/providers.dart';
import '../../state/reports.dart';
import '../widgets/ui.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  late DateTime _selected = DateTime.now();

  void _shift(int months) {
    setState(() => _month = DateTime(_month.year, _month.month + months, 1));
  }

  @override
  Widget build(BuildContext context) {
    final query = ReportQuery(ReportPeriod.month, _month);
    final reportAsync = ref.watch(reportProvider(query));
    final selectedKey = DateKey.of(_selected);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xl),
          children: [
            Text('Calendar', style: AppText.title),
            const SizedBox(height: AppSpacing.md),
            _MonthHeader(
              month: _month,
              onPrev: () => _shift(-1),
              onNext: () => _shift(1),
            ),
            const SizedBox(height: AppSpacing.md),
            reportAsync.when(
              loading: () => const SizedBox(
                  height: 320,
                  child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Text('Error: $e'),
              data: (bundle) => _MonthGrid(
                month: _month,
                selected: _selected,
                completion: bundle.dayCompletion,
                onTapDay: (date) => setState(() => _selected = date),
              ),
            ),
            const SizedBox(height: AppSpacing.smd),
            const _Legend(),
            const SizedBox(height: AppSpacing.lg),
            _SelectedDay(dateKey: selectedKey),
            const SizedBox(height: AppSpacing.md),
            const InfoNote(
                'Tap any day — including past days — to review it, then open it to edit. Future dates are never shown as missed.'),
          ],
        ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  const _MonthHeader(
      {required this.month, required this.onPrev, required this.onNext});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _navBtn(context, Icons.chevron_left_rounded, onPrev),
        Expanded(
          child: Column(
            children: [
              Text('MONTH',
                  style: AppText.eyebrow.copyWith(color: AppColors.gold)),
              Text(Fmt.monthYear(month),
                  style: AppText.heading.copyWith(fontSize: 19)),
            ],
          ),
        ),
        _navBtn(context, Icons.chevron_right_rounded, onNext),
      ],
    );
  }

  Widget _navBtn(BuildContext context, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: context.altSurface,
          shape: BoxShape.circle,
          border: Border.all(color: context.hairline),
        ),
        child: Icon(icon, color: context.scheme.onSurface),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime selected;
  final Map<String, DayCompletion> completion;
  final ValueChanged<DateTime> onTapDay;
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.completion,
    required this.onTapDay,
  });

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateKey.daysInMonth(month.year, month.month);
    final leading = first.weekday - DateTime.monday;
    final todayKey = DateKey.today();
    final selectedKey = DateKey.of(selected);
    const weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.smd),
        child: Column(
          children: [
            Row(
              children: [
                for (final w in weekdayLabels)
                  Expanded(
                    child: Center(
                      child: Text(w,
                          style: AppText.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: context.onSoft)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 0.82,
              ),
              itemCount: leading + daysInMonth,
              itemBuilder: (context, i) {
                if (i < leading) return const SizedBox.shrink();
                final day = i - leading + 1;
                final date = DateTime(month.year, month.month, day);
                final key = DateKey.of(date);
                return _DayCell(
                  day: day,
                  completion: completion[key] ?? DayCompletion.unrecorded,
                  isToday: key == todayKey,
                  isSelected: key == selectedKey,
                  isFuture: DateKey.isFuture(key),
                  onTap: () => onTapDay(date),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final DayCompletion completion;
  final bool isToday;
  final bool isSelected;
  final bool isFuture;
  final VoidCallback onTap;
  const _DayCell({
    required this.day,
    required this.completion,
    required this.isToday,
    required this.isSelected,
    required this.isFuture,
    required this.onTap,
  });

  Color get _dot => switch (completion) {
        DayCompletion.complete => AppColors.prayed,
        DayCompletion.partial => AppColors.gold,
        DayCompletion.unrecorded => AppColors.unrecorded,
      };

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isSelected ? AppColors.emerald : Colors.transparent,
          border: isToday && !isSelected
              ? Border.all(color: AppColors.emerald, width: 1.4)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day',
                style: AppText.body.copyWith(
                  fontSize: 14,
                  fontWeight: isToday || isSelected
                      ? FontWeight.w800
                      : FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : (isFuture ? context.onSoft.withValues(alpha: 0.5) : null),
                  fontFeatures: AppText.num.fontFeatures,
                )),
            const SizedBox(height: 3),
            StatusDot(
              isSelected ? AppColors.goldSoft : _dot,
              size: 6,
              hollow: completion == DayCompletion.unrecorded && !isSelected,
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedDay extends ConsumerWidget {
  final String dateKey;
  const _SelectedDay({required this.dateKey});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(dayRecordsProvider(dateKey));
    final date = DateKey.parse(dateKey);
    return async.when(
      loading: () => const SizedBox(
          height: 120, child: Center(child: CircularProgressIndicator())),
      error: (e, _) => Text('$e'),
      data: (day) => Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(DateKey.isToday(dateKey) ? 'Today' : Fmt.weekday(date),
                            style: AppText.eyebrow
                                .copyWith(color: AppColors.gold)),
                        Text(Fmt.mediumDate(date), style: AppText.heading),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10)),
                    onPressed: () => context.push('/day/$dateKey'),
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('Open'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final p in PrayerName.values)
                    _MiniPrayer(label: p.label, record: day.prayer(p)),
                ],
              ),
              const Divider(height: AppSpacing.lg + 8),
              Row(
                children: [
                  Expanded(
                    child: _MiniStatus(
                      icon: Icons.menu_book_rounded,
                      label: 'Quran',
                      value: day.quran == null
                          ? 'Unrecorded'
                          : (day.quran!.completed ? 'Completed' : 'Not completed'),
                      done: day.quran?.completed,
                    ),
                  ),
                  Expanded(
                    child: _MiniStatus(
                      icon: Icons.nightlight_round,
                      label: 'Tahajjud',
                      value: day.tahajjud == null
                          ? 'Unrecorded'
                          : (day.tahajjud!.completed
                              ? 'Completed'
                              : 'Not completed'),
                      done: day.tahajjud?.completed,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniPrayer extends StatelessWidget {
  final String label;
  final PrayerRecord? record;
  const _MiniPrayer({required this.label, required this.record});
  @override
  Widget build(BuildContext context) {
    final Color c;
    final IconData icon;
    if (record == null) {
      c = AppColors.unrecorded;
      icon = Icons.remove;
    } else if (record!.isPrayed) {
      c = AppColors.prayed;
      icon = Icons.check_rounded;
    } else {
      c = AppColors.notPrayed;
      icon = Icons.close_rounded;
    }
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.13),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: c),
        ),
        const SizedBox(height: 4),
        Text(label.substring(0, 3),
            style: AppText.caption.copyWith(color: context.onSoft)),
      ],
    );
  }
}

class _MiniStatus extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool? done;
  const _MiniStatus(
      {required this.icon,
      required this.label,
      required this.value,
      required this.done});
  @override
  Widget build(BuildContext context) {
    final c = done == null
        ? AppColors.unrecorded
        : (done! ? AppColors.prayed : AppColors.notPrayed);
    return Row(
      children: [
        Icon(icon, size: 18, color: c),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.caption.copyWith(color: context.onSoft)),
            Text(value, style: AppText.label),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: const [
        _LegendItem(AppColors.prayed, 'All 5 recorded'),
        _LegendItem(AppColors.gold, 'Partial'),
        _LegendItem(AppColors.unrecorded, 'Unrecorded', hollow: true),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool hollow;
  const _LegendItem(this.color, this.label, {this.hollow = false});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StatusDot(color, hollow: hollow, size: 9),
        const SizedBox(width: 6),
        Text(label, style: AppText.caption.copyWith(color: context.onSoft)),
      ],
    );
  }
}
