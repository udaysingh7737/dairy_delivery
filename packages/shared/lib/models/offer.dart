import 'map_utils.dart';

/// offers/{id}
/// recharge_bonus params: {minRechargePaise, bonusPaise}; intro_price params: {days, unitPricePaise}.
class Offer {
  const Offer({
    required this.id,
    required this.type,
    required this.title,
    this.params = const {},
    this.newCustomersOnly = false,
    required this.startDate,
    required this.endDate,
    this.perCustomerLimit = 0,
    this.active = true,
  });

  final String id;
  final String type; // 'recharge_bonus' | 'intro_price'
  final String title;
  final Map<String, int> params;
  final bool newCustomersOnly;
  final String startDate;
  final String endDate;
  final int perCustomerLimit; // 0 = unlimited
  final bool active;

  int param(String key) => params[key] ?? 0;

  factory Offer.fromMap(String id, Map<String, dynamic> map) => Offer(
        id: id,
        type: asString(map['type']),
        title: asString(map['title']),
        params: asMap(map['params']).map((k, v) => MapEntry(k, asInt(v))),
        newCustomersOnly: asBool(map['newCustomersOnly']),
        startDate: asString(map['startDate']),
        endDate: asString(map['endDate']),
        perCustomerLimit: asInt(map['perCustomerLimit']),
        active: asBool(map['active'], true),
      );

  Map<String, dynamic> toMap() => {
        'type': type,
        'title': title,
        'params': params,
        'newCustomersOnly': newCustomersOnly,
        'startDate': startDate,
        'endDate': endDate,
        'perCustomerLimit': perCustomerLimit,
        'active': active,
      };
}

/// offer_redemptions/{offerId}_{uid}
class OfferRedemption {
  const OfferRedemption({required this.id, required this.offerId, required this.uid, this.count = 0, this.totalDiscountPaise = 0});

  final String id;
  final String offerId;
  final String uid;
  final int count;
  final int totalDiscountPaise;

  factory OfferRedemption.fromMap(String id, Map<String, dynamic> map) => OfferRedemption(
        id: id,
        offerId: asString(map['offerId']),
        uid: asString(map['uid']),
        count: asInt(map['count']),
        totalDiscountPaise: asInt(map['totalDiscountPaise']),
      );

  Map<String, dynamic> toMap() => {'offerId': offerId, 'uid': uid, 'count': count, 'totalDiscountPaise': totalDiscountPaise};
}
