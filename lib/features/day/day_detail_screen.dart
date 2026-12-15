import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/date_key.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/providers.dart';
import '../widgets/prayer_tile.dart';
import '../widgets/tracker_sheets.dart';
import '../widgets/ui.dart';

class DayDetailScreen extends ConsumerWidget {
  final String dateKey;
  const DayDetailScreen({super.key, required this.dateKey});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = DateKey.parse(dateKey);
    final dayAsync = ref.watch(dayRecordsProvider(dateKey));
    final times = ref.watch(prayerTimesProvider(dateKey));
    final isFuture = DateKey.isFuture(dateKey);

    return Scaffold(
      appBar: AppBar(
        title: Text(DateKey.isToday(dateKey)
            ? 'Today'
            : Fmt.mediumDate(date)),
      ),
      body: SafeArea(
        child: dayAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (day) => ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (isFuture)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.md),
                  child: SectionCard(
                    child: InfoNote(
                        'This date is in the future. You can still view calculated times, but future dates are excluded from statistics.'),
                  ),
                ),
              SectionCard(
                title: 'Obligatory prayers',
                trailing: Text('${day.prayedCount}/5 prayed',
                    style: const TextStyle(
                        color: AppColors.prayed, fontWeight: FontWeight.w700)),
                child: Column(
                  children: [
                    for (final p in PrayerName.values)
                      PrayerTile(
                        prayer: p,
                        record: day.prayer(p),
                        timeLabel: times == null
                            ? null
                            : Fmt.time(times.startOf(p).toLocal()),
                        onTap: () => showPrayerEditor(context, ref,
                            dateKey: dateKey,
                            prayer: p,
                            existing: day.prayer(p)),
                      ),
                    if (day.unrecordedPrayerCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: InfoNote(
                            '${day.unrecordedPrayerCount} unrecorded - unrecorded prayers are shown separately in reports and never counted as missed.'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SectionCard(
                title: 'Quran recitation',
                trailing: _editBtn(() => showQuranEditor(context, ref,
                    dateKey: dateKey, existing: day.quran)),
                child: day.quran == null
                    ? const Text('Unrecorded')
                    : Row(
                        children: [
                          StatusBadge(
                              day.quran!.completed
                                  ? 'Completed'
                                  : 'Not completed',
                              day.quran!.completed
                                  ? AppColors.prayed
                                  : AppColors.notPrayed),
                          const SizedBox(width: 8),
                          if (day.quran!.pages != null)
                            Text('${day.quran!.pages} pages  '),
                          if (day.quran!.minutes != null)
                            Text('${day.quran!.minutes} min'),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.md),
              SectionCard(
                title: 'Tahajjud',
                trailing: _editBtn(() => showTahajjudEditor(context, ref,
                    dateKey: dateKey, existing: day.tahajjud)),
                child: day.tahajjud == null
                    ? const Text('Unrecorded')
                    : Row(
                        children: [
                          StatusBadge(
                              day.tahajjud!.completed
                                  ? 'Completed'
                                  : 'Not completed',
                              day.tahajjud!.completed
                                  ? AppColors.prayed
                                  : AppColors.notPrayed),
                          const SizedBox(width: 8),
                          if (day.tahajjud!.minutes != null)
                            Text('${day.tahajjud!.minutes} min'),
                        ],
                      ),
              ),
              if (times != null) ...[
                const SizedBox(height: AppSpacing.md),
                SectionCard(
                  title: 'Calculated times',
                  child: Column(
                    children: [
                      for (final p in PrayerName.values)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(p.label),
                              Text(Fmt.time(times.startOf(p).toLocal()),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      const Divider(),
                      const InfoNote(
                          'Times follow your selected calculation method and any manual adjustments. They may differ from your local mosque timetable.'),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _editBtn(VoidCallback onTap) =>
      TextButton.icon(onPressed: onTap, icon: const Icon(Icons.edit, size: 16), label: const Text('Edit'));
}
