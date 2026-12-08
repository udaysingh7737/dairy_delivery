/**
 * Cutoff rule (CLAUDE.md): before the cutoff (default 20:00 IST) a customer can
 * still change tomorrow; after it, tomorrow is locked because demand has been
 * sent to the dairy and the rider's load is fixed.
 *
 *   firstEditableDate(now) = nowIST < cutoff ? today+1 : today+2
 *
 * Any change aimed at an earlier date is moved forward to firstEditableDate,
 * and the app tells the customer where it landed (`effectiveFrom`).
 */
import { addDays, IsoDate, istDate, istMinutes, parseHHmm } from './time.ts';

export function isAfterCutoff(nowMs: number, cutoff: string): boolean {
  return istMinutes(nowMs) >= parseHHmm(cutoff);
}

export function firstEditableDate(nowMs: number, cutoff: string): IsoDate {
  const today = istDate(nowMs);
  return isAfterCutoff(nowMs, cutoff) ? addDays(today, 2) : addDays(today, 1);
}

export interface CutoffResult {
  effectiveFrom: IsoDate;
  /** True when the requested date was too early and got pushed forward. */
  moved: boolean;
}

export function applyCutoff(targetDate: IsoDate, nowMs: number, cutoff: string): CutoffResult {
  const first = firstEditableDate(nowMs, cutoff);
  return targetDate < first ? { effectiveFrom: first, moved: true } : { effectiveFrom: targetDate, moved: false };
}

/** Add-ons only exist for tomorrow, so after cutoff they are rejected, not moved. */
export function canAddOnTomorrow(nowMs: number, cutoff: string): boolean {
  return !isAfterCutoff(nowMs, cutoff);
}
