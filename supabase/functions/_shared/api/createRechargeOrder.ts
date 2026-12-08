/**
 * Step 1 of a recharge: creates the Razorpay order and tells the app, BEFORE
 * payment, which bonus it will get. Nothing is credited here.
 */
import { Offer, rechargeBonus } from '../domain/offers.ts';
import { istDate } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { secrets } from '../secrets.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { createRazorpayOrder } from '../services/razorpay.ts';
import { asObject, int } from './validate.ts';

export async function createRechargeOrder(ctx: Ctx, raw: unknown) {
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

  let rzpOrderId: string;
  try {
    // Razorpay receipts are max 40 chars.
    rzpOrderId = await createRazorpayOrder(secrets.razorpayKeyId(), secrets.razorpayKeySecret(), amountPaise, `${uid.slice(0, 20)}_${Date.now()}`);
  } catch (err) {
    console.error('razorpay order failed', String(err));
    throw new ApiError('unavailable', 'Payment service is busy. Please try again.');
  }

  await q`
    insert into payment_orders (id, uid, amount_paise, offer_id, bonus_paise, status)
    values (${rzpOrderId}, ${uid}, ${amountPaise}, ${bonus?.offerId ?? null}, ${bonus?.bonusPaise ?? 0}, 'created')`;

  return {
    rzpOrderId,
    keyId: secrets.razorpayKeyId(), // public key id for checkout; the secret never leaves the server
    amountPaise,
    currency: 'INR',
    bonusPaise: bonus?.bonusPaise ?? 0,
    offerTitle: bonus?.title ?? null,
  };
}
