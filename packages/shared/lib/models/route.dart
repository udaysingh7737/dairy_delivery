import 'map_utils.dart';

/// routes/{id}. Named DeliveryRoute to avoid clashing with Flutter's Route.
class DeliveryRoute {
  const DeliveryRoute({required this.id, required this.name, this.riderId, this.hub = ''});

  final String id;
  final String name;
  final String? riderId;
  final String hub;

  factory DeliveryRoute.fromMap(String id, Map<String, dynamic> map) =>
      DeliveryRoute(id: id, name: asString(map['name']), riderId: asStringOrNull(map['riderId']), hub: asString(map['hub']));

  Map<String, dynamic> toMap() => {'name': name, 'riderId': riderId, 'hub': hub};
}
