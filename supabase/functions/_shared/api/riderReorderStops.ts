/**
 * Rider reorders their own stops for one day (today, in practice). Only
 * touches stop_seq on orders already assigned to this rider for that date —
 * it does not touch users.stop_seq, which stays the default for tomorrow's
 * materialization. Idempotent by nature: sending the same order is a no-op.
 */
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { asObject, date } from './validate.ts';

export async function riderReorderStops(ctx: Ctx, raw: unknown) {
  const riderId = requireRole(ctx, 'rider');
  const data = asObject(raw);
  const orderDate = date(data, 'date');
  const orderIds = data.orderIds;
  if (!Array.isArray(orderIds) || orderIds.length === 0 || orderIds.length > 200 || !orderIds.every((v) => typeof v === 'string')) {
    throw new ApiError('invalid-argument', 'orderIds must be a non-empty array of order ids.');
  }

  return sql().begin(async (tx) => {
    // The same "route" CLAUDE.md defines as one source of truth: skipped/paused
    // orders also carry this rider's id but were never stops to begin with.
    const rows = await tx`
      select id from orders where rider_id = ${riderId} and date = ${orderDate}
        and status in ('scheduled', 'delivered', 'not_delivered', 'needs_review')`;
    const owned = new Set(rows.map((r) => r.id as string));
    const requested = new Set(orderIds);
    if (requested.size !== orderIds.length || owned.size !== orderIds.length || ![...requested].every((id) => owned.has(id as string))) {
      throw new ApiError('invalid-argument', 'orderIds must be exactly today’s stops on your route, each once.');
    }

    for (let i = 0; i < orderIds.length; i++) {
      await tx`update orders set stop_seq = ${i + 1}, updated_at = now() where id = ${orderIds[i]}`;
    }
    return { reordered: orderIds.length };
  });
}
