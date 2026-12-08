import 'package:shared/shared.dart';

/// A route with its rider and customers in stop order.
class RouteView {
  const RouteView({required this.route, required this.rider, required this.customers});

  final DeliveryRoute route;
  final AppUser? rider;
  final List<AppUser> customers;
}

class RidersData {
  const RidersData({required this.routes, required this.riders, required this.allCustomers});

  final List<RouteView> routes;
  final List<AppUser> riders;
  final List<AppUser> allCustomers;

  /// Riders who are not the rider of any route yet.
  List<AppUser> get unassignedRiders {
    final used = {for (final r in routes) r.route.riderId};
    return riders.where((r) => !used.contains(r.uid)).toList();
  }
}

RidersData buildRidersData(List<DeliveryRoute> routes, List<AppUser> riders, List<AppUser> customers) {
  final riderById = {for (final r in riders) r.uid: r};
  return RidersData(
    routes: [
      for (final route in routes)
        RouteView(
          route: route,
          rider: riderById[route.riderId],
          customers: customers.where((c) => c.routeId == route.id).toList()
            ..sort((a, b) {
              final bySeq = (a.stopSeq ?? 1 << 30).compareTo(b.stopSeq ?? 1 << 30);
              return bySeq != 0 ? bySeq : a.name.compareTo(b.name);
            }),
        ),
    ],
    riders: riders,
    allCustomers: customers,
  );
}

/// After a drag, the stops are numbered 1..n in the new order. Only customers
/// whose number actually changes need a server call (each call also moves
/// their open orders for today and tomorrow).
List<({String uid, int stopSeq})> stopChanges(List<AppUser> ordered) => [
  for (var i = 0; i < ordered.length; i++)
    if (ordered[i].stopSeq != i + 1) (uid: ordered[i].uid, stopSeq: i + 1),
];

/// Moves item [oldIndex] to [newIndex] the way Flutter's ReorderableListView reports it.
List<T> moved<T>(List<T> items, int oldIndex, int newIndex) {
  final list = [...items];
  final item = list.removeAt(oldIndex);
  list.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, item);
  return list;
}

/// "Route C — Dwarka" → "route_c_dwarka". Used as the id of a new route.
String routeIdFromName(String name) {
  final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  return slug.isEmpty ? '' : (slug.startsWith('route_') ? slug : 'route_$slug');
}
