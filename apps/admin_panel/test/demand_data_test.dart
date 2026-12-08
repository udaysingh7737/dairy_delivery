import 'package:admin_panel/features/demand/demand_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

OrderItem item(String id, String name, int qty, {String source = 'sub'}) =>
    OrderItem(productId: id, name: name, unit: '500 ml', qty: qty, unitPaise: 3000, source: source);

Order order(String uid, String status, List<OrderItem> items) =>
    Order(id: '2026-12-08_$uid', date: '2026-12-08', uid: uid, customerName: uid, status: status, items: items);

void main() {
  final orders = [
    order('a', OrderStatus.scheduled, [item('toned', 'Toned Milk', 2)]),
    order('b', OrderStatus.scheduled, [item('toned', 'Toned Milk', 1), item('curd', 'Curd', 1, source: 'reward')]),
    order('c', OrderStatus.skipped, [item('toned', 'Toned Milk', 5)]),
    order('d', OrderStatus.skippedLowBalance, [item('toned', 'Toned Milk', 5)]),
    order('e', OrderStatus.paused, [item('curd', 'Curd', 3)]),
  ];

  test('live demand sums only scheduled orders, reward items included', () {
    final d = buildDemand('2026-12-08', orders, null);
    expect({for (final l in d.lines) l.productId: l.qty}, {'toned': 3, 'curd': 1});
    expect(d.stops, 2);
    expect(d.totalUnits, 4);
    expect(d.locked, isFalse);
  });

  test('a locked snapshot wins over the live orders', () {
    final doc = Demand(
      date: '2026-12-08',
      locked: true,
      items: {'toned': const DemandLine(name: 'Toned Milk', qty: 2)},
    );
    final d = buildDemand('2026-12-08', orders, doc);
    expect(d.locked, isTrue);
    expect(d.lines.single.qty, 2);
  });

  test('CSV has a header, one row per product and a total; commas are quoted', () {
    final d = buildDemand('2026-12-08', orders, null);
    expect(demandCsv(d), 'date,product,quantity\n2026-12-08,Curd (500 ml),1\n2026-12-08,Toned Milk (500 ml),3\n2026-12-08,TOTAL UNITS,4\n');
    final tricky = DemandSummary(
      date: '2026-12-08',
      stops: 1,
      locked: false,
      lines: const [ProductDemand(productId: 'x', name: 'Ghee, "desi"', qty: 1)],
    );
    expect(demandCsv(tricky), contains('"Ghee, ""desi"""'));
  });
}
