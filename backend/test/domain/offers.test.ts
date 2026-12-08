import { canRedeem, introEligible, normalizeAddress, Offer, rechargeBonus } from '../../../supabase/functions/_shared/domain/offers.ts';
import { OrderItem, priceOrder } from '../../../supabase/functions/_shared/domain/pricing.ts';

const TODAY = '2026-12-07';
const bonusOffer: Offer = {
  id: 'recharge2000',
  type: 'recharge_bonus',
  title: 'Recharge ₹2,000, get ₹100',
  params: { minRechargePaise: 200000, bonusPaise: 10000 },
  newCustomersOnly: false,
  startDate: '2026-12-01',
  endDate: '2026-12-31',
  perCustomerLimit: 1,
  active: true,
};

describe('recharge bonus', () => {
  const args = { offers: [bonusOffer], date: TODAY, redemptions: {}, isNewCustomer: false };

  test('below threshold: no bonus', () => {
    expect(rechargeBonus({ ...args, amountPaise: 199999 })).toBeNull();
  });

  test('at threshold: ₹100 bonus', () => {
    expect(rechargeBonus({ ...args, amountPaise: 200000 })).toEqual({ offerId: 'recharge2000', title: bonusOffer.title, bonusPaise: 10000 });
  });

  test('per-customer limit: second recharge gets nothing', () => {
    expect(rechargeBonus({ ...args, amountPaise: 500000, redemptions: { recharge2000: 1 } })).toBeNull();
  });

  test('inactive or expired offer: nothing', () => {
    expect(rechargeBonus({ ...args, amountPaise: 200000, offers: [{ ...bonusOffer, active: false }] })).toBeNull();
    expect(rechargeBonus({ ...args, amountPaise: 200000, date: '2027-01-01' })).toBeNull();
  });

  test('newCustomersOnly blocks existing customers', () => {
    const offer = { ...bonusOffer, newCustomersOnly: true };
    expect(canRedeem(offer, 0, false)).toBe(false);
    expect(canRedeem(offer, 0, true)).toBe(true);
  });
});

describe('intro price', () => {
  const milk: OrderItem = { productId: 'milk', name: 'Toned Milk', unit: '500 ml', qty: 2, unitPaise: 3000, offerPaise: 0, source: 'sub' };
  const curd: OrderItem = { productId: 'curd', name: 'Curd', unit: '400 g', qty: 1, unitPaise: 4500, offerPaise: 0, source: 'addon' };
  const intro = { offerId: 'intro', productId: 'milk', unitPricePaise: 100, days: 7 };

  test('applies ₹1/unit to the first subscription product only', () => {
    const priced = priceOrder([milk, curd], { ...intro, deliveredDays: 0 });
    expect(priced.introApplied).toBe(true);
    expect(priced.items[0].offerPaise).toBe(2 * (3000 - 100));
    expect(priced.items[1].offerPaise).toBe(0); // add-ons pay full price
    expect(priced.totalPaise).toBe(2 * 100 + 4500);
  });

  test('day 7 still discounted, stops after 7 delivered days', () => {
    expect(priceOrder([milk], { ...intro, deliveredDays: 6 }).totalPaise).toBe(200);
    const day8 = priceOrder([milk], { ...intro, deliveredDays: 7 });
    expect(day8.introApplied).toBe(false);
    expect(day8.totalPaise).toBe(6000);
  });

  test('without an intro everything is list price', () => {
    expect(priceOrder([milk, curd], null).totalPaise).toBe(6000 + 4500);
  });

  test('abuse guard: same address or device is not eligible', () => {
    expect(introEligible({ isFirstSubscription: true, addressAlreadyUsed: false, deviceAlreadyUsed: false })).toBe(true);
    expect(introEligible({ isFirstSubscription: true, addressAlreadyUsed: true, deviceAlreadyUsed: false })).toBe(false);
    expect(introEligible({ isFirstSubscription: true, addressAlreadyUsed: false, deviceAlreadyUsed: true })).toBe(false);
    expect(introEligible({ isFirstSubscription: false, addressAlreadyUsed: false, deviceAlreadyUsed: false })).toBe(false);
    expect(normalizeAddress('Flat 4B, Green Park!')).toBe(normalizeAddress('flat 4-b  green park'));
  });
});
