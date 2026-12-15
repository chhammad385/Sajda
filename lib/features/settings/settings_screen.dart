import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../services/prayer_time_service.dart';
import '../../state/providers.dart';
import '../../services/auth_service.dart';
import '../widgets/ui.dart';
import '../auth/account_data_scope.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            Text('Settings', style: AppText.title),
            const SizedBox(height: AppSpacing.lg),

            const _GroupLabel('Account'),
            _Group(
              children: [
                ListTile(
                  leading: const Icon(Icons.account_circle_outlined),
                  title: Text(
                    FirebaseAuth.instance.currentUser?.email ?? 'Signed in',
                  ),
                  subtitle: ref.watch(dataSyncProvider) == null
                      ? null
                      : ValueListenableBuilder<String>(
                          valueListenable: ref.watch(dataSyncProvider)!.status,
                          builder: (context, value, _) => Text(value),
                        ),
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Sign out'),
                  onTap: () async {
                    try {
                      await AuthService.signOut();
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Unable to sign out. Please try again.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            const _GroupLabel('Location & prayer times'),
            _Group(
              children: [
                _NavTile(
                  icon: Icons.location_on_rounded,
                  title: settings.hasLocation
                      ? settings.locationLabel
                      : 'Set location',
                  subtitle: settings.hasLocation
                      ? '${settings.latitude.toStringAsFixed(3)}, ${settings.longitude.toStringAsFixed(3)} · ${settings.timezone}'
                      : 'Required to calculate prayer times',
                  onTap: () => context.push('/settings/location'),
                ),
                _divider(context),
                _NavTile(
                  icon: Icons.calculate_rounded,
                  title: methodLabel(settings.calculationMethodKey),
                  subtitle:
                      'Asr: ${settings.madhabKey == 'hanafi' ? 'Hanafi' : 'Shafi'} · manual adjustments',
                  onTap: () => context.push('/settings/calculation'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            const _GroupLabel('Reminders'),
            _Group(
              children: [
                _NavTile(
                  icon: Icons.notifications_active_rounded,
                  title: 'Prayer reminders & daily review',
                  subtitle:
                      'Lead ${settings.reminderLeadMinutes} min · review ${settings.dailyReviewTime.format(context)}',
                  onTap: () => context.push('/settings/notifications'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            const _GroupLabel('Goals'),
            _Group(
              children: [
                _NavTile(
                  icon: Icons.flag_rounded,
                  title: 'Personal goals',
                  subtitle: 'Gentle, realistic targets',
                  onTap: () => context.push('/goals'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            const _GroupLabel('Appearance'),
            _Group(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  child: RadioGroup<String>(
                    groupValue: settings.themeModeKey,
                    onChanged: (v) {
                      if (v != null) {
                        ref
                            .read(settingsProvider.notifier)
                            .update(
                              settings.copyWith(themeModeKey: v),
                              reschedule: false,
                            );
                      }
                    },
                    child: const Column(
                      children: [
                        RadioListTile<String>(
                          value: 'system',
                          title: Text('System default'),
                          contentPadding: EdgeInsets.zero,
                        ),
                        RadioListTile<String>(
                          value: 'light',
                          title: Text('Light'),
                          contentPadding: EdgeInsets.zero,
                        ),
                        RadioListTile<String>(
                          value: 'dark',
                          title: Text('Dark'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            const _GroupLabel('Data & privacy'),
            _DataGroup(),
            const SizedBox(height: AppSpacing.lg),

            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.emerald.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: AppColors.emerald.withValues(alpha: 0.15),
                ),
              ),
              child: Row(
                children: [
                  const SajdaMark(size: 38),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sajda — My Daily Worship Tracker',
                          style: AppText.bodyStrong,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'All data stays on this device. Prayer times are calculated locally and may differ from your mosque timetable.',
                          style: AppText.caption.copyWith(
                            color: context.onSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(BuildContext context) =>
      Divider(height: 1, indent: 56, color: context.hairline);
}

class _GroupLabel extends StatelessWidget {
  final String text;
  const _GroupLabel(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
    child: Text(
      text.toUpperCase(),
      style: AppText.eyebrow.copyWith(color: AppColors.gold),
    ),
  );
}

class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Column(children: children),
    ),
  );
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
  });
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 22, color: iconColor ?? AppColors.emerald),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.bodyStrong),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: context.onSoft),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: context.onSoft),
          ],
        ),
      ),
    );
  }
}

class _DataGroup extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _Group(
      children: [
        _NavTile(
          icon: Icons.file_download_rounded,
          title: 'Export backup',
          subtitle: 'Save all records to a JSON file on this device',
          onTap: () async {
            final path = await ref
                .read(backupRepositoryProvider)
                .exportToFile();
            if (!context.mounted) return;
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Backup saved'),
                content: SelectableText('Your backup was written to:\n\n$path'),
                actions: [
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: path));
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Copy path'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          },
        ),
        Divider(height: 1, indent: 56, color: context.hairline),
        _NavTile(
          icon: Icons.file_upload_rounded,
          title: 'Import backup',
          subtitle: 'Replace all data with a pasted backup',
          onTap: () => _showImportDialog(context, ref),
        ),
        Divider(height: 1, indent: 56, color: context.hairline),
        _NavTile(
          icon: Icons.delete_outline_rounded,
          iconColor: AppColors.notPrayed,
          title: 'Reset all data',
          subtitle: 'Permanently delete every record',
          onTap: () => _confirmReset(context, ref),
        ),
      ],
    );
  }

  Future<void> _showImportDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Import backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'This REPLACES all current data. Paste the contents of a Sajda backup file below.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: '{ "app": "sajda", ... }',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace data'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final result = await ref
          .read(backupRepositoryProvider)
          .importReplacing(controller.text);
      ref.read(prayerTimeServiceProvider).invalidate();
      ref.invalidate(settingsProvider);
      ref.read(dataRevisionProvider.notifier).bump();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported ${result.prayers} prayers, ${result.quran} Quran, ${result.tahajjud} Tahajjud, ${result.goals} goals.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Import failed: $e')));
      }
    }
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset all data?'),
        content: const Text(
          'This permanently deletes every prayer, Quran, Tahajjud record and goal on this device. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.notPrayed),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(appDatabaseProvider).wipeAll();
    ref.read(dataRevisionProvider.notifier).bump();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('All data has been reset.')));
    }
  }
}
