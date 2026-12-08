/**
 * Batch upload of the rider's queued taps. Processed in order, one
 * transaction each, so one bad event never blocks the rest.
 */
import { SyncAnchor } from '../domain/lockout.ts';
import { ApiError } from '../errors.ts';
import { secrets } from '../secrets.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { DeliveryEventInput, EventResult, processDeliveryEvent } from '../services/delivery.ts';
import { getSettings } from '../services/settings.ts';
import { NotDeliveredReason } from '../types.ts';

const MAX_BATCH = 50;

export async function submitDeliveryEvents(ctx: Ctx, raw: unknown) {
  const riderId = requireRole(ctx, 'rider');
  const events = (raw as { events?: unknown })?.events;
  if (!Array.isArray(events) || events.length === 0 || events.length > MAX_BATCH) {
    throw new ApiError('invalid-argument', `Send 1 to ${MAX_BATCH} events.`);
  }

  const q = sql();
  const settings = await getSettings(q);
  const results: EventResult[] = [];
  for (const item of events) {
    const ev = parseEvent(item);
    if (!ev) {
      results.push({ eventId: String((item as { eventId?: unknown })?.eventId ?? ''), status: 'error', why: 'bad_event' });
      continue;
    }
    try {
      results.push(await processDeliveryEvent(q, riderId, ev, { nowMs: Date.now(), settings, anchorSecret: secrets.anchorSecret() }));
    } catch (err) {
      console.error('delivery event failed', ev.eventId, String(err));
      results.push({ eventId: ev.eventId, status: 'error', why: 'server_error' });
    }
  }
  return { results };
}

const num = (v: unknown): number | null => (typeof v === 'number' && Number.isFinite(v) ? v : null);

function parseEvent(item: unknown): DeliveryEventInput | null {
  if (!item || typeof item !== 'object') return null;
  const e = item as Record<string, unknown>;
  const idOk = (v: unknown) => typeof v === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(v);
  if (!idOk(e.eventId) || !idOk(e.orderId)) return null;
  if (e.action !== 'delivered' && e.action !== 'not_delivered') return null;
  if (!Number.isInteger(e.elapsedMs) || !Number.isInteger(e.bootCount)) return null;
  return {
    eventId: e.eventId as string,
    orderId: e.orderId as string,
    action: e.action,
    reason: typeof e.reason === 'string' ? (e.reason as NotDeliveredReason) : null,
    photoUrl: typeof e.photoUrl === 'string' && e.photoUrl.startsWith('https://') ? e.photoUrl : null,
    lat: num(e.lat),
    lng: num(e.lng),
    gpsTimeMs: num(e.gpsTimeMs),
    elapsedMs: e.elapsedMs as number,
    bootCount: e.bootCount as number,
    anchor: e.anchor && typeof e.anchor === 'object' ? (e.anchor as SyncAnchor) : null,
    bottlesReturned: Number.isInteger(e.bottlesReturned) && (e.bottlesReturned as number) >= 0 ? (e.bottlesReturned as number) : 0,
  };
}
