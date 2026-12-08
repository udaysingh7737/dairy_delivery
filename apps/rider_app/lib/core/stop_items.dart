import 'dart:convert';

import 'package:shared/shared.dart';

import 'db/rider_db.dart';

/// One line of a stop: "2 × Toned Milk (500 ml)".
class StopItem {
  const StopItem({required this.productId, required this.name, required this.unit, required this.qty, this.returnable = false});

  final String productId;
  final String name;
  final String unit;
  final int qty;
  final bool returnable;

  String get label => '$qty × $name ($unit)';

  Map<String, dynamic> toMap() => {'productId': productId, 'name': name, 'unit': unit, 'qty': qty, 'returnable': returnable};

  factory StopItem.fromMap(Map<String, dynamic> map) => StopItem(
    productId: asString(map['productId']),
    name: asString(map['name']),
    unit: asString(map['unit']),
    qty: asInt(map['qty']),
    returnable: asBool(map['returnable']),
  );

  static String encode(List<OrderItem> items) =>
      jsonEncode([for (final i in items) StopItem(productId: i.productId, name: i.name, unit: i.unit, qty: i.qty, returnable: i.returnable).toMap()]);
}

extension StopItems on Stop {
  List<StopItem> get items => [for (final m in jsonDecode(itemsJson) as List) StopItem.fromMap(Map<String, dynamic>.from(m as Map))];

  /// Returnable-bottle units this stop is handing over (0 if none).
  int get returnableQty => items.where((i) => i.returnable).fold(0, (sum, i) => sum + i.qty);
}

/// Pickup summary: total units per product, e.g. Toned Milk (500 ml) → 34.
Map<String, int> pickupTotals(Iterable<Stop> stops) {
  final totals = <String, int>{};
  for (final stop in stops) {
    for (final item in stop.items) {
      final key = '${item.name} (${item.unit})';
      totals[key] = (totals[key] ?? 0) + item.qty;
    }
  }
  return totals;
}
