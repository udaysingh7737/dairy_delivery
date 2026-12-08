/**
 * Signed Cloudinary upload (no storage service is used).
 * The app gets a signature valid only for folder dairy/{kind} and
 * public_id = refId. For proofs refId is the delivery eventId, so retrying an
 * upload overwrites the same image instead of creating duplicates.
 */
import { cloudinarySignature } from '../domain/cloudinary.ts';
import { ApiError } from '../errors.ts';
import { secrets } from '../secrets.ts';
import { Ctx } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { asObject, id, oneOf } from './validate.ts';

export async function getUploadSignature(ctx: Ctx, raw: unknown) {
  const data = asObject(raw);
  const kind = oneOf(data, 'kind', ['proof', 'complaint'] as const);
  const refId = id(data, 'refId');
  // Proof: refId is the eventId, so the order is passed separately. Complaint: refId is the order id.
  const orderId = kind === 'proof' ? id(data, 'orderId') : refId;

  const [order] = await sql()`select uid, rider_id from orders where id = ${orderId}`;
  if (!order) throw new ApiError('not-found', 'Order not found.');
  const allowed =
    kind === 'proof' ? ctx.role === 'rider' && order.riderId === ctx.uid : ctx.role === 'customer' && order.uid === ctx.uid;
  if (!allowed) throw new ApiError('permission-denied', 'You cannot upload a photo for this order.');

  const folder = `dairy/${kind}`;
  const timestamp = Math.floor(Date.now() / 1000);
  const signature = cloudinarySignature({ folder, public_id: refId, timestamp }, secrets.cloudinaryApiSecret());
  return {
    cloudName: secrets.cloudinaryCloudName(),
    apiKey: secrets.cloudinaryApiKey(),
    timestamp,
    signature,
    folder,
    publicId: refId,
  };
}
