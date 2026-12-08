/**
 * skip | pause | qty | cancel. Every change goes through the cutoff rule:
 * a date that is already locked is moved to the first editable date, and
 * the app shows the returned `effectiveFrom` to the customer.
 */
import { applyCutoff, firstEditableDate } from '../domain/cutoff.ts';
import { nextDeliveryDate, SubscriptionData } from '../domain/schedule.ts';
import { addDays, istDate } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { json, sql } from '../services/db.ts';
import { loadContext, refreshUpcomingOrders } from '../services/materialize.ts';
import { asObject, date, id, int, oneOf } from './validate.ts';

type Action = 'skip' | 'pause' | 'qty' | 'cancel';

export async function changeSubscription(ctx: Ctx, raw: unknown) {
  const uid = requireRole(ctx, 'customer');
  const data = asObject(raw);
  const subscriptionId = id(data, 'subscriptionId');
  const action = oneOf<Action>(data, 'action', ['skip', 'pause', 'qty', 'cancel']);

  const q = sql();
  const mctx = await loadContext(q);
  const cutoff = mctx.settings.cutoff;
  const [row] = await q`select * from subscriptions where id = ${subscriptionId}`;
  const sub = row as unknown as (SubscriptionData & { uid: string }) | undefined;
  if (!sub || sub.uid !== uid) throw new ApiError('not-found', 'Subscription not found.');
  if (sub.status !== 'active') throw new ApiError('failed-precondition', 'This subscription is cancelled.');

  let effectiveFrom: string;
  let moved: boolean;
  let effectiveTo: string | null = null;

  // "Add to a list unless it is already there" (skips, pauses and qty changes are lists in jsonb).
  switch (action) {
    case 'skip': {
      const target = applyCutoff(date(data, 'date'), mctx.nowMs, cutoff);
      // Land on a real delivery day, e.g. alternate-day customers skipping after cutoff.
      const delivery = nextDeliveryDate(sub, target.effectiveFrom);
      if (!delivery) throw new ApiError('failed-precondition', 'There is no upcoming delivery to skip.');
      effectiveFrom = delivery;
      moved = target.moved || delivery !== target.effectiveFrom;
      const item = json(q, [effectiveFrom]);
      await q`update subscriptions set skips = case when skips @> ${item} then skips else skips || ${item} end where id = ${subscriptionId}`;
      break;
    }
    case 'pause': {
      const to = date(data, 'to');
      ({ effectiveFrom, moved } = applyCutoff(date(data, 'from'), mctx.nowMs, cutoff));
      if (to < effectiveFrom) throw new ApiError('invalid-argument', `The pause must end on or after ${effectiveFrom}.`);
      effectiveTo = to;
      const item = json(q, [{ from: effectiveFrom, to }]);
      await q`update subscriptions set pauses = case when pauses @> ${item} then pauses else pauses || ${item} end where id = ${subscriptionId}`;
      break;
    }
    case 'qty': {
      const qty = int(data, 'qty', 1, 10);
      const from = typeof data.from === 'string' ? date(data, 'from') : firstEditableDate(mctx.nowMs, cutoff);
      ({ effectiveFrom, moved } = applyCutoff(from, mctx.nowMs, cutoff));
      const item = json(q, [{ qty, from: effectiveFrom }]);
      await q`update subscriptions set qty_changes = case when qty_changes @> ${item} then qty_changes else qty_changes || ${item} end where id = ${subscriptionId}`;
      break;
    }
    case 'cancel': {
      // endDate = first day with no delivery. A locked tomorrow is still delivered.
      ({ effectiveFrom, moved } = applyCutoff(firstEditableDate(mctx.nowMs, cutoff), mctx.nowMs, cutoff));
      await q`update subscriptions set status = 'cancelled', end_date = ${effectiveFrom}, cancelled_at = now() where id = ${subscriptionId}`;
      break;
    }
  }

  const today = istDate(mctx.nowMs);
  await refreshUpcomingOrders(q, uid, today, addDays(today, 1), mctx);
  return { effectiveFrom, moved, effectiveTo };
}
