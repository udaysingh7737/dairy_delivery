/**
 * Wallet movements. Every money movement is a wallet_txns row with a
 * deterministic primary key. Inserting the same id twice fails, so a retry
 * (or a webhook and the app both reporting a payment) can never move money twice.
 *
 * Concurrency: lockWallet() takes a row lock (`for update`), so two requests
 * for the same customer queue up instead of both reading the same balance.
 */
import { Sql, Tx } from './db.ts';

export interface TxnInput {
  txnId: string;
  uid: string;
  type: 'credit' | 'debit';
  kind: 'recharge' | 'bonus' | 'delivery' | 'manual' | 'reward' | 'refund';
  amountPaise: number; // always positive; `type` gives the direction
  ref: string;
  note: string;
}

/** Locks this customer's wallet row (creating it at 0 if new) and returns the balance. */
export async function lockWallet(tx: Tx, uid: string): Promise<number> {
  await tx`insert into wallets (uid) values (${uid}) on conflict (uid) do nothing`;
  const [row] = await tx`select balance_paise from wallets where uid = ${uid} for update`;
  return row.balancePaise as number;
}

export async function txnExists(tx: Tx, txnId: string): Promise<boolean> {
  const rows = await tx`select 1 from wallet_txns where id = ${txnId}`;
  return rows.length > 0;
}

/**
 * Writes one txn and the new wallet balance; returns the new balance so
 * several txns can chain. The wallet must be locked first (lockWallet).
 */
export async function postTxn(tx: Tx, balanceBefore: number, input: TxnInput): Promise<number> {
  if (!Number.isInteger(input.amountPaise) || input.amountPaise < 0) throw new Error('amountPaise must be a non-negative integer');
  const balanceAfter = balanceBefore + (input.type === 'credit' ? input.amountPaise : -input.amountPaise);
  // The primary key makes this the "create once" guard.
  await tx`
    insert into wallet_txns (id, uid, type, kind, amount_paise, balance_after, ref, note)
    values (${input.txnId}, ${input.uid}, ${input.type}, ${input.kind}, ${input.amountPaise}, ${balanceAfter}, ${input.ref}, ${input.note})`;
  await tx`update wallets set balance_paise = ${balanceAfter}, updated_at = now() where uid = ${input.uid}`;
  return balanceAfter;
}

export interface RechargeResult {
  balancePaise: number;
  creditedPaise: number;
  bonusPaise: number;
  alreadyCredited: boolean;
}

/**
 * Credits a paid Razorpay order. Called by verifyPayment (app) AND the
 * razorpay-webhook function; whichever arrives second finds the credit txn
 * already there and changes nothing.
 */
export function creditRecharge(q: Sql, rzpOrderId: string, rzpPaymentId: string): Promise<RechargeResult> {
  return q.begin(async (tx) => {
    const [order] = await tx`select uid, amount_paise, offer_id, bonus_paise from payment_orders where id = ${rzpOrderId} for update`;
    if (!order) throw new Error(`Unknown payment order ${rzpOrderId}`);
    const uid = order.uid as string;

    const balanceBefore = await lockWallet(tx, uid);
    if (await txnExists(tx, `${rzpPaymentId}_credit`)) {
      return { balancePaise: balanceBefore, creditedPaise: 0, bonusPaise: 0, alreadyCredited: true };
    }

    let balance = await postTxn(tx, balanceBefore, {
      txnId: `${rzpPaymentId}_credit`,
      uid,
      type: 'credit',
      kind: 'recharge',
      amountPaise: order.amountPaise,
      ref: rzpPaymentId,
      note: 'Wallet recharge',
    });

    // The bonus was promised before payment, but re-check the per-customer
    // limit now: two recharge orders could have been opened before either paid.
    let bonusPaise = 0;
    if (order.offerId && order.bonusPaise > 0) {
      const [redemption] = await tx`select count from offer_redemptions where id = ${`${order.offerId}_${uid}`}`;
      const [offer] = await tx`select title, per_customer_limit from offers where id = ${order.offerId}`;
      const used = (redemption?.count as number | undefined) ?? 0;
      const limit = (offer?.perCustomerLimit as number | undefined) ?? 0;
      if (limit === 0 || used < limit) {
        bonusPaise = order.bonusPaise;
        balance = await postTxn(tx, balance, {
          txnId: `${rzpPaymentId}_bonus`,
          uid,
          type: 'credit',
          kind: 'bonus',
          amountPaise: bonusPaise,
          ref: rzpPaymentId,
          note: (offer?.title as string | undefined) ?? 'Recharge bonus',
        });
        await tx`
          insert into offer_redemptions (id, offer_id, uid, count, total_discount_paise)
          values (${`${order.offerId}_${uid}`}, ${order.offerId}, ${uid}, 1, ${bonusPaise})
          on conflict (id) do update set
            count = offer_redemptions.count + 1,
            total_discount_paise = offer_redemptions.total_discount_paise + ${bonusPaise}`;
      }
    }

    await tx`update payment_orders set status = 'paid', payment_id = ${rzpPaymentId}, paid_at = now() where id = ${rzpOrderId}`;
    return { balancePaise: balance, creditedPaise: order.amountPaise, bonusPaise, alreadyCredited: false };
  });
}
