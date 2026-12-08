/**
 * Wallet rules against a real Postgres (PGlite): transactions, primary-key
 * collisions and all. Charge idempotency and "not delivered = never charged".
 */
import { signAnchor, SyncAnchor } from '../../../supabase/functions/_shared/domain/lockout.ts';
import { istDateTimeToMs } from '../../../supabase/functions/_shared/domain/time.ts';
import { runTick } from '../../../supabase/functions/_shared/jobs/tick.ts';
import { chargeOrderInTx } from '../../../supabase/functions/_shared/services/charge.ts';
import { Sql } from '../../../supabase/functions/_shared/services/db.ts';
import { DeliveryEventInput, processDeliveryEvent } from '../../../supabase/functions/_shared/services/delivery.ts';
import { DEFAULT_SETTINGS } from '../../../supabase/functions/_shared/services/settings.ts';
import { creditRecharge } from '../../../supabase/functions/_shared/services/wallet.ts';
import { OrderDoc } from '../../../supabase/functions/_shared/types.ts';
import { addUser, ids, resetData, startSqlServer } from '../helpers/testdb.ts';

const SECRET = 'test-anchor-secret';
const DATE = '2026-12-08';
const UID = ids.alice;
const RIDER = ids.riderA;
const ORDER_ID = `${DATE}_${UID}`;
const START_BALANCE = 100000; // ₹1,000

const order = {
  date: DATE,
  uid: UID,
  customerName: 'Asha',
  address: { text: '12 MG Road', lat: 28.6, lng: 77.2 },
  instructions: '',
  routeId: 'routeA',
  riderId: RIDER,
  stopSeq: 1,
  items: [{ productId: 'milk', name: 'Toned Milk', unit: '500 ml', qty: 2, unitPaise: 3000, offerPaise: 0, source: 'sub' as const }],
  totalPaise: 6000,
  status: 'scheduled' as const,
  reason: null,
  proof: null,
  locked: true,
} satisfies OrderDoc & { uid: string };

function anchor(): SyncAnchor {
  const unsigned = { serverTimeMs: istDateTimeToMs(DATE, '05:00'), riderId: RIDER, date: DATE, elapsedMs: 1_000_000, bootCount: 7 };
  return { ...unsigned, sig: signAnchor(unsigned, SECRET) };
}

function event(eventId: string, action: 'delivered' | 'not_delivered', tapAt = '06:30', extra: Partial<DeliveryEventInput> = {}): DeliveryEventInput {
  const a = anchor();
  const tapMs = istDateTimeToMs(DATE, tapAt);
  return {
    eventId,
    orderId: ORDER_ID,
    action,
    reason: action === 'not_delivered' ? 'gate_locked' : null,
    photoUrl: null,
    lat: 28.6,
    lng: 77.2,
    gpsTimeMs: tapMs,
    elapsedMs: a.elapsedMs + (tapMs - a.serverTimeMs),
    bootCount: 7,
    anchor: a,
    ...extra,
  };
}

const ctxAt = (hhmm: string) => ({ nowMs: istDateTimeToMs(DATE, hhmm), settings: DEFAULT_SETTINGS, anchorSecret: SECRET });

let sql: Sql;
let stop: () => Promise<void>;
beforeAll(async () => ({ sql, stop } = await startSqlServer()));
afterAll(async () => stop());

const txnIds = async (uid = UID) => (await sql`select id from wallet_txns where uid = ${uid} order by id`).map((r) => r.id as string);
async function balance(uid = UID) {
  const [w] = await sql`select balance_paise from wallets where uid = ${uid}`;
  return w.balancePaise as number;
}
const charge = () => sql.begin((tx) => chargeOrderInTx(tx, ORDER_ID, order));

beforeEach(async () => {
  await resetData(sql);
  await addUser(sql, UID, 'customer', 'Asha', { routeId: 'routeA', stopSeq: 1 });
  await addUser(sql, RIDER, 'rider', 'Rider A');
  await addUser(sql, ids.riderB, 'rider', 'Rider B');
  await sql`insert into wallets (uid, balance_paise) values (${UID}, ${START_BALANCE})`;
  await sql`insert into orders (id, date, uid, customer_name, route_id, rider_id, stop_seq, items, total_paise, status, locked)
            values (${ORDER_ID}, ${DATE}, ${UID}, 'Asha', 'routeA', ${RIDER}, 1, ${sql.json(order.items)}, 6000, 'scheduled', true)`;
});

describe('delivery charge idempotency', () => {
  test('charging the same order twice creates one txn and deducts once', async () => {
    await charge();
    await charge();
    expect(await txnIds()).toEqual([`${ORDER_ID}_charge`]);
    expect(await balance()).toBe(START_BALANCE - 6000);
  });

  test('concurrent charges of the same order still charge once', async () => {
    await Promise.allSettled([charge(), charge(), charge()]);
    expect(await txnIds()).toHaveLength(1);
    expect(await balance()).toBe(START_BALANCE - 6000);
  });

  test('the same rider event sent twice returns the stored result and charges once', async () => {
    const first = await processDeliveryEvent(sql, RIDER, event('ev-1', 'delivered'), ctxAt('06:30'));
    const again = await processDeliveryEvent(sql, RIDER, event('ev-1', 'delivered'), ctxAt('06:31'));
    expect(first).toMatchObject({ status: 'ok', outcome: 'delivered', chargedPaise: 6000 });
    expect(again).toMatchObject({ status: 'duplicate', outcome: 'delivered' });
    expect(await txnIds()).toHaveLength(1);
    expect(await balance()).toBe(START_BALANCE - 6000);
  });

  test('two different taps delivering the same order charge once', async () => {
    await processDeliveryEvent(sql, RIDER, event('ev-1', 'delivered'), ctxAt('06:30'));
    const second = await processDeliveryEvent(sql, RIDER, event('ev-2', 'delivered', '06:31'), ctxAt('06:31'));
    expect(second).toMatchObject({ status: 'ok', outcome: 'ignored', why: 'already_delivered' });
    expect(await txnIds()).toHaveLength(1);
  });
});

describe('not delivered = never charged', () => {
  test('rider marks not delivered: no txn, balance unchanged', async () => {
    const r = await processDeliveryEvent(sql, RIDER, event('ev-1', 'not_delivered'), ctxAt('06:30'));
    expect(r).toMatchObject({ outcome: 'not_delivered' });
    expect(await txnIds()).toHaveLength(0);
    expect(await balance()).toBe(START_BALANCE);
    const [o] = await sql`select reason from orders where id = ${ORDER_ID}`;
    expect(o.reason).toBe('gate_locked');
  });

  test('lockout passes with the order unmarked: missed_delivery_window, no charge', async () => {
    await runTick(sql, istDateTimeToMs(DATE, '07:05'));
    const [o] = await sql`select status, reason from orders where id = ${ORDER_ID}`;
    expect(o).toMatchObject({ status: 'not_delivered', reason: 'missed_delivery_window' });
    expect(await txnIds()).toHaveLength(0);
    expect(await balance()).toBe(START_BALANCE);
  });

  test('late offline sync that fails the checks goes to needs_review with no charge', async () => {
    await runTick(sql, istDateTimeToMs(DATE, '07:05'));
    const rebooted = event('ev-1', 'delivered', '06:55', { bootCount: 8 });
    const r = await processDeliveryEvent(sql, RIDER, rebooted, ctxAt('07:20'));
    expect(r).toMatchObject({ outcome: 'needs_review', why: 'rebooted' });
    expect(await txnIds()).toHaveLength(0);
  });

  test('a verified late delivery (06:55, synced 07:20) overrides missed_delivery_window and charges', async () => {
    await runTick(sql, istDateTimeToMs(DATE, '07:05'));
    const r = await processDeliveryEvent(sql, RIDER, event('ev-1', 'delivered', '06:55'), ctxAt('07:20'));
    expect(r).toMatchObject({ outcome: 'delivered', why: 'offline_verified' });
    const [o] = await sql`select status from orders where id = ${ORDER_ID}`;
    expect(o.status).toBe('delivered');
    expect(await balance()).toBe(START_BALANCE - 6000);
  });

  test("another rider can't mark this order", async () => {
    const r = await processDeliveryEvent(sql, ids.riderB, event('ev-1', 'delivered'), ctxAt('06:30'));
    expect(r).toMatchObject({ outcome: 'rejected', why: 'not_your_order' });
    expect(await txnIds()).toHaveLength(0);
  });
});

describe('intro price at charge time', () => {
  test('charges ₹1/unit, records the saving and counts the intro day', async () => {
    await sql`insert into products (id, name, unit, price_paise) values ('milk', 'Toned Milk', '500 ml', 3000)`;
    await sql`insert into offers (id, type, title, params, start_date, end_date)
              values ('intro7', 'intro_price', 'Intro', ${sql.json({ days: 7, unitPricePaise: 100 })}, '2026-01-01', '2027-01-01')`;
    await sql`insert into subscriptions (uid, product_id, qty, freq, start_date, intro_offer_id)
              values (${UID}, 'milk', 2, ${sql.json({ type: 'daily', days: [] })}, '2026-12-01', 'intro7')`;
    await sql`insert into offer_redemptions (id, offer_id, uid, count, total_discount_paise) values (${`intro7_${UID}`}, 'intro7', ${UID}, 6, 0)`;

    await processDeliveryEvent(sql, RIDER, event('ev-1', 'delivered'), ctxAt('06:30'));
    expect(await balance()).toBe(START_BALANCE - 200);
    const [red] = await sql`select count, total_discount_paise from offer_redemptions where id = ${`intro7_${UID}`}`;
    expect(red).toMatchObject({ count: 7, totalDiscountPaise: 5800 });
    const [txn] = await sql`select note from wallet_txns where id = ${`${ORDER_ID}_charge`}`;
    expect(txn.note).toContain('Intro offer saved ₹58.00');
  });
});

describe('recharge credit idempotency', () => {
  test('verifyPayment and webhook both crediting the same payment credit once (+ bonus once)', async () => {
    await sql`insert into offers (id, type, title, params, per_customer_limit, start_date, end_date)
              values ('bonus', 'recharge_bonus', 'Bonus ₹100', ${sql.json({})}, 1, '2026-01-01', '2027-01-01')`;
    await sql`insert into payment_orders (id, uid, amount_paise, offer_id, bonus_paise) values ('order_1', ${UID}, 200000, 'bonus', 10000)`;

    const first = await creditRecharge(sql, 'order_1', 'pay_1');
    const second = await creditRecharge(sql, 'order_1', 'pay_1');
    expect(first).toMatchObject({ creditedPaise: 200000, bonusPaise: 10000, alreadyCredited: false });
    expect(second.alreadyCredited).toBe(true);
    expect(await txnIds()).toEqual(['pay_1_bonus', 'pay_1_credit']);
    expect(await balance()).toBe(START_BALANCE + 210000);
    const [p] = await sql`select status from payment_orders where id = 'order_1'`;
    expect(p.status).toBe('paid');
  });
});
