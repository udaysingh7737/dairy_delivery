/**
 * DEMO ONLY: a recharge that skips the payment gateway completely. The customer
 * picks a gateway in the app, and the wallet is credited straight away.
 *
 * It still goes through the normal money path: a payment_orders row, then
 * creditRecharge() (services/wallet.ts), so the wallet row is locked, the txn
 * ids are deterministic and the recharge bonus offer works exactly as with a
 * real payment. Clients never touch the wallet directly (CLAUDE.md rule 3).
 *
 * Switch it off for real money: `supabase secrets set DEMO_PAYMENTS=off`.
 */
import { Offer, rechargeBonus } from '../domain/offers.ts';
import { istDate } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { env } from '../env.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { sql } from '../services/db.ts';
import { creditRecharge } from '../services/wallet.ts';
import { asObject, int } from './validate.ts';

export async function demoRecharge(ctx: Ctx, raw: unknown) {
  const uid = requireRole(ctx, 'customer');
  if (env('DEMO_PAYMENTS', 'on') === 'off') {
    throw new ApiError('permission-denied', 'Demo payments are turned off.');
  }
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

  // Fake gateway ids; unique per tap so each demo recharge is its own payment.
  const orderId = `demo_order_${uid.slice(0, 8)}_${Date.now()}`;
  const paymentId = `demo_pay_${uid.slice(0, 8)}_${Date.now()}`;
  await q`
    insert into payment_orders (id, uid, amount_paise, offer_id, bonus_paise, status)
    values (${orderId}, ${uid}, ${amountPaise}, ${bonus?.offerId ?? null}, ${bonus?.bonusPaise ?? 0}, 'created')`;

  return creditRecharge(q, orderId, paymentId);
}
