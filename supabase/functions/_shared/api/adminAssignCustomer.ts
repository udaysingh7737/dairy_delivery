/** Puts a customer on a route at a stop position; open orders for today/tomorrow follow. */
import { addDays, istDate } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { sql } from '../services/db.ts';
import { asObject, id, int } from './validate.ts';

export async function adminAssignCustomer(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const uid = id(data, 'uid');
  const routeId = id(data, 'routeId');
  const stopSeq = int(data, 'stopSeq', 1, 10000);

  const q = sql();
  const [user] = await q`select role from users where id = ${uid}`;
  const [route] = await q`select rider_id from routes where id = ${routeId}`;
  if (user?.role !== 'customer') throw new ApiError('not-found', 'Customer not found.');
  if (!route) throw new ApiError('not-found', 'Route not found.');
  const riderId = (route.riderId as string | null) ?? null;

  await q.begin(async (tx) => {
    await tx`update users set route_id = ${routeId}, stop_seq = ${stopSeq} where id = ${uid}`;
    // Even a locked order must move: the delivery itself still has to happen on the right route.
    const today = istDate(Date.now());
    await tx`update orders set route_id = ${routeId}, rider_id = ${riderId}, stop_seq = ${stopSeq}
             where uid = ${uid} and date in ${tx([today, addDays(today, 1)])} and status <> 'delivered'`;
    await audit(tx, adminUid, 'assign_customer', `users/${uid}`, `${routeId} #${stopSeq}`);
  });
  return { routeId, stopSeq, riderId };
}
