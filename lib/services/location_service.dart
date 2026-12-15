import 'package:geolocator/geolocator.dart';

enum LocationOutcome { success, serviceDisabled, denied, deniedForever, error }

class LocationResult {
  final LocationOutcome outcome;
  final double? latitude;
  final double? longitude;
  final String? message;
  const LocationResult(this.outcome, {this.latitude, this.longitude, this.message});
}

/// Thin wrapper over geolocator. Requests permission only when asked, and never
/// loops on repeated prompts — callers decide when to invoke this.
class LocationService {
  Future<LocationResult> getCurrent() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationResult(LocationOutcome.serviceDisabled,
          message: 'Location services are turned off on this device.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult(LocationOutcome.deniedForever,
          message:
              'Location permission is permanently denied. Enter a location manually or enable it in Android settings.');
    }
    if (permission == LocationPermission.denied) {
      return const LocationResult(LocationOutcome.denied,
          message: 'Location permission was denied.');
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return LocationResult(LocationOutcome.success,
          latitude: pos.latitude, longitude: pos.longitude);
    } catch (e) {
      // Fall back to last known position if a live fix times out.
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          return LocationResult(LocationOutcome.success,
              latitude: last.latitude, longitude: last.longitude);
        }
      } catch (_) {}
      return LocationResult(LocationOutcome.error, message: e.toString());
    }
  }
}
