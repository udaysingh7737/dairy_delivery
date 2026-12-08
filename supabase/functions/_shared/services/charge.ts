/**
 * The delivery charge. Only ever called for an order that is being marked
 * delivered: not delivered = never charged.
 *
 * Idempotent: the txn id is `{orderId}_charge` (a primary key), so a repeated
 * delivery event, an admin re-resolving a review, or a retry can never charge
 * the same order twice.
 */
import { formatRupees, IntroPricing, priceOrder, PricedOrder } from '../domain/pricing.ts';
import { OrderDoc } from '../types.ts';
import { Tx } from './db.ts';
import { lockWallet, postTxn, txnExists } from './wallet.ts';

export interface ChargeResult extends PricedOrder {
  alreadyCharged: boolean;
  balanceAfter: number | null;
}

/** Runs inside the caller's transaction, so the charge and the order update commit together. */
export async function chargeOrderInTx(tx: Tx, orderId: string, order: OrderDoc & { uid: string }): Promise<ChargeResult> {
  const balanceBefore = await lockWallet(tx, order.uid);

  if (await txnExists(tx, `${orderId}_charge`)) {
    // Already charged: report what was charged, change nothing.
    const [charge] = await tx`select amount_paise from wallet_txns where id = ${`${orderId}_charge`}`;
    return {
      items: order.items,
      totalPaise: charge.amountPaise,
      offerPaise: 0,
      introApplied: false,
      alreadyCharged: true,
      balanceAfter: balanceBefore,
    };
  }

  // Intro price: which subscription got it, and how many intro days are used.
  const [introSub] = await tx`select product_id, intro_offer_id from subscriptions where uid = ${order.uid} and intro_offer_id is not null limit 1`;
  let intro: IntroPricing | null = null;
  if (introSub) {
    const offerId = introSub.introOfferId as string;
    const [offer] = await tx`select params from offers where id = ${offerId}`;
    const [redemption] = await tx`select count from offer_redemptions where id = ${`${offerId}_${order.uid}`}`;
    if (offer) {
      intro = {
        offerId,
        productId: introSub.productId as string,
        unitPricePaise: offer.params.unitPricePaise as number,
        days: offer.params.days as number,
        deliveredDays: (redemption?.count as number | undefined) ?? 0,
      };
    }
  }

  const priced = priceOrder(order.items, intro);
  let balanceAfter: number | null = balanceBefore;

  // Free orders (e.g. only a reward curd) create no money movement.
  if (priced.totalPaise > 0) {
    // WHY we allow a negative balance: the goods were handed over, so the
    // charge must be recorded. It is rare: the cutoff job already skips orders
    // the wallet can't cover. Admin sees the negative balance and follows up.
    balanceAfter = await postTxn(tx, balanceBefore, {
      txnId: `${orderId}_charge`,
      uid: order.uid,
      type: 'debit',
      kind: 'delivery',
      amountPaise: priced.totalPaise,
      ref: orderId,
      note: chargeNote(order, priced),
    });
  }

  if (priced.introApplied && intro) {
    await tx`
      insert into offer_redemptions (id, offer_id, uid, count, total_discount_paise)
      values (${`${intro.offerId}_${order.uid}`}, ${intro.offerId}, ${order.uid}, 1, ${priced.offerPaise})
      on conflict (id) do update set
        count = offer_redemptions.count + 1,
        total_discount_paise = offer_redemptions.total_discount_paise + ${priced.offerPaise}`;
  }
  return { ...priced, alreadyCharged: false, balanceAfter };
}

function chargeNote(order: OrderDoc, priced: PricedOrder): string {
  const lines = priced.items.map((i) => `${i.qty} × ${i.name} ${i.unit}`).join(', ');
  const saving = priced.offerPaise > 0 ? ` · Intro offer saved ${formatRupees(priced.offerPaise)}` : '';
  return `Delivery ${order.date}: ${lines}${saving}`;
}
