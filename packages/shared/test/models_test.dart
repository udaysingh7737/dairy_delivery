import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  test('Order round-trips through toMap/fromMap', () {
    final map = {
      'date': '2026-12-08',
      'uid': 'cust_active',
      'customerName': 'Priya Sharma',
      'address': {'text': 'B-12, Sector 21', 'lat': 28.59, 'lng': 77.34},
      'instructions': 'Ring bell',
      'routeId': 'route_a',
      'riderId': 'rider_a',
      'stopSeq': 1,
      'items': [
        {'productId': 'toned_milk', 'name': 'Toned Milk', 'unit': '500 ml', 'qty': 2, 'unitPaise': 3000, 'offerPaise': 0, 'source': 'sub', 'returnable': false},
      ],
      'totalPaise': 6000,
      'status': 'scheduled',
      'reason': null,
      'proof': null,
      'locked': false,
      'review': null,
      'updatedAt': null,
    };
    final order = Order.fromMap('2026-12-08_cust_active', map);
    expect(order.items.single.lineTotalPaise, 6000);
    expect(order.address!.lat, 28.59);
    expect(order.toMap(), map);
  });

  test('money from callable JSON stays int even if it arrives as a double', () {
    final txn = WalletTxn.fromMap('t1', {'uid': 'u', 'type': 'debit', 'kind': 'delivery', 'amountPaise': 6000.0, 'balanceAfter': 134000});
    expect(txn.amountPaise, isA<int>());
    expect(txn.signedPaise, -6000);
  });

  test('Subscription with pauses, skips and qty changes', () {
    final sub = Subscription.fromMap('s1', {
      'uid': 'u',
      'productId': 'milk',
      'qty': 1,
      'freq': {'type': 'weekdays', 'days': [1, 3, 5]},
      'startDate': '2026-12-01',
      'pauses': [
        {'from': '2026-12-10', 'to': '2026-12-12'},
      ],
      'skips': ['2026-12-08'],
      'qtyChanges': [
        {'qty': 2, 'from': '2026-12-15'},
      ],
      'status': 'active',
    });
    expect(sub.freq.days, [1, 3, 5]);
    expect(sub.pauses.single.to, '2026-12-12');
    expect(Subscription.fromMap('s1', sub.toMap()).qtyChanges.single.qty, 2);
  });

  test('streak next milestone', () {
    expect(const Streak(current: 12).nextMilestone, 30);
    expect(const Streak(current: 95).nextMilestone, isNull);
  });

  test('sync anchor survives being stored as JSON on a queued tap', () {
    const a = SyncAnchor(serverTimeMs: 1, riderId: 'r', date: '2026-12-08', elapsedMs: 2, bootCount: 3, sig: 'abc');
    expect(SyncAnchor.fromMap(a.toMap()).toMap(), a.toMap());
  });
}
