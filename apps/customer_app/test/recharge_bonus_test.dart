import 'package:customer_app/features/wallet/data/recharge_bonus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  const offer = Offer(
    id: 'recharge_2000',
    type: 'recharge_bonus',
    title: 'Recharge ₹2,000, get ₹100',
    params: {'minRechargePaise': 200000, 'bonusPaise': 10000},
    startDate: '2026-12-01',
    endDate: '2026-12-31',
    perCustomerLimit: 1,
  );

  BonusPreview? preview(int amount, {Map<String, int> used = const {}}) =>
      rechargeBonus(offers: [offer], amountPaise: amount, today: '2026-12-08', redemptions: used, isNewCustomer: false);

  test('₹2,000 gets the ₹100 bonus, ₹1,000 does not', () {
    expect(preview(200000)?.bonusPaise, 10000);
    expect(preview(100000), isNull);
  });

  test('per-customer limit: no bonus once used', () {
    expect(preview(200000, used: {'recharge_2000': 1}), isNull);
  });
}
