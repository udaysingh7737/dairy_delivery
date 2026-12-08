import { addDays, daysBetween, istDate, istDateTimeToMs, istMinutes, isIsoDate, isoDow } from '../../../supabase/functions/_shared/domain/time.ts';

describe('time (IST)', () => {
  test('UTC 18:30 is already the next IST day', () => {
    const ms = Date.parse('2026-12-07T18:30:00Z'); // 00:00 IST on 8 Dec
    expect(istDate(ms)).toBe('2026-12-08');
    expect(istMinutes(ms)).toBe(0);
  });

  test('istDateTimeToMs round-trips', () => {
    const ms = istDateTimeToMs('2026-12-08', '07:00');
    expect(new Date(ms).toISOString()).toBe('2026-12-08T01:30:00.000Z');
    expect(istDate(ms)).toBe('2026-12-08');
    expect(istMinutes(ms)).toBe(7 * 60);
  });

  test('date arithmetic across month and year ends', () => {
    expect(addDays('2026-12-31', 1)).toBe('2027-01-01');
    expect(addDays('2026-03-01', -1)).toBe('2026-02-28');
    expect(daysBetween('2026-12-07', '2026-12-10')).toBe(3);
    expect(isoDow('2026-12-07')).toBe(1); // Monday
    expect(isoDow('2026-12-13')).toBe(7); // Sunday
  });

  test('isIsoDate rejects impossible dates', () => {
    expect(isIsoDate('2026-02-28')).toBe(true);
    expect(isIsoDate('2026-02-31')).toBe(false);
    expect(isIsoDate('7/12/2026')).toBe(false);
  });
});
