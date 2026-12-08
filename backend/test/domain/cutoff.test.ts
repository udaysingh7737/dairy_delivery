import { applyCutoff, canAddOnTomorrow, firstEditableDate } from '../../../supabase/functions/_shared/domain/cutoff.ts';
import { averageDailyCostPaise, deliveryDates, nextDeliveryDate, subscriptionDay, SubscriptionData } from '../../../supabase/functions/_shared/domain/schedule.ts';
import { istDateTimeToMs } from '../../../supabase/functions/_shared/domain/time.ts';

const CUTOFF = '20:00';
const MON = '2026-12-07';

describe('cutoff', () => {
  test('19:59 IST: tomorrow is still editable', () => {
    const now = istDateTimeToMs(MON, '19:59');
    expect(firstEditableDate(now, CUTOFF)).toBe('2026-12-08');
    expect(applyCutoff('2026-12-08', now, CUTOFF)).toEqual({ effectiveFrom: '2026-12-08', moved: false });
    expect(canAddOnTomorrow(now, CUTOFF)).toBe(true);
  });

  test('20:05 IST: tomorrow is locked, a skip for tomorrow moves to the day after', () => {
    const now = istDateTimeToMs(MON, '20:05');
    expect(firstEditableDate(now, CUTOFF)).toBe('2026-12-09');
    expect(applyCutoff('2026-12-08', now, CUTOFF)).toEqual({ effectiveFrom: '2026-12-09', moved: true });
    expect(canAddOnTomorrow(now, CUTOFF)).toBe(false);
  });

  test('exactly 20:00 counts as after cutoff', () => {
    expect(firstEditableDate(istDateTimeToMs(MON, '20:00'), CUTOFF)).toBe('2026-12-09');
  });

  test('a later target date is never moved', () => {
    const now = istDateTimeToMs(MON, '23:00');
    expect(applyCutoff('2026-12-12', now, CUTOFF)).toEqual({ effectiveFrom: '2026-12-12', moved: false });
  });

  describe('device / server time zone is irrelevant', () => {
    const originalTz = process.env.TZ;
    afterEach(() => {
      process.env.TZ = originalTz;
    });

    test.each(['America/New_York', 'Pacific/Kiritimati', 'UTC', 'Asia/Kolkata'])('TZ=%s gives the same answer', (tz) => {
      process.env.TZ = tz;
      // 20:05 IST = 14:35 UTC = 09:35 in New York, but the business answer is the same.
      const now = Date.parse('2026-12-07T14:35:00Z');
      expect(firstEditableDate(now, CUTOFF)).toBe('2026-12-09');
      const before = Date.parse('2026-12-07T14:29:00Z'); // 19:59 IST
      expect(firstEditableDate(before, CUTOFF)).toBe('2026-12-08');
    });
  });
});

describe('schedule', () => {
  const base: SubscriptionData = {
    uid: 'u1',
    productId: 'milk',
    qty: 1,
    freq: { type: 'daily', days: [] },
    startDate: MON,
    pauses: [],
    skips: [],
    qtyChanges: [],
    status: 'active',
  };

  test('alternate-day delivers every other day from the start date', () => {
    const sub = { ...base, freq: { type: 'alternate' as const, days: [] } };
    expect(deliveryDates(sub, '2026-12-07', '2026-12-13')).toEqual(['2026-12-07', '2026-12-09', '2026-12-11', '2026-12-13']);
    expect(subscriptionDay(sub, '2026-12-08')).toBeNull();
  });

  test('alternate-day + skip after cutoff: skip lands on the next real delivery date', () => {
    const sub = { ...base, freq: { type: 'alternate' as const, days: [] } };
    // 20:05 Mon: Tue 8th is locked. Alternate days are 7, 9, 11...
    const now = istDateTimeToMs(MON, '20:05');
    const { effectiveFrom } = applyCutoff('2026-12-08', now, CUTOFF);
    expect(effectiveFrom).toBe('2026-12-09');
    const skipped = { ...sub, skips: [effectiveFrom] };
    expect(subscriptionDay(skipped, '2026-12-09')).toEqual({ status: 'skipped', qty: 1 });
    expect(subscriptionDay(skipped, '2026-12-11')).toEqual({ status: 'scheduled', qty: 1 });
  });

  test('weekdays uses ISO days (1=Mon..7=Sun)', () => {
    const sub = { ...base, freq: { type: 'weekdays' as const, days: [1, 3, 5] } };
    expect(deliveryDates(sub, '2026-12-07', '2026-12-13')).toEqual(['2026-12-07', '2026-12-09', '2026-12-11']);
  });

  test('pauses, skips, qty changes and end date', () => {
    const sub: SubscriptionData = {
      ...base,
      pauses: [{ from: '2026-12-09', to: '2026-12-10' }],
      skips: ['2026-12-08'],
      qtyChanges: [
        { qty: 2, from: '2026-12-11' },
        { qty: 3, from: '2026-12-12' },
      ],
      endDate: '2026-12-13',
    };
    expect(subscriptionDay(sub, '2026-12-06')).toBeNull(); // before start
    expect(subscriptionDay(sub, '2026-12-07')).toEqual({ status: 'scheduled', qty: 1 });
    expect(subscriptionDay(sub, '2026-12-08')).toEqual({ status: 'skipped', qty: 1 });
    expect(subscriptionDay(sub, '2026-12-10')).toEqual({ status: 'paused', qty: 1 });
    expect(subscriptionDay(sub, '2026-12-11')).toEqual({ status: 'scheduled', qty: 2 });
    expect(subscriptionDay(sub, '2026-12-12')).toEqual({ status: 'scheduled', qty: 3 });
    expect(subscriptionDay(sub, '2026-12-13')).toBeNull(); // cancelled from here
  });

  test('nextDeliveryDate skips off days for alternate and weekdays', () => {
    const alt = { ...base, freq: { type: 'alternate' as const, days: [] } };
    expect(nextDeliveryDate(alt, '2026-12-08')).toBe('2026-12-09');
    const wk = { ...base, freq: { type: 'weekdays' as const, days: [6] } }; // Saturdays
    expect(nextDeliveryDate(wk, '2026-12-08')).toBe('2026-12-12');
    expect(nextDeliveryDate({ ...base, endDate: '2026-12-08' }, '2026-12-08')).toBeNull();
  });

  test('average daily cost is weighted by frequency and rounded up', () => {
    const price = () => 3000;
    const daily = { ...base, qty: 2 }; // 6000/day
    const alt = { ...base, freq: { type: 'alternate' as const, days: [] } }; // 1500/day
    const sat = { ...base, freq: { type: 'weekdays' as const, days: [6] } }; // 3000/7 = 428.57
    expect(averageDailyCostPaise([daily, alt, sat], price, MON)).toBe(6000 + 1500 + 429);
    expect(averageDailyCostPaise([{ ...daily, status: 'cancelled' }], price, MON)).toBe(0);
  });
});
