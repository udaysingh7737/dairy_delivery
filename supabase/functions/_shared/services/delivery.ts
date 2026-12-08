/**
 * Processes one rider delivery event (from the submitDeliveryEvents handler).
 *
 * Idempotent per eventId: the result is stored in delivery_events (primary key
 * = eventId); a repeat (the app retrying after a dropped connection) gets the
 * stored result back with status 'duplicate', and nothing else happens.
 *
 * Result statuses (what the app's sync loop looks at):
 *   ok        - processed now; the row can be marked done
 *   duplicate - processed earlier; the row can be marked done
 *   error     - transient problem; keep the row and retry later
 * `outcome` says what happened to the order.
 */
import { decideDeliveryEvent, SyncAnchor } from '../domain/lockout.ts';
import { istDateTimeToMs } from '../domain/time.ts';
import { NotDeliveredReason, OpsSettings, OrderDoc, RIDER_REASONS } from '../types.ts';
import { chargeOrderInTx } from './charge.ts';
import { json, Sql } from './db.ts';

export interface DeliveryEventInput {
  eventId: string;
  orderId: string;
  action: 'delivered' | 'not_delivered';
  reason: NotDeliveredReason | null;
  photoUrl: string | null;
  lat: number | null;
  lng: number | null;
  gpsTimeMs: number | null;
  elapsedMs: number;
  bootCount: number;
  anchor: SyncAnchor | null;
  /** Bottles the rider collected back at this stop (addition, for bottle tracking). */
  bottlesReturned?: number;
}

export type Outcome = 'delivered' | 'not_delivered' | 'needs_review' | 'ignored' | 'rejected';

export interface EventResult {
  eventId: string;
  status: 'ok' | 'duplicate' | 'error';
  outcome?: Outcome;
  orderStatus?: string;
  why?: string;
  chargedPaise?: number;
}

/** Order statuses a rider event may still change. */
const OPEN_STATUSES = ['scheduled', 'not_delivered', 'needs_review'];

export function processDeliveryEvent(
  q: Sql,
  riderId: string,
  ev: DeliveryEventInput,
  ctx: { nowMs: number; settings: OpsSettings; anchorSecret: string },
): Promise<EventResult> {
  return q.begin(async (tx) => {
    // Two copies of the same event arriving together are processed one after the other.
    await tx`select pg_advisory_xact_lock(hashtext(${`event:${ev.eventId}`}))`;
    const [stored] = await tx`select result from delivery_events where id = ${ev.eventId}`;
    if (stored) return { ...(stored.result as EventResult), eventId: ev.eventId, status: 'duplicate' as const };

    // Writes the final result; every branch below ends here exactly once.
    const finish = async (result: Omit<EventResult, 'eventId' | 'status'>): Promise<EventResult> => {
      const full: EventResult = { eventId: ev.eventId, status: 'ok', ...result };
      await tx`insert into delivery_events (id, order_id, rider_id, action, result) values (${ev.eventId}, ${ev.orderId}, ${riderId}, ${ev.action}, ${json(tx, full)})`;
      return full;
    };

    // Lock the order row so a concurrent admin resolution can't interleave.
    const [row] = await tx`select * from orders where id = ${ev.orderId} for update`;
    const order = row as unknown as (OrderDoc & { uid: string }) | undefined;
    if (!order) return finish({ outcome: 'rejected', why: 'order_not_found' });
    if (order.riderId !== riderId) return finish({ outcome: 'rejected', why: 'not_your_order' });
    if (ev.action === 'not_delivered' && (!ev.reason || !RIDER_REASONS.includes(ev.reason))) {
      return finish({ outcome: 'rejected', why: 'bad_reason' });
    }
    // Delivered is final: a later "not delivered" can't undo a charge. Admin can refund.
    if (order.status === 'delivered') return finish({ outcome: 'ignored', orderStatus: order.status, why: 'already_delivered' });
    // An accepted late delivery may override missed_delivery_window, which is
    // why not_delivered is still "open" here.
    if (!OPEN_STATUSES.includes(order.status)) return finish({ outcome: 'ignored', orderStatus: order.status, why: 'order_not_open' });

    const decision = decideDeliveryEvent({
      anchor: ev.anchor,
      tap: { elapsedMs: ev.elapsedMs, bootCount: ev.bootCount, gpsTimeMs: ev.gpsTimeMs },
      riderId,
      orderDate: order.date,
      serverNowMs: ctx.nowMs,
      lockoutMs: istDateTimeToMs(order.date, ctx.settings.lockout),
      secret: ctx.anchorSecret,
    });
    const proof = { photoUrl: ev.photoUrl, lat: ev.lat, lng: ev.lng, gpsTimeMs: ev.gpsTimeMs, estTimeMs: decision.estTimeMs };

    if (decision.decision === 'needs_review') {
      // No charge; an admin decides with adminResolveReview.
      const review = { action: ev.action, reason: ev.reason, why: decision.why, eventId: ev.eventId };
      await tx`update orders set status = 'needs_review', proof = ${json(tx, proof)}, review = ${json(tx, review)}, updated_at = now() where id = ${ev.orderId}`;
      return finish({ outcome: 'needs_review', orderStatus: 'needs_review', why: decision.why });
    }

    if (ev.action === 'not_delivered') {
      await tx`update orders set status = 'not_delivered', reason = ${ev.reason}, proof = ${json(tx, proof)}, review = null, updated_at = now() where id = ${ev.orderId}`;
      return finish({ outcome: 'not_delivered', orderStatus: 'not_delivered', why: decision.why });
    }

    const charge = await chargeOrderInTx(tx, ev.orderId, order);
    await tx`
      update orders set status = 'delivered', reason = null, proof = ${json(tx, proof)}, review = null,
        items = ${json(tx, charge.items)}, total_paise = ${charge.totalPaise}, updated_at = now()
      where id = ${ev.orderId}`;

    // Bottles out: + what went out with this delivery (returnable items), - what
    // the rider brought back. Never below zero (a generous rider return can't
    // dip into bottles from other households).
    const givenOut = charge.items.filter((i) => i.returnable).reduce((sum, i) => sum + i.qty, 0);
    const bottlesReturned = ev.bottlesReturned ?? 0;
    if (givenOut > 0 || bottlesReturned > 0) {
      await tx`update users set bottles_out = greatest(0, bottles_out + ${givenOut} - ${bottlesReturned}) where id = ${order.uid}`;
    }

    return finish({ outcome: 'delivered', orderStatus: 'delivered', why: decision.why, chargedPaise: charge.totalPaise });
  }) as Promise<EventResult>;
}
