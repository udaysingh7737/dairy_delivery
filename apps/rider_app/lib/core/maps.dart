import 'package:url_launcher/url_launcher.dart';

import 'widgets.dart';

/// Opens turn-by-turn directions. Tries, in order:
///   1. Google Maps navigation intent (starts driving directions directly)
///   2. geo: intent (any maps app the rider has)
///   3. Google Maps in the browser
Future<void> openNavigation({double? lat, double? lng, required String address}) async {
  final dest = (lat != null && lng != null) ? '$lat,$lng' : Uri.encodeComponent(address);
  final candidates = [
    Uri.parse('google.navigation:q=$dest&mode=d'),
    Uri.parse('geo:0,0?q=$dest'),
    Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$dest&travelmode=driving'),
  ];
  for (final uri in candidates) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // No app for this scheme: try the next one.
    }
  }
  showSnack('No maps app found on this phone.');
}
