import 'map_utils.dart';

class Address {
  const Address({required this.text, this.lat, this.lng});

  final String text;
  final double? lat;
  final double? lng;

  factory Address.fromMap(Map<String, dynamic> map) =>
      Address(text: asString(map['text']), lat: asDoubleOrNull(map['lat']), lng: asDoubleOrNull(map['lng']));

  Map<String, dynamic> toMap() => {'text': text, 'lat': lat, 'lng': lng};
}

/// A `users` row. The role that counts is the one in the signed-in token (app_metadata); this copy is for display/queries.
class AppUser {
  const AppUser({
    required this.uid,
    required this.role,
    required this.name,
    required this.phone,
    this.address,
    this.instructions = '',
    this.routeId,
    this.stopSeq,
    this.deviceId,
    this.createdAt,
    this.bottlesOut = 0,
  });

  final String uid;
  final String role; // 'customer' | 'rider' | 'admin'
  final String name;
  final String phone;
  final Address? address;
  final String instructions;
  final String? routeId;
  final int? stopSeq;
  final String? deviceId;
  final DateTime? createdAt;
  final int bottlesOut; // addition: returnable bottles currently with this customer

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) => AppUser(
        uid: uid,
        role: asString(map['role']),
        name: asString(map['name']),
        phone: asString(map['phone']),
        address: map['address'] is Map ? Address.fromMap(asMap(map['address'])) : null,
        instructions: asString(map['instructions']),
        routeId: asStringOrNull(map['routeId']),
        stopSeq: asIntOrNull(map['stopSeq']),
        deviceId: asStringOrNull(map['deviceId']),
        createdAt: asDateTime(map['createdAt']),
        bottlesOut: asInt(map['bottlesOut']),
      );

  Map<String, dynamic> toMap() => {
        'role': role,
        'name': name,
        'phone': phone,
        'address': address?.toMap(),
        'instructions': instructions,
        'routeId': routeId,
        'stopSeq': stopSeq,
        'deviceId': deviceId,
        'createdAt': toIso(createdAt),
        'bottlesOut': bottlesOut,
      };

  /// The only columns a client may update on its own `users` row (column-level grant in the migration).
  static Map<String, dynamic> profileUpdate({String? name, Address? address, String? instructions}) => {
        'name': ?name,
        if (address != null) 'address': address.toMap(),
        'instructions': ?instructions,
      };
}
