import 'package:customer_app/features/subscriptions/data/intro_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  const milk = Product(id: 'milk', name: 'Milk', unit: '500 ml', pricePaise: 3000);
  const intro = Offer(
    id: 'intro',
    type: 'intro_price',
    title: '₹1 milk for 7 days',
    params: {'days': 7, 'unitPricePaise': 100},
    newCustomersOnly: true,
    startDate: '2026-12-01',
    endDate: '2026-12-31',
    perCustomerLimit: 1,
    active: true,
  );

  test('new customer sees the saving: (₹30 − ₹1) × qty 2 × 7 days', () {
    final p = introPreview(offers: [intro], hasAnySubscription: false, product: milk, qty: 2, today: '2026-12-08');
    expect(p?.savingPaise, 2900 * 2 * 7);
  });

  test('no preview for a customer who already subscribed, or when the offer ended', () {
    expect(introPreview(offers: [intro], hasAnySubscription: true, product: milk, qty: 1, today: '2026-12-08'), isNull);
    expect(introPreview(offers: [intro], hasAnySubscription: false, product: milk, qty: 1, today: '2027-01-01'), isNull);
  });
}
