/**
 * Paytm's version of createRechargeOrder.ts: same bonus-preview logic and the
 * same payment_orders row, just a Paytm transaction token instead of a
 * Razorpay order id. creditRecharge() (services/wallet.ts) doesn't care which
 * gateway paid, so the second half of a Paytm recharge reuses it unchanged.
 */
import { Offer, rechargeBonus } from '../domain/offers.ts';
import { istDate } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { secrets } from '../secrets.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { createPaytmTxnToken, DUMMY_MID } from '../services/paytm.ts';
import { asObject, int } from './validate.ts';

export async function createPaytmOrder(ctx: Ctx, raw: unknown) {
  const uid = requireRole(ctx, 'customer');
  const amountPaise = int(asObject(raw), 'amountPaise', 10000, 5000000); // ₹100 .. ₹50,000

  const q = sql();
  const offers = await q`select * from offers where type = 'recharge_bonus'`;
  const redemptionRows = await q`select offer_id, count from offer_redemptions where uid = ${uid}`;
  const subs = await q`select 1 from subscriptions where uid = ${uid} limit 1`;
  const redemptions: Record<string, number> = {};
  for (const r of redemptionRows) redemptions[r.offerId as string] = (r.count as number) ?? 0;

  const bonus = rechargeBonus({
    offers: offers as unknown as Offer[],
    amountPaise,
    date: istDate(Date.now()),
    redemptions,
    isNewCustomer: subs.length === 0,
  });

  // No real checkout without a merchant key, same as Razorpay's rzp_test_dummy.
  const merchantKey = secrets.paytmMerchantKey();
  const mid = merchantKey ? secrets.paytmMid() : DUMMY_MID;
  const paytmOrderId = `paytm_${uid.slice(0, 20)}_${Date.now()}`;

  let txnToken: string;
  try {
    txnToken = await createPaytmTxnToken(mid, merchantKey, secrets.paytmWebsite(), paytmOrderId, amountPaise, uid);
  } catch (err) {
    console.error('paytm order failed', String(err));
    throw new ApiError('unavailable', 'Payment service is busy. Please try again.');
  }

  await q`
    insert into payment_orders (id, uid, amount_paise, offer_id, bonus_paise, status)
    values (${paytmOrderId}, ${uid}, ${amountPaise}, ${bonus?.offerId ?? null}, ${bonus?.bonusPaise ?? 0}, 'created')`;

  return {
    paytmOrderId,
    mid, // public; the merchant key never leaves the server
    txnToken,
    amountPaise,
    currency: 'INR',
    bonusPaise: bonus?.bonusPaise ?? 0,
    offerTitle: bonus?.title ?? null,
  };
}
