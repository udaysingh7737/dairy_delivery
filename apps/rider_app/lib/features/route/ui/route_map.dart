import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared/shared.dart';

import '../../../core/widgets.dart';
import '../data/road_route.dart';
import '../data/stop_view.dart';

/// Today's stops as numbered pins joined by a line in stop order. The line follows
/// the roads (free OSRM server) and falls back to straight segments while loading
/// or offline. OpenStreetMap tiles: no API key, no billing account — the same free
/// setup the customer app's address picker already uses. Tapping a pin opens the same stop sheet
/// the list uses, so there is only one place that knows how to mark a delivery.
class RouteMap extends StatefulWidget {
  const RouteMap({super.key, required this.views, required this.onTapStop});

  final List<StopView> views;
  final void Function(StopView view) onTapStop;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  final _map = MapController();
  final _router = RoadRouter();
  List<LatLng>? _road;
  String? _roadKey;

  List<StopView> get _located => widget.views.where((v) => v.stop.lat != null && v.stop.lng != null).toList();

  @override
  void initState() {
    super.initState();
    _loadRoad();
  }

  @override
  void didUpdateWidget(RouteMap old) {
    super.didUpdateWidget(old);
    _loadRoad();
  }

  /// Statuses change all day, but the road only depends on the stop positions and order.
  Future<void> _loadRoad() async {
    final stops = [for (final v in _located) LatLng(v.stop.lat!, v.stop.lng!)];
    final key = RoadRouter.keyFor(stops);
    if (key == _roadKey) return;
    _roadKey = key;
    final road = _router.cached(stops) ?? await _router.fetch(stops);
    if (!mounted || _roadKey != key) return;
    if (road == null) _roadKey = null; // retry on the next update (e.g. back online)
    setState(() => _road = road);
  }

  void _fitBounds() {
    final points = [for (final v in _located) LatLng(v.stop.lat!, v.stop.lng!)];
    if (points.length == 1) {
      _map.move(points.first, 16);
    } else if (points.length > 1) {
      _map.fitCamera(CameraFit.bounds(bounds: LatLngBounds.fromPoints(points), padding: const EdgeInsets.fromLTRB(40, 60, 40, 60)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final located = _located;
    if (located.isEmpty) {
      return const EmptyView(icon: Icons.map_outlined, message: 'No stop on this route has a saved location yet.');
    }
    final points = [for (final v in located) LatLng(v.stop.lat!, v.stop.lng!)];
    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(initialCenter: points.first, initialZoom: 15, onMapReady: _fitBounds),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.dairy.rider_app'),
            PolylineLayer(polylines: [Polyline(points: _road ?? points, strokeWidth: 4, color: AppTheme.brand.withValues(alpha: 0.75))]),
            MarkerLayer(markers: [for (final v in located) _marker(context, v)]),
            const RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
          ],
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: FloatingActionButton.small(
            heroTag: 'fit-route',
            tooltip: 'Fit route',
            onPressed: _fitBounds,
            child: const Icon(Icons.center_focus_strong),
          ),
        ),
      ],
    );
  }

  Marker _marker(BuildContext context, StopView v) {
    final theme = Theme.of(context);
    final delivered = v.status == OrderStatus.delivered;
    final review = v.status == OrderStatus.needsReview;
    final open = v.status == OrderStatus.scheduled;
    final (Color bg, IconData icon) = delivered
        ? (AppTheme.riderDelivered, Icons.check)
        : review
        ? (Colors.deepPurpleAccent, Icons.rule)
        : open
        ? (AppTheme.brand, Icons.local_shipping)
        : (AppTheme.riderNotDelivered, Icons.close);
    return Marker(
      point: LatLng(v.stop.lat!, v.stop.lng!),
      width: 42,
      height: 42,
      child: GestureDetector(
        onTap: () => widget.onTapStop(v),
        child: Container(
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
          alignment: Alignment.center,
          child: open
              ? Text('${v.stop.stopSeq}', style: theme.textTheme.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold))
              : Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
