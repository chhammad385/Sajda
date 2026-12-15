import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/models/goal.dart';
import '../../state/providers.dart';
import '../widgets/ui.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Goals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addGoal(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New goal'),
      ),
      body: SafeArea(
        child: goalsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (goals) {
            if (goals.isEmpty) {
              return const EmptyState(
                icon: Icons.flag_outlined,
                title: 'No goals yet',
                message:
                    'Set a gentle, realistic goal — like reciting Quran on a few days this week.',
              );
            }
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                for (final g in goals)
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ListTile(
                      title: Text(g.type.label,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle:
                          Text('Target ${g.target} · ${g.period.label}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: g.active,
                            onChanged: (v) async {
                              await ref
                                  .read(goalsRepositoryProvider)
                                  .update(g.copyWith(active: v));
                              ref.invalidate(goalsProvider);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await ref
                                  .read(goalsRepositoryProvider)
                                  .delete(g.id!);
                              ref.invalidate(goalsProvider);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 80),
                const InfoNote(
                    'Goals are personal encouragements — never enforced, never used for judgement or ranking.'),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _addGoal(BuildContext context, WidgetRef ref) async {
    GoalType type = GoalType.quranDays;
    GoalPeriod period = GoalPeriod.week;
    int target = 5;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) {
          final bottom = MediaQuery.of(context).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(
                AppSpacing.md, 0, AppSpacing.md, AppSpacing.md + bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('New goal',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<GoalType>(
                  initialValue: type,
                  isExpanded: true,
                  decoration: const InputDecoration(
                      labelText: 'Goal', border: OutlineInputBorder()),
                  items: [
                    for (final t in GoalType.values)
                      DropdownMenuItem(value: t, child: Text(t.label)),
                  ],
                  onChanged: (v) => setSheet(() => type = v ?? type),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(children: [
                  const Text('Period:'),
                  const SizedBox(width: 12),
                  SegmentedButton<GoalPeriod>(
                    segments: const [
                      ButtonSegment(value: GoalPeriod.week, label: Text('Week')),
                      ButtonSegment(
                          value: GoalPeriod.month, label: Text('Month')),
                    ],
                    selected: {period},
                    onSelectionChanged: (s) =>
                        setSheet(() => period = s.first),
                  ),
                ]),
                const SizedBox(height: AppSpacing.md),
                Row(children: [
                  const Text('Target:'),
                  Expanded(
                    child: Slider(
                      value: target.toDouble(),
                      min: 1,
                      max: 31,
                      divisions: 30,
                      label: '$target',
                      onChanged: (v) => setSheet(() => target = v.round()),
                    ),
                  ),
                  SizedBox(
                      width: 32,
                      child: Text('$target',
                          style:
                              const TextStyle(fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Add goal'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (saved == true) {
      await ref.read(goalsRepositoryProvider).add(Goal(
            type: type,
            target: target,
            period: period,
            createdAt: DateTime.now(),
          ));
      ref.invalidate(goalsProvider);
    }
  }
}
