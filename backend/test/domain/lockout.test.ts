import { decideDeliveryEvent, signAnchor, SyncAnchor, TapTiming, verifyAnchor } from '../../../supabase/functions/_shared/domain/lockout.ts';
import { istDateTimeToMs, MINUTE_MS } from '../../../supabase/functions/_shared/domain/time.ts';

const SECRET = 'test-secret';
const DATE = '2026-12-08';
const RIDER = 'riderA';
const LOCKOUT_MS = istDateTimeToMs(DATE, '07:00');

// Rider opens the app online at 05:00 IST. The phone has been up for ~3h.
const ANCHOR_ELAPSED = 3 * 60 * MINUTE_MS;
function makeAnchor(overrides: Partial<SyncAnchor> = {}): SyncAnchor {
  const unsigned = {
    serverTimeMs: istDateTimeToMs(DATE, '05:00'),
    riderId: RIDER,
    date: DATE,
    elapsedMs: ANCHOR_ELAPSED,
    bootCount: 42,
  };
  return { ...unsigned, sig: signAnchor(unsigned, SECRET), ...overrides };
}

/** A tap at `hhmm` IST, measured by the same boot's elapsedRealtime. */
function tapAt(hhmm: string, extra: Partial<TapTiming> = {}): TapTiming {
  const realMs = istDateTimeToMs(DATE, hhmm);
  const anchor = makeAnchor();
  return {
    elapsedMs: anchor.elapsedMs + (realMs - anchor.serverTimeMs),
    bootCount: 42,
    gpsTimeMs: realMs + 3000, // GPS fixes are a few seconds off, that's fine
    ...extra,
  };
}

function decide(tap: TapTiming, syncAt: string, anchor: SyncAnchor | null = makeAnchor()) {
  return decideDeliveryEvent({
    anchor,
    tap,
    riderId: RIDER,
    orderDate: DATE,
    serverNowMs: istDateTimeToMs(DATE, syncAt),
    lockoutMs: LOCKOUT_MS,
    secret: SECRET,
  });
}

describe('lockout decision', () => {
  test('online before 7: accepted', () => {
    const d = decide(tapAt('06:10'), '06:10');
    expect(d.decision).toBe('accept');
    expect(d.why).toBe('online_before_lockout');
  });

  test('offline tap at 06:55, synced at 07:20: accepted, estimate is 06:55', () => {
    const d = decide(tapAt('06:55'), '07:20');
    expect(d.decision).toBe('accept');
    expect(d.why).toBe('offline_verified');
    expect(d.estTimeMs).toBe(istDateTimeToMs(DATE, '06:55'));
  });

  test('clock-tampered: forged anchor signature is rejected', () => {
    const forged = makeAnchor({ serverTimeMs: istDateTimeToMs(DATE, '06:00') }); // sig no longer matches
    expect(verifyAnchor(forged, SECRET)).toBe(false);
    const d = decide(tapAt('06:55'), '07:20', forged);
    expect(d.decision).toBe('needs_review');
    expect(d.why).toBe('anchor_invalid');
  });

  test('clock-tampered: app claims 06:55 but GPS says 07:15', () => {
    const tap = tapAt('06:55', { gpsTimeMs: istDateTimeToMs(DATE, '07:15') });
    const d = decide(tap, '07:20');
    expect(d.decision).toBe('needs_review');
    expect(d.why).toBe('gps_mismatch');
  });

  test('phone clock changed does not matter: only elapsedRealtime + GPS are used', () => {
    // Nothing in TapTiming comes from the wall clock, so a rider setting their phone to 06:00 changes nothing.
    expect(decide(tapAt('07:05'), '07:20').decision).toBe('needs_review');
  });

  test('reboot between anchor and tap: needs_review', () => {
    const d = decide(tapAt('06:55', { bootCount: 43, elapsedMs: 5 * MINUTE_MS }), '07:20');
    expect(d.decision).toBe('needs_review');
    expect(d.why).toBe('rebooted');
  });

  test('GPS mismatch beyond 120 s: needs_review; within 120 s: accepted', () => {
    const real = istDateTimeToMs(DATE, '06:50');
    expect(decide(tapAt('06:50', { gpsTimeMs: real + 121_000 }), '07:20').why).toBe('gps_mismatch');
    expect(decide(tapAt('06:50', { gpsTimeMs: real - 120_000 }), '07:20').decision).toBe('accept');
  });

  test('no GPS fix on a late sync: needs_review', () => {
    expect(decide(tapAt('06:50', { gpsTimeMs: null }), '07:20').decision).toBe('needs_review');
  });

  test('tap genuinely after lockout: needs_review', () => {
    expect(decide(tapAt('07:01'), '07:20').why).toBe('after_lockout');
  });

  test('synced more than 6 h after the anchor: needs_review', () => {
    expect(decide(tapAt('06:50'), '11:01').why).toBe('synced_too_late');
  });

  test("another rider's anchor: needs_review", () => {
    const unsigned = { serverTimeMs: istDateTimeToMs(DATE, '05:00'), riderId: 'riderB', date: DATE, elapsedMs: ANCHOR_ELAPSED, bootCount: 42 };
    const other = { ...unsigned, sig: signAnchor(unsigned, SECRET) };
    expect(decide(tapAt('06:50'), '06:55', other).why).toBe('anchor_mismatch');
  });
});
