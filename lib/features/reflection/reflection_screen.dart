import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../analytics/reflection_engine.dart';
import '../../core/theme.dart';
import '../../data/models/goal.dart';
import '../../state/providers.dart';
import '../../state/reports.dart';
import '../widgets/ui.dart';

class ReflectionScreen extends ConsumerWidget {
  const ReflectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monthQuery = ReportQuery(ReportPeriod.month, DateTime.now());
    final weekQuery = ReportQuery(ReportPeriod.week, DateTime.now());
    final monthAsync = ref.watch(reportProvider(monthQuery));
    final weekAsync = ref.watch(reportProvider(weekQuery));
    final goalsAsync = ref.watch(goalsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: monthAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (month) {
            final insights = ReflectionEngine.generate(
              prayer: month.prayer,
              quran: month.quran,
              tahajjud: month.tahajjud,
              periodLabel: 'this month',
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xl),
              children: [
                Row(
                  children: [
                    Text('Reflection', style: AppText.title),
                    const Spacer(),
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                          backgroundColor: AppColors.gold.withValues(alpha: 0.16),
                          foregroundColor: AppColors.emerald),
                      onPressed: () => context.push('/goals'),
                      icon: const Icon(Icons.flag_rounded),
                      tooltip: 'Goals',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                    'A calm look at your routine this month — observed gently, from your own records.',
                    style: AppText.body.copyWith(color: context.onSoft)),
                const SizedBox(height: AppSpacing.lg),
                ...insights.asMap().entries.map(
                    (e) => _InsightCard(insight: e.value, index: e.key)),
                const SizedBox(height: AppSpacing.sm),
                const SectionHeader(eyebrow: 'A gentle prompt', title: 'Consider'),
                const _PromptCard(),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  eyebrow: 'Your goals',
                  title: 'Progress',
                  action: TextButton(
                      onPressed: () => context.push('/goals'),
                      child: const Text('Manage')),
                ),
                goalsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (goals) => _GoalsCard(
                    goals: goals.where((g) => g.active).toList(),
                    week: weekAsync.asData?.value,
                    month: month,
                    onAdd: () => context.push('/goals'),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const InfoNote(
                    'Reflections are generated on your device from your own records using simple, transparent rules — no external AI, no judgement, no rankings.'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final ReflectionInsight insight;
  final int index;
  const _InsightCard({required this.insight, required this.index});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (insight.tone) {
      InsightTone.encouraging => (Icons.favorite_rounded, AppColors.prayed),
      InsightTone.suggestion => (Icons.lightbulb_rounded, AppColors.gold),
      InsightTone.neutral => (Icons.insights_rounded, AppColors.emerald),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.smd),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: context.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm)),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(insight.text,
                style: AppText.body.copyWith(height: 1.45)),
          ),
        ],
      ),
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard();
  @override
  Widget build(BuildContext context) {
    const prompts = [
      'Which prayer do I want to be more consistent with next week?',
      'How regularly have I recited Quran, and what would help?',
      'What small routine would help me prepare before each prayer?',
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.emerald.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.emerald.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final p in prompts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(Icons.spa_rounded,
                        size: 15, color: AppColors.emerald),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(p,
                          style: AppText.body.copyWith(height: 1.4))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GoalsCard extends StatelessWidget {
  final List<Goal> goals;
  final ReportBundle? week;
  final ReportBundle month;
  final VoidCallback onAdd;
  const _GoalsCard({
    required this.goals,
    required this.week,
    required this.month,
    required this.onAdd,
  });

  int _current(Goal g) {
    final b = g.period == GoalPeriod.week ? week : month;
    if (b == null) return 0;
    switch (g.type) {
      case GoalType.quranDays:
        return b.quran.daysRecorded;
      case GoalType.tahajjudDays:
        return b.tahajjud.daysCompleted;
      case GoalType.jamaatPrayers:
        return b.prayer.jamaat;
      case GoalType.recordedDays:
        return b.dayCompletion.values
            .where((c) => c.name != 'unrecorded')
            .length;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              const Icon(Icons.flag_outlined, color: AppColors.gold),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                    'No goals yet. Set a gentle, realistic target to encourage consistency.',
                    style: AppText.body.copyWith(color: context.onSoft)),
              ),
              TextButton(onPressed: onAdd, child: const Text('Add')),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            for (final g in goals) _goalRow(context, g),
          ],
        ),
      ),
    );
  }

  Widget _goalRow(BuildContext context, Goal g) {
    final current = _current(g);
    final progress = g.target == 0 ? 0.0 : (current / g.target).clamp(0.0, 1.0);
    final reached = current >= g.target;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('${g.type.label} · ${g.period.label}',
                      style: AppText.bodyStrong)),
              if (reached)
                const Icon(Icons.verified_rounded,
                    size: 16, color: AppColors.prayed),
              const SizedBox(width: 6),
              Text('$current / ${g.target}',
                  style: AppText.label.copyWith(
                      fontFeatures: AppText.num.fontFeatures,
                      color: reached ? AppColors.prayed : context.onSoft)),
            ],
          ),
          const SizedBox(height: 7),
          ProgressBar(
              value: progress,
              color: reached ? AppColors.prayed : AppColors.gold),
        ],
      ),
    );
  }
}
