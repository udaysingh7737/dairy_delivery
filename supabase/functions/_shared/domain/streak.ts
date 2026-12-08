/**
 * Delivery streaks, evaluated once per customer per day after lockout. Pure.
 *
 *   delivered                                   -> +1
 *   skipped / paused / no order /
 *   missed_delivery_window / address_not_found  -> frozen (not the customer's fault
 *                                                  or the customer planned it)
 *   customer_unavailable / gate_locked /
 *   skipped_low_balance                         -> reset to 0 (customer's fault)
 */
import { IsoDate } from './time.ts';

export type DayOutcome = 'increment' | 'freeze' | 'reset';

export interface StreakData {
  current: number;
  best: number;
  lastDate: IsoDate | null;
  badges: string[];
}

export const MILESTONES = [7, 30, 90] as const;
export type Milestone = (typeof MILESTONES)[number];

export function emptyStreak(): StreakData {
  return { current: 0, best: 0, lastDate: null, badges: [] };
}

export function badgeFor(milestone: number): string {
  return `streak_${milestone}`;
}

/** Maps an order (or no order) for the day to a streak outcome. */
export function outcomeFor(order: { status: string; reason?: string | null } | null): DayOutcome {
  if (!order) return 'freeze';
  switch (order.status) {
    case 'delivered':
      return 'increment';
    case 'skipped_low_balance':
      return 'reset';
    case 'not_delivered':
      return order.reason === 'customer_unavailable' || order.reason === 'gate_locked' ? 'reset' : 'freeze';
    default:
      // skipped, paused, needs_review (admin hasn't decided), anything else
      return 'freeze';
  }
}

export interface StreakUpdate {
  streak: StreakData;
  /** Milestones reached for the first time today. */
  newMilestones: Milestone[];
}

/**
 * Applies one day. Idempotent: a date at or before lastDate is ignored, so
 * the tick job can run every 5 minutes without double counting.
 */
export function applyDay(streak: StreakData, date: IsoDate, outcome: DayOutcome): StreakUpdate {
  if (streak.lastDate && date <= streak.lastDate) return { streak, newMilestones: [] };

  let current = streak.current;
  if (outcome === 'increment') current += 1;
  if (outcome === 'reset') current = 0;

  // A milestone is awarded once in a customer's lifetime: the badge list
  // remembers it, so hitting 7 again after a reset gives nothing new.
  const newMilestones = MILESTONES.filter((m) => current === m && !streak.badges.includes(badgeFor(m)));

  return {
    streak: {
      current,
      best: Math.max(streak.best, current),
      lastDate: date,
      badges: [...streak.badges, ...newMilestones.map(badgeFor)],
    },
    newMilestones,
  };
}
