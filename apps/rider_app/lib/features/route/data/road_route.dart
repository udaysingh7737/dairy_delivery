import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Road-following line through the stops, from the free OSRM demo server (no API key).
/// Any failure (offline, server busy) returns null and the map keeps its straight line.
class RoadRouter {
  RoadRouter({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  // Same stops in the same order give the same road, so ask only once per app session.
  static final _cache = <String, List<LatLng>>{};

  static String keyFor(List<LatLng> stops) => stops.map((p) => '${p.latitude},${p.longitude}').join(';');

  List<LatLng>? cached(List<LatLng> stops) => _cache[keyFor(stops)];

  Future<List<LatLng>?> fetch(List<LatLng> stops) async {
    if (stops.length < 2) return null;
    final key = keyFor(stops);
    final hit = _cache[key];
    if (hit != null) return hit;
    try {
      // OSRM wants lng,lat pairs.
      final coords = stops.map((p) => '${p.longitude},${p.latitude}').join(';');
      final uri = Uri.parse('https://router.project-osrm.org/route/v1/driving/$coords?overview=full&geometries=geojson');
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final routes = (jsonDecode(res.body) as Map)['routes'] as List?;
      if (routes == null || routes.isEmpty) return null;
      final line = ((routes.first as Map)['geometry'] as Map)['coordinates'] as List;
      final points = [for (final c in line) LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble())];
      return _cache[key] = points;
    } catch (_) {
      return null;
    }
  }
}
