/**
 * Admin decision on a needs_review order (late offline sync that failed the
 * time checks). Delivered → charged now (idempotent); not delivered → no charge.
 * Note: the day's streak was already evaluated as "frozen" at lockout and is
 * not recalculated.
 */
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { chargeOrderInTx } from '../services/charge.ts';
import { json, sql } from '../services/db.ts';
import { NotDeliveredReason, OrderDoc, RIDER_REASONS } from '../types.ts';
import { asObject, id, oneOf, str } from './validate.ts';

export async function adminResolveReview(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const orderId = id(data, 'orderId');
  const decision = oneOf(data, 'decision', ['delivered', 'not_delivered'] as const);
  const reason = decision === 'not_delivered' ? oneOf<NotDeliveredReason>(data, 'reason', [...RIDER_REASONS, 'missed_delivery_window']) : null;
  const note = str(data, 'note', { max: 300 });

  return sql().begin(async (tx) => {
    const [row] = await tx`select * from orders where id = ${orderId} for update`;
    const order = row as unknown as (OrderDoc & { uid: string }) | undefined;
    if (!order) throw new ApiError('not-found', 'Order not found.');
    if (order.status !== 'needs_review') throw new ApiError('failed-precondition', `Order is ${order.status}, not needs_review.`);

    if (decision === 'delivered') {
      const charge = await chargeOrderInTx(tx, orderId, order);
      await tx`update orders set status = 'delivered', reason = null, items = ${json(tx, charge.items)}, total_paise = ${charge.totalPaise}, updated_at = now() where id = ${orderId}`;
      await audit(tx, adminUid, 'resolve_review_delivered', `orders/${orderId}`, note);
      return { status: 'delivered', chargedPaise: charge.totalPaise };
    }
    await tx`update orders set status = 'not_delivered', reason = ${reason}, updated_at = now() where id = ${orderId}`;
    await audit(tx, adminUid, 'resolve_review_not_delivered', `orders/${orderId}`, `${reason}: ${note}`);
    return { status: 'not_delivered', chargedPaise: 0 };
  });
}
