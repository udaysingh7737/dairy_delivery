import 'app_user.dart';
import 'map_utils.dart';

class OrderStatus {
  OrderStatus._();
  static const scheduled = 'scheduled';
  static const skipped = 'skipped';
  static const paused = 'paused';
  static const skippedLowBalance = 'skipped_low_balance';
  static const delivered = 'delivered';
  static const notDelivered = 'not_delivered';
  static const needsReview = 'needs_review';

  /// What a rider route shows (CLAUDE.md "one source of truth").
  static const routeStatuses = [scheduled, delivered, notDelivered, needsReview];
}

class NotDeliveredReason {
  NotDeliveredReason._();
  static const customerUnavailable = 'customer_unavailable';
  static const gateLocked = 'gate_locked';
  static const addressNotFound = 'address_not_found';
  static const missedDeliveryWindow = 'missed_delivery_window'; // system only

  /// The reasons a rider may pick.
  static const riderChoices = [customerUnavailable, gateLocked, addressNotFound];

  static String label(String reason) => switch (reason) {
        customerUnavailable => 'Customer unavailable',
        gateLocked => 'Gate locked',
        addressNotFound => 'Address not found',
        missedDeliveryWindow => 'Missed delivery window',
        _ => reason,
      };
}

class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.unit,
    required this.qty,
    required this.unitPaise,
    this.offerPaise = 0,
    this.source = 'sub',
    this.returnable = false,
  });

  final String productId;
  final String name;
  final String unit;
  final int qty;
  final int unitPaise;
  final int offerPaise;
  final String source; // 'sub' | 'addon' | 'reward'
  final bool returnable; // addition: a returnable-bottle product (bottle tracking)

  int get lineTotalPaise => qty * unitPaise - offerPaise;

  factory OrderItem.fromMap(Map<String, dynamic> map) => OrderItem(
        productId: asString(map['productId']),
        name: asString(map['name']),
        unit: asString(map['unit']),
        qty: asInt(map['qty']),
        unitPaise: asInt(map['unitPaise']),
        offerPaise: asInt(map['offerPaise']),
        source: asString(map['source'], 'sub'),
        returnable: asBool(map['returnable']),
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'name': name,
        'unit': unit,
        'qty': qty,
        'unitPaise': unitPaise,
        'offerPaise': offerPaise,
        'source': source,
        'returnable': returnable,
      };
}

class Proof {
  const Proof({this.photoUrl, this.lat, this.lng, this.gpsTimeMs, this.estTimeMs});

  final String? photoUrl; // Cloudinary secure_url
  final double? lat;
  final double? lng;
  final int? gpsTimeMs;
  final int? estTimeMs;

  factory Proof.fromMap(Map<String, dynamic> map) => Proof(
        photoUrl: asStringOrNull(map['photoUrl']),
        lat: asDoubleOrNull(map['lat']),
        lng: asDoubleOrNull(map['lng']),
        gpsTimeMs: asIntOrNull(map['gpsTimeMs']),
        estTimeMs: asIntOrNull(map['estTimeMs']),
      );

  Map<String, dynamic> toMap() => {'photoUrl': photoUrl, 'lat': lat, 'lng': lng, 'gpsTimeMs': gpsTimeMs, 'estTimeMs': estTimeMs};
}

/// What the rider reported when an order went to needs_review (addition to CLAUDE.md).
class ReviewInfo {
  const ReviewInfo({required this.action, this.reason, required this.why, required this.eventId});

  final String action;
  final String? reason;
  final String why;
  final String eventId;

  factory ReviewInfo.fromMap(Map<String, dynamic> map) => ReviewInfo(
        action: asString(map['action']),
        reason: asStringOrNull(map['reason']),
        why: asString(map['why']),
        eventId: asString(map['eventId']),
      );

  Map<String, dynamic> toMap() => {'action': action, 'reason': reason, 'why': why, 'eventId': eventId};
}

/// orders/{date}_{uid} — one per customer per day.
class Order {
  const Order({
    required this.id,
    required this.date,
    required this.uid,
    required this.customerName,
    this.address,
    this.instructions = '',
    this.routeId,
    this.riderId,
    this.stopSeq,
    this.items = const [],
    this.totalPaise = 0,
    this.status = OrderStatus.scheduled,
    this.reason,
    this.proof,
    this.locked = false,
    this.review,
    this.updatedAt,
  });

  final String id;
  final String date;
  final String uid;
  final String customerName;
  final Address? address;
  final String instructions;
  final String? routeId;
  final String? riderId;
  final int? stopSeq;
  final List<OrderItem> items;
  final int totalPaise;
  final String status;
  final String? reason;
  final Proof? proof;
  final bool locked;
  final ReviewInfo? review;
  final DateTime? updatedAt;

  static String idFor(String date, String uid) => '${date}_$uid';

  factory Order.fromMap(String id, Map<String, dynamic> map) => Order(
        id: id,
        date: asString(map['date']),
        uid: asString(map['uid']),
        customerName: asString(map['customerName']),
        address: map['address'] is Map ? Address.fromMap(asMap(map['address'])) : null,
        instructions: asString(map['instructions']),
        routeId: asStringOrNull(map['routeId']),
        riderId: asStringOrNull(map['riderId']),
        stopSeq: asIntOrNull(map['stopSeq']),
        items: asMapList(map['items']).map(OrderItem.fromMap).toList(),
        totalPaise: asInt(map['totalPaise']),
        status: asString(map['status'], OrderStatus.scheduled),
        reason: asStringOrNull(map['reason']),
        proof: map['proof'] is Map ? Proof.fromMap(asMap(map['proof'])) : null,
        locked: asBool(map['locked']),
        review: map['review'] is Map ? ReviewInfo.fromMap(asMap(map['review'])) : null,
        updatedAt: asDateTime(map['updatedAt']),
      );

  Map<String, dynamic> toMap() => {
        'date': date,
        'uid': uid,
        'customerName': customerName,
        'address': address?.toMap(),
        'instructions': instructions,
        'routeId': routeId,
        'riderId': riderId,
        'stopSeq': stopSeq,
        'items': items.map((i) => i.toMap()).toList(),
        'totalPaise': totalPaise,
        'status': status,
        'reason': reason,
        'proof': proof?.toMap(),
        'locked': locked,
        'review': review?.toMap(),
        'updatedAt': toIso(updatedAt),
      };
}
