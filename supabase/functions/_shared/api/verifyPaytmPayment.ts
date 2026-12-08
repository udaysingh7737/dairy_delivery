/**
 * Paytm's version of verifyPayment.ts: the app reports what Paytm's checkout
 * SDK handed back (the response params plus Paytm's own checksum over them),
 * we check the checksum with our merchant key, then credit exactly like a
 * verified Razorpay payment. creditRecharge is idempotent either way.
 */
import { ApiError } from '../errors.ts';
import { secrets } from '../secrets.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { verifyChecksum } from '../services/paytm.ts';
import { creditRecharge } from '../services/wallet.ts';
import { asObject, str } from './validate.ts';

export async function verifyPaytmPayment(ctx: Ctx, raw: unknown) {
  const uid = requireRole(ctx, 'customer');
  const data = asObject(raw);
  const paytmOrderId = str(data, 'paytmOrderId', { max: 64 });
  const paytmTxnId = str(data, 'paytmTxnId', { max: 64 });
  const checksum = str(data, 'checksum', { max: 256 });
  const params = asObject(data.params) as Record<string, string>;

  const q = sql();
  const [order] = await q`select uid from payment_orders where id = ${paytmOrderId}`;
  if (!order || order.uid !== uid) throw new ApiError('not-found', 'Payment not found.');
  if (!verifyChecksum(params, secrets.paytmMerchantKey(), checksum)) {
    throw new ApiError('permission-denied', 'Payment could not be verified.');
  }
  if (params.STATUS !== 'TXN_SUCCESS') throw new ApiError('failed-precondition', 'Payment was not successful.');
  return creditRecharge(q, paytmOrderId, paytmTxnId);
}
