import 'package:admin_panel/features/offers/offers_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  const bonus = Offer(
    id: 'recharge_2000',
    type: 'recharge_bonus',
    title: 'Recharge ₹2,000, get ₹100',
    params: {'minRechargePaise': 200000, 'bonusPaise': 10000},
    startDate: '2026-12-01',
    endDate: '2026-12-31',
    perCustomerLimit: 1,
  );
  const intro = Offer(
    id: 'intro_7days',
    type: 'intro_price',
    title: 'First week at ₹1',
    params: {'days': 7, 'unitPricePaise': 100},
    newCustomersOnly: true,
    startDate: '2026-12-01',
    endDate: '2026-12-31',
  );

  test('status follows the dates, and "off" always wins', () {
    expect(offerStatus(bonus, '2026-11-30'), OfferStatus.scheduled);
    expect(offerStatus(bonus, '2026-12-01'), OfferStatus.live); // start day is included
    expect(offerStatus(bonus, '2026-12-31'), OfferStatus.live); // end day is included
    expect(offerStatus(bonus, '2027-01-01'), OfferStatus.ended);
    expect(offerStatus(Offer.fromMap('x', {...bonus.toMap(), 'active': false}), '2026-12-10'), OfferStatus.off);
  });

  test('terms read in plain words', () {
    expect(offerTerms(bonus), 'Recharge ₹2,000 or more → ₹100 bonus · max 1 per customer');
    expect(offerTerms(intro), '₹1 per unit for the first 7 delivered days · new customers only');
  });

  test('usage and discount are summed per offer', () {
    final rows = buildOfferRows(
      [bonus, intro],
      const [
        OfferRedemption(id: 'recharge_2000_u1', offerId: 'recharge_2000', uid: 'u1', count: 1, totalDiscountPaise: 10000),
        OfferRedemption(id: 'recharge_2000_u2', offerId: 'recharge_2000', uid: 'u2', count: 1, totalDiscountPaise: 10000),
        OfferRedemption(id: 'intro_7days_u3', offerId: 'intro_7days', uid: 'u3', count: 5, totalDiscountPaise: 2900),
      ],
      '2026-12-10',
    );
    expect((rows[0].uses, rows[0].customers, rows[0].discountPaise), (2, 2, 20000));
    expect((rows[1].uses, rows[1].customers, rows[1].discountPaise), (5, 1, 2900));
  });
}
