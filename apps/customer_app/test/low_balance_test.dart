import 'package:customer_app/features/home/data/low_balance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

Subscription sub({
  String freq = 'daily',
  List<int> days = const [],
  int qty = 1,
  List<QtyChange> changes = const [],
  String status = 'active',
}) => Subscription(
  id: 's',
  uid: 'u',
  productId: 'milk',
  qty: qty,
  freq: Freq(type: freq, days: days),
  startDate: '2026-12-01',
  qtyChanges: changes,
  status: status,
);

void main() {
  const products = {'milk': Product(id: 'milk', name: 'Milk', unit: '500 ml', pricePaise: 3000, active: true)};

  test('daily 2 x ₹30 = ₹60 a day', () {
    expect(averageDailyCostPaise([sub(qty: 2)], products, '2026-12-08'), 6000);
  });

  test('alternate day costs half, weekdays costs days/7 (rounded up)', () {
    expect(averageDailyCostPaise([sub(freq: 'alternate')], products, '2026-12-08'), 1500);
    expect(
      averageDailyCostPaise(
        [
          sub(freq: 'weekdays', days: [1, 3, 5]),
        ],
        products,
        '2026-12-08',
      ),
      1286,
    ); // 9000/7
  });

  test('uses the qty change in force on the date; cancelled plans cost nothing', () {
    final changed = sub(qty: 1, changes: const [QtyChange(qty: 3, from: '2026-12-08')]);
    expect(averageDailyCostPaise([changed], products, '2026-12-07'), 3000);
    expect(averageDailyCostPaise([changed], products, '2026-12-08'), 9000);
    expect(averageDailyCostPaise([sub(status: 'cancelled')], products, '2026-12-08'), 0);
  });

  test('low balance = balance < days x daily cost', () {
    expect(isLowBalance(balancePaise: 11999, dailyCostPaise: 6000, days: 2), isTrue);
    expect(isLowBalance(balancePaise: 12000, dailyCostPaise: 6000, days: 2), isFalse);
    expect(isLowBalance(balancePaise: 0, dailyCostPaise: 0, days: 2), isFalse);
  });
}
