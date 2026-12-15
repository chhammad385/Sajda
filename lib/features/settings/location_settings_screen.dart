import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../services/location_service.dart';
import '../../state/providers.dart';
import '../widgets/ui.dart';

class LocationSettingsScreen extends ConsumerStatefulWidget {
  const LocationSettingsScreen({super.key});
  @override
  ConsumerState<LocationSettingsScreen> createState() =>
      _LocationSettingsScreenState();
}

class _LocationSettingsScreenState
    extends ConsumerState<LocationSettingsScreen> {
  bool _loading = false;
  String? _message;

  Future<void> _useDevice() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    final result = await ref.read(locationServiceProvider).getCurrent();
    setState(() => _loading = false);
    if (result.outcome == LocationOutcome.success) {
      await ref.read(settingsProvider.notifier).setLocation(
            latitude: result.latitude!,
            longitude: result.longitude!,
            label: 'Current location',
            manual: false,
          );
      if (mounted) {
        setState(() => _message = 'Location updated from device.');
      }
    } else {
      setState(() => _message = result.message ??
          'Could not get location. You can enter it manually below.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Location')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            SectionCard(
              title: 'Current selection',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    settings.hasLocation ? settings.locationLabel : 'Not set',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  if (settings.hasLocation)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          'Lat ${settings.latitude.toStringAsFixed(4)}, Lng ${settings.longitude.toStringAsFixed(4)}\nTimezone: ${settings.timezone}'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: _loading ? null : _useDevice,
              icon: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location),
              label: Text(_loading ? 'Getting location…' : 'Use device location'),
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: InfoNote(_message!),
              ),
            const SizedBox(height: AppSpacing.md),
            const _ManualEntry(),
            const SizedBox(height: AppSpacing.md),
            const SectionCard(
              child: InfoNote(
                  'Your coordinates are used only as input to a local Islamic prayer-time calculation engine. We do not use any maps service to look up prayer times, and your location never leaves the device.'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualEntry extends ConsumerStatefulWidget {
  const _ManualEntry();
  @override
  ConsumerState<_ManualEntry> createState() => _ManualEntryState();
}

class _ManualEntryState extends ConsumerState<_ManualEntry> {
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _label = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    if (s.isManualLocation && s.hasLocation) {
      _lat.text = s.latitude.toString();
      _lng.text = s.longitude.toString();
      _label.text = s.locationLabel;
    }
  }

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (lat == null || lat < -90 || lat > 90) {
      setState(() => _error = 'Latitude must be between -90 and 90.');
      return;
    }
    if (lng == null || lng < -180 || lng > 180) {
      setState(() => _error = 'Longitude must be between -180 and 180.');
      return;
    }
    setState(() => _error = null);
    final label =
        _label.text.trim().isEmpty ? 'Manual location' : _label.text.trim();
    await ref.read(settingsProvider.notifier).setLocation(
          latitude: lat,
          longitude: lng,
          label: label,
          manual: true,
        );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Manual location saved.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Enter manually',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _label,
            decoration: const InputDecoration(
                labelText: 'Label (e.g. Sahiwal)',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _lat,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))
                ],
                decoration: const InputDecoration(
                    labelText: 'Latitude', border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: TextField(
                controller: _lng,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))
                ],
                decoration: const InputDecoration(
                    labelText: 'Longitude', border: OutlineInputBorder()),
              ),
            ),
          ]),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!,
                  style: const TextStyle(color: AppColors.notPrayed)),
            ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _save, child: const Text('Save location')),
          ),
          const SizedBox(height: 4),
          const InfoNote(
              'Timezone stays as currently set. If your manual location is in a different timezone, times may need manual adjustment.'),
        ],
      ),
    );
  }
}
