import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/streaks.dart';

class StreakCard extends ConsumerWidget {
  const StreakCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streaks = ref.watch(streaksProvider).value;
    final all = streaks?.last;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.local_fire_department_outlined),
        title: const Text('Streaks'),
        subtitle: all == null
            ? const Text('View your consistency')
            : Text(
                'All five prayers · ${all.current} ${all.current == 1 ? 'day' : 'days'}',
              ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/streaks'),
      ),
    );
  }
}
