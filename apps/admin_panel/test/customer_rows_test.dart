import 'package:admin_panel/features/customers/customer_rows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  const toned = Product(id: 'p1', name: 'Toned Milk', unit: '500 ml', pricePaise: 3000);
  const curd = Product(id: 'p2', name: 'Curd', unit: '400 g', pricePaise: 4500);
  const priya = AppUser(
    uid: 'u1',
    role: 'customer',
    name: 'Priya Sharma',
    phone: '+919000000001',
    address: Address(text: 'B-12, Sector 21, Noida'),
  );
  const anita = AppUser(uid: 'u2', role: 'customer', name: 'Anita Desai', phone: '+919000000002');

  Subscription sub(String uid, String product, int qty, Freq freq) =>
      Subscription(id: '$uid$product', uid: uid, productId: product, qty: qty, freq: freq, startDate: '2026-12-01');

  test('rows join balance and a readable subscription summary', () {
    final rows = buildCustomerRows(
      [priya, anita],
      {'u1': 140000},
      [
        sub('u1', 'p1', 2, const Freq(type: 'daily')),
        sub('u1', 'p2', 1, const Freq(type: 'weekdays', days: [1, 4])),
      ],
      [toned, curd],
    );
    expect(rows[0].subscriptionSummary, '2 × Toned Milk (daily), 1 × Curd (Mon Thu)');
    expect(rows[0].balancePaise, 140000);
    expect(rows[1].subscriptionSummary, 'No active subscription');
    expect(rows[1].balancePaise, 0);
  });

  test('search matches name, phone (ignoring spaces) and address', () {
    final row = buildCustomerRows([priya], {}, [], [toned]).single;
    expect(row.matches(''), isTrue);
    expect(row.matches('priya'), isTrue);
    expect(row.matches('+91 90000 00001'), isTrue);
    expect(row.matches('sector 21'), isTrue);
    expect(row.matches('anita'), isFalse);
  });
}
