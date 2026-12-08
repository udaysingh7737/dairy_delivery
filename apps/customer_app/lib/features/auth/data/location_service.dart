import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// A point the customer chose for delivery, with a readable address when we could look one up.
class PickedLocation {
  const PickedLocation({required this.lat, required this.lng, this.text});

  final double lat;
  final double lng;
  final String? text;
}

/// Why we could not get the phone's location. The UI shows a matching dialog.
enum LocationProblem { serviceOff, denied, deniedForever, failed }

class LocationException implements Exception {
  const LocationException(this.problem);

  final LocationProblem problem;
}

/// GPS position + "what address is this?". No Google key needed: addresses come from
/// OpenStreetMap's free Nominatim service (light use only, one lookup per tap).
class LocationService {
  LocationService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// The phone's position now. Asks for permission when needed.
  Future<({double lat, double lng})> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) throw const LocationException(LocationProblem.serviceOff);
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) throw const LocationException(LocationProblem.denied);
    if (permission == LocationPermission.deniedForever) throw const LocationException(LocationProblem.deniedForever);
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
      return (lat: p.latitude, lng: p.longitude);
    } on TimeoutException {
      throw const LocationException(LocationProblem.failed);
    }
  }

  /// A readable address for a point, or null when the lookup fails (the customer can still type it).
  Future<String?> addressFor(double lat, double lng) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': '$lat',
        'lon': '$lng',
        'zoom': '18',
      });
      // Nominatim's usage policy asks every app to identify itself.
      final res = await _client.get(uri, headers: {'User-Agent': 'DairyFreshApp/1.0', 'Accept-Language': 'en'}).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final text = (jsonDecode(res.body) as Map<String, dynamic>)['display_name'];
      return text is String && text.isNotEmpty ? text : null;
    } catch (_) {
      return null;
    }
  }
}
