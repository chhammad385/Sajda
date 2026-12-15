import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/database.dart';
import '../../services/data_sync_service.dart';
import '../../services/push_notification_service.dart';
import '../../state/providers.dart';
import '../../state/streaks.dart';

final dataSyncProvider = Provider<DataSyncService?>((ref) => null);

class AccountDataScope extends ConsumerStatefulWidget {
  final String uid;
  final Widget child;
  const AccountDataScope({super.key, required this.uid, required this.child});
  @override
  ConsumerState<AccountDataScope> createState() => _AccountDataScopeState();
}

class _AccountDataScopeState extends ConsumerState<AccountDataScope> {
  ProviderContainer? _container;
  late Future<AppDatabase> _database = AppDatabase.forUser(widget.uid);
  @override
  Widget build(BuildContext context) => FutureBuilder<AppDatabase>(
    future: _database,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not open your saved data.'),
                TextButton(
                  onPressed: () => setState(() {
                    _database = AppDatabase.forUser(widget.uid);
                  }),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      _container ??= ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(snapshot.data!),
          settingsServiceProvider.overrideWithValue(
            ref.read(settingsServiceProvider),
          ),
        ],
      );
      return UncontrolledProviderScope(
        container: _container!,
        child: _SyncHost(
          uid: widget.uid,
          database: snapshot.data!,
          child: widget.child,
        ),
      );
    },
  );
  @override
  void dispose() {
    _container?.dispose();
    super.dispose();
  }
}

class _SyncHost extends ConsumerStatefulWidget {
  final String uid;
  final AppDatabase database;
  final Widget child;
  const _SyncHost({
    required this.uid,
    required this.database,
    required this.child,
  });
  @override
  ConsumerState<_SyncHost> createState() => _SyncHostState();
}

class _SyncHostState extends ConsumerState<_SyncHost> {
  late final DataSyncService sync;
  @override
  void initState() {
    super.initState();
    PushNotificationService.instance.start(widget.uid).catchError((Object _) {
      PushNotificationService.instance.status.value = 'Cloud alerts need retry';
    });
    sync = DataSyncService(widget.database, widget.uid, () {
      if (!mounted) return;
      ref.invalidate(dayRecordsProvider);
      ref.invalidate(goalsProvider);
      ref.read(dataRevisionProvider.notifier).bump();
    })..start();
  }

  @override
  void dispose() {
    sync.stop();
    PushNotificationService.instance.detach(widget.uid);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(streakReminderSchedulerProvider);
    return ProviderScope(
      overrides: [dataSyncProvider.overrideWithValue(sync)],
      child: widget.child,
    );
  }
}
