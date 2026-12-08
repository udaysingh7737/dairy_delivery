import 'package:geolocator/geolocator.dart';

/// A GPS fix and the time the fix was taken (from the location provider,
/// not DateTime.now()). The server checks this time against the
/// anchor-estimated tap time (±120 s).
class GpsFix {
  const GpsFix({required this.lat, required this.lng, required this.timeMs});

  final double lat;
  final double lng;
  final int timeMs;
}

class LocationService {
  const LocationService();

  /// Asks once at shift start so the first delivery doesn't stall on a dialog.
  Future<bool> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  /// Best effort: a fresh fix (max 20 s), else the last known one, else null.
  /// A delivery is never blocked by GPS; without it a LATE sync goes to review.
  Future<GpsFix?> fix() async {
    try {
      if (!await ensurePermission()) return null;
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
      return GpsFix(lat: p.latitude, lng: p.longitude, timeMs: p.timestamp.millisecondsSinceEpoch);
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition().catchError((_) => null);
      return last == null ? null : GpsFix(lat: last.latitude, lng: last.longitude, timeMs: last.timestamp.millisecondsSinceEpoch);
    }
  }
}
