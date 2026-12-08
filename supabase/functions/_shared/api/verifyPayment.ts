/**
 * Step 2 of a recharge: the app reports Razorpay checkout success. We only
 * trust it after checking Razorpay's signature with our key secret.
 * The webhook may credit the same payment first; creditRecharge is idempotent.
 */
import { ApiError } from '../errors.ts';
import { secrets } from '../secrets.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { verifyPaymentSignature } from '../services/razorpay.ts';
import { creditRecharge } from '../services/wallet.ts';
import { asObject, str } from './validate.ts';

export async function verifyPayment(ctx: Ctx, raw: unknown) {
  const uid = requireRole(ctx, 'customer');
  const data = asObject(raw);
  const rzpOrderId = str(data, 'rzpOrderId', { max: 64 });
  const rzpPaymentId = str(data, 'rzpPaymentId', { max: 64 });
  const signature = str(data, 'signature', { max: 256 });

  const q = sql();
  const [order] = await q`select uid from payment_orders where id = ${rzpOrderId}`;
  if (!order || order.uid !== uid) throw new ApiError('not-found', 'Payment not found.');
  if (!verifyPaymentSignature(rzpOrderId, rzpPaymentId, signature, secrets.razorpayKeySecret())) {
    throw new ApiError('permission-denied', 'Payment could not be verified.');
  }
  return creditRecharge(q, rzpOrderId, rzpPaymentId);
}
