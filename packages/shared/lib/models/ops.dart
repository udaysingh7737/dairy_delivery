import 'map_utils.dart';

/// delivery_events/{eventId} — the stored result of one rider tap.
class DeliveryEvent {
  const DeliveryEvent({required this.id, required this.orderId, required this.riderId, required this.action, this.result = const {}, this.processedAt});

  final String id;
  final String orderId;
  final String riderId;
  final String action; // 'delivered' | 'not_delivered'
  final Map<String, dynamic> result;
  final DateTime? processedAt;

  factory DeliveryEvent.fromMap(String id, Map<String, dynamic> map) => DeliveryEvent(
        id: id,
        orderId: asString(map['orderId']),
        riderId: asString(map['riderId']),
        action: asString(map['action']),
        result: asMap(map['result']),
        processedAt: asDateTime(map['processedAt']),
      );

  Map<String, dynamic> toMap() => {'orderId': orderId, 'riderId': riderId, 'action': action, 'result': result, 'processedAt': toIso(processedAt)};
}

class DemandLine {
  const DemandLine({required this.name, required this.qty});

  final String name;
  final int qty;

  factory DemandLine.fromMap(Map<String, dynamic> map) => DemandLine(name: asString(map['name']), qty: asInt(map['qty']));

  Map<String, dynamic> toMap() => {'name': name, 'qty': qty};
}

/// demand/{date} — locked at cutoff; what the dairy must supply for that day.
class Demand {
  const Demand({required this.date, this.items = const {}, this.locked = false, this.lockedAt});

  final String date;
  final Map<String, DemandLine> items; // productId → line
  final bool locked;
  final DateTime? lockedAt;

  factory Demand.fromMap(String date, Map<String, dynamic> map) => Demand(
        date: date,
        items: asMap(map['items']).map((k, v) => MapEntry(k, DemandLine.fromMap(asMap(v)))),
        locked: asBool(map['locked']),
        lockedAt: asDateTime(map['lockedAt']),
      );

  Map<String, dynamic> toMap() => {'items': items.map((k, v) => MapEntry(k, v.toMap())), 'locked': locked, 'lockedAt': toIso(lockedAt)};
}

/// audit_logs/{id}
class AuditLog {
  const AuditLog({required this.id, required this.actorUid, required this.action, required this.target, required this.reason, this.createdAt});

  final String id;
  final String actorUid;
  final String action;
  final String target;
  final String reason;
  final DateTime? createdAt;

  factory AuditLog.fromMap(String id, Map<String, dynamic> map) => AuditLog(
        id: id,
        actorUid: asString(map['actorUid']),
        action: asString(map['action']),
        target: asString(map['target']),
        reason: asString(map['reason']),
        createdAt: asDateTime(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {'actorUid': actorUid, 'action': action, 'target': target, 'reason': reason, 'createdAt': toIso(createdAt)};
}

/// settings/ops — admin-editable via adminUpdateSettings.
class OpsSettings {
  const OpsSettings({this.cutoff = '20:00', this.lockout = '07:00', this.windowStart = '05:00', this.lowBalanceDays = 2});

  final String cutoff;
  final String lockout;
  final String windowStart;
  final int lowBalanceDays;

  factory OpsSettings.fromMap(Map<String, dynamic> map) => OpsSettings(
        cutoff: asString(map['cutoff'], '20:00'),
        lockout: asString(map['lockout'], '07:00'),
        windowStart: asString(map['windowStart'], '05:00'),
        lowBalanceDays: asInt(map['lowBalanceDays'], 2),
      );

  Map<String, dynamic> toMap() => {'cutoff': cutoff, 'lockout': lockout, 'windowStart': windowStart, 'lowBalanceDays': lowBalanceDays};
}
