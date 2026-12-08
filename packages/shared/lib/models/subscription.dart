import 'map_utils.dart';

/// freq.type: 'daily' | 'alternate' | 'weekdays'; days: 1 = Mon … 7 = Sun (weekdays only).
class Freq {
  const Freq({required this.type, this.days = const []});

  final String type;
  final List<int> days;

  factory Freq.fromMap(Map<String, dynamic> map) => Freq(type: asString(map['type'], 'daily'), days: asIntList(map['days']));

  Map<String, dynamic> toMap() => {'type': type, 'days': days};
}

class Pause {
  const Pause({required this.from, required this.to});

  final String from; // YYYY-MM-DD, inclusive
  final String to; // YYYY-MM-DD, inclusive

  factory Pause.fromMap(Map<String, dynamic> map) => Pause(from: asString(map['from']), to: asString(map['to']));

  Map<String, dynamic> toMap() => {'from': from, 'to': to};
}

class QtyChange {
  const QtyChange({required this.qty, required this.from});

  final int qty;
  final String from; // YYYY-MM-DD

  factory QtyChange.fromMap(Map<String, dynamic> map) => QtyChange(qty: asInt(map['qty']), from: asString(map['from']));

  Map<String, dynamic> toMap() => {'qty': qty, 'from': from};
}

/// subscriptions/{id}
class Subscription {
  const Subscription({
    required this.id,
    required this.uid,
    required this.productId,
    required this.qty,
    required this.freq,
    required this.startDate,
    this.pauses = const [],
    this.skips = const [],
    this.qtyChanges = const [],
    this.status = 'active',
    this.endDate,
    this.introOfferId,
    this.createdAt,
  });

  final String id;
  final String uid;
  final String productId;
  final int qty;
  final Freq freq;
  final String startDate;
  final List<Pause> pauses;
  final List<String> skips;
  final List<QtyChange> qtyChanges;
  final String status; // 'active' | 'cancelled'
  /// Addition to CLAUDE.md: first date with no delivery after a cancel.
  final String? endDate;
  /// Addition to CLAUDE.md: set when the intro offer was granted.
  final String? introOfferId;
  final DateTime? createdAt;

  bool get isActive => status == 'active';

  factory Subscription.fromMap(String id, Map<String, dynamic> map) => Subscription(
        id: id,
        uid: asString(map['uid']),
        productId: asString(map['productId']),
        qty: asInt(map['qty'], 1),
        freq: Freq.fromMap(asMap(map['freq'])),
        startDate: asString(map['startDate']),
        pauses: asMapList(map['pauses']).map(Pause.fromMap).toList(),
        skips: asStringList(map['skips']),
        qtyChanges: asMapList(map['qtyChanges']).map(QtyChange.fromMap).toList(),
        status: asString(map['status'], 'active'),
        endDate: asStringOrNull(map['endDate']),
        introOfferId: asStringOrNull(map['introOfferId']),
        createdAt: asDateTime(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'productId': productId,
        'qty': qty,
        'freq': freq.toMap(),
        'startDate': startDate,
        'pauses': pauses.map((p) => p.toMap()).toList(),
        'skips': skips,
        'qtyChanges': qtyChanges.map((q) => q.toMap()).toList(),
        'status': status,
        'endDate': endDate,
        'introOfferId': introOfferId,
        'createdAt': toIso(createdAt),
      };
}
