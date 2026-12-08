/**
 * Which dates a subscription delivers, and how much. Pure.
 *
 * Order of rules for a date:
 *   1. outside [startDate, endDate) -> nothing
 *   2. frequency says no delivery that day -> nothing
 *   3. date in skips -> 'skipped'
 *   4. date inside a pause -> 'paused'
 *   5. otherwise 'scheduled' with the qty in force on that date
 * Skips/pauses still produce an order row so the customer's calendar shows them.
 */
import { addDays, daysBetween, IsoDate, isoDow } from './time.ts';

export type FreqType = 'daily' | 'alternate' | 'weekdays';

export interface Freq {
  type: FreqType;
  /** Only for 'weekdays': 1 = Mon .. 7 = Sun. */
  days: number[];
}

export interface Pause {
  from: IsoDate;
  to: IsoDate; // inclusive
}

export interface QtyChange {
  qty: number;
  from: IsoDate;
}

export interface SubscriptionData {
  uid: string;
  productId: string;
  qty: number;
  freq: Freq;
  startDate: IsoDate;
  pauses: Pause[];
  skips: IsoDate[];
  qtyChanges: QtyChange[];
  status: 'active' | 'cancelled';
  /**
   * Addition to the CLAUDE.md schema: first date with NO delivery after a cancel.
   * Cancelling after cutoff must not remove tomorrow's locked order, so we store
   * where the cancel takes effect instead of just flipping status.
   */
  endDate?: IsoDate | null;
  /** Addition: set when the intro_price offer was granted to this subscription. */
  introOfferId?: string | null;
}

export type DayStatus = 'scheduled' | 'skipped' | 'paused';

export interface DayPlan {
  status: DayStatus;
  qty: number;
}

/** Does the frequency pattern fall on this date? (ignores skips/pauses) */
export function matchesFrequency(sub: SubscriptionData, date: IsoDate): boolean {
  switch (sub.freq.type) {
    case 'daily':
      return true;
    case 'alternate':
      // Every other day counted from the start date: start, start+2, start+4...
      return daysBetween(sub.startDate, date) % 2 === 0;
    case 'weekdays':
      return sub.freq.days.includes(isoDow(date));
  }
}

/** Qty in force on `date`: the latest qtyChange whose `from` <= date, else base qty. */
export function qtyOn(sub: SubscriptionData, date: IsoDate): number {
  let qty = sub.qty;
  let latestFrom = '';
  for (const change of sub.qtyChanges) {
    if (change.from <= date && change.from >= latestFrom) {
      qty = change.qty;
      latestFrom = change.from;
    }
  }
  return qty;
}

export function isPaused(sub: SubscriptionData, date: IsoDate): boolean {
  return sub.pauses.some((p) => p.from <= date && date <= p.to);
}

/** What this subscription contributes on `date`, or null if nothing. */
export function subscriptionDay(sub: SubscriptionData, date: IsoDate): DayPlan | null {
  if (date < sub.startDate) return null;
  if (sub.endDate && date >= sub.endDate) return null;
  if (!matchesFrequency(sub, date)) return null;

  const qty = qtyOn(sub, date);
  if (qty <= 0) return null;
  if (sub.skips.includes(date)) return { status: 'skipped', qty };
  if (isPaused(sub, date)) return { status: 'paused', qty };
  return { status: 'scheduled', qty };
}

/** All dates in [from, to] on which the subscription actually delivers. */
export function deliveryDates(sub: SubscriptionData, from: IsoDate, to: IsoDate): IsoDate[] {
  const out: IsoDate[] = [];
  for (let i = 0; i <= daysBetween(from, to); i++) {
    const date = addDays(from, i);
    if (subscriptionDay(sub, date)?.status === 'scheduled') out.push(date);
  }
  return out;
}


/**
 * First date on/after `from` that would actually deliver (ignoring skips and
 * pauses). Used so "skip" after cutoff lands on the next real delivery, e.g.
 * an alternate-day customer's skip doesn't fall on an off day and do nothing.
 */
export function nextDeliveryDate(sub: SubscriptionData, from: IsoDate, maxDays = 60): IsoDate | null {
  const start = from < sub.startDate ? sub.startDate : from;
  for (let i = 0; i <= maxDays; i++) {
    const date = addDays(start, i);
    if (sub.endDate && date >= sub.endDate) return null;
    if (matchesFrequency(sub, date) && qtyOn(sub, date) > 0) return date;
  }
  return null;
}

/**
 * Average cost per calendar day in paise, rounded up, for the low-balance
 * warning ("balance < lowBalanceDays x daily cost"). Alternate-day costs half
 * a day; weekdays cost days/7.
 */
export function averageDailyCostPaise(subs: SubscriptionData[], priceOf: (productId: string) => number, date: IsoDate): number {
  let perWeek = 0;
  for (const sub of subs) {
    if (sub.status !== 'active' || (sub.endDate && sub.endDate <= date)) continue;
    const daysPerWeek = sub.freq.type === 'daily' ? 7 : sub.freq.type === 'alternate' ? 3.5 : sub.freq.days.length;
    perWeek += qtyOn(sub, date) * priceOf(sub.productId) * daysPerWeek;
  }
  return Math.ceil(perWeek / 7);
}
