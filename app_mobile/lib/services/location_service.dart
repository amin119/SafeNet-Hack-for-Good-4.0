import 'dart:async';

import 'package:location/location.dart';

/// Lightweight position holder used by the app. We keep a tiny wrapper so
/// callers don't depend on a plugin-specific type.
class SimplePosition {
  final double latitude;
  final double longitude;
  SimplePosition(this.latitude, this.longitude);
}

/// Simple singleton location service that returns the device's current
/// position after performing necessary permission and service checks.
/// Returns null on any failure so callers can gracefully fallback.
class LocationService {
  LocationService._private();
  static final LocationService _instance = LocationService._private();
  static LocationService get instance => _instance;

  final Location _plugin = Location();

  /// Returns the current position or null. Uses a short timeout to avoid
  /// blocking the UI if GPS is slow.
  Future<SimplePosition?> getCurrentPosition({Duration timeout = const Duration(seconds: 5)}) async {
    try {
      var serviceEnabled = await _plugin.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _plugin.requestService();
        if (!serviceEnabled) return null;
      }

      var permission = await _plugin.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await _plugin.requestPermission();
      }
      if (permission != PermissionStatus.granted) {
        return null;
      }

      final loc = await _plugin.getLocation().timeout(timeout);
      if (loc.latitude == null || loc.longitude == null) return null;
      return SimplePosition(loc.latitude!, loc.longitude!);
    } catch (e) {
      return null;
    }
  }

  /// Tries to return a last known position (cheaper) if available.
  Future<SimplePosition?> getLastKnownPosition() async {
    try {
      final loc = await _plugin.getLocation();
      if (loc.latitude == null || loc.longitude == null) return null;
      return SimplePosition(loc.latitude!, loc.longitude!);
    } catch (_) {
      return null;
    }
  }
}
