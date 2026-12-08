/**
 * One-time extra item on tomorrow's order — or editing/removing one already added.
 * Unlike skips, an add-on is NOT moved forward after cutoff: it is rejected,
 * because "extra curd tomorrow" is not the same request as "extra curd the day after".
 *
 * `qty` is the ABSOLUTE amount wanted, not an increment: calling this again for the
 * same product REPLACES the add-on (qty 0 removes it). Tapping "Add" on a product
 * already added no longer piles qty on top of itself — it just sets the new amount.
 */
import { canAddOnTomorrow } from '../domain/cutoff.ts';
import { OrderItem, orderTotal } from '../domain/pricing.ts';
import { addDays, istDate } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { json, sql } from '../services/db.ts';
import { itemFor, loadContext, materializeOrder } from '../services/materialize.ts';
import { orderIdFor } from '../types.ts';
import { asObject, id, int } from './validate.ts';

export async function addOnTomorrow(ctx: Ctx, raw: unknown) {
  const uid = requireRole(ctx, 'customer');
  const data = asObject(raw);
  const productId = id(data, 'productId');
  const qty = int(data, 'qty', 0, 10); // 0 removes a previously added item

  const q = sql();
  const mctx = await loadContext(q);
  if (!canAddOnTomorrow(mctx.nowMs, mctx.settings.cutoff)) {
    throw new ApiError(
      'failed-precondition',
      `It's past ${mctx.settings.cutoff} — tomorrow's order is locked. Add-ons for tomorrow are closed.`,
    );
  }

  const tomorrow = addDays(istDate(mctx.nowMs), 1);
  const orderId = orderIdFor(tomorrow, uid);

  await q.begin(async (tx) => {
    // Same lock the materializer takes, so tick can't rebuild the order while we edit it.
    await tx`select pg_advisory_xact_lock(hashtext(${`materialize:${uid}`}))`;
    const [order] = await tx`select items, locked from orders where id = ${orderId} for update`;
    if (order?.locked) throw new ApiError('failed-precondition', "Tomorrow's order is locked.");

    // Drop any existing add-on for this product, then put the new amount back (unless it's zero).
    const items = ((order?.items as OrderItem[] | undefined) ?? []).filter(
      (i) => !(i.source === 'addon' && i.productId === productId),
    );
    if (qty > 0) {
      const product = mctx.products.get(productId);
      if (!product?.active) throw new ApiError('not-found', 'This product is not available.');
      items.push(itemFor(productId, product, qty, 'addon'));
    }

    if (order) {
      // An add-on means the customer wants a delivery tomorrow, even if their subscription skips it.
      // (If this empties the order, materializeOrder below settles it back to skipped/paused/deleted.)
      await tx`update orders set items = ${json(tx, items)}, total_paise = ${orderTotal(items)}, status = 'scheduled', updated_at = now() where id = ${orderId}`;
    } else if (qty > 0) {
      const [user] = await tx`select name, address, instructions, route_id, stop_seq from users where id = ${uid}`;
      const route = user.routeId ? mctx.routes.get(user.routeId) : undefined;
      await tx`
        insert into orders (id, date, uid, customer_name, address, instructions, route_id, rider_id, stop_seq, items, total_paise, status)
        values (${orderId}, ${tomorrow}, ${uid}, ${user.name}, ${user.address === null ? null : json(tx, user.address)}, ${user.instructions},
                ${user.routeId ?? null}, ${route?.riderId ?? null}, ${user.stopSeq ?? null}, ${json(tx, items)}, ${orderTotal(items)}, 'scheduled')`;
    }
    // qty === 0 and no order yet: nothing was ever added, so there is nothing to remove.
  });

  // Recompute status the same way the tick job would (e.g. removing the only
  // add-on can turn a scheduled day back into skipped / paused / no order).
  await materializeOrder(q, uid, tomorrow, mctx);
  return { effectiveFrom: tomorrow, orderId };
}
