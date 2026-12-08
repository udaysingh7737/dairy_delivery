/**
 * IST business-time helpers. Pure: no database, no device clock.
 *
 * WHY a fixed offset: India has one time zone (+05:30) and no daylight saving,
 * so adding 330 minutes to UTC is always correct and needs no tz database.
 * The server's own TZ setting (or a phone's) never matters: we only ever look
 * at epoch milliseconds and shift them ourselves.
 */

export const IST_OFFSET_MS = 330 * 60 * 1000;
export const MINUTE_MS = 60 * 1000;
export const DAY_MS = 24 * 60 * MINUTE_MS;

/** Business dates are always 'YYYY-MM-DD' strings in IST. */
export type IsoDate = string;

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;
const HHMM_RE = /^([01]\d|2[0-3]):([0-5]\d)$/;

export function isIsoDate(value: unknown): value is IsoDate {
  if (typeof value !== 'string' || !DATE_RE.test(value)) return false;
  // Round-trip rejects things like 2026-02-31.
  return new Date(`${value}T00:00:00Z`).toISOString().slice(0, 10) === value;
}

export function isHHmm(value: unknown): value is string {
  return typeof value === 'string' && HHMM_RE.test(value);
}

/** The IST calendar date at instant `ms`. */
export function istDate(ms: number): IsoDate {
  return new Date(ms + IST_OFFSET_MS).toISOString().slice(0, 10);
}

/** Minutes since IST midnight at instant `ms` (0..1439). */
export function istMinutes(ms: number): number {
  const shifted = new Date(ms + IST_OFFSET_MS);
  return shifted.getUTCHours() * 60 + shifted.getUTCMinutes();
}

/** "20:00" -> 1200 */
export function parseHHmm(hhmm: string): number {
  const match = HHMM_RE.exec(hhmm);
  if (!match) throw new Error(`Bad time "${hhmm}", expected HH:mm`);
  return Number(match[1]) * 60 + Number(match[2]);
}

/** Epoch ms of `date` at `hhmm` IST, e.g. ('2026-12-08', '07:00'). */
export function istDateTimeToMs(date: IsoDate, hhmm: string): number {
  return Date.parse(`${date}T00:00:00Z`) - IST_OFFSET_MS + parseHHmm(hhmm) * MINUTE_MS;
}

export function addDays(date: IsoDate, days: number): IsoDate {
  return new Date(Date.parse(`${date}T00:00:00Z`) + days * DAY_MS).toISOString().slice(0, 10);
}

/** Whole days from `from` to `to` (negative if `to` is earlier). */
export function daysBetween(from: IsoDate, to: IsoDate): number {
  return Math.round((Date.parse(`${to}T00:00:00Z`) - Date.parse(`${from}T00:00:00Z`)) / DAY_MS);
}

/** ISO weekday: 1 = Monday ... 7 = Sunday (matches subscription freq.days). */
export function isoDow(date: IsoDate): number {
  const day = new Date(`${date}T00:00:00Z`).getUTCDay(); // 0 = Sunday
  return day === 0 ? 7 : day;
}

/** Inclusive list of dates from `from` to `to`. */
export function dateRange(from: IsoDate, to: IsoDate): IsoDate[] {
  const out: IsoDate[] = [];
  for (let d = from; d <= to; d = addDays(d, 1)) out.push(d);
  return out;
}
