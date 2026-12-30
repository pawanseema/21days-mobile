import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

enum CenterLocationStatus { ok, servicesOff, denied, deniedForever, noFix }

class CenterLocationResult {
  const CenterLocationResult.ok(this.lat, this.lng)
      : status = CenterLocationStatus.ok;

  const CenterLocationResult.fail(this.status)
      : lat = null,
        lng = null;

  final CenterLocationStatus status;
  final double? lat;
  final double? lng;

  bool get hasFix =>
      status == CenterLocationStatus.ok && lat != null && lng != null;
}

/// Device location for nearby centers.
///
/// [recoverSettings] opens system location or app-permission settings when
/// services are off or access is permanently denied, then re-checks.
Future<CenterLocationResult> currentCenterLocation({
  bool recoverSettings = false,
}) async {
  try {
    var serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (recoverSettings) {
        await Geolocator.openLocationSettings();
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
      }
      if (!serviceEnabled) {
        return const CenterLocationResult.fail(
          CenterLocationStatus.servicesOff,
        );
      }
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      if (recoverSettings) {
        await Geolocator.openAppSettings();
        permission = await Geolocator.checkPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const CenterLocationResult.fail(
          CenterLocationStatus.deniedForever,
        );
      }
    }
    if (permission == LocationPermission.denied) {
      return const CenterLocationResult.fail(CenterLocationStatus.denied);
    }

    final last = await Geolocator.getLastKnownPosition();
    if (_isPlausible(last)) {
      return CenterLocationResult.ok(last!.latitude, last.longitude);
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: _positionSettings(),
    );
    if (_isPlausible(position)) {
      return CenterLocationResult.ok(position.latitude, position.longitude);
    }
    return const CenterLocationResult.fail(CenterLocationStatus.noFix);
  } catch (_) {
    return const CenterLocationResult.fail(CenterLocationStatus.noFix);
  }
}

LocationSettings _positionSettings() {
  const timeout = Duration(seconds: 20);
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return AndroidSettings(
      accuracy: LocationAccuracy.low,
      timeLimit: timeout,
      forceLocationManager: true,
    );
  }
  return const LocationSettings(
    accuracy: LocationAccuracy.low,
    timeLimit: timeout,
  );
}

bool _isPlausible(Position? position) {
  if (position == null) return false;
  return position.latitude.abs() > 0.01 || position.longitude.abs() > 0.01;
}
