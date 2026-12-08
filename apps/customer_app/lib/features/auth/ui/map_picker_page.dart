import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared/shared.dart';

import '../data/location_service.dart';

/// Full-screen map: drag the map under the centre pin, then confirm.
/// Returns a [PickedLocation], or null if the user goes back.
class MapPickerPage extends StatefulWidget {
  const MapPickerPage({super.key, this.initial, required this.service});

  final LatLng? initial;
  final LocationService service;

  @override
  State<MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends State<MapPickerPage> {
  // Used only when we have neither a chosen point nor GPS.
  static const _fallback = LatLng(28.6139, 77.2090);

  final _map = MapController();
  late LatLng _center = widget.initial ?? _fallback;
  String? _address;
  bool _looking = false;
  bool _locating = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    if (widget.initial == null) _goToMyLocation(silent: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _map.dispose();
    super.dispose();
  }

  /// Look up the address once the map has stopped moving for a moment.
  void _onMoved(LatLng center) {
    _center = center;
    _debounce?.cancel();
    setState(() => _looking = true);
    _debounce = Timer(const Duration(milliseconds: 700), () async {
      final text = await widget.service.addressFor(center.latitude, center.longitude);
      if (!mounted || _center != center) return;
      setState(() {
        _address = text;
        _looking = false;
      });
    });
  }

  Future<void> _goToMyLocation({bool silent = false}) async {
    setState(() => _locating = true);
    try {
      final p = await widget.service.currentPosition();
      final point = LatLng(p.lat, p.lng);
      _map.move(point, 17);
      _onMoved(point);
    } on LocationException catch (e) {
      if (!silent && mounted) await showLocationProblem(context, e.problem);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pick delivery location')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 16,
              onMapReady: () => _onMoved(_center),
              onMapEvent: (event) {
                if (event is MapEventMoveEnd || event is MapEventFlingAnimationEnd || event is MapEventDoubleTapZoomEnd) {
                  _onMoved(event.camera.center);
                } else {
                  _center = event.camera.center;
                }
              },
            ),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.dairy.customer_app'),
              const RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
            ],
          ),
          // The pin stays in the middle; its tip (bottom) is the chosen point.
          IgnorePointer(
            child: Center(child: Padding(padding: const EdgeInsets.only(bottom: 40), child: Icon(Icons.location_on, size: 48, color: theme.colorScheme.error))),
          ),
          Positioned(
            right: 16,
            bottom: 190,
            child: FloatingActionButton.small(
              heroTag: 'my-location',
              onPressed: _locating ? null : () => _goToMyLocation(),
              child: _locating ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Card(
              margin: EdgeInsets.zero,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Delivery location', style: theme.textTheme.labelLarge),
                      const SizedBox(height: 4),
                      Text(
                        _looking ? 'Finding address…' : (_address ?? 'Address not found: you can type it on the next screen.'),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context, PickedLocation(lat: _center.latitude, lng: _center.longitude, text: _address)),
                          child: const Text('Confirm location'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Explains why the location is unavailable and offers the right settings screen.
Future<void> showLocationProblem(BuildContext context, LocationProblem problem) {
  switch (problem) {
    case LocationProblem.serviceOff:
      return showInfoDialog(
        context,
        icon: Icons.location_off_outlined,
        title: 'Turn on location',
        message: 'Location (GPS) is switched off on your phone. Turn it on to use your current location, or pick the place on the map.',
        actionLabel: 'Open settings',
        onAction: Geolocator.openLocationSettings,
      );
    case LocationProblem.denied:
      return showInfoDialog(
        context,
        icon: Icons.location_disabled_outlined,
        title: 'Location permission needed',
        message: 'Allow location access so we can fill in your delivery address. You can also pick the place on the map.',
      );
    case LocationProblem.deniedForever:
      return showInfoDialog(
        context,
        icon: Icons.location_disabled_outlined,
        title: 'Location is blocked',
        message: 'Location permission was denied for this app. Allow it in the phone settings, or pick the place on the map.',
        actionLabel: 'Open settings',
        onAction: Geolocator.openAppSettings,
      );
    case LocationProblem.failed:
      return showInfoDialog(
        context,
        icon: Icons.gps_not_fixed,
        title: 'Could not get your location',
        message: 'We could not find you in time. Try again outdoors, or pick the place on the map.',
      );
  }
}
