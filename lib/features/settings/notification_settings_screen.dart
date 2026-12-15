import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/settings/app_settings.dart';
import '../../state/providers.dart';
import '../widgets/ui.dart';
import 'cloud_alert_settings.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool _exactAllowed = true;
  bool _checkedExact = false;
  bool _choosingSound = false;

  Future<void> _chooseSound() async {
    setState(() => _choosingSound = true);
    try {
      final choice = await const MethodChannel('sajda/reminder_sound')
          .invokeMapMethod<String, dynamic>('choose', {
            'uri': ref.read(settingsProvider).reminderSoundUri,
          });
      if (!mounted || choice == null) return;
      await ref
          .read(settingsProvider.notifier)
          .update(
            ref
                .read(settingsProvider)
                .copyWith(
                  soundMode: choice['silent'] == true
                      ? NotificationSoundMode.silent
                      : NotificationSoundMode.custom,
                  reminderSoundUri: choice['uri'] as String?,
                ),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reminder sound updated.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not change the sound. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _choosingSound = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshExact());
  }

  Future<void> _refreshExact() async {
    final allowed = await ref
        .read(notificationServiceProvider)
        .canScheduleExact();
    if (mounted) {
      setState(() {
        _exactAllowed = allowed;
        _checkedExact = true;
      });
    }
  }

  Future<void> _requestPermission() async {
    final notif = ref.read(notificationServiceProvider);
    final granted = await notif.requestPermissions();
    await ref.read(settingsProvider.notifier).markPermissionRequested();
    await ref
        .read(settingsProvider.notifier)
        .update(ref.read(settingsProvider)); // triggers reschedule
    await _refreshExact();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            granted ? 'Notifications enabled.' : 'Notifications were not granted. Enable them in Android settings.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            const CloudAlertSettings(),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'Permissions',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilledButton.icon(
                    onPressed: _requestPermission,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('Enable notifications'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_checkedExact && !_exactAllowed)
                    const InfoNote(
                      'Exact alarms are not permitted, so reminders may arrive a few minutes early or late. You can allow "Alarms & reminders" for Sajda in Android settings for precise timing.',
                      icon: Icons.schedule,
                    ),
                  const InfoNote(
                    'Android battery optimisation can delay or block scheduled notifications. For reliable reminders, exclude Sajda from battery optimisation in Android settings. We cannot guarantee exact-minute delivery on every device.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'Reminder before each prayer',
              child: Column(
                children: [
                  for (final p in PrayerName.values)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(p.label),
                      value: settings.reminderEnabled[p] ?? false,
                      onChanged: (v) {
                        final next = Map<PrayerName, bool>.from(
                          settings.reminderEnabled,
                        );
                        next[p] = v;
                        controller.update(
                          settings.copyWith(reminderEnabled: next),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'Lead time',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${settings.reminderLeadMinutes} minutes before',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: settings.reminderLeadMinutes.toDouble(),
                    min: 5,
                    max: 60,
                    divisions: 11,
                    label: '${settings.reminderLeadMinutes} min',
                    onChanged: (v) => controller.update(
                      settings.copyWith(reminderLeadMinutes: v.round()),
                      reschedule: false,
                    ),
                    onChangeEnd: (v) => controller.update(
                      settings.copyWith(reminderLeadMinutes: v.round()),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Also remind at the prayer time'),
                    subtitle: const Text(
                      'An additional notification when it begins',
                    ),
                    value: settings.extraAtPrayerTime,
                    onChanged: (v) => controller.update(
                      settings.copyWith(extraAtPrayerTime: v),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'Daily review reminder',
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Enable daily review'),
                    value: settings.dailyReviewEnabled,
                    onChanged: (v) => controller.update(
                      settings.copyWith(dailyReviewEnabled: v),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    enabled: settings.dailyReviewEnabled,
                    title: const Text('Review time'),
                    trailing: Text(
                      settings.dailyReviewTime.format(context),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    onTap: settings.dailyReviewEnabled
                        ? () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: settings.dailyReviewTime,
                            );
                            if (picked != null) {
                              controller.update(
                                settings.copyWith(
                                  dailyReviewMinuteOfDay:
                                      picked.hour * 60 + picked.minute,
                                ),
                              );
                            }
                          }
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'Sound and vibration',
              child: RadioGroup<NotificationSoundMode>(
                groupValue: settings.soundMode,
                onChanged: (v) {
                  if (v != null) {
                    controller.update(settings.copyWith(soundMode: v));
                  }
                },
                child: Column(
                  children: [
                    for (final mode in [
                      NotificationSoundMode.defaultSound,
                      NotificationSoundMode.silent,
                      if (settings.reminderSoundUri != null)
                        NotificationSoundMode.custom,
                    ])
                      RadioListTile<NotificationSoundMode>(
                        contentPadding: EdgeInsets.zero,
                        value: mode,
                        title: Text(mode.label),
                      ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.music_note_outlined),
                      title: const Text('Choose phone sound'),
                      subtitle: const Text(
                        'Preview and select a notification tone',
                      ),
                      onTap: _choosingSound ? null : _chooseSound,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Vibrate on reminders'),
                      value: settings.reminderVibration,
                      onChanged: (value) => controller.update(
                        settings.copyWith(reminderVibration: value),
                      ),
                    ),
                    const InfoNote(
                      'Applies to prayer, streak and daily review reminders. Silent mode can still vibrate. Your phone’s volume and Do Not Disturb settings also apply.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
