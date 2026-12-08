/**
 * Offline rider sync: deciding whether a delivery marked offline really
 * happened before lockout (07:00 IST). Pure: node:crypto only.
 *
 * The problem: a rider marks "Delivered" with no signal at 06:55 and only
 * syncs at 07:20. Server time is past lockout, but the delivery was on time.
 * We can't trust the phone's wall clock (anyone can change it), so:
 *
 *   1. At shift start (online) the app gets a SIGNED anchor from the server:
 *      server time + the phone's elapsedRealtime/bootCount at that moment.
 *   2. Each tap records elapsedRealtime (ms since boot), which the user can't
 *      change and which keeps counting in deep sleep.
 *   3. est = anchor.serverTimeMs + (tap.elapsedMs - anchor.elapsedMs)
 *      gives a server-anchored time for the tap.
 *   4. GPS time (from satellites, not the phone clock) must agree with est
 *      within 120 s, which catches a forged elapsedMs.
 *   5. A reboot resets elapsedRealtime, so a different bootCount means est is
 *      meaningless -> an admin reviews it instead.
 */
import { Buffer } from 'node:buffer';
import { createHmac, timingSafeEqual } from 'node:crypto';
import { IsoDate } from './time.ts';

export const GPS_TOLERANCE_MS = 120 * 1000;
export const MAX_SYNC_AFTER_ANCHOR_MS = 6 * 60 * 60 * 1000;

/**
 * Note: CLAUDE.md lists {serverTimeMs, riderId, date, sig}. We also sign the
 * phone's elapsedMs and bootCount at anchor time; otherwise a tampered app
 * could shift anchor.elapsedMs and move every estimate earlier.
 */
export interface SyncAnchor {
  serverTimeMs: number;
  riderId: string;
  date: IsoDate;
  elapsedMs: number;
  bootCount: number;
  sig: string;
}

export type UnsignedAnchor = Omit<SyncAnchor, 'sig'>;

/** Fixed field order so the same anchor always signs the same way. */
function anchorPayload(a: UnsignedAnchor): string {
  return [a.serverTimeMs, a.riderId, a.date, a.elapsedMs, a.bootCount].join('|');
}

export function signAnchor(a: UnsignedAnchor, secret: string): string {
  return createHmac('sha256', secret).update(anchorPayload(a)).digest('hex');
}

export function verifyAnchor(a: SyncAnchor, secret: string): boolean {
  if (typeof a?.sig !== 'string') return false;
  const expected = Buffer.from(signAnchor(a, secret), 'hex');
  const given = Buffer.from(a.sig, 'hex');
  // timingSafeEqual throws on length mismatch, so check first.
  return given.length === expected.length && timingSafeEqual(given, expected);
}

/** Server-anchored estimate of when the tap happened. */
export function estimateTimeMs(anchor: UnsignedAnchor, elapsedMs: number): number {
  return anchor.serverTimeMs + (elapsedMs - anchor.elapsedMs);
}

export interface TapTiming {
  elapsedMs: number;
  bootCount: number;
  /** Time reported by the GPS fix; null if there was no fix. */
  gpsTimeMs: number | null;
}

export interface Decision {
  decision: 'accept' | 'needs_review';
  estTimeMs: number | null;
  /** Short machine-readable reason, stored with the event for the admin. */
  why: string;
}

export function decideDeliveryEvent(args: {
  anchor: SyncAnchor | null | undefined;
  tap: TapTiming;
  riderId: string;
  orderDate: IsoDate;
  serverNowMs: number;
  lockoutMs: number;
  secret: string;
}): Decision {
  const { anchor, tap } = args;

  if (!anchor || !verifyAnchor(anchor, args.secret)) {
    return { decision: 'needs_review', estTimeMs: null, why: 'anchor_invalid' };
  }
  if (anchor.riderId !== args.riderId || anchor.date !== args.orderDate) {
    return { decision: 'needs_review', estTimeMs: null, why: 'anchor_mismatch' };
  }

  const est = estimateTimeMs(anchor, tap.elapsedMs);

  // Synced while the window is still open: the server clock itself proves it was on time.
  if (args.serverNowMs < args.lockoutMs) return { decision: 'accept', estTimeMs: est, why: 'online_before_lockout' };

  // Late sync: every check must pass, otherwise a human decides.
  if (tap.bootCount !== anchor.bootCount) return { decision: 'needs_review', estTimeMs: est, why: 'rebooted' };
  if (est >= args.lockoutMs) return { decision: 'needs_review', estTimeMs: est, why: 'after_lockout' };
  if (tap.gpsTimeMs === null || Math.abs(tap.gpsTimeMs - est) > GPS_TOLERANCE_MS) {
    return { decision: 'needs_review', estTimeMs: est, why: 'gps_mismatch' };
  }
  if (args.serverNowMs - anchor.serverTimeMs > MAX_SYNC_AFTER_ANCHOR_MS) {
    return { decision: 'needs_review', estTimeMs: est, why: 'synced_too_late' };
  }
  return { decision: 'accept', estTimeMs: est, why: 'offline_verified' };
}
