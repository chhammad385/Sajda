import 'package:flutter/material.dart';

import '../../services/push_notification_service.dart';
import '../widgets/ui.dart';

class CloudAlertSettings extends StatefulWidget {
  const CloudAlertSettings({super.key});
  @override
  State<CloudAlertSettings> createState() => _CloudAlertSettingsState();
}

class _CloudAlertSettingsState extends State<CloudAlertSettings> {
  bool _busy = false;
  Future<void> _change(bool value) async {
    setState(() => _busy = true);
    try {
      await PushNotificationService.instance.setEnabled(value);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              value ? 'Cloud alerts enabled.' : 'Cloud alerts disabled.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not update cloud alerts. Check your connection and notification permission, then retry.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = PushNotificationService.instance;
    return SectionCard(
      title: 'Sajda messages',
      child: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: service.enabled,
            builder: (context, enabled, _) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Receive push notifications'),
              subtitle: const Text(
                'Announcements and updates sent by Sajda. Prayer and streak reminders work separately.',
              ),
              value: enabled,
              onChanged: _busy ? null : _change,
            ),
          ),
          ValueListenableBuilder<String>(
            valueListenable: service.status,
            builder: (context, status, _) => Text(status),
          ),
          TextButton(
            onPressed: _busy ? null : () => _change(true),
            child: Text(_busy ? 'Please wait…' : 'Enable / retry registration'),
          ),
        ],
      ),
    );
  }
}
