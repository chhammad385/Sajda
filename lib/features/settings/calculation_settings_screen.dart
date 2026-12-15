import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../services/prayer_time_service.dart';
import '../../state/providers.dart';
import '../widgets/ui.dart';

class CalculationSettingsScreen extends ConsumerWidget {
  const CalculationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Calculation')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            SectionCard(
              title: 'Calculation method',
              child: DropdownButtonFormField<String>(
                initialValue: settings.calculationMethodKey,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: [
                  for (final m in kSupportedMethods)
                    DropdownMenuItem(value: m.key, child: Text(m.label)),
                ],
                onChanged: (v) {
                  if (v != null) {
                    controller.update(settings.copyWith(calculationMethodKey: v));
                  }
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'Asr juristic method',
              child: RadioGroup<String>(
                groupValue: settings.madhabKey,
                onChanged: (v) =>
                    controller.update(settings.copyWith(madhabKey: v)),
                child: Column(
                  children: const [
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: 'hanafi',
                      title: Text('Hanafi'),
                      subtitle: Text('Asr when shadow = 2x object length'),
                    ),
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: 'shafi',
                      title: Text('Shafi (and most others)'),
                      subtitle: Text('Asr when shadow = 1x object length'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'High-latitude rule',
              child: DropdownButtonFormField<String>(
                initialValue: settings.highLatitudeRuleKey,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: [
                  for (final r in kHighLatitudeRules)
                    DropdownMenuItem(value: r.key, child: Text(r.label)),
                ],
                onChanged: (v) {
                  if (v != null) {
                    controller.update(settings.copyWith(highLatitudeRuleKey: v));
                  }
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'Manual time adjustments',
              child: Column(
                children: [
                  for (final p in PrayerName.values)
                    _Adjuster(
                      label: p.label,
                      minutes: settings.adjustments[p] ?? 0,
                      onChanged: (delta) {
                        final next =
                            Map<PrayerName, int>.from(settings.adjustments);
                        next[p] = ((next[p] ?? 0) + delta).clamp(-60, 60);
                        controller.update(settings.copyWith(adjustments: next));
                      },
                    ),
                  const SizedBox(height: 4),
                  const InfoNote(
                      'Adjust a calculated time by a few minutes if your local mosque differs. These adjustments apply to all days.'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const SectionCard(
              child: InfoNote(
                  'Calculated times follow the selected method and never claim to match every local mosque exactly. Pakistan commonly uses the University of Islamic Sciences, Karachi method with the Hanafi Asr.'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Adjuster extends StatelessWidget {
  final String label;
  final int minutes;
  final ValueChanged<int> onChanged;
  const _Adjuster(
      {required this.label, required this.minutes, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final sign = minutes > 0 ? '+' : '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label)),
          const Spacer(),
          IconButton(
              onPressed: () => onChanged(-1),
              icon: const Icon(Icons.remove_circle_outline)),
          SizedBox(
            width: 56,
            child: Text('$sign$minutes min',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: minutes == 0 ? null : AppColors.emerald)),
          ),
          IconButton(
              onPressed: () => onChanged(1),
              icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
    );
  }
}
