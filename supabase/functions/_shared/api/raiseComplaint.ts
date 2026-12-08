/**
 * Customer raises a complaint (with an optional photo) on one of their own
 * past orders. One complaint per order — refId = orderId in getUploadSignature,
 * so re-raising before it's resolved just overwrites the description/photo.
 */
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { asObject, id, str } from './validate.ts';

export async function raiseComplaint(ctx: Ctx, raw: unknown) {
  const uid = requireRole(ctx, 'customer');
  const data = asObject(raw);
  const orderId = id(data, 'orderId');
  const description = str(data, 'description', { max: 500 });
  const photoUrlRaw = data.photoUrl;
  const photoUrl = typeof photoUrlRaw === 'string' && photoUrlRaw.startsWith('https://') ? photoUrlRaw : null;

  return sql().begin(async (tx) => {
    const [order] = await tx`select uid from orders where id = ${orderId}`;
    if (!order || order.uid !== uid) throw new ApiError('permission-denied', 'That is not your order.');

    const [existing] = await tx`select status from complaints where id = ${orderId}`;
    if (existing?.status === 'resolved') throw new ApiError('failed-precondition', 'This order already has a resolved complaint.');

    await tx`
      insert into complaints (id, uid, description, photo_url)
      values (${orderId}, ${uid}, ${description}, ${photoUrl})
      on conflict (id) do update set description = excluded.description, photo_url = excluded.photo_url`;
    return { orderId, status: 'open' };
  });
}
