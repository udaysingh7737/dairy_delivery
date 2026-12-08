import { addDays } from '../../../supabase/functions/_shared/domain/time.ts';
import { applyDay, emptyStreak, outcomeFor, StreakData } from '../../../supabase/functions/_shared/domain/streak.ts';

const D0 = '2026-12-01';

/** Runs a list of orders (one per day from D0) through the streak. */
function run(orders: Array<{ status: string; reason?: string } | null>, start: StreakData = emptyStreak()) {
  let streak = start;
  const milestones: number[] = [];
  orders.forEach((order, i) => {
    const r = applyDay(streak, addDays(D0, i), outcomeFor(order));
    streak = r.streak;
    milestones.push(...r.newMilestones);
  });
  return { streak, milestones };
}

const delivered = { status: 'delivered' };

describe('streak', () => {
  test('delivered days count up', () => {
    expect(run([delivered, delivered, delivered]).streak.current).toBe(3);
  });

  test('pause, skip, no order, missed window and address_not_found freeze the streak', () => {
    const { streak } = run([
      delivered,
      { status: 'paused' },
      { status: 'skipped' },
      null,
      { status: 'not_delivered', reason: 'missed_delivery_window' },
      { status: 'not_delivered', reason: 'address_not_found' },
      delivered,
    ]);
    expect(streak.current).toBe(2);
  });

  test.each([
    { status: 'not_delivered', reason: 'customer_unavailable' },
    { status: 'not_delivered', reason: 'gate_locked' },
    { status: 'skipped_low_balance' },
  ])('customer fault resets: %o', (fault) => {
    const { streak } = run([delivered, delivered, fault]);
    expect(streak.current).toBe(0);
    expect(streak.best).toBe(2);
  });

  test('milestone 7 awarded once, never again after a reset', () => {
    const seven = Array(7).fill(delivered);
    const first = run(seven);
    expect(first.milestones).toEqual([7]);
    expect(first.streak.badges).toEqual(['streak_7']);

    const again = run([{ status: "skipped_low_balance" }, ...seven], { ...first.streak, lastDate: null });
    expect(again.streak.current).toBe(7);
    expect(again.milestones).toEqual([]);
  });

  test('same day applied twice is a no-op (tick runs every 5 min)', () => {
    const once = applyDay(emptyStreak(), D0, 'increment');
    const twice = applyDay(once.streak, D0, 'increment');
    expect(twice.streak.current).toBe(1);
    expect(twice.newMilestones).toEqual([]);
  });
});
