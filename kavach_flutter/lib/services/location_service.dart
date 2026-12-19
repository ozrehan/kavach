import 'package:geolocator/geolocator.dart';

import 'settings.dart';

/// GPS only for SOS / FRAUD alerts. No continuous tracking, stored as
/// little as possible: one lat/long + maps link attached to that alert.
/// Every path fails soft to '' so the demo never blocks on GPS.
class LocationService {
  /// True only if permission is already granted (never prompts).
  Future<bool> hasPermission() async {
    try {
      final p = await Geolocator.checkPermission();
      return p == LocationPermission.always ||
          p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// Ask permission. Call ONLY after showing the explanation UI.
  Future<bool> requestPermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      return p == LocationPermission.always ||
          p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// "lat,long https://maps.google.com/?q=lat,long" or '' if unavailable,
  /// disabled in Settings, or permission not already granted.
  Future<String> currentLocationText() async {
    if (!settings.shareLocation) return '';
    try {
      if (!await hasPermission()) return '';
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 5),
        ),
      );
      final lat = pos.latitude.toStringAsFixed(6);
      final lng = pos.longitude.toStringAsFixed(6);
      return '$lat,$lng https://maps.google.com/?q=$lat,$lng';
    } catch (_) {
      return '';
    }
  }
}

final locationService = LocationService();
