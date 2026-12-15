import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../analytics/stats_calculator.dart';
import '../../core/constants.dart';
import '../../core/date_key.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/reports.dart';
import '../widgets/ui.dart';

class _MultiSelectCalendar extends StatefulWidget {
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback? onClear;
  const _MultiSelectCalendar({
    required this.selected,
    required this.onToggle,
    required this.onClear,
  });
  @override
  State<_MultiSelectCalendar> createState() => _MultiSelectCalendarState();
}

class _MultiSelectCalendarState extends State<_MultiSelectCalendar> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  void _shift(int m) =>
      setState(() => _month = DateTime(_month.year, _month.month + m, 1));

  @override
  Widget build(BuildContext context) {
    final first = DateTime(_month.year, _month.month, 1);
    final days = DateKey.daysInMonth(_month.year, _month.month);
    final leading = first.weekday - DateTime.monday;
    final todayKey = DateKey.today();
    const wd = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_left_rounded)),
                Expanded(
                  child: Text(Fmt.monthYear(_month),
                      textAlign: TextAlign.center,
                      style: AppText.heading.copyWith(fontSize: 17)),
                ),
                IconButton(
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_right_rounded)),
              ],
            ),
            Row(
              children: [
                for (final w in wd)
                  Expanded(
                    child: Center(
                      child: Text(w,
                          style: AppText.caption
                              .copyWith(fontWeight: FontWeight.w700, color: context.onSoft)),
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
                childAspectRatio: 1,
              ),
              itemCount: leading + days,
              itemBuilder: (context, i) {
                if (i < leading) return const SizedBox.shrink();
                final day = i - leading + 1;
                final key = DateKey.of(DateTime(_month.year, _month.month, day));
                final isFuture = DateKey.isFuture(key);
                final isSelected = widget.selected.contains(key);
                return _PickCell(
                  day: day,
                  isSelected: isSelected,
                  isToday: key == todayKey,
                  isFuture: isFuture,
                  onTap: isFuture ? null : () => widget.onToggle(key),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(Icons.touch_app_outlined, size: 16, color: context.onSoft),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('${widget.selected.length} day(s) selected',
                      style: AppText.label.copyWith(color: context.onSoft)),
                ),
                if (widget.onClear != null)
                  TextButton(
                      onPressed: widget.onClear, child: const Text('Clear')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PickCell extends StatelessWidget {
  final int day;
  final bool isSelected;
  final bool isToday;
  final bool isFuture;
  final VoidCallback? onTap;
  const _PickCell({
    required this.day,
    required this.isSelected,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? AppColors.emerald : Colors.transparent,
          border: isToday && !isSelected
              ? Border.all(color: AppColors.emerald, width: 1.3)
              : Border.all(color: context.hairline),
        ),
        child: Center(
          child: Text('$day',
              style: AppText.body.copyWith(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isFuture
                        ? context.onSoft.withValues(alpha: 0.4)
                        : null),
                fontFeatures: AppText.num.fontFeatures,
              )),
        ),
      ),
    );
  }
}

enum _ReportMode { week, month, custom }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});
  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  _ReportMode _mode = _ReportMode.month;
  final Set<String> _custom = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xl),
          children: [
            Text('Reports', style: AppText.title),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<_ReportMode>(
              segments: const [
                ButtonSegment(value: _ReportMode.week, label: Text('Week')),
                ButtonSegment(value: _ReportMode.month, label: Text('Month')),
                ButtonSegment(value: _ReportMode.custom, label: Text('Custom')),
              ],
              selected: {_mode},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_mode == _ReportMode.custom)
              ..._customBody()
            else
              ..._periodBody(),
          ],
        ),
      ),
    );
  }

  List<Widget> _periodBody() {
    final period =
        _mode == _ReportMode.week ? ReportPeriod.week : ReportPeriod.month;
    final async = ref.watch(reportProvider(ReportQuery(period, DateTime.now())));
    return [
      async.when(
        loading: () => const Padding(
            padding: EdgeInsets.only(top: 60),
            child: Center(child: CircularProgressIndicator())),
        error: (e, _) => Text('Error: $e'),
        data: (b) => Column(
          children: [
            _CompletionHero(stats: b.prayer),
            const SizedBox(height: AppSpacing.md),
            _StatusGrid(stats: b.prayer),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(eyebrow: 'Breakdown', title: 'By prayer'),
            _PerPrayerCard(stats: b.prayer),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
                eyebrow: 'Manner', title: 'How prayers were offered'),
            _CongregationCard(stats: b.prayer),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
                eyebrow: 'Beyond fard', title: 'Quran & Tahajjud'),
            _QuranTahajjudCard(quran: b.quran, tahajjud: b.tahajjud),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(eyebrow: 'Summary', title: 'This period'),
            _InsightsCard(bundle: b),
            const SizedBox(height: AppSpacing.md),
            const InfoNote(
                'Statistics describe only the records you entered — not independently verified worship. Future dates are excluded; unrecorded prayers are shown separately, never as missed.'),
          ],
        ),
      ),
    ];
  }

  List<Widget> _customBody() {
    final sorted = _custom.toList()..sort();
    final async = ref.watch(customDatesProvider(sorted.join(',')));
    return [
      _MultiSelectCalendar(
        selected: _custom,
        onToggle: (key) => setState(() {
          _custom.contains(key) ? _custom.remove(key) : _custom.add(key);
        }),
        onClear: _custom.isEmpty ? null : () => setState(_custom.clear),
      ),
      const SizedBox(height: AppSpacing.lg),
      if (_custom.isEmpty)
        const EmptyState(
          icon: Icons.event_note_rounded,
          title: 'Pick one or more days',
          message:
              'Tap days in the calendar above to see exactly how many prayers you prayed across just those days.',
        )
      else
        async.when(
          loading: () => const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text('Error: $e'),
          data: (s) => Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    '${s.prayer.observedDays} day(s) selected · ${s.prayer.totalPossible} prayers possible',
                    style: AppText.caption.copyWith(color: context.onSoft)),
              ),
              const SizedBox(height: AppSpacing.sm),
              _CompletionHero(stats: s.prayer),
              const SizedBox(height: AppSpacing.md),
              _StatusGrid(stats: s.prayer),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(eyebrow: 'Breakdown', title: 'By prayer'),
              _PerPrayerCard(stats: s.prayer),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(
                  eyebrow: 'Manner', title: 'How prayers were offered'),
              _CongregationCard(stats: s.prayer),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(
                  eyebrow: 'Beyond fard', title: 'Quran & Tahajjud'),
              _QuranTahajjudCard(quran: s.quran, tahajjud: s.tahajjud),
              const SizedBox(height: AppSpacing.md),
              const InfoNote(
                  'Totals cover only the days you selected. Future days cannot be selected; unrecorded prayers are shown separately, never as missed.'),
            ],
          ),
        ),
    ];
  }
}

class _CompletionHero extends StatelessWidget {
  final PrayerStats stats;
  const _CompletionHero({required this.stats});
  @override
  Widget build(BuildContext context) {
    final pct = stats.recordedCompletionPercent;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.emerald, AppColors.emeraldDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            height: 92,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 92,
                  height: 92,
                  child: CircularProgressIndicator(
                    value: pct / 100,
                    strokeWidth: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.goldSoft),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text('${pct.toStringAsFixed(0)}%',
                    style: AppText.title.copyWith(
                        color: Colors.white,
                        fontSize: 24,
                        fontFeatures: AppText.num.fontFeatures)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('RECORDED COMPLETION',
                    style: AppText.eyebrow.copyWith(color: AppColors.goldSoft)),
                const SizedBox(height: 6),
                Text(
                    '${stats.prayed} of ${stats.knownStatusCount} prayers with a known status were prayed.',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        height: 1.4,
                        fontSize: 14)),
                const SizedBox(height: 6),
                Text('Unrecorded prayers are excluded from this figure.',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusGrid extends StatelessWidget {
  final PrayerStats stats;
  const _StatusGrid({required this.stats});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                    child: _cell('Prayed', stats.prayed, AppColors.prayed)),
                _vline(context),
                Expanded(
                    child:
                        _cell('Not prayed', stats.notPrayed, AppColors.notPrayed)),
                _vline(context),
                Expanded(
                    child: _cell(
                        'Unrecorded', stats.unrecorded, AppColors.unrecorded,
                        hollow: true)),
              ],
            ),
            const Divider(height: AppSpacing.lg + 4),
            Row(
              children: [
                Icon(Icons.event_available_rounded,
                    size: 16, color: context.onSoft),
                const SizedBox(width: 8),
                Text(
                    '${stats.observedDays} day(s) elapsed · ${stats.totalPossible} prayers possible',
                    style: AppText.caption.copyWith(color: context.onSoft)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _vline(BuildContext context) =>
      Container(width: 1, height: 44, color: context.hairline);

  Widget _cell(String label, int value, Color color, {bool hollow = false}) {
    return Builder(builder: (context) {
      return Column(
        children: [
          StatusDot(color, size: 9, hollow: hollow),
          const SizedBox(height: 8),
          Text('$value',
              style: AppText.title.copyWith(
                  fontSize: 24,
                  fontFeatures: AppText.num.fontFeatures)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: context.onSoft)),
        ],
      );
    });
  }
}

class _PerPrayerCard extends StatelessWidget {
  final PrayerStats stats;
  const _PerPrayerCard({required this.stats});
  @override
  Widget build(BuildContext context) {
    final double maxY =
        stats.observedDays <= 0 ? 1.0 : stats.observedDays.toDouble();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            SizedBox(
              height: 170,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppColors.emeraldDark,
                      getTooltipItem: (group, _, rod, _) {
                        final b = stats.perPrayer[PrayerName.values[group.x]]!;
                        return BarTooltipItem(
                          '${PrayerName.values[group.x].label}\n',
                          const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12),
                          children: [
                            TextSpan(
                              text:
                                  '${b.prayed} prayed · ${b.notPrayed} not · ${b.unrecorded} unrec.',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 11),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= PrayerName.values.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                                PrayerName.values[i].label.substring(0, 3),
                                style: AppText.caption
                                    .copyWith(color: context.onSoft)),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < PrayerName.values.length; i++)
                      _group(i, stats.perPrayer[PrayerName.values[i]]!),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(spacing: AppSpacing.md, runSpacing: 6, children: const [
              _Legend('Prayed', AppColors.prayed),
              _Legend('Not prayed', AppColors.notPrayed),
              _Legend('Unrecorded', AppColors.unrecorded),
            ]),
          ],
        ),
      ),
    );
  }

  BarChartGroupData _group(int i, PrayerBreakdown b) {
    final double prayed = b.prayed.toDouble();
    final double prayedPlusNot = (b.prayed + b.notPrayed).toDouble();
    final double total = (b.prayed + b.notPrayed + b.unrecorded).toDouble();
    return BarChartGroupData(
      x: i,
      barRods: [
        BarChartRodData(
          toY: total,
          width: 20,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          rodStackItems: [
            BarChartRodStackItem(0, prayed, AppColors.prayed),
            BarChartRodStackItem(prayed, prayedPlusNot, AppColors.notPrayed),
            BarChartRodStackItem(prayedPlusNot, total,
                AppColors.unrecorded.withValues(alpha: 0.35)),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;
  const _Legend(this.label, this.color);
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: AppText.caption.copyWith(color: context.onSoft)),
      ],
    );
  }
}

class _CongregationCard extends StatelessWidget {
  final PrayerStats stats;
  const _CongregationCard({required this.stats});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
                child: StatCell(
                    value: '${stats.jamaat}',
                    label: 'In congregation',
                    icon: Icons.groups_rounded,
                    align: CrossAxisAlignment.center)),
            Container(width: 1, height: 48, color: context.hairline),
            Expanded(
                child: StatCell(
                    value: '${stats.individual}',
                    label: 'Individually',
                    icon: Icons.person_rounded,
                    valueColor: AppColors.emeraldLight,
                    align: CrossAxisAlignment.center)),
            Container(width: 1, height: 48, color: context.hairline),
            Expanded(
                child: StatCell(
                    value: '${stats.prayed}',
                    label: 'Total prayed',
                    icon: Icons.check_circle_rounded,
                    valueColor: AppColors.prayed,
                    align: CrossAxisAlignment.center)),
          ],
        ),
      ),
    );
  }
}

class _QuranTahajjudCard extends StatelessWidget {
  final QuranStats quran;
  final TahajjudStats tahajjud;
  const _QuranTahajjudCard({required this.quran, required this.tahajjud});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            _row(context, Icons.menu_book_rounded, 'Quran days recorded',
                '${quran.daysRecorded}'),
            if (quran.totalPages > 0)
              _row(context, Icons.description_outlined, 'Total pages',
                  '${quran.totalPages}'),
            if (quran.totalMinutes > 0)
              _row(context, Icons.timer_outlined, 'Quran minutes',
                  '${quran.totalMinutes}'),
            Divider(height: AppSpacing.lg, color: context.hairline),
            _row(context, Icons.nightlight_round, 'Tahajjud nights',
                '${tahajjud.daysCompleted}'),
            if (tahajjud.totalMinutes > 0)
              _row(context, Icons.timer_outlined, 'Tahajjud minutes',
                  '${tahajjud.totalMinutes}'),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.emerald),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppText.body)),
            Text(value,
                style: AppText.heading.copyWith(
                    fontFeatures: AppText.num.fontFeatures)),
          ],
        ),
      );
}

class _InsightsCard extends StatelessWidget {
  final ReportBundle bundle;
  const _InsightsCard({required this.bundle});

  List<String> _insights() {
    final out = <String>[];
    final p = bundle.prayer;
    final label = bundle.periodLabel;
    if (p.observedDays == 0) {
      return ['No days have occurred in this period yet.'];
    }
    out.add('${p.prayed} prayers marked prayed across $label.');
    if (bundle.quran.daysRecorded > 0) {
      out.add(
          'You recorded Quran recitation on ${bundle.quran.daysRecorded} day(s) $label.');
    }
    if (p.jamaat > 0) {
      out.add('Jamaat was recorded for ${p.jamaat} prayer(s).');
    }
    if (bundle.tahajjud.daysCompleted > 0) {
      out.add('Tahajjud recorded on ${bundle.tahajjud.daysCompleted} night(s).');
    }
    if (p.unrecorded > 0) {
      out.add(
          '${p.unrecorded} prayer entr${p.unrecorded == 1 ? 'y' : 'ies'} still need a status.');
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final items = _insights();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final s in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.auto_awesome_rounded,
                          size: 16, color: AppColors.gold),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s, style: AppText.body)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
